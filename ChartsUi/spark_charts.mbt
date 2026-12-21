///|
/// Pure-View spark/stacked/frame-timeline charts moved from `UiKitWidgets/charts.mbt`.
/// `bar_chart` is named `spark_bar_chart` here to avoid colliding with `ChartsUi.bar_chart`.

///|
#derive(Eq, Debug)
pub(all) enum SeriesTone {
  SeriesAccent
  SeriesSuccess
  SeriesWarning
  SeriesDanger
  SeriesInfo
  SeriesMuted
}

///|
fn series_tone_color(tone : SeriesTone, pal : @skin.SemanticPalette) -> UInt32 {
  match tone {
    SeriesAccent => pal.accent
    SeriesSuccess => pal.success
    SeriesWarning => 0xf59e0bU
    SeriesDanger => pal.danger
    SeriesInfo => 0x38bdf8U
    SeriesMuted => pal.muted
  }
}

///|
pub fn bar_heights(
  values : Array[Double?],
  plot_px : Double,
  max_val~ : Double? = None,
  log_scale~ : Bool = false,
  min_bar~ : Double = 2.0,
) -> Array[Double] {
  let mut top = match max_val {
    Some(m) => m
    None => 0.0
  }
  if max_val is None {
    for v in values {
      match v {
        Some(n) if n > top => top = n
        _ => ()
      }
    }
  }
  let out : Array[Double] = []
  for v in values {
    match v {
      Some(n) if n > 0.0 && top > 0.0 => {
        let ratio = if log_scale {
          @math.ln(1.0 + n) / @math.ln(1.0 + top)
        } else {
          (n / top).max(0.0).min(1.0)
        }
        out.push((ratio * plot_px).round().max(min_bar))
      }
      _ => out.push(0.0)
    }
  }
  out
}

///|
pub fn[Msg, R] spark_bar_chart(
  values : Array[Double?],
  max_val~ : Double? = None,
  height~ : Double = 48.0,
  slots~ : Int32 = 0,
  tone~ : SeriesTone = SeriesAccent,
  log_scale~ : Bool = false,
  palette~ : @skin.SemanticPalette? = None,
  id~ : String = "kit-bar-chart",
) -> @Ui.ViewNode[Msg, R] {
  let pal = @skin.resolve_palette(palette)
  let padded : Array[Double?] = []
  if values.length() < slots {
    for _ in 0..<(slots - values.length()) {
      padded.push(None)
    }
  }
  for v in values {
    padded.push(v)
  }
  let heights = bar_heights(
    padded,
    (height - 8.0).max(1.0),
    max_val~,
    log_scale~,
  )
  let color = series_tone_color(tone, pal)
  let bars : Array[@Ui.ViewNode[Msg, R]] = []
  for h_px in heights {
    bars.push(
      @UiKitAuthoring.comp_col(class="flex-1 h-full justify-end", children=[
        @UiKitAuthoring.comp_box(
          class="w-full rounded-t",
          height=Some(h_px),
          bg=Some(color),
        ),
      ]),
    )
  }
  @UiKitAuthoring.comp_row(
    id~,
    class="w-full items-end gap-0.5 px-1 rounded-lg",
    height=Some(height),
    bg=Some(pal.surface),
    children=bars,
  )
}

///|
pub(all) struct StackedSegment {
  label : String
  value : Double
  tone : SeriesTone
  text : String
}

///|
pub fn StackedSegment::new(
  label : String,
  value : Double,
  tone : SeriesTone,
  text~ : String = "",
) -> StackedSegment {
  { label, value, tone, text, }
}

///|
pub fn segment_weights(
  values : Array[Double],
  max_val~ : Double? = None,
  min_share~ : Double = 0.006,
) -> (Array[Double], Double) {
  let clean : Array[Double] = []
  let mut sum = 0.0
  for v in values {
    let c = if v > 0.0 { v } else { 0.0 }
    clean.push(c)
    sum += c
  }
  let max_v = match max_val {
    Some(m) if m > 0.0 => m
    _ => 0.0
  }
  let total = sum.max(max_v)
  if total <= 0.0 {
    return (clean.map(fn(_) { 0.0 }), 1.0)
  }
  let floor = total * min_share
  let segs : Array[Double] = []
  let mut used = 0.0
  for v in clean {
    let w = if v > 0.0 { v.max(floor) } else { 0.0 }
    segs.push(w)
    used += w
  }
  (segs, (total - used).max(0.0))
}

///|
pub fn[Msg, R] stacked_bar(
  segments : Array[StackedSegment],
  max_val~ : Double? = None,
  legend~ : Bool = true,
  palette~ : @skin.SemanticPalette? = None,
  id~ : String = "kit-stacked-bar",
) -> @Ui.ViewNode[Msg, R] {
  let pal = @skin.resolve_palette(palette)
  let (weights, rest) = segment_weights(
    segments.map(fn(s) { s.value }),
    max_val~,
  )
  let track_kids : Array[@Ui.ViewNode[Msg, R]] = []
  for i in 0..<segments.length() {
    let c = series_tone_color(segments[i].tone, pal)
    track_kids.push(
      @Ui.ViewBuilder::make("ui:vstack")
      .prop_str("class", "h-full " + @UiKitAuthoring.bg_class(Some(c)))
      .prop_num("flex_grow", weights[i])
      .to_node(),
    )
  }
  track_kids.push(
    @Ui.ViewBuilder::make("ui:vstack")
    .prop_str("class", "h-full")
    .prop_num("flex_grow", rest)
    .to_node(),
  )
  let children : Array[@Ui.ViewNode[Msg, R]] = [
    @UiKitAuthoring.comp_row(
      class="w-full h-3 rounded overflow-hidden",
      bg=Some(pal.canvas),
      children=track_kids,
    ),
  ]
  if legend {
    for seg in segments {
      let val_txt = if seg.text != "" { seg.text } else { "\{seg.value}" }
      children.push(
        @UiKitAuthoring.comp_row(
          class="w-full items-center justify-between gap-2",
          children=[
            @UiKitAuthoring.comp_row(class="items-center gap-1.5", children=[
              @UiKitAuthoring.comp_box(
                class="w-2 h-2 rounded-sm",
                bg=Some(series_tone_color(seg.tone, pal)),
              ),
              @UiKitAuthoring.comp_text(
                seg.label,
                class="text-[12px]",
                color=Some(pal.label),
              ),
            ]),
            @UiKitAuthoring.comp_text(
              val_txt,
              class="text-[12px] font-mono",
              color=Some(pal.muted),
            ),
          ],
        ),
      )
    }
  }
  @UiKitAuthoring.comp_col(id~, class="w-full gap-1.5", children~)
}

