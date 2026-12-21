///|
/// Declarative chart components over `ui:custom:canvas` (`resize_enabled` +
/// `KitEnv` theme linkage) and `PluginSpec.FeaturePlugin` installers.

///|
fn decode_xy_csv(raw : String) -> (Double, Double)? {
  let parts : Array[StringView] = []
  for part in raw.split(",") {
    parts.push(part)
  }
  if parts.length() >= 2 {
    match
      (
        @UiHostCore.parse_double_wire(parts[0]),
        @UiHostCore.parse_double_wire(parts[1]),
      ) {
      (Some(x), Some(y)) => Some((x, y))
      _ => None
    }
  } else {
    None
  }
}

///|
/// Derive a `ChartTheme` from `KitEnv`'s active `DesignSystemSpec` and dark scheme flag.
pub fn theme_from_kit_env(
  env : @UiKitAuthoring.KitEnv,
  dark? : Bool,
) -> @charts.ChartTheme {
  let is_dark = match dark {
    Some(d) => d
    None => env.dark.get()
  }
  @charts.ChartTheme::from_design(env.design_peek(), dark=is_dark)
}

///|
/// Resolve chart theme inside a `Ui` view function: uses explicit `theme` when
/// supplied, else reads `@UiKitAuthoring.kit_env_slot` from `ctx`, falling
/// back to `@charts.ChartTheme::default()`.
pub fn[PProps] resolve_chart_theme(
  ctx : @Ui.ViewCtx[PProps],
  explicit? : @charts.ChartTheme,
) -> @charts.ChartTheme {
  match explicit {
    Some(t) => t
    None =>
      match ctx.read_shared(@UiKitAuthoring.kit_env_slot) {
        Some(env_ref) =>
          match env_ref.env() {
            Some(env) => theme_from_kit_env(env)
            None => @charts.ChartTheme::default()
          }
        None => @charts.ChartTheme::default()
      }
  }
}

