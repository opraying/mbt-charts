///|
#derive(Eq, Debug)
pub(all) struct Span {
  lo : Double
  hi : Double
}

///|
pub fn Span::mid(self : Span) -> Double {
  (self.lo + self.hi) / 2.0
}

///|
#derive(Eq, Debug)
pub(all) struct Tick {
  at : Double
  value : Double
  label : String
}

///|
fn is_finite(v : Double) -> Bool {
  !v.is_nan() && !v.is_inf()
}

///|
fn clamp_domain(v : Double, lo : Double, hi : Double) -> Double {
  let min_v = if lo < hi { lo } else { hi }
  let max_v = if lo > hi { lo } else { hi }
  if v < min_v {
    min_v
  } else if v > max_v {
    max_v
  } else {
    v
  }
}

///|
/// Compute `[lo, hi]` ignoring NaN values (returns `(0.0, 1.0)` if empty).
pub fn extent(values : Array[Double]) -> (Double, Double) {
  let mut lo = 0.0
  let mut hi = 0.0
  let mut any = false
  for v in values {
    if v.is_nan() {
      continue
    }
    if !any {
      lo = v
      hi = v
      any = true
    } else {
      if v < lo {
        lo = v
      }
      if v > hi {
        hi = v
      }
    }
  }
  if !any {
    (0.0, 1.0)
  } else {
    (lo, hi)
  }
}

///|
fn tick_spec(
  lo : Double,
  hi : Double,
  count : Double,
) -> (Double, Double, Double) {
  let e10 = 50.0.sqrt()
  let e5 = 10.0.sqrt()
  let e2 = 2.0.sqrt()
  let c = if count > 0.0 { count } else { 1.0 }
  let step = (hi - lo) / c
  let power = @math.log10(step).floor()
  let e = step / @math.pow(10.0, power)
  let factor = if e >= e10 {
    10.0
  } else if e >= e5 {
    5.0
  } else if e >= e2 {
    2.0
  } else {
    1.0
  }
  if power < 0.0 {
    let mut inc = @math.pow(10.0, -power) / factor
    let mut i1 = (lo * inc).round()
    let mut i2 = (hi * inc).round()
    if i1 / inc < lo {
      i1 = i1 + 1.0
    }
    if i2 / inc > hi {
      i2 = i2 - 1.0
    }
    inc = -inc
    if i2 < i1 && count >= 0.5 && count < 2.0 {
      return tick_spec(lo, hi, count * 2.0)
    }
    (i1, i2, inc)
  } else {
    let inc = @math.pow(10.0, power) * factor
    let mut i1 = (lo / inc).round()
    let mut i2 = (hi / inc).round()
    if i1 * inc < lo {
      i1 = i1 + 1.0
    }
    if i2 * inc > hi {
      i2 = i2 - 1.0
    }
    if i2 < i1 && count >= 0.5 && count < 2.0 {
      return tick_spec(lo, hi, count * 2.0)
    }
    (i1, i2, inc)
  }
}

///|
fn tick_increment(lo : Double, hi : Double, count : Double) -> Double {
  let (_, _, inc) = tick_spec(lo, hi, count)
  inc
}

///|
fn tick_step(lo0 : Double, hi0 : Double, count : Double) -> Double {
  let reverse = hi0 < lo0
  let lo = if reverse { hi0 } else { lo0 }
  let hi = if reverse { lo0 } else { hi0 }
  let mut inc = tick_increment(lo, hi, count)
  if inc < 0.0 {
    inc = 1.0 / -inc
  }
  if reverse {
    -inc
  } else {
    inc
  }
}

///|
fn generate_ticks(lo0 : Double, hi0 : Double, count : Double) -> Array[Double] {
  if !(count > 0.0) || !is_finite(lo0) || !is_finite(hi0) {
    return []
  }
  if lo0 == hi0 {
    return [lo0]
  }
  let reverse = hi0 < lo0
  let lo = if reverse { hi0 } else { lo0 }
  let hi = if reverse { lo0 } else { hi0 }
  let (i1, i2, inc) = tick_spec(lo, hi, count)
  if !(i2 >= i1) || !is_finite(inc) || inc == 0.0 {
    return []
  }
  let n = (i2 - i1).to_int() + 1
  let out : Array[Double] = []
  let mut i = 0
  while i < n {
    let k = if reverse { n - 1 - i } else { i }
    let v = if inc < 0.0 {
      (i1 + k.to_double()) / -inc
    } else {
      (i1 + k.to_double()) * inc
    }
    out.push(v)
    i = i + 1
  }
  out
}

