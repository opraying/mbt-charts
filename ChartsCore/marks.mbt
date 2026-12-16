///|
/// Chart marks (`Line`, `Area`, `Bar`, `Pie`) with NaN gap handling,
/// Natural & Monotone cubic curves, and canonical HDB1 `@UiCanvas.DrawBatchBuilder` emitters.
#derive(Eq, Debug)
pub(all) enum CurveKind {
  Linear
  Monotone
  Natural
  StepAfter
  StepBefore
  Step
}

///|
#derive(Eq, Debug)
pub(all) struct CurveSegment {
  cubic : Bool
  c1x : Double
  c1y : Double
  c2x : Double
  c2y : Double
  tox : Double
  toy : Double
}

///|
fn monotone_slope(
  a : (Double, Double),
  b : (Double, Double),
  c : (Double, Double),
) -> Double {
  let h0 = b.0 - a.0
  let h1 = c.0 - b.0
  if h0 == 0.0 || h1 == 0.0 {
    return 0.0
  }
  let s0 = (b.1 - a.1) / h0
  let s1 = (c.1 - b.1) / h1
  if (s0 < 0.0) != (s1 < 0.0) || s0 == 0.0 || s1 == 0.0 {
    return 0.0
  }
  let p = (s0 * h1 + s1 * h0) / (h0 + h1)
  let m = s0.abs().min(s1.abs()).min(0.5 * p.abs())
  if s0 < 0.0 {
    -2.0 * m
  } else {
    2.0 * m
  }
}

///|
fn end_slope(a : (Double, Double), b : (Double, Double), t : Double) -> Double {
  let h = b.0 - a.0
  if h == 0.0 {
    t
  } else {
    (3.0 * (b.1 - a.1) / h - t) / 2.0
  }
}

///|
/// Solve 1D natural cubic spline control points (d3 `curveNatural` tridiagonal solver).
fn natural_cubic_controls(
  vals : Array[Double],
) -> (Array[Double], Array[Double]) {
  let n = vals.length() - 1
  let a = Array::make(n, 0.0)
  let b = Array::make(n, 0.0)
  if n <= 0 {
    return (a, b)
  }
  let r = Array::make(n, 0.0)
  let p1 = Array::make(n, 0.0)
  let p2 = Array::make(n, 0.0)
  a[0] = 0.0
  b[0] = 2.0
  let rhs = Array::make(n, 0.0)
  rhs[0] = vals[0] + 2.0 * vals[1]
  let mut i = 1
  while i < n - 1 {
    a[i] = 1.0
    b[i] = 4.0
    r[i] = 1.0
    rhs[i] = 4.0 * vals[i] + 2.0 * vals[i + 1]
    i = i + 1
  }
  if n > 1 {
    a[n - 1] = 2.0
    b[n - 1] = 7.0
    r[n - 1] = 0.0
    rhs[n - 1] = 8.0 * vals[n - 1] + vals[n]
  } else {
    b[0] = 2.0
    rhs[0] = vals[0] + 2.0 * vals[1]
  }
  r[0] = 1.0
  let mut k = 1
  while k < n {
    let m = a[k] / b[k - 1]
    b[k] = b[k] - m * r[k - 1]
    rhs[k] = rhs[k] - m * rhs[k - 1]
    k = k + 1
  }
  p1[n - 1] = rhs[n - 1] / b[n - 1]
  let mut j = n - 2
  while j >= 0 {
    p1[j] = (rhs[j] - r[j] * p1[j + 1]) / b[j]
    j = j - 1
  }
  let mut q = 0
  while q < n - 1 {
    p2[q] = 2.0 * vals[q + 1] - p1[q + 1]
    q = q + 1
  }
  p2[n - 1] = 0.5 * (vals[n] + p1[n - 1])
  (p1, p2)
}

