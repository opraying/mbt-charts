///|
test "charts_plugin emits TS/JSX/Effect/Skill codegen and mounts charts:BarChart via GuestUi" {
  let bundle : @UiNativePlugins.PluginBundle[Int32] = @UiNativePlugins.PluginBundle::new()
  assert_true(bundle.add(@ChartsUi.charts_plugin()) is Ok(_))

  let specs = bundle.component_specs()
  assert_eq(specs.length(), 3)
  let tags = specs.map(fn(s) { s.js_name })
  assert_true(tags.contains("charts:BarChart"))
  assert_true(tags.contains("charts:TimeSeries"))
  assert_true(tags.contains("charts:Heatmap"))

  let jsx = bundle.to_ts_jsx_ui(
    jsx_import_from="verx/jsx/ui-host",
    tree_import_from="verx/jsx/ui-tree",
  )
  assert_true(jsx.contains("from \"verx/jsx/ui-host\""))
  assert_true(jsx.contains("from \"verx/jsx/ui-tree\""))
  assert_true(
    jsx.contains(
      "export function ChartsBarChart(props: ChartsBarChartProps): UiNode",
    ),
  )
  assert_true(
    jsx.contains(
      "export function ChartsTimeSeries(props: ChartsTimeSeriesProps): UiNode",
    ),
  )
  assert_true(
    jsx.contains(
      "export function ChartsHeatmap(props: ChartsHeatmapProps): UiNode",
    ),
  )
  assert_true(jsx.contains("createElement(\"charts:BarChart\")"))

  let eff = bundle.to_ts_effect_ui(vocabulary_name="opraying-charts")
  assert_true(eff.contains("export const name = \"opraying-charts\";"))
  assert_true(eff.contains("ChartsBarChart: \"charts:BarChart\""))

  let mock = @HostTesting.MockNativeHost::new(viewport_w=400.0, viewport_h=160.0)
  let sess = @UiHost.UiHostSession::new(mock.host_ops())
  let guest_ui = @HostGuestUi.HostGuestUi::new(sess)
  let guest_opts = bundle.guest_kit_options(sess, strict=false).unwrap()
  let host_comp = @UiKitGuest.try_install_with_options(guest_ui, guest_opts).unwrap()

  let g : &@ui_core_guest.GuestUi = guest_ui
  let bar_id = g.create("charts:BarChart").unwrap()
  g.set_prop(bar_id, "entries", Str("Q1=24,Q2=42,Q3=36")).unwrap()
  g.set_prop(bar_id, "width", Number(280.0)).unwrap()
  g.set_prop(bar_id, "height", Number(80.0)).unwrap()
  g.insert_before(g.root(), bar_id, None).unwrap()
  g.flush()

  assert_true(mock.node_by_testid("charts-bar-canvas") is Some(_))
  let report = sess.audit_layout_tree(tolerance=1.0)
  assert_eq(report.issues, [])

  host_comp.dispose()
}
