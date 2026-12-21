///|
test "spark_bar_chart, stacked_bar, and frame_timeline helpers" {
  let hs = @charts_ui.bar_heights([Some(10.0), Some(20.0), None], 40.0)
  assert_eq(hs, [20.0, 40.0, 0.0])
  let (ws, rest) = @charts_ui.segment_weights([40.0, 60.0])
  assert_eq(ws, [40.0, 60.0])
  assert_eq(rest, 0.0)
  let _ : @Ui.ViewNode[Unit, @Ui.NoEnv] = @charts_ui.spark_bar_chart([
    Some(10.0),
    Some(20.0),
    None,
  ])
  let _ : @Ui.ViewNode[Unit, @Ui.NoEnv] = @charts_ui.stacked_bar([
    @charts_ui.StackedSegment::new("Code", 40.0, SeriesAccent),
    @charts_ui.StackedSegment::new("Idle", 60.0, SeriesMuted),
  ])
  let _ : @Ui.ViewNode[Unit, @Ui.NoEnv] = @charts_ui.frame_timeline(
    [{ stages: [4.0, 2.0], }],
    [SeriesAccent, SeriesSuccess],
    { start: 0, count: 1, },
  )
  let w = @charts_ui.clamp_frame_window(20, { start: 18, count: 5, })
  assert_eq(w, { start: 15, count: 5, })
}