///|
/// Convert polyline `pts` into curve segments (straight lines or cubic Beziers).
pub fn compute_curve(
  pts : Array[(Double, Double)],
  kind : CurveKind,
) -> Array[CurveSegment] {
  let n = pts.length()
  let segs : Array[CurveSegment] = []
  if n < 2 {
    return segs
  }
  match kind {
    Monotone if n >= 3 => {
      let m = Array::make(n, 0.0)
      let mut i = 1
      while i < n - 1 {
        m[i] = monotone_slope(pts[i - 1], pts[i], pts[i + 1])
        i = i + 1
      }
      m[0] = end_slope(pts[0], pts[1], m[1])
      m[n - 1] = end_slope(pts[n - 2], pts[n - 1], m[n - 2])
      let mut k = 1
      while k < n {
        let p0 = pts[k - 1]
        let p1 = pts[k]
        let dx = (p1.0 - p0.0) / 3.0
        segs.push({
          cubic: true,
          c1x: p0.0 + dx,
          c1y: p0.1 + dx * m[k - 1],
          c2x: p1.0 - dx,
          c2y: p1.1 - dx * m[k],
          tox: p1.0,
          toy: p1.1,
        })
        k = k + 1
      }
      segs
    }
    Natural if n >= 3 => {
      let xs = pts.map(p => p.0)
      let ys = pts.map(p => p.1)
      let (c1x, c2x) = natural_cubic_controls(xs)
      let (c1y, c2y) = natural_cubic_controls(ys)
      let mut i = 0
      while i < n - 1 {
        segs.push({
          cubic: true,
          c1x: c1x[i],
          c1y: c1y[i],
          c2x: c2x[i],
          c2y: c2y[i],
          tox: pts[i + 1].0,
          toy: pts[i + 1].1,
        })
        i = i + 1
      }
      segs
    }
    StepAfter => {
      let mut i = 1
      while i < n {
        let p0 = pts[i - 1]
        let p1 = pts[i]
        segs.push({
          cubic: false,
          c1x: 0.0,
          c1y: 0.0,
          c2x: 0.0,
          c2y: 0.0,
          tox: p1.0,
          toy: p0.1,
        })
        segs.push({
          cubic: false,
          c1x: 0.0,
          c1y: 0.0,
          c2x: 0.0,
          c2y: 0.0,
          tox: p1.0,
          toy: p1.1,
        })
        i = i + 1
      }
      segs
    }
    StepBefore => {
      let mut i = 1
      while i < n {
        let p0 = pts[i - 1]
        let p1 = pts[i]
        segs.push({
          cubic: false,
          c1x: 0.0,
          c1y: 0.0,
          c2x: 0.0,
          c2y: 0.0,
          tox: p0.0,
          toy: p1.1,
        })
        segs.push({
          cubic: false,
          c1x: 0.0,
          c1y: 0.0,
          c2x: 0.0,
          c2y: 0.0,
          tox: p1.0,
          toy: p1.1,
        })
        i = i + 1
      }
      segs
    }
    Step => {
      let mut i = 1
      while i < n {
        let p0 = pts[i - 1]
        let p1 = pts[i]
        let mid = (p0.0 + p1.0) / 2.0
        segs.push({
          cubic: false,
          c1x: 0.0,
          c1y: 0.0,
          c2x: 0.0,
          c2y: 0.0,
          tox: mid,
          toy: p0.1,
        })
        segs.push({
          cubic: false,
          c1x: 0.0,
          c1y: 0.0,
          c2x: 0.0,
          c2y: 0.0,
          tox: mid,
          toy: p1.1,
        })
        segs.push({
          cubic: false,
          c1x: 0.0,
          c1y: 0.0,
          c2x: 0.0,
          c2y: 0.0,
          tox: p1.0,
          toy: p1.1,
        })
        i = i + 1
      }
      segs
    }
    _ => {
      let mut i = 1
      while i < n {
        segs.push({
          cubic: false,
          c1x: 0.0,
          c1y: 0.0,
          c2x: 0.0,
          c2y: 0.0,
          tox: pts[i].0,
          toy: pts[i].1,
        })
        i = i + 1
      }
      segs
    }
  }
}