///|
fn format_decimal(v0 : Double, decimals : Int32) -> String {
  let v = if v0 == 0.0 { 0.0 } else { v0 }
  if decimals <= 0 {
    return v.round().to_int64().to_string()
  }
  let scale = @math.pow(10.0, decimals.to_double())
  let rounded = (v * scale).round()
  let neg = rounded < 0.0
  let abs_val = (if neg { -rounded } else { rounded }).to_int64()
  let scale_int = scale.round().to_int64()
  let whole = abs_val / scale_int
  let frac = abs_val % scale_int
  let mut frac_s = frac.to_string()
  while frac_s.length() < decimals {
    frac_s = "0" + frac_s
  }
  let sign = if neg && (whole > 0L || frac > 0L) { "-" } else { "" }
  "\{sign}\{whole}.\{frac_s}"
}

///|
fn default_tick_label(v : Double, step : Double) -> String {
  let abs_step = if step < 0.0 { -step } else { step }
  let mut decimals = 0
  if abs_step > 0.0 && abs_step < 1.0 {
    let d = -(@math.log10(abs_step) + 1.0e-9).floor().to_int()
    if d > 0 {
      decimals = d
    }
    let scale = @math.pow(10.0, decimals.to_double())
    if (abs_step * scale - (abs_step * scale).round()).abs() > 1.0e-6 {
      decimals = decimals + 1
    }
  }
  format_decimal(v, decimals)
}

///|
pub(all) struct LinearScale {
  lo : Double
  hi : Double
  clamp : Bool
}

///|
pub fn LinearScale::new(
  lo : Double,
  hi : Double,
  clamp~ : Bool = false,
) -> LinearScale {
  { lo, hi, clamp, }
}

///|
pub fn LinearScale::at(self : LinearScale, v : Double) -> Double {
  if self.hi == self.lo {
    return 0.5
  }
  let f = (v - self.lo) / (self.hi - self.lo)
  if self.clamp {
    if f < 0.0 {
      0.0
    } else if f > 1.0 {
      1.0
    } else {
      f
    }
  } else {
    f
  }
}

///|
pub fn LinearScale::span(self : LinearScale, a : Double, b : Double) -> Span {
  { lo: self.at(a), hi: self.at(b), }
}

///|
pub fn LinearScale::invert(self : LinearScale, f : Double) -> Double {
  let v = self.lo + f * (self.hi - self.lo)
  if self.clamp {
    clamp_domain(v, self.lo, self.hi)
  } else {
    v
  }
}

///|
pub fn LinearScale::nice(self : LinearScale, count : Int32) -> LinearScale {
  let reverse = self.hi < self.lo
  let mut lo = if reverse { self.hi } else { self.lo }
  let mut hi = if reverse { self.lo } else { self.hi }
  if lo == hi {
    return self
  }
  let mut prev = 0.0
  let mut iter = 0
  while iter < 10 {
    let step = tick_increment(lo, hi, count.to_double())
    if step == prev || step == 0.0 {
      break
    }
    if step > 0.0 {
      lo = (lo / step).floor() * step
      hi = (hi / step).ceil() * step
    } else {
      lo = (lo * step).ceil() / step
      hi = (hi * step).floor() / step
    }
    prev = step
    iter = iter + 1
  }
  if reverse {
    { lo: hi, hi: lo, clamp: self.clamp, }
  } else {
    { lo, hi, clamp: self.clamp, }
  }
}

///|
pub fn LinearScale::ticks(self : LinearScale, count : Int32) -> Array[Tick] {
  let values = generate_ticks(self.lo, self.hi, count.to_double())
  let step = tick_step(self.lo, self.hi, count.to_double())
  values.map(v => {
    at: self.at(v),
    value: v,
    label: default_tick_label(v, step),
  })
}

///|
/// Logarithmic scale (`base > 1`, positive or negative domain not crossing zero).
pub(all) struct LogScale {
  lo : Double
  hi : Double
  base : Double
  clamp : Bool
}

