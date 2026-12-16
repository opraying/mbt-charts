///|
/// Axis, tick marks, labels, and gridline `@UiCanvas.DrawBatchBuilder` HDB1 emitters.
#derive(Eq, Debug)
pub(all) struct PlotRect {
  x : Double
  y : Double
  w : Double
  h : Double
}

///|
pub fn PlotRect::plot_x(self : PlotRect, f : Double) -> Double {
  self.x + f * self.w
}

///|
pub fn PlotRect::plot_y(self : PlotRect, f : Double) -> Double {
  self.y + (1.0 - f) * self.h
}

///|
#derive(Eq, Debug)
pub(all) enum AxisOrientation {
  Bottom
  Top
  Left
  Right
}

///|
#derive(Eq, Debug)
pub(all) struct AxisStyle {
  stroke_color : @color.Color
  text_color : @color.Color
  grid_color : @color.Color?
  tick_length : Double
  label_offset : Double
  font_size : Double
  stroke_width : Double
}

///|
pub fn AxisStyle::default() -> AxisStyle {
  {
    stroke_color: @color.Color::rgb(r=148, g=163, b=184),
    text_color: @color.Color::rgb(r=100, g=116, b=139),
    grid_color: Some(@color.Color::rgba(r=148, g=163, b=184, a=50)),
    tick_length: 4.0,
    label_offset: 6.0,
    font_size: 11.0,
    stroke_width: 1.0,
  }
}

///|
fn color_rgba_f(c : @color.Color) -> (Double, Double, Double, Double) {
  (
    c.r().to_double() / 255.0,
    c.g().to_double() / 255.0,
    c.b().to_double() / 255.0,
    c.a().to_double() / 255.0,
  )
}

///|
/// Emit gridlines across `rect` at `x_ticks` and `y_ticks` into HDB1 `out`.
pub fn emit_grid_ops(
  out : @UiCanvas.DrawBatchBuilder,
  rect : PlotRect,
  x_ticks : Array[Tick],
  y_ticks : Array[Tick],
  grid_color : @color.Color,
  stroke_width~ : Double = 1.0,
) -> Unit {
  let (r, g, b, a) = color_rgba_f(grid_color)
  for t in x_ticks {
    let px = rect.plot_x(t.at)
    out.draw_line(px, rect.y, px, rect.y + rect.h, stroke_width, r, g, b, a~)
  }
  for t in y_ticks {
    let py = rect.plot_y(t.at)
    out.draw_line(rect.x, py, rect.x + rect.w, py, stroke_width, r, g, b, a~)
  }
}

///|
/// Emit axis spine, tick marks, and tick labels into HDB1 `out`.
pub fn emit_axis_ops(
  out : @UiCanvas.DrawBatchBuilder,
  rect : PlotRect,
  orient : AxisOrientation,
  ticks : Array[Tick],
  style~ : AxisStyle = AxisStyle::default(),
) -> Unit {
  let (sr, sg, sb, sa) = color_rgba_f(style.stroke_color)
  let (tr, tg, tb, ta) = color_rgba_f(style.text_color)
  let sw = style.stroke_width
  match orient {
    Bottom => {
      let y0 = rect.y + rect.h
      out.draw_line(rect.x, y0, rect.x + rect.w, y0, sw, sr, sg, sb, a=sa)
      for t in ticks {
        let px = rect.plot_x(t.at)
        out.draw_line(px, y0, px, y0 + style.tick_length, sw, sr, sg, sb, a=sa)
        out.draw_text(
          t.label,
          px,
          y0 + style.tick_length + style.label_offset + style.font_size,
          style.font_size,
          tr,
          tg,
          tb,
          a=ta,
        )
      }
    }
    Top => {
      let y0 = rect.y
      out.draw_line(rect.x, y0, rect.x + rect.w, y0, sw, sr, sg, sb, a=sa)
      for t in ticks {
        let px = rect.plot_x(t.at)
        out.draw_line(px, y0, px, y0 - style.tick_length, sw, sr, sg, sb, a=sa)
        out.draw_text(
          t.label,
          px,
          y0 - style.tick_length - style.label_offset,
          style.font_size,
          tr,
          tg,
          tb,
          a=ta,
        )
      }
    }
    Left => {
      let x0 = rect.x
      out.draw_line(x0, rect.y, x0, rect.y + rect.h, sw, sr, sg, sb, a=sa)
      for t in ticks {
        let py = rect.plot_y(t.at)
        out.draw_line(x0, py, x0 - style.tick_length, py, sw, sr, sg, sb, a=sa)
        out.draw_text(
          t.label,
          2.0.max(x0 - style.tick_length - style.label_offset - 18.0),
          py + style.font_size * 0.35,
          style.font_size,
          tr,
          tg,
          tb,
          a=ta,
        )
      }
    }
    Right => {
      let x0 = rect.x + rect.w
      out.draw_line(x0, rect.y, x0, rect.y + rect.h, sw, sr, sg, sb, a=sa)
      for t in ticks {
        let py = rect.plot_y(t.at)
        out.draw_line(x0, py, x0 + style.tick_length, py, sw, sr, sg, sb, a=sa)
        out.draw_text(
          t.label,
          x0 + style.tick_length + style.label_offset,
          py + style.font_size * 0.35,
          style.font_size,
          tr,
          tg,
          tb,
          a=ta,
        )
      }
    }
  }
}
