///|
/// Value/time formatting for chart axes and cursor readouts.
///
/// Formatters for the units the current engines use (short / ms / s / ns /
/// bytes / decbytes / bits / percent / percentunit / reqps). Pure functions,
/// no dependencies
/// beyond `moonbitlang/core/math` (already imported by the package).

///|
fn trim_decimals(s : String) -> String {
  // Strip trailing zeros in a decimal fraction: "1.500" -> "1.5", "2.0" -> "2".
  let chars : Array[Char] = []
  for c in s {
    chars.push(c)
  }
  let mut dot = -1
  let mut i = 0
  while i < chars.length() {
    if chars[i] == '.' {
      dot = i
    }
    i = i + 1
  }
  if dot < 0 {
    return s
  }
  let mut end = chars.length()
  while end > dot + 1 && chars[end - 1] == '0' {
    end = end - 1
  }
  if end == dot + 1 {
    end = dot
  }
  let sb = StringBuilder()
  let mut j = 0
  while j < end {
    sb.write_char(chars[j])
    j = j + 1
  }
  sb.to_string()
}

///|
fn fmt_fixed(v : Double, decimals : Int32) -> String {
  // Round to `decimals` places via scaling (avoids locale formatting).
  let scale = @math.pow(10.0, decimals.to_double())
  let rounded = (v * scale).round() / scale
  if decimals == 0 {
    "\{rounded.round().to_int()}"
  } else {
    trim_decimals("\{rounded}")
  }
}

///|
fn fmt_compact(v : Double) -> String {
  let a = v.abs()
  if a >= 1000000000.0 {
    fmt_fixed(v / 1000000000.0, 2) + "B"
  } else if a >= 1000000.0 {
    fmt_fixed(v / 1000000.0, 2) + "M"
  } else if a >= 1000.0 {
    fmt_fixed(v / 1000.0, 2) + "k"
  } else if a >= 100.0 {
    fmt_fixed(v, 0)
  } else if a >= 10.0 {
    fmt_fixed(v, 1)
  } else {
    fmt_fixed(v, 2)
  }
}

///|
/// Format a numeric axis/cursor value for `unit`:
/// `"short"` (compact), `"ms"`, `"s"`, `"ns"`, `"bytes"`, `"decbytes"`,
/// `"bits"`, `"percent"` (value already in %), `"percentunit"` (0..1),
/// `"reqps"`/`"ops"` (rate). Unknown units fall back to compact short.
pub fn format_value(v : Double, unit~ : String = "short") -> String {
  if v.is_nan() {
    return "—"
  }
  if v.is_inf() {
    return if v > 0.0 { "∞" } else { "-∞" }
  }
  match unit {
    "ms" => {
      let a = v.abs()
      if a >= 1000.0 {
        fmt_fixed(v / 1000.0, 2) + "s"
      } else if a >= 100.0 {
        fmt_fixed(v, 0) + "ms"
      } else if a >= 10.0 {
        fmt_fixed(v, 1) + "ms"
      } else {
        fmt_fixed(v, 2) + "ms"
      }
    }
    "s" => {
      let a = v.abs()
      if a >= 60.0 {
        fmt_fixed(v / 60.0, 1) + "m"
      } else {
        fmt_fixed(v, 2) + "s"
      }
    }
    "ns" => {
      let a = v.abs()
      if a >= 1000000.0 {
        fmt_fixed(v / 1000000.0, 2) + "ms"
      } else if a >= 1000.0 {
        fmt_fixed(v / 1000.0, 2) + "µs"
      } else {
        fmt_fixed(v, 0) + "ns"
      }
    }
    "bytes" => fmt_scaled_binary(v, 1024.0, ["B", "KiB", "MiB", "GiB", "TiB"])
    "decbytes" => fmt_scaled_binary(v, 1000.0, ["B", "KB", "MB", "GB", "TB"])
    "bits" => fmt_scaled_binary(v, 1000.0, ["b", "kb", "Mb", "Gb", "Tb"])
    "percent" => fmt_fixed(v, 1) + "%"
    "percentunit" => fmt_fixed(v * 100.0, 1) + "%"
    "reqps" | "ops" | "rate" => fmt_compact(v) + "/s"
    _ => fmt_compact(v)
  }
}

///|
fn fmt_scaled_binary(
  v : Double,
  base : Double,
  units : Array[String],
) -> String {
  let mut m = v.abs()
  let mut i = 0
  while m >= base && i + 1 < units.length() {
    m = m / base
    i = i + 1
  }
  let num = fmt_fixed(if v < 0.0 { -m } else { m }, if i == 0 { 0 } else { 2 })
  num + units[i]
}