///|
pub fn LogScale::new(
  lo : Double,
  hi : Double,
  base~ : Double = 10.0,
  clamp~ : Bool = false,
) -> LogScale {
  { lo, hi, base, clamp, }
}

///|
fn LogScale::valid(self : LogScale) -> Bool {
  is_finite(self.lo) &&
  is_finite(self.hi) &&
  is_finite(self.base) &&
  self.base > 1.0 &&
  ((self.lo > 0.0 && self.hi > 0.0) || (self.lo < 0.0 && self.hi < 0.0))
}

///|
pub fn LogScale::at(self : LogScale, v0 : Double) -> Double {
  if !self.valid() || v0.is_nan() {
    return 0.0 / 0.0
  }
  let v = if self.clamp { clamp_domain(v0, self.lo, self.hi) } else { v0 }
  if (self.lo > 0.0 && v <= 0.0) || (self.lo < 0.0 && v >= 0.0) {
    return 0.0 / 0.0
  }
  if self.lo == self.hi {
    return 0.5
  }
  let l_lo = @math.ln(self.lo.abs())
  let l_hi = @math.ln(self.hi.abs())
  (@math.ln(v.abs()) - l_lo) / (l_hi - l_lo)
}

///|
pub fn LogScale::invert(self : LogScale, f0 : Double) -> Double {
  if !self.valid() || f0.is_nan() {
    return 0.0 / 0.0
  }
  let f = if self.clamp {
    if f0 < 0.0 {
      0.0
    } else if f0 > 1.0 {
      1.0
    } else {
      f0
    }
  } else {
    f0
  }
  let l_lo = @math.ln(self.lo.abs())
  let l_hi = @math.ln(self.hi.abs())
  let mag = @math.exp(l_lo + f * (l_hi - l_lo))
  if self.lo < 0.0 {
    -mag
  } else {
    mag
  }
}

///|
pub fn LogScale::nice(self : LogScale) -> LogScale {
  if !self.valid() {
    return self
  }
  let abs_lo = self.lo.abs().min(self.hi.abs())
  let abs_hi = self.lo.abs().max(self.hi.abs())
  let lb = @math.ln(self.base)
  let p_lo = @math.pow(self.base, (@math.ln(abs_lo) / lb).floor())
  let p_hi = @math.pow(self.base, (@math.ln(abs_hi) / lb).ceil())
  let sign = if self.lo < 0.0 { -1.0 } else { 1.0 }
  if self.lo.abs() > self.hi.abs() {
    { lo: sign * p_hi, hi: sign * p_lo, base: self.base, clamp: self.clamp, }
  } else {
    { lo: sign * p_lo, hi: sign * p_hi, base: self.base, clamp: self.clamp, }
  }
}

///|
pub fn LogScale::ticks(self : LogScale, count : Int32) -> Array[Tick] {
  if !self.valid() || count <= 0 {
    return []
  }
  let abs_lo = self.lo.abs().min(self.hi.abs())
  let abs_hi = self.lo.abs().max(self.hi.abs())
  let lb = @math.ln(self.base)
  let e_lo = (@math.ln(abs_lo) / lb).floor().to_int()
  let e_hi = (@math.ln(abs_hi) / lb).ceil().to_int()
  let out : Array[Tick] = []
  let sign = if self.lo < 0.0 { -1.0 } else { 1.0 }
  let mut e = e_lo
  while e <= e_hi {
    let v = sign * @math.pow(self.base, e.to_double())
    if (v >= self.lo && v <= self.hi) || (v >= self.hi && v <= self.lo) {
      out.push({
        at: self.at(v),
        value: v,
        label: default_tick_label(v, v.abs()),
      })
    }
    e = e + 1
  }
  out
}

///|
/// Symmetric-log scale supporting zero and signed domains (`asinh`-like linear core).
pub(all) struct SymLogScale {
  lo : Double
  hi : Double
  constant : Double
  clamp : Bool
}

///|
pub fn SymLogScale::new(
  lo : Double,
  hi : Double,
  constant~ : Double = 1.0,
  clamp~ : Bool = false,
) -> SymLogScale {
  let c = if constant > 0.0 { constant } else { 1.0 }
  { lo, hi, constant: c, clamp, }
}

///|
fn SymLogScale::transform(self : SymLogScale, v : Double) -> Double {
  let s = if v < 0.0 { -1.0 } else if v > 0.0 { 1.0 } else { 0.0 }
  s * @math.ln(1.0 + v.abs() / self.constant)
}

