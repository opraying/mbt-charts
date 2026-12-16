///|
pub fn[Msg, R] sample_dashboard() -> @Ui.ViewNode[Msg, R] {
  let store = @ChartsCore.TimeSeriesStore::new(series=1)
  store.append(0.0, [12.0])
  store.append(1000.0, [24.0])
  store.append(2000.0, [18.0])
  let eng = @ChartsCore.ChartEngine::new(["req/s"])
  eng.attach(store)
  @ChartsUi.time_series_chart(eng, width=480.0, height=200.0)
}
