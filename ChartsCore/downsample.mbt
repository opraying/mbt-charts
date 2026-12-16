///|
/// High-density time-series downsampling (`downsample_minmax` and `downsample_lttb`)
/// with NaN-gap preservation.
fn for_each_defined_run(
  n : Int32,
  ok : (Int32) -> Bool,
  f : (Int32, Int32) -> Unit,
) -> Unit {
  let mut from = -1
  let mut i = 0
  while i <= n {
    if i < n && ok(i) {
      if from < 0 {
        from = i
      }
    } else if from >= 0 {
      f(from, i)
      from = -1
    }
    i = i + 1
  }
}

///|
fn lower_bound(
  xs : Array[Double],
  from : Int32,
  to : Int32,
  target : Double,
) -> Int32 {
  let mut lo = from
  let mut hi = to
  while lo < hi {
    let mid = (lo + hi) / 2
    if xs[mid] < target {
      lo = mid + 1
    } else {
      hi = mid
    }
  }
  lo
}

///|
fn upper_bound(
  xs : Array[Double],
  from : Int32,
  to : Int32,
  target : Double,
) -> Int32 {
  let mut lo = from
  let mut hi = to
  while lo < hi {
    let mid = (lo + hi) / 2
    if xs[mid] <= target {
      lo = mid + 1
    } else {
      hi = mid
    }
  }
  lo
}

///|
/// Spike-preserving per-pixel-column MinMax downsampling.
/// `xs` and `ys` are normalized plot fractions (`[0, 1]` visible), `xs` non-decreasing.
/// Non-finite values split runs with a `NaN` separator; spikes inside any pixel bucket
/// are preserved in temporal order.
pub fn downsample_minmax(
  xs : Array[Double],
  ys : Array[Double],
  pixel_width : Int32,
) -> (Array[Double], Array[Double]) {
  let out_x : Array[Double] = []
  let out_y : Array[Double] = []
  if pixel_width <= 0 {
    return (out_x, out_y)
  }
  let n = if xs.length() < ys.length() { xs.length() } else { ys.length() }
  let pw = pixel_width.to_double()
  let nan = 0.0 / 0.0
  for_each_defined_run(n, i => is_finite_num(xs[i]) && is_finite_num(ys[i]), (
    from,
    to,
  ) => {
    let mut lo = lower_bound(xs, from, to, 0.0)
    if lo == to {
      return
    }
    let mut hi = upper_bound(xs, from, to, 1.0)
    if lo == from && lo == hi {
      return
    }
    if lo > from {
      lo = lo - 1
    }
    if hi < to {
      hi = hi + 1
    }
    if out_x.length() > 0 {
      out_x.push(nan)
      out_y.push(nan)
    }
    let mut last = -1
    let emit = fn(idx : Int32) -> Unit {
      if idx != last {
        out_x.push(xs[idx])
        out_y.push(ys[idx])
        last = idx
      }
    }
    emit(lo)
    let mut i = lo
    while i < hi {
      let bucket = (xs[i] * pw).floor().to_int()
      let mut low = i
      let mut high = i
      i = i + 1
      while i < hi &&
            xs[i] >= 0.0 &&
            xs[i] <= 1.0 &&
            (xs[i] * pw).floor().to_int() == bucket {
        if ys[i] < ys[low] {
          low = i
        }
        if ys[i] > ys[high] {
          high = i
        }
        i = i + 1
      }
      let first = if low < high { low } else { high }
      let second = if low > high { low } else { high }
      emit(first)
      emit(second)
    }
    emit(hi - 1)
  })
  (out_x, out_y)
}

///|
/// Largest-Triangle-Three-Buckets (LTTB) downsampling preserving NaN gaps across runs.
pub fn downsample_lttb(
  xs : Array[Double],
  ys : Array[Double],
  threshold : Int32,
) -> (Array[Double], Array[Double]) {
  let out_x : Array[Double] = []
  let out_y : Array[Double] = []
  if threshold <= 0 {
    return (out_x, out_y)
  }
  let n = if xs.length() < ys.length() { xs.length() } else { ys.length() }
  if n == 0 {
    return (out_x, out_y)
  }
  let nan = 0.0 / 0.0
  for_each_defined_run(n, i => is_finite_num(xs[i]) && is_finite_num(ys[i]), (
    from,
    to,
  ) => {
    let run_len = to - from
    if out_x.length() > 0 {
      out_x.push(nan)
      out_y.push(nan)
    }
    if run_len <= threshold || threshold <= 2 {
      let mut k = from
      while k < to {
        out_x.push(xs[k])
        out_y.push(ys[k])
        k = k + 1
      }
      return
    }
    out_x.push(xs[from])
    out_y.push(ys[from])
    let every = (run_len - 2).to_double() / (threshold - 2).to_double()
    let mut a = from
    let mut bucket = 0
    while bucket < threshold - 2 {
      let avg_start = ((bucket + 1).to_double() * every).floor().to_int() +
        1 +
        from
      let mut avg_end = ((bucket + 2).to_double() * every).floor().to_int() +
        1 +
        from
      if avg_end > to {
        avg_end = to
      }
      let mut avg_x = 0.0
      let mut avg_y = 0.0
      let avg_cnt = (avg_end - avg_start).max(1)
      let mut j = avg_start
      while j < avg_end {
        avg_x = avg_x + xs[j]
        avg_y = avg_y + ys[j]
        j = j + 1
      }
      avg_x = avg_x / avg_cnt.to_double()
      avg_y = avg_y / avg_cnt.to_double()

      let range_offs = (bucket.to_double() * every).floor().to_int() + 1 + from
      let mut range_to = ((bucket + 1).to_double() * every).floor().to_int() +
        1 +
        from
      if range_to > to - 1 {
        range_to = to - 1
      }
      let pax = xs[a]
      let pay = ys[a]
      let mut max_area = -1.0
      let mut next_a = range_offs
      let mut k = range_offs
      while k < range_to {
        let area = ((pax - avg_x) * (ys[k] - pay) -
          (pax - xs[k]) * (avg_y - pay)).abs() *
          0.5
        if area > max_area {
          max_area = area
          next_a = k
        }
        k = k + 1
      }
      out_x.push(xs[next_a])
      out_y.push(ys[next_a])
      a = next_a
      bucket = bucket + 1
    }
    out_x.push(xs[to - 1])
    out_y.push(ys[to - 1])
  })
  (out_x, out_y)
}
