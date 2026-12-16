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

///|
test "item_rect, item_chart, and sparkline mount onto ui:custom:canvas" {
  let rect = @charts_ui.item_rect(240.0, 140.0, left=36.0, bottom=18.0)
  assert_eq(rect.x, 36.0)
  assert_eq(rect.y, 4.0)
  let item : @Ui.ViewNode[Unit, @Ui.NoEnv] = @charts_ui.item_chart(
    @UiCanvas.DrawBatchBuilder::new(),
    None,
    240.0,
    140.0,
  )
  match item.to_vnode() {
    Element(tag~, children~, ..) => {
      assert_eq(tag, "ui:zstack")
      assert_eq(children.length(), 1)
    }
    _ => fail("expected zstack")
  }
  let sp : @Ui.ViewNode[Unit, @Ui.NoEnv] = @charts_ui.sparkline(
    [1.0, 3.0, 2.0, 5.0],
    @color.Color::rgba(r=59, g=130, b=246, a=255),
  )
  match sp.to_vnode() {
    Element(tag~, ..) => assert_eq(tag, "ui:custom:canvas")
    _ => fail("expected sparkline canvas")
  }
  let spb : @Ui.ViewNode[Unit, @Ui.NoEnv] = @charts_ui.sparkline_bytes(b"HDB1")
  match spb.to_vnode() {
    Element(tag~, ..) => assert_eq(tag, "ui:custom:canvas")
    _ => fail("expected sparkline_bytes canvas")
  }
}