///|
/// Low-level declarative `ui:custom:canvas` node with opt-in `resize_enabled`
/// and standard `"resize"` (`(w, h)`) + `@UiHostCore.InputEvent` wiring.
pub fn[Msg, R] declarative_canvas(
  batch : Bytes,
  width : Double,
  height : Double,
  id~ : String = "",
  resize_enabled~ : Bool = true,
  on_resize~ : ((Double, Double) -> Msg?)? = None,
  on_click~ : (() -> Unit)? = None,
  on_pan_start~ : ((@UiHostCore.PanGesture) -> Unit)? = None,
  on_pan_move~ : ((@UiHostCore.PanGesture) -> Unit)? = None,
  on_pan_end~ : ((@UiHostCore.PanGesture) -> Unit)? = None,
  on_zoom~ : ((@UiHostCore.ZoomGesture) -> Unit)? = None,
  on_pointer_move~ : ((Double, Double) -> Unit)? = None,
  on_pointer_down_msg~ : ((Double, Double) -> Msg?)? = None,
  on_input~ : ((@UiHostCore.InputEvent) -> Msg?)? = None,
  wheel~ : @UiHostCore.WheelCapture = Horizontal,
  cursor~ : String = "",
  damage~ : @UiCanvas.CanvasDamage? = None,
  class_name~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  let wi = width.round().to_int().max(1)
  let hi = height.round().to_int().max(1)
  let mut b : @Ui.ViewBuilder[Msg, R] = @Ui.ViewBuilder::make(
    "ui:custom:canvas",
  )
  b = b.prop_num("width", wi.to_double()).prop_num("height", hi.to_double())
  b = b.prop_bytes("batch", batch)
  if resize_enabled {
    b = b.prop_bool("resize_enabled", true)
  }
  if !class_name.is_empty() {
    b = b.prop_str("class", class_name)
  }
  match damage {
    Some(d) => b = b.prop_str(@UiCanvas.CANVAS_DAMAGE_PROP, d.encode())
    None => ()
  }
  if !id.is_empty() {
    b = b.prop_str("id", id).prop_str("testid", id)
  }
  match on_resize {
    Some(cb) =>
      b = b.on_ex("resize", fn(ev) {
        match decode_xy_csv(ev.value()) {
          Some((w, h)) => cb(w, h)
          None => None
        }
      })
    None => ()
  }
  match on_click {
    Some(cb) =>
      b = b.on_ex("click", fn(_) {
        cb()
        None
      })
    None => ()
  }
  let any_pan = on_pan_start is Some(_) ||
    on_pan_move is Some(_) ||
    on_pan_end is Some(_)
  if any_pan {
    b = b.prop_bool("pan_enabled", true)
  }
  match on_pan_start {
    Some(cb) =>
      b = b.on_ex("pan_start", fn(ev) {
        match @UiHostCore.PanGesture::decode(ev.value()) {
          Some(g) => {
            cb(g)
            None
          }
          None => None
        }
      })
    None => ()
  }
  match on_pan_move {
    Some(cb) =>
      b = b.on_ex("pan_move", fn(ev) {
        match @UiHostCore.PanGesture::decode(ev.value()) {
          Some(g) => {
            cb(g)
            None
          }
          None => None
        }
      })
    None => ()
  }
  match on_pan_end {
    Some(cb) =>
      b = b.on_ex("pan_end", fn(ev) {
        match @UiHostCore.PanGesture::decode(ev.value()) {
          Some(g) => {
            cb(g)
            None
          }
          None => None
        }
      })
    None => ()
  }
  match on_pointer_move {
    Some(cb) =>
      b = b.on_ex("pointermove", fn(ev) {
        match decode_xy_csv(ev.value()) {
          Some((x, y)) => {
            cb(x, y)
            None
          }
          None => None
        }
      })
    None => ()
  }
  match on_pointer_down_msg {
    Some(cb) =>
      b = b.on_ex("pointerdown", fn(ev) {
        match decode_xy_csv(ev.value()) {
          Some((x, y)) => cb(x, y)
          None => None
        }
      })
    None => ()
  }
  match on_input {
    Some(cb) =>
      b = b
        .prop_bool("input_enabled", true)
        .prop_str("input_wheel", wheel.to_token())
        .on_ex(@UiHostCore.INPUT_EVENT_NAME, fn(ev) {
          match @UiHostCore.InputEvent::decode(ev.value()) {
            Some(input) => cb(input)
            None => None
          }
        })
    None => ()
  }
  if cursor != "" {
    b = b.prop_str("cursor", cursor)
  }
  match on_zoom {
    Some(cb) => {
      b = b.prop_bool("zoom_enabled", true)
      b = b.on_ex("zoom", fn(ev) {
        match @UiHostCore.ZoomGesture::decode(ev.value()) {
          Some(g) => {
            cb(g)
            None
          }
          None => None
        }
      })
    }
    None => ()
  }
  b.to_node()
}

///|
/// Plot area of a `time_series_canvas` of the given size.
pub fn time_series_plot_rect(
  width : Double,
  height : Double,
) -> @charts.PlotRect {
  {
    x: 52.0,
    y: 8.0,
    w: (width - 60.0).max(20.0),
    h: (height - 32.0).max(20.0),
  }
}

///|
pub fn heatmap_rect(width : Double, height : Double) -> @charts.PlotRect {
  {
    x: 44.0,
    y: 8.0,
    w: (width - 52.0).max(20.0),
    h: (height - 28.0).max(20.0),
  }
}

///|
fn hex_of(c : @color.Color) -> UInt32 {
  (c.r().reinterpret_as_uint() << 16) |
  (c.g().reinterpret_as_uint() << 8) |
  c.b().reinterpret_as_uint()
}

