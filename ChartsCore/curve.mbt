///|
/// Pure easing curve wrapper over `@UiHostCore.Easing`, avoiding `opraying/motion`
/// while preserving `relaxed()` / `timing(...)` progress and duration semantics.
#derive(Eq, Debug)
pub(all) enum ChartCurve {
  Instant
  Timing(duration~ : Double, easing~ : @UiHostCore.Easing, delay~ : Double)
}

///|
pub fn ChartCurve::timing(
  duration : Double,
  easing~ : @UiHostCore.Easing = @UiHostCore.Easing::EaseOut,
  delay~ : Double = 0.0,
) -> ChartCurve {
  Timing(duration~, easing~, delay~)
}

///|
/// 0.25 s ease-out curve for chart y-domain and focus transitions.
pub fn ChartCurve::relaxed() -> ChartCurve {
  Timing(duration=0.25, easing=@UiHostCore.Easing::EaseOut, delay=0.0)
}

///|
/// 0.20 s ease-out curve.
pub fn ChartCurve::standard() -> ChartCurve {
  Timing(duration=0.2, easing=@UiHostCore.Easing::EaseOut, delay=0.0)
}

///|
pub fn ChartCurve::total(self : ChartCurve) -> Double {
  match self {
    Instant => 0.0
    Timing(duration~, delay~, ..) => duration.max(0.0) + delay.max(0.0)
  }
}

///|
pub fn ChartCurve::progress(self : ChartCurve, elapsed_s : Double) -> Double {
  match self {
    Instant => 1.0
    Timing(duration~, easing~, delay~) => {
      let t = elapsed_s - delay.max(0.0)
      if t <= 0.0 {
        return 0.0
      }
      if duration <= 0.0 || t >= duration {
        return 1.0
      }
      easing.eval(t / duration)
    }
  }
}