///|
fn append_cubic_points(
  pts : Array[(Double, Double)],
  sx : Double,
  sy : Double,
  seg : CurveSegment,
) -> Unit {
  let steps = 12
  let mut i = 1
  while i <= steps {
    let t = i.to_double() / steps.to_double()
    let u = 1.0 - t
    let px = u * u * u * sx +
      3.0 * u * u * t * seg.c1x +
      3.0 * u * t * t * seg.c2x +
      t * t * t * seg.tox
    let py = u * u * u * sy +
      3.0 * u * u * t * seg.c1y +
      3.0 * u * t * t * seg.c2y +
      t * t * t * seg.toy
    pts.push((px, py))
    i = i + 1
  }
}

///|
fn flatten_curve_points(
  start : (Double, Double),
  segs : Array[CurveSegment],
) -> Array[(Double, Double)] {
  let out : Array[(Double, Double)] = [start]
  let mut cx = start.0
  let mut cy = start.1
  for seg in segs {
    if seg.cubic {
      append_cubic_points(out, cx, cy, seg)
    } else {
      out.push((seg.tox, seg.toy))
    }
    cx = seg.tox
    cy = seg.toy
  }
  out
}

///|
fn fill_polygon_hdb1(
  out : @UiCanvas.DrawBatchBuilder,
  pts : Array[(Double, Double)],
  r : Double,
  g : Double,
  b : Double,
  a : Double,
) -> Unit {
  if pts.length() < 3 {
    return
  }
  let path : Array[@UiCanvas.PathVerb] = [MoveTo(pts[0].0, pts[0].1)]
  for i in 1..<pts.length() {
    path.push(LineTo(pts[i].0, pts[i].1))
  }
  path.push(Close)
  out.fill_path(path, Solid(r, g, b, a))
}

///|
/// Emit line mark commands directly into an HDB1 `@UiCanvas.DrawBatchBuilder`.
pub fn emit_line_ops(
  out : @UiCanvas.DrawBatchBuilder,
  rect : PlotRect,
  xs : Array[Double],
  ys : Array[Double],
  curve~ : CurveKind = CurveKind::Linear,
  stroke_color~ : @color.Color = @color.Color::from_rgb_hex(0x2563EBU),
  stroke_width~ : Double = 2.0,
) -> Unit {
  let n = if xs.length() < ys.length() { xs.length() } else { ys.length() }
  let (r, g, b, a) = color_rgba_f(stroke_color)
  for_each_defined_run(n, i => !xs[i].is_nan() && !ys[i].is_nan(), (from, to) => {
    let pts : Array[(Double, Double)] = []
    let mut i = from
    while i < to {
      pts.push((rect.plot_x(xs[i]), rect.plot_y(ys[i])))
      i = i + 1
    }
    if pts.length() >= 2 {
      let flat = flatten_curve_points(pts[0], compute_curve(pts, curve))
      let path : Array[@UiCanvas.PathVerb] = [MoveTo(flat[0].0, flat[0].1)]
      for k in 1..<flat.length() {
        path.push(LineTo(flat[k].0, flat[k].1))
      }
      out.stroke_path(
        path,
        @UiCanvas.StrokeStyle::new(stroke_width, cap=Round, join=Round),
        Solid(r, g, b, a),
      )
    }
  })
}

///|
/// Build an HDB1 line mark across `xs`, `ys` (normalized `[0, 1]` fractions).
pub fn build_line_batch(
  rect : PlotRect,
  xs : Array[Double],
  ys : Array[Double],
  curve~ : CurveKind = CurveKind::Linear,
  stroke_color~ : @color.Color = @color.Color::from_rgb_hex(0x2563EBU),
  stroke_width~ : Double = 2.0,
) -> Bytes {
  let out = @UiCanvas.DrawBatchBuilder::new()
  out.save()
  emit_line_ops(out, rect, xs, ys, curve~, stroke_color~, stroke_width~)
  out.restore()
  out.to_bytes()
}