///|
/// Native hover tooltip card in design-system popover styling.
pub fn[Msg, R] tooltip_card(
  model : @charts.TooltipModel,
  bounds : @charts.PlotRect,
  id : String,
) -> @Ui.ViewNode[Msg, R] {
  let (w, h) = model.size()
  let card_w = w + 6.0
  let (x, y) = model.origin(bounds, card_w, h=h + 4.0)
  let rows : Array[@Ui.ViewNode[Msg, R]] = [
    @UiKitAuthoring.comp_text(
      model.header,
      class="text-[11px] text-muted-foreground tabular-nums",
    ),
  ]
  for i, row in model.rows {
    let dim = if row.opacity < 0.99 { " opacity-40" } else { "" }
    let cells : Array[@Ui.ViewNode[Msg, R]] = []
    match row.color {
      Some(c) =>
        cells.push(
          @UiKitAuthoring.comp_box(
            class="rounded-[2px] shrink-0",
            width=Some(8.0),
            height=Some(8.0),
            bg=Some(hex_of(c)),
          ),
        )
      None => ()
    }
    let label_cls = if row.color is Some(_) {
      "flex-1 text-[11px] text-popover-foreground"
    } else {
      "flex-1 text-[11px] text-muted-foreground"
    }
    cells.push(@UiKitAuthoring.comp_text(row.label, class=label_cls))
    if row.value != "" {
      cells.push(
        @UiKitAuthoring.comp_text(
          row.value,
          class="text-[11px] text-popover-foreground font-medium tabular-nums",
        ),
      )
    }
    rows.push(
      @UiKitAuthoring.comp_row(
        id="\{id}-tip-\{i}",
        class="items-center gap-[5px]" + dim,
        children=cells,
      ),
    )
  }
  @Ui.ViewBuilder::make("ui:vstack")
  .key(id + "-tooltip")
  .prop_str("testid", id + "-tooltip")
  .prop_str(
    "class", "gap-1 px-2.5 py-2 rounded-lg border border-border bg-popover shadow-md pointer-events-none",
  )
  .prop_num("width", card_w)
  .prop_num("translate_x", x)
  .prop_num("translate_y", y)
  .prop_str(
    "__motion_transition",
    @UiHostCore.anim_spring(stiffness=420.0, damping=36.0).encode(),
  )
  .prop_bool("__motion_layout", false)
  .prop_str("__presence_enter", @UiHostCore.PresenceEffect::Fade.encode())
  .prop_str("__presence_exit", @UiHostCore.PresenceEffect::Fade.encode())
  .children(rows)
}

///|
fn[Msg, R] layered(
  layers : Array[@Ui.ViewNode[Msg, R]],
  width : Double,
  height : Double,
) -> @Ui.ViewNode[Msg, R] {
  @Ui.ViewBuilder::make("ui:zstack")
  .prop_str("class", "shrink-0 items-start")
  .prop_num("width", width)
  .prop_num("height", height)
  .children(layers)
}

///|
/// Layered time-series chart canvas (`plot` + `overlay` + optional `tooltip_card`)
/// using declarative `resize_enabled` on the canvas surface.
pub fn[Msg, R] time_series_canvas(
  engine : @charts.ChartEngine,
  width~ : Double = 640.0,
  height~ : Double = 240.0,
  theme~ : @charts.ChartTheme = @charts.ChartTheme::default(),
  on_resize~ : ((Double, Double) -> Msg?)? = None,
  on_input~ : ((@UiHostCore.InputEvent) -> Msg?)? = None,
  native_tooltip~ : Bool = true,
  id~ : String = "charts-time-series",
) -> @Ui.ViewNode[Msg, R] {
  engine.sync_follow()
  let rect = time_series_plot_rect(width, height)
  engine.set_width_px(rect.w.round().to_int().max(1))
  let plot = engine.plot_batch(rect, theme)
  let overlay = @charts.render_overlay(
    engine,
    rect,
    theme~,
    tooltip=!native_tooltip,
  )
  let cursor = if engine.interaction().dragging() {
    "grabbing"
  } else {
    "crosshair"
  }
  let layers : Array[@Ui.ViewNode[Msg, R]] = [
    declarative_canvas(
      plot,
      width,
      height,
      id=id + "-plot",
      resize_enabled=on_resize is Some(_),
      on_resize~,
      damage=Some(engine.plot_damage()),
    ),
    declarative_canvas(
      overlay.to_bytes(),
      width,
      height,
      id=id + "-canvas",
      resize_enabled=false,
      on_input~,
      cursor~,
    ),
  ]
  if native_tooltip && !engine.interaction().dragging() {
    match @charts.tooltip_model(engine, rect, theme) {
      Some(model) => layers.push(tooltip_card(model, rect, id))
      None => ()
    }
  }
  layered(layers, width, height)
}

