///|
test "scales Linear, Log, SymLog, Band, Point, and Time compute nice domains and ticks" {
  let lin = @charts.LinearScale::new(0.0, 87.0).nice(10)
  assert_eq(lin.lo, 0.0)
  assert_eq(lin.hi, 90.0)
  let lticks = lin.ticks(5)
  assert_true(lticks.length() >= 4)
  assert_eq(lin.invert(lin.at(45.0)), 45.0)

  let log_s = @charts.LogScale::new(2.0, 850.0).nice()
  assert_eq(log_s.lo, 1.0)
  assert_eq(log_s.hi, 1000.0)
  assert_true((log_s.at(10.0) - 1.0 / 3.0).abs() < 1.0e-6)
  assert_true((log_s.invert(2.0 / 3.0) - 100.0).abs() < 1.0e-6)

  let sym = @charts.SymLogScale::new(-100.0, 100.0, constant=10.0)
  assert_true((sym.at(0.0) - 0.5).abs() < 1.0e-9)
  assert_true((sym.invert(sym.at(-42.0)) + 42.0).abs() < 1.0e-6)

  let band = @charts.BandScale::new(["Jan", "Feb", "Mar"], inner=0.2, outer=0.1)
  assert_eq(band.ticks().length(), 3)
  assert_eq(band.index(band.at(1)), Some(1))

  let pt = @charts.PointScale::new(["A", "B", "C"])
  assert_eq(pt.at(0), 0.0)
  assert_eq(pt.at(1), 0.5)
  assert_eq(pt.at(2), 1.0)

  let ts = @charts.TimeScale::new(0.0, 3600000.0)
  assert_eq(ts.at(1800000.0), 0.5)
  assert_true(ts.ticks(4).length() >= 3)
}

///|
test "downsample_minmax preserves narrow spikes and NaN gaps" {
  let xs : Array[Double] = []
  let ys : Array[Double] = []
  let mut i = 0
  while i < 1000 {
    xs.push(i.to_double() / 999.0)
    if i == 500 {
      ys.push(1.0)
    } else if i == 700 {
      ys.push(0.0 / 0.0)
    } else {
      ys.push(0.1)
    }
    i = i + 1
  }
  let (mx, my) = @charts.downsample_minmax(xs, ys, 50)
  assert_true(mx.length() < 200)
  assert_true(my.any(v => v == 1.0))
  assert_true(my.any(v => v.is_nan()))

  let (lx, ly) = @charts.downsample_lttb(xs, ys, 40)
  assert_true(lx.length() <= 82)
  assert_true(ly.any(v => v.is_nan()))
}

///|
test "Natural cubic curve and Line/Area/Bar/Pie/Axis HDB1 batch builders" {
  let segs = @charts.compute_curve(
    [(0.0, 10.0), (50.0, 80.0), (100.0, 20.0), (150.0, 60.0)],
    @charts.CurveKind::Natural,
  )
  assert_eq(segs.length(), 3)
  assert_true(segs[0].cubic)

  let rect : @charts.PlotRect = { x: 40.0, y: 20.0, w: 300.0, h: 160.0, }
  let nan = 0.0 / 0.0
  let line_b = @charts.build_line_batch(
    rect,
    [0.0, 0.2, 0.4, 0.5, 0.7, 0.85, 1.0],
    [0.2, 0.8, 0.3, nan, 0.4, 0.9, 0.6],
    curve=@charts.CurveKind::Natural,
  )
  assert_true(@UiCanvas.draw_batch_is_hdb1(line_b))
  // Save, one stroked path per defined run (the NaN splits two), Restore.
  let line_cmds = @UiCanvas.draw_batch_decode(line_b).unwrap()
  assert_eq(line_cmds.filter(fn(c) { c is StrokePath(_, _, _) }).length(), 2)

  let area_b = @charts.build_area_batch(
    rect,
    [0.0, 0.5, 1.0],
    None,
    [0.2, 0.9, 0.5],
    curve=@charts.CurveKind::Monotone,
  )
  assert_true(@UiCanvas.draw_batch_is_hdb1(area_b))
  let area_cmds = @UiCanvas.draw_batch_decode(area_b).unwrap()
  assert_eq(area_cmds.filter(fn(c) { c is FillPath(_, _, _) }).length(), 1)

  let bars : Array[@charts.BarDatum] = [
    { label: "A", value: 30.0, color: @color.Color::from_rgb_hex(0x2563EBU), },
    { label: "B", value: 75.0, color: @color.Color::from_rgb_hex(0x10B981U), },
  ]
  let band = @charts.BandScale::new(["A", "B"], inner=0.2)
  let y_s = @charts.LinearScale::new(0.0, 100.0)
  let bar_b = @charts.build_bar_batch(rect, bars, band, y_s)
  assert_true(@UiCanvas.draw_batch_is_hdb1(bar_b))
  assert_true(@UiCanvas.draw_batch_decode(bar_b).unwrap().length() >= 4)

  let slices = @charts.pie_layout([30.0, 70.0], [
    @color.Color::from_rgb_hex(0xEF4444U),
    @color.Color::from_rgb_hex(0x3B82F6U),
  ])
  let pie_b = @charts.build_pie_batch(100.0, 100.0, 30.0, 80.0, slices)
  assert_true(@UiCanvas.draw_batch_is_hdb1(pie_b))
  let pie_cmds = @UiCanvas.draw_batch_decode(pie_b).unwrap()
  assert_eq(pie_cmds.filter(fn(c) { c is FillPath(_, _, _) }).length(), 2)

  let out = @UiCanvas.DrawBatchBuilder::new()
  @charts.emit_grid_ops(
    out,
    rect,
    band.ticks(),
    y_s.ticks(5),
    @color.Color::rgba(r=200, g=200, b=200, a=80),
  )
  @charts.emit_axis_ops(
    out,
    rect,
    @charts.AxisOrientation::Bottom,
    band.ticks(),
  )
  @charts.emit_axis_ops(out, rect, @charts.AxisOrientation::Left, y_s.ticks(5))
  assert_true(
    @UiCanvas.draw_batch_decode(out.to_bytes()).unwrap().length() > 20,
  )
}