///|
/// Emit area mark commands directly into an HDB1 `@UiCanvas.DrawBatchBuilder`.
pub fn emit_area_ops(
  out : @UiCanvas.DrawBatchBuilder,
  rect : PlotRect,
  xs : Array[Double],
  lo_ys : Array[Double]?,
  hi_ys : Array[Double],
  curve~ : CurveKind = CurveKind::Linear,
  fill_color~ : @color.Color = @color.Color::rgba(r=37, g=99, b=235, a=80),
) -> Unit {
  let mut n = if xs.length() < hi_ys.length() {
    xs.length()
  } else {
    hi_ys.length()
  }
  match lo_ys {
    Some(lo) => if lo.length() < n { n = lo.length() }
    None => ()
  }
  let get_lo = fn(i : Int32) -> Double {
    match lo_ys {
      Some(lo) => lo[i]
      None => 0.0
    }
  }
  let (r, g, b, a) = color_rgba_f(fill_color)
  for_each_defined_run(
    n,
    i => !xs[i].is_nan() && !hi_ys[i].is_nan() && !get_lo(i).is_nan(),
    (from, to) => {
      let top : Array[(Double, Double)] = []
      let bot_rev : Array[(Double, Double)] = []
      let mut i = from
      while i < to {
        top.push((rect.plot_x(xs[i]), rect.plot_y(hi_ys[i])))
        i = i + 1
      }
      let mut j = to - 1
      while j >= from {
        bot_rev.push((rect.plot_x(xs[j]), rect.plot_y(get_lo(j))))
        j = j - 1
      }
      if top.length() > 0 {
        let poly = flatten_curve_points(top[0], compute_curve(top, curve))
        let bot_pts = flatten_curve_points(
          bot_rev[0],
          compute_curve(bot_rev, curve),
        )
        for p in bot_pts {
          poly.push(p)
        }
        fill_polygon_hdb1(out, poly, r, g, b, a)
      }
    },
  )
}

///|
/// Build an HDB1 area mark between `lo_ys` (default 0.0) and `hi_ys`.
pub fn build_area_batch(
  rect : PlotRect,
  xs : Array[Double],
  lo_ys : Array[Double]?,
  hi_ys : Array[Double],
  curve~ : CurveKind = CurveKind::Linear,
  fill_color~ : @color.Color = @color.Color::rgba(r=37, g=99, b=235, a=80),
) -> Bytes {
  let out = @UiCanvas.DrawBatchBuilder::new()
  out.save()
  emit_area_ops(out, rect, xs, lo_ys, hi_ys, curve~, fill_color~)
  out.restore()
  out.to_bytes()
}

///|
#derive(Eq, Debug)
pub(all) struct BarDatum {
  label : String
  value : Double
  color : @color.Color
}

///|
/// Emit bar chart commands directly into an HDB1 `@UiCanvas.DrawBatchBuilder`.
pub fn emit_bar_ops(
  out : @UiCanvas.DrawBatchBuilder,
  rect : PlotRect,
  bars : Array[BarDatum],
  band : BandScale,
  y_scale : LinearScale,
  baseline~ : Double = 0.0,
) -> Unit {
  let mut i = 0
  while i < bars.length() {
    let b = bars[i]
    let x_span = band.band(i)
    let y_span = y_scale.span(baseline, b.value)
    let px = rect.plot_x(x_span.lo)
    let pw = rect.plot_x(x_span.hi) - px
    let py0 = rect.plot_y(y_span.lo)
    let py1 = rect.plot_y(y_span.hi)
    let top = if py0 < py1 { py0 } else { py1 }
    let h = (py0 - py1).abs()
    let (r, g, bl, a) = color_rgba_f(b.color)
    out.fill_rect(px, top, pw, h, r, g, bl, a~)
    i = i + 1
  }
}

///|
/// Build an HDB1 bar chart from `bars`, `band`, and `y_scale`.
pub fn build_bar_batch(
  rect : PlotRect,
  bars : Array[BarDatum],
  band : BandScale,
  y_scale : LinearScale,
  baseline~ : Double = 0.0,
) -> Bytes {
  let out = @UiCanvas.DrawBatchBuilder::new()
  out.save()
  emit_bar_ops(out, rect, bars, band, y_scale, baseline~)
  out.restore()
  out.to_bytes()
}

///|
#derive(Eq, Debug)
pub(all) struct PieSlice {
  start : Double
  end : Double
  pad : Double
  value : Double
  color : @color.Color
}

///|
pub fn PieSlice::mid(self : PieSlice) -> Double {
  (self.start + self.end) / 2.0
}