///|
pub const MAX_FRAME_WINDOW : Int32 = 300

///|
#derive(Eq, Debug)
pub(all) struct FrameBar {
  stages : Array[Double]
}

///|
#derive(Eq, Debug)
pub(all) struct FrameWindow {
  start : Int32
  count : Int32
}

///|
pub fn clamp_frame_window(total : Int32, win : FrameWindow) -> FrameWindow {
  let cap = if total > 0 { total } else { 1 }
  let count = win.count.max(1).min(cap.min(MAX_FRAME_WINDOW))
  let max_start = (total - count).max(0)
  let start = win.start.max(0).min(max_start)
  { start, count, }
}

///|
pub fn zoom_frame_window(
  total : Int32,
  win : FrameWindow,
  factor : Double,
  anchor~ : Int32? = None,
) -> FrameWindow {
  let now = clamp_frame_window(total, win)
  let min_w = (8).min(if total > 0 { total } else { 1 })
  let count = (now.count.to_double() * factor).round().to_int().max(min_w)
  let center = match anchor {
    Some(a) => a.to_double()
    None => now.start.to_double() + now.count.to_double() / 2.0
  }
  let share = if now.count > 0 {
    (center - now.start.to_double()) / now.count.to_double()
  } else {
    0.5
  }
  let next_start = (center - share * count.to_double()).round().to_int()
  clamp_frame_window(total, { start: next_start, count, })
}

///|
pub fn pan_frame_window(
  total : Int32,
  win : FrameWindow,
  frames : Int32,
) -> FrameWindow {
  clamp_frame_window(total, { start: win.start + frames, count: win.count, })
}

///|
pub fn frame_scale(
  frames : Array[FrameBar],
  win : FrameWindow,
  budget~ : Double = 0.0,
) -> Double {
  let mut top = 0.0
  let end = (win.start + win.count).min(frames.length())
  for i in win.start..<end {
    let mut sum = 0.0
    for ms in frames[i].stages {
      if ms > 0.0 {
        sum += ms
      }
    }
    if sum > top {
      top = sum
    }
  }
  top.max(budget * 1.5).max(0.001)
}

///|
pub fn[Msg, R] frame_timeline(
  frames : Array[FrameBar],
  stage_tones : Array[SeriesTone],
  window : FrameWindow,
  budget~ : Double = 16.7,
  selected_index~ : Int32? = None,
  on_pick~ : ((Int32) -> Unit)? = None,
  height~ : Double = 120.0,
  palette~ : @skin.SemanticPalette? = None,
  id~ : String = "kit-frame-timeline",
) -> @Ui.ViewNode[Msg, R] {
  let pal = @skin.resolve_palette(palette)
  let view = clamp_frame_window(frames.length(), window)
  let scale = frame_scale(frames, view, budget~)
  let px_of = fn(ms : Double) -> Double {
    (ms / scale * (height - 4.0)).max(0.0)
  }
  let end = (view.start + view.count).min(frames.length())
  let bar_nodes : Array[@Ui.ViewNode[Msg, R]] = []
  for idx in view.start..<end {
    let frame_idx = idx
    let stages = frames[idx].stages
    let stage_views : Array[@Ui.ViewNode[Msg, R]] = []
    for rev in 0..<stages.length() {
      let k = stages.length() - 1 - rev
      let tone = if k < stage_tones.length() {
        stage_tones[k]
      } else {
        SeriesMuted
      }
      stage_views.push(
        @UiKitAuthoring.comp_box(
          class="w-full shrink-0",
          height=Some(px_of(stages[k])),
          bg=Some(series_tone_color(tone, pal)),
        ),
      )
    }
    let is_sel = selected_index == Some(frame_idx)
    bar_nodes.push(
      @UiKitAuthoring.comp_pressable(
        id="\{id}-frame-\{frame_idx}",
        class="flex-1 h-full flex-col justify-end rounded-sm",
        bg=Some(if is_sel { pal.raised } else { pal.canvas }),
        on_click=match on_pick {
          Some(cb) => Some(fn() { cb(frame_idx) })
          None => None
        },
        children=stage_views,
      ),
    )
  }
  @UiKitAuthoring.comp_col(
    id~,
    class="w-full rounded-lg p-1 overflow-hidden",
    bg=Some(pal.canvas),
    children=[
      @UiKitAuthoring.comp_row(
        class="w-full items-end gap-0.5",
        height=Some(height),
        children=bar_nodes,
      ),
    ],
  )
}