///|
/// Live time-series chart inside a card container.
pub fn[Msg, R] time_series_chart(
  engine : @charts.ChartEngine,
  width~ : Double = 640.0,
  height~ : Double = 240.0,
  theme~ : @charts.ChartTheme = @charts.ChartTheme::default(),
  on_resize~ : ((Double, Double) -> Msg?)? = None,
  on_change~ : (() -> Msg?)? = None,
  id~ : String = "charts-time-series",
) -> @Ui.ViewNode[Msg, R] {
  let rect = time_series_plot_rect(width, height)
  let on_input : ((@UiHostCore.InputEvent) -> Msg?)? = match on_change {
    Some(cb) =>
      Some(fn(ev) { if engine.handle_input(ev, rect) { cb() } else { None } })
    None => None
  }
  let canvas = time_series_canvas(
    engine,
    width~,
    height~,
    theme~,
    on_resize~,
    on_input~,
    id~,
  )
  @UiKitAuthoring.comp_col(
    id~,
    class="rounded-md shrink-0",
    width=Some(width),
    height=Some(height),
    children=[canvas],
  )
}

///|
/// Declarative categorical bar chart node (`resize_enabled` optional).
pub fn[Msg, R] bar_chart(
  entries : Array[(String, Double)],
  width~ : Double = 480.0,
  height~ : Double = 120.0,
  palette~ : Array[@color.Color] = [],
  bg~ : @color.Color = @color.Color::rgba(r=24, g=24, b=27, a=255),
  on_resize~ : ((Double, Double) -> Msg?)? = None,
  id~ : String = "charts-bar",
) -> @Ui.ViewNode[Msg, R] {
  let rect : @charts.PlotRect = {
    x: 0.0,
    y: 14.0,
    w: width,
    h: (height - 28.0).max(16.0),
  }
  let b = @charts.render_bars(entries, rect, palette~, bg~)
  let canvas = declarative_canvas(
    b.to_bytes(),
    width,
    height,
    id=id + "-canvas",
    resize_enabled=on_resize is Some(_),
    on_resize~,
  )
  @UiKitAuthoring.comp_col(
    id~,
    class="overflow-hidden rounded-md shrink-0",
    width=Some(width),
    height=Some(height),
    children=[canvas],
  )
}

///|
/// Declarative latency heatmap chart over `[x0, x1]` epoch-ms window (`resize_enabled` optional).
pub fn[Msg, R] heatmap_chart(
  store : @charts.HeatmapStore,
  x0 : Double,
  x1 : Double,
  width~ : Double = 640.0,
  height~ : Double = 200.0,
  percentiles~ : Array[Double] = [0.5, 0.99],
  bg~ : @color.Color = @color.Color::rgba(r=24, g=24, b=27, a=255),
  on_input~ : ((@UiHostCore.InputEvent) -> Msg?)? = None,
  pointer~ : (Double, Double)? = None,
  on_resize~ : ((Double, Double) -> Msg?)? = None,
  id~ : String = "charts-heatmap",
) -> @Ui.ViewNode[Msg, R] {
  let rect = heatmap_rect(width, height)
  let view : @charts.HeatmapView = { x0, x1, percentiles, }
  let layers : Array[@Ui.ViewNode[Msg, R]] = [
    declarative_canvas(
      store.render_bytes(rect, view, bg~),
      width,
      height,
      id=id + "-canvas",
      resize_enabled=on_resize is Some(_),
      on_resize~,
      on_input~,
      cursor="crosshair",
    ),
  ]
  match pointer {
    Some((px, py)) =>
      match @charts.heatmap_tooltip(store, rect, view, px, py) {
        Some(model) => layers.push(tooltip_card(model, rect, id))
        None => ()
      }
    None => ()
  }
  @UiKitAuthoring.comp_col(
    id~,
    class="rounded-md shrink-0",
    width=Some(width),
    height=Some(height),
    children=[layered(layers, width, height)],
  )
}

