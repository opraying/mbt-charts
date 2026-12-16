///|
test "declarative_canvas emits resize_enabled prop and decodes Custom resize events" {
  let resized : Array[(Double, Double)] = []
  let node : @Ui.ViewNode[Unit, @Ui.NoEnv] = @charts_ui.declarative_canvas(
    b"HDB1",
    320.0,
    180.0,
    id="demo-canvas",
    resize_enabled=true,
    on_resize=Some(fn(w, h) {
      resized.push((w, h))
      Some(())
    }),
  )
  match node.to_vnode() {
    Element(tag~, props~, events~, ..) => {
      assert_eq(tag, "ui:custom:canvas")
      assert_true(props.contains(("resize_enabled", @Ui.PropValue::Bool(true))))
      let mut found = false
      for ev in events {
        if ev.event == "resize" {
          found = true
          ignore((ev.handler)(@Ui.DomEventPayload::make(value="412,216")))
        }
      }
      assert_true(found)
      assert_eq(resized, [(412.0, 216.0)])
    }
    _ => fail("expected Element")
  }
}

///|
test "theme_from_kit_env follows KitEnv dark/light mode and charts_plugin registers defs" {
  let reg = @UiKitAuthoring.builtin_registry()
  let plugin : @PluginSpec.FeaturePlugin[Int32] = @charts_ui.charts_plugin()
  for installer in plugin.kit_defs {
    assert_true(installer(reg) is Ok(_))
  }
  assert_true(reg.get("charts:BarChart") is Some(_))
  assert_true(reg.get("charts:TimeSeries") is Some(_))
  assert_true(reg.get("charts:Heatmap") is Some(_))

  let agents = @UiKitAuthoring.builtin_env(@skins.default_skin()).agents
  let light_env = @UiKitAuthoring.KitEnv::new(
    @skins.default_skin(),
    reg,
    agents,
    dark=false,
  )
  let dark_env = @UiKitAuthoring.KitEnv::new(
    @skins.default_skin(),
    reg,
    agents,
    dark=true,
  )
  let t_light = @charts_ui.theme_from_kit_env(light_env)
  let t_dark = @charts_ui.theme_from_kit_env(dark_env)
  assert_true(t_light.text != t_dark.text)
}