///|
fn pad2(n : Int32) -> String {
  if n < 10 {
    "0\{n}"
  } else {
    "\{n}"
  }
}

///|
/// Default 10-color Okabe-Ito-inspired categorical chart & flame palette.
pub fn flame_palette() -> Array[@color.Color] {
  [
    @color.Color::from_rgb_hex(0xE69F00U),
    @color.Color::from_rgb_hex(0x56B4E9U),
    @color.Color::from_rgb_hex(0x009E73U),
    @color.Color::from_rgb_hex(0xF0E442U),
    @color.Color::from_rgb_hex(0x0072B2U),
    @color.Color::from_rgb_hex(0xD55E00U),
    @color.Color::from_rgb_hex(0xCC79A7U),
    @color.Color::from_rgb_hex(0xE76F51U),
    @color.Color::from_rgb_hex(0x2A9D8FU),
    @color.Color::from_rgb_hex(0x8ECAE6U),
  ]
}

///|
/// Truncate `s` to about `max_chars` characters with an ellipsis.
pub fn truncate_label(s : String, max_chars : Int32) -> String {
  if max_chars <= 0 {
    return ""
  }
  let sb = StringBuilder()
  let mut n = 0
  for c in s {
    if n >= max_chars - 1 {
      sb.write_string("…")
      return sb.to_string()
    }
    sb.write_char(c)
    n = n + 1
  }
  sb.to_string()
}

///|
/// The moment `ms` as a reader needs it when `span_ms` is in view and samples
/// are `step_ms` apart: with its day beyond a day, without the seconds when
/// they say nothing.
pub fn format_moment(
  ms : Double,
  span_ms~ : Double,
  step_ms~ : Double,
) -> String {
  if step_ms >= 86400000.0 {
    return format_date_short(ms)
  }
  let clock = format_time_clock(ms)
  let clock = if step_ms >= 60000.0 {
    clock.unsafe_substring(start=0, end=5)
  } else {
    clock
  }
  if span_ms > 86400000.0 {
    format_date_short(ms) + ", " + clock
  } else {
    clock
  }
}

///|
let time_zone : Ref[(Double) -> Double] = Ref(fn(_) { 0.0 })

///|
/// Tell every chart the clock its readers live by: `offset_ms` gives how far
/// that clock is ahead of UTC at a moment (epoch milliseconds), in
/// milliseconds. Charts read UTC until told.
pub fn set_time_zone(offset_ms : (Double) -> Double) -> Unit {
  time_zone.val = offset_ms
}

///|
/// The moment `ms` as the clock on the wall counts it.
fn wall_ms(ms : Double) -> Double {
  ms + (time_zone.val)(ms)
}

///|
/// The moment at which the clock on the wall counts `wall`.
fn wall_to_ms(wall : Double) -> Double {
  // Once more from the first answer: the clock may have been changed between.
  let near = wall - (time_zone.val)(wall)
  wall - (time_zone.val)(near)
}

///|
/// Format epoch-ms as `HH:MM:SS`, by the clock of `set_time_zone`.
pub fn format_time_clock(ms : Double) -> String {
  let ms = wall_ms(ms)
  let sec_total = (ms / 1000.0).floor().to_int64()
  let secs = (sec_total % 86400L + 86400L) % 86400L
  let hh = (secs / 3600L).to_int()
  let mm = (secs % 3600L / 60L).to_int()
  let ss = (secs % 60L).to_int()
  "\{pad2(hh)}:\{pad2(mm)}:\{pad2(ss)}"
}

///|
/// Format epoch-ms as a short calendar date, `"Dec 03"`, in the zone of
/// `set_time_zone`.
pub fn format_date_short(ms : Double) -> String {
  let days = (wall_ms(ms) / 86400000.0).floor().to_int64()
  let (_, month, day) = civil_from_days(days)
  let names = [
    "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov",
    "Dec",
  ]
  names[month - 1] + " " + pad2(day)
}

///|
/// Proleptic Gregorian (year, month 1-12, day 1-31) of a day count since
/// 1970-01-01.
fn civil_from_days(days : Int64) -> (Int32, Int32, Int32) {
  let z = days + 719468L
  let era = (if z >= 0L { z } else { z - 146096L }) / 146097L
  let doe = z - era * 146097L
  let yoe = (doe - doe / 1460L + doe / 36524L - doe / 146096L) / 365L
  let doy = doe - (365L * yoe + yoe / 4L - yoe / 100L)
  let mp = (5L * doy + 2L) / 153L
  let d = doy - (153L * mp + 2L) / 5L + 1L
  let m = if mp < 10L { mp + 3L } else { mp - 9L }
  let y = yoe + era * 400L + (if m <= 2L { 1L } else { 0L })
  (y.to_int(), m.to_int(), d.to_int())
}