///|
fn bag_pairs_num(
  bag : @UiKitAuthoring.BagCtx,
  key : String,
) -> Array[(String, Double)] {
  let raw = bag.str(key, default="")
  if raw.is_empty() {
    return []
  }
  let out : Array[(String, Double)] = []
  for item in raw.split(",") {
    let s = item.trim().to_owned()
    if s.is_empty() {
      continue
    }
    match s.find("=") {
      Some(idx) => {
        let label = s.unsafe_substring(start=0, end=idx).trim().to_owned()
        let val_s = s.unsafe_substring(start=idx + 1, end=s.length()).trim()
        let v = @UiHostCore.parse_double_wire(val_s).unwrap_or(0.0)
        out.push((label, v))
      }
      None => out.push((s, 0.0))
    }
  }
  out
}

///|
fn charts_bar_def() -> @UiKitAuthoring.ComponentDef[@UiKitAuthoring.BagProps] {
  let spec : @UiKitSpec.ComponentSpec = {
    name: "charts::BarChart",
    js_name: "charts:BarChart",
    meta: @UiKitSpec.ComponentMeta::new(role="img"),
    layer: Core,
    slots: [],
    props: [
      @UiKitSpec.PropSpec::value("entries", ty=Text),
      @UiKitSpec.PropSpec::value("width", ty=Float),
      @UiKitSpec.PropSpec::value("height", ty=Float),
    ],
    events: [],
    actions: [],
  }
  @UiKitAuthoring.define_bag_component(spec, fn(c) {
    let w = c.num("width", default=480.0)
    let h = c.num("height", default=120.0)
    let entries = bag_pairs_num(c, "entries")
    bar_chart(entries, width=w, height=h)
  })
}

///|
fn charts_time_series_def() -> @UiKitAuthoring.ComponentDef[
  @UiKitAuthoring.BagProps,
] {
  let spec : @UiKitSpec.ComponentSpec = {
    name: "charts::TimeSeries",
    js_name: "charts:TimeSeries",
    meta: @UiKitSpec.ComponentMeta::new(role="img"),
    layer: Core,
    slots: [],
    props: [
      @UiKitSpec.PropSpec::value("values", ty=Text),
      @UiKitSpec.PropSpec::value("width", ty=Float),
      @UiKitSpec.PropSpec::value("height", ty=Float),
      @UiKitSpec.PropSpec::value("unit", ty=Text),
    ],
    events: [],
    actions: [],
  }
  @UiKitAuthoring.define_bag_component(spec, fn(c) {
    let w = c.num("width", default=640.0)
    let h = c.num("height", default=240.0)
    let unit = c.str("unit", default="short")
    let raw = c.str("values", default="")
    let st = @charts.TimeSeriesStore::new(series=1)
    if !raw.is_empty() {
      let mut idx = 0
      for part in raw.split(",") {
        match @UiHostCore.parse_double_wire(part.trim()) {
          Some(v) => {
            st.append(idx.to_double() * 1000.0, [v])
            idx += 1
          }
          None => ()
        }
      }
    }
    let eng = @charts.ChartEngine::new(["series"], unit~)
    eng.attach(st)
    time_series_canvas(eng, width=w, height=h)
  })
}

///|
fn charts_heatmap_def() -> @UiKitAuthoring.ComponentDef[
  @UiKitAuthoring.BagProps,
] {
  let spec : @UiKitSpec.ComponentSpec = {
    name: "charts::Heatmap",
    js_name: "charts:Heatmap",
    meta: @UiKitSpec.ComponentMeta::new(role="img"),
    layer: Core,
    slots: [],
    props: [
      @UiKitSpec.PropSpec::value("width", ty=Float),
      @UiKitSpec.PropSpec::value("height", ty=Float),
    ],
    events: [],
    actions: [],
  }
  @UiKitAuthoring.define_bag_component(spec, fn(c) {
    let w = c.num("width", default=640.0)
    let h = c.num("height", default=180.0)
    let hs = @charts.HeatmapStore::new(
      step_ms=60000.0,
      min=0.0,
      max=200.0,
      buckets=16,
    )
    heatmap_chart(hs, 0.0, 300000.0, width=w, height=h)
  })
}

