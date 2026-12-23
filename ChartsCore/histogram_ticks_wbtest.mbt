///|
test "the axis of a histogram has round values" {
  assert_eq(histogram_ticks(10.1, 275.0, false, "s"), [
    60.0, 120.0, 180.0, 240.0,
  ])
  assert_eq(histogram_ticks(3.0, 97.0, false, "short"), [20.0, 40.0, 60.0, 80.0])
  assert_eq(histogram_ticks(3.0, 97.0, true, "ms"), [5.0, 10.0, 20.0, 50.0])
}
