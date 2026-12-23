///|
test "time axes are round on the clock of the reader" {
  let hour = 3600000.0
  let day = 24.0 * hour
  // 2026-01-05T00:00Z
  let from = 1767571200000.0
  set_time_zone(fn(_) { 9.0 * hour })
  defer set_time_zone(fn(_) { 0.0 })
  assert_eq(format_time_clock(from), "09:00:00")
  assert_eq(format_date_short(from + 16.0 * hour), "Jan 06")
  let days = relabel_time_ticks(TimeScale::new(from, from + 4.0 * day).ticks(5))
  assert_eq(days.map(fn(t) { t.label }), [
    "Jan 06", "Jan 07", "Jan 08", "Jan 09",
  ])
  // Midnight in Tokyo.
  assert_eq(days[0].value, from + 15.0 * hour)
}

///|
test "a day with a changed clock keeps its midnights" {
  let hour = 3600000.0
  let day = 24.0 * hour
  // Berlin, 2026: summer time from 2026-03-29T01:00Z.
  let change = 1774746000000.0
  set_time_zone(fn(at) { if at < change { hour } else { 2.0 * hour } })
  defer set_time_zone(fn(_) { 0.0 })
  let ticks = TimeScale::new(change - 2.0 * day, change + 2.0 * day).ticks(5)
  for t in ticks {
    assert_eq(format_time_clock(t.value), "00:00:00")
  }
  assert_eq(ticks.length(), 4)
}