///|
/// Self-contained zero-host `FeaturePlugin` exporting `charts:BarChart`,
/// `charts:TimeSeries`, and `charts:Heatmap` components into `PluginBundle`.
pub fn[Node] charts_plugin() -> @PluginSpec.FeaturePlugin[Node] {
  @PluginSpec.FeaturePlugin::new(name="opraying-charts", version="0.1.0", kit_defs=[
    fn(reg) {
      for d in charts_component_defs() {
        match reg.add(d) {
          Ok(_) => ()
          Err(e) => return Err(e)
        }
      }
      Ok(())
    },
  ])
}

///|
fn charts_component_defs() -> Array[
  @UiKitAuthoring.ComponentDef[@UiKitAuthoring.BagProps],
] {
  [charts_bar_def(), charts_time_series_def(), charts_heatmap_def()]
}

///|
/// The `ComponentSpec`s of every `charts:*` component `charts_plugin` installs:
/// the input for TS / effect binding codegen
/// (`UiKitCodegen::generate_ts_jsx_ui_for_specs`).
pub fn charts_component_specs() -> Array[@UiKitSpec.ComponentSpec] {
  charts_component_defs().map(fn(d) { d.spec() })
}

///|
/// Generic item chart shell (donut, ranked bars, histogram, scatter): its canvas
/// with optional pointer/keyboard input stream and the readout `tooltip_card`.
pub fn[Msg, R] item_chart(
  batch : @UiCanvas.DrawBatchBuilder,
  tooltip : @charts.TooltipModel?,
  width : Double,
  height : Double,
  on_resize~ : ((Double, Double) -> Msg?)? = None,
  on_input~ : ((@UiHostCore.InputEvent) -> Msg?)? = None,
  id~ : String = "charts-item-chart",
) -> @Ui.ViewNode[Msg, R] {
  let layers : Array[@Ui.ViewNode[Msg, R]] = [
    declarative_canvas(
      batch.to_bytes(),
      width,
      height,
      id=id + "-canvas",
      on_resize~,
      on_input~,
      wheel=Off,
      cursor="pointer",
    ),
  ]
  match tooltip {
    Some(model) =>
      layers.push(
        tooltip_card(model, { x: 0.0, y: 0.0, w: width, h: height, }, id),
      )
    None => ()
  }
  layered(layers, width, height)
}

///|
/// Plot area of an `item_chart` canvas (leaving room for axis labels).
pub fn item_rect(
  width : Double,
  height : Double,
  left~ : Double = 0.0,
  bottom~ : Double = 0.0,
) -> @charts.PlotRect {
  {
    x: left,
    y: 4.0,
    w: (width - left - 4.0).max(10.0),
    h: (height - bottom - 8.0).max(10.0),
  }
}

///|
/// Pre-rendered sparkline canvas (no input).
pub fn[Msg, R] sparkline_bytes(
  batch : Bytes,
  width~ : Double = 96.0,
  height~ : Double = 28.0,
  on_resize~ : ((Double, Double) -> Msg?)? = None,
  id~ : String = "charts-sparkline",
) -> @Ui.ViewNode[Msg, R] {
  declarative_canvas(batch, width, height, on_resize~, id~)
}

///|
/// Sparkline canvas computed from values (no input).
pub fn[Msg, R] sparkline(
  values : Array[Double],
  color : @color.Color,
  width~ : Double = 96.0,
  height~ : Double = 28.0,
  min~ : Double? = None,
  on_resize~ : ((Double, Double) -> Msg?)? = None,
  id~ : String = "charts-sparkline",
) -> @Ui.ViewNode[Msg, R] {
  declarative_canvas(
    @charts.render_sparkline(
      values,
      { x: 1.0, y: 1.0, w: width - 2.0, h: height - 2.0, },
      color,
      min~,
    ).to_bytes(),
    width,
    height,
    on_resize~,
    id~,
  )
}