///|
fn SymLogScale::untransform(self : SymLogScale, y : Double) -> Double {
  let s = if y < 0.0 { -1.0 } else if y > 0.0 { 1.0 } else { 0.0 }
  s * self.constant * (@math.exp(y.abs()) - 1.0)
}

///|
pub fn SymLogScale::at(self : SymLogScale, v0 : Double) -> Double {
  let v = if self.clamp { clamp_domain(v0, self.lo, self.hi) } else { v0 }
  let t_lo = self.transform(self.lo)
  let t_hi = self.transform(self.hi)
  if t_hi == t_lo {
    0.5
  } else {
    (self.transform(v) - t_lo) / (t_hi - t_lo)
  }
}

///|
pub fn SymLogScale::invert(self : SymLogScale, f0 : Double) -> Double {
  let f = if self.clamp {
    if f0 < 0.0 {
      0.0
    } else if f0 > 1.0 {
      1.0
    } else {
      f0
    }
  } else {
    f0
  }
  let t_lo = self.transform(self.lo)
  let t_hi = self.transform(self.hi)
  self.untransform(t_lo + f * (t_hi - t_lo))
}

///|
pub fn SymLogScale::nice(self : SymLogScale, count : Int32) -> SymLogScale {
  let lin = LinearScale::new(self.lo, self.hi, clamp=self.clamp).nice(count)
  { lo: lin.lo, hi: lin.hi, constant: self.constant, clamp: self.clamp, }
}

///|
pub fn SymLogScale::ticks(self : SymLogScale, count : Int32) -> Array[Tick] {
  let lin = LinearScale::new(self.lo, self.hi, clamp=self.clamp)
  lin
  .ticks(count)
  .map(t => { at: self.at(t.value), value: t.value, label: t.label, })
}

///|
pub(all) struct BandScale {
  labels : Array[String]
  inner : Double
  outer : Double
  align : Double
}

///|
pub fn BandScale::new(
  labels : Array[String],
  inner~ : Double = 0.0,
  outer~ : Double = 0.0,
  align~ : Double = 0.5,
) -> BandScale {
  let in_pad = if inner < 0.0 { 0.0 } else if inner > 1.0 { 1.0 } else { inner }
  let out_pad = if outer < 0.0 { 0.0 } else { outer }
  { labels, inner: in_pad, outer: out_pad, align, }
}

///|
fn BandScale::step_start(self : BandScale) -> (Double, Double) {
  let n = self.labels.length().to_double()
  let denom = (n - self.inner + 2.0 * self.outer).max(1.0)
  let step = 1.0 / denom
  let start = (1.0 - step * (n - self.inner)) * self.align
  (step, start)
}

///|
pub fn BandScale::width(self : BandScale) -> Double {
  let (step, _) = self.step_start()
  step * (1.0 - self.inner)
}

///|
pub fn BandScale::band(self : BandScale, i : Int32) -> Span {
  let (step, start) = self.step_start()
  let lo = start + step * i.to_double()
  { lo, hi: lo + self.width(), }
}

///|
pub fn BandScale::at(self : BandScale, i : Int32) -> Double {
  self.band(i).mid()
}

///|
pub fn BandScale::index(self : BandScale, f : Double) -> Int32? {
  if self.labels.length() == 0 {
    return None
  }
  let (step, start) = self.step_start()
  let k = (f - start + step * self.inner / 2.0) / step
  let idx = k.floor().to_int()
  if k < 0.0 || idx < 0 || idx >= self.labels.length() {
    None
  } else {
    Some(idx)
  }
}

///|
pub fn BandScale::ticks(self : BandScale) -> Array[Tick] {
  let out : Array[Tick] = []
  let mut i = 0
  while i < self.labels.length() {
    out.push({ at: self.at(i), value: i.to_double(), label: self.labels[i], })
    i = i + 1
  }
  out
}

///|
/// Categorical point scale (zero-width bands placed along `[0, 1]`).
pub(all) struct PointScale {
  labels : Array[String]
  outer : Double
  align : Double
}

///|
pub fn PointScale::new(
  labels : Array[String],
  outer~ : Double = 0.0,
  align~ : Double = 0.5,
) -> PointScale {
  { labels, outer: if outer < 0.0 { 0.0 } else { outer }, align, }
}

