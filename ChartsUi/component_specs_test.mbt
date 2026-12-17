///|
test "charts_component_specs lists every charts:* component" {
  let names = @charts_ui.charts_component_specs().map(fn(s) { s.js_name })
  assert_eq(names, ["charts:BarChart", "charts:TimeSeries", "charts:Heatmap"])
}