///|
/// Partition `values` clockwise from 12 o'clock into `PieSlice` angles.
pub fn pie_layout(
  values : Array[Double],
  colors : Array[@color.Color],
  pad~ : Double = 0.02,
) -> Array[PieSlice] {
  let mut sum = 0.0
  for v in values {
    if v > 0.0 && !v.is_nan() {
      sum = sum + v
    }
  }
  let n = values.length().to_double().max(1.0)
  let max_pad = @math.PI * 2.0 / n
  let clamped_pad = if pad < 0.0 {
    0.0
  } else if pad > max_pad {
    max_pad
  } else {
    pad
  }
  let k = if sum > 0.0 { (@math.PI * 2.0 - n * clamped_pad) / sum } else { 0.0 }
  let out : Array[PieSlice] = []
  let mut a = 0.0
  let mut i = 0
  while i < values.length() {
    let v = values[i]
    let mut end = a + clamped_pad
    if v > 0.0 && !v.is_nan() {
      end = end + v * k
    }
    let col = if i < colors.length() {
      colors[i]
    } else {
      @color.Color::from_rgb_hex(0x3B82F6U)
    }
    out.push({ start: a, end, pad: clamped_pad, value: v, color: col, })
    a = end
    i = i + 1
  }
  out
}

///|
fn polar_point(
  cx : Double,
  cy : Double,
  r : Double,
  angle : Double,
) -> (Double, Double) {
  (cx + r * @math.sin(angle), cy - r * @math.cos(angle))
}

///|
fn push_pie_arc_points(
  pts : Array[(Double, Double)],
  cx : Double,
  cy : Double,
  r : Double,
  a0 : Double,
  a1 : Double,
) -> Unit {
  let steps = ((a1 - a0).abs() / (@math.PI / 16.0)).ceil().to_int().max(4)
  let mut i = 1
  while i <= steps {
    let t = a0 + (a1 - a0) * (i.to_double() / steps.to_double())
    pts.push(polar_point(cx, cy, r, t))
    i = i + 1
  }
}

///|
/// Emit pie / donut chart commands directly into an HDB1 `@UiCanvas.DrawBatchBuilder`.
pub fn emit_pie_ops(
  out : @UiCanvas.DrawBatchBuilder,
  cx : Double,
  cy : Double,
  inner_r : Double,
  outer_r : Double,
  slices : Array[PieSlice],
) -> Unit {
  if outer_r <= 0.0 {
    return
  }
  let ir = if inner_r < 0.0 {
    0.0
  } else if inner_r > outer_r {
    outer_r
  } else {
    inner_r
  }
  for s in slices {
    if s.end <= s.start {
      continue
    }
    let gap = s.pad * (ir * ir + outer_r * outer_r).sqrt()
    let angles_at = fn(r : Double) -> (Double, Double) {
      if gap > 0.0 && r > 0.0 {
        let ratio = (gap / 2.0 / r).min(1.0)
        let d = @math.asin(ratio)
        if s.end - s.start > 2.0 * d {
          (s.start + d, s.end - d)
        } else {
          let m = s.mid()
          (m, m)
        }
      } else {
        (s.start, s.end)
      }
    }
    let (a0, a1) = angles_at(outer_r)
    let (r, g, b, a) = color_rgba_f(s.color)
    let poly : Array[(Double, Double)] = [polar_point(cx, cy, outer_r, a0)]
    push_pie_arc_points(poly, cx, cy, outer_r, a0, a1)
    if ir > 0.0 {
      let (b0, b1) = angles_at(ir)
      poly.push(polar_point(cx, cy, ir, b1))
      push_pie_arc_points(poly, cx, cy, ir, b1, b0)
    } else {
      poly.push((cx, cy))
    }
    fill_polygon_hdb1(out, poly, r, g, b, a)
  }
}

///|
/// Build an HDB1 pie / donut chart centered at `(cx, cy)`.
pub fn build_pie_batch(
  cx : Double,
  cy : Double,
  inner_r : Double,
  outer_r : Double,
  slices : Array[PieSlice],
) -> Bytes {
  let out = @UiCanvas.DrawBatchBuilder::new()
  out.save()
  emit_pie_ops(out, cx, cy, inner_r, outer_r, slices)
  out.restore()
  out.to_bytes()
}