///|
pub fn PointScale::step(self : PointScale) -> Double {
  let n = self.labels.length().to_double()
  1.0 / (n - 1.0 + 2.0 * self.outer).max(1.0)
}

///|
pub fn PointScale::at(self : PointScale, i : Int32) -> Double {
  let n = self.labels.length()
  if n <= 1 {
    return 0.5
  }
  let s = self.step()
  let start = (1.0 - s * (n - 1).to_double()) * self.align
  start + s * i.to_double()
}

///|
pub fn PointScale::ticks(self : PointScale) -> Array[Tick] {
  let out : Array[Tick] = []
  let mut i = 0
  while i < self.labels.length() {
    out.push({ at: self.at(i), value: i.to_double(), label: self.labels[i], })
    i = i + 1
  }
  out
}

///|
/// Epoch-millisecond `TimeScale` with adaptive multi-unit `ticks()`.
pub(all) struct TimeScale {
  from_ms : Double
  to_ms : Double
}

///|
pub fn TimeScale::new(from_ms : Double, to_ms : Double) -> TimeScale {
  { from_ms, to_ms, }
}

///|
pub fn TimeScale::at(self : TimeScale, ms : Double) -> Double {
  let span = self.to_ms - self.from_ms
  if span == 0.0 {
    0.5
  } else {
    (ms - self.from_ms) / span
  }
}

///|
pub fn TimeScale::span(self : TimeScale, a : Double, b : Double) -> Span {
  { lo: self.at(a), hi: self.at(b), }
}

///|
pub fn TimeScale::invert(self : TimeScale, f : Double) -> Double {
  self.from_ms + f * (self.to_ms - self.from_ms)
}

///|
fn format_time_label(ms : Double, step_ms : Double) -> String {
  let ms = wall_ms(ms)
  let sec_total = (ms / 1000.0).floor().to_int64()
  let secs_in_day = (sec_total % 86400L + 86400L) % 86400L
  let hh = (secs_in_day / 3600L).to_int()
  let mm = (secs_in_day % 3600L / 60L).to_int()
  let ss = (secs_in_day % 60L).to_int()
  if step_ms < 1000.0 {
    let rem_ms = ((ms % 1000.0 + 1000.0) % 1000.0).round().to_int()
    "\{pad2(hh)}:\{pad2(mm)}:\{pad2(ss)}.\{rem_ms}"
  } else if step_ms < 60000.0 {
    "\{pad2(hh)}:\{pad2(mm)}:\{pad2(ss)}"
  } else if step_ms < 86400000.0 {
    "\{pad2(hh)}:\{pad2(mm)}"
  } else {
    let days = (sec_total / 86400L).to_int()
    "d+\{days}"
  }
}

///|
pub fn TimeScale::ticks(self : TimeScale, count : Int32) -> Array[Tick] {
  let c = if count <= 0 { 1 } else { count }
  let lo = if self.from_ms <= self.to_ms { self.from_ms } else { self.to_ms }
  let hi = if self.from_ms <= self.to_ms { self.to_ms } else { self.from_ms }
  let span = hi - lo
  if span <= 0.0 {
    return [{ at: 0.5, value: lo, label: format_time_label(lo, 1000.0), }]
  }
  let intervals = [
    1000.0, 5000.0, 15000.0, 30000.0, 60000.0, 300000.0, 900000.0, 1800000.0, 3600000.0,
    10800000.0, 21600000.0, 43200000.0, 86400000.0, 172800000.0, 604800000.0, 2592000000.0,
    31536000000.0,
  ]
  let target = span / c.to_double()
  let mut step = intervals[intervals.length() - 1]
  for iv in intervals {
    if iv >= target {
      step = iv
      break
    }
  }
  // Round on the clock of the reader: a day begins at their midnight.
  let mut wall = (wall_ms(lo) / step).ceil() * step
  let out : Array[Tick] = []
  let mut guard_cnt = 0
  while guard_cnt < 256 {
    let t = wall_to_ms(wall)
    if t > hi {
      break
    }
    if t >= lo {
      out.push({ at: self.at(t), value: t, label: format_time_label(t, step), })
    }
    wall = wall + step
    guard_cnt = guard_cnt + 1
  }
  out
}
