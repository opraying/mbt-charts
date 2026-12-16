// Zero-FFI composable chart core (`ChartsCore`) and declarative ViewNode /
// FeaturePlugin UI layer (`ChartsUi`) over `opraying/ui-core` & `opraying/ui-kit`
// (`supported_targets = "native+js"`).

name = "opraying/charts"

version = "0.1.0"

repository = "https://github.com/opraying/mbt-charts"

readme = "README.md"

license = "Apache-2.0"

keywords = [
  "charts",
  "canvas",
  "hdb1",
  "timeseries",
  "heatmap",
  "bar",
  "ui",
  "moonbit",
]

preferred_target = "native"

supported_targets = "native+js"

description = "Portable zero-FFI chart engines (`ChartsCore`: M4 pyramid TimeSeriesStore, scales, downsampling, Viewport1D/2D, Interaction, bars, heatmap, donut, histogram, scatter, DesignSystemSpec ChartTheme) and declarative ViewNode / FeaturePlugin UI (`ChartsUi` with declarative `resize_enabled` and `KitEnv` theme linkage)."

import {
  "opraying/colors@0.4.3",
  "opraying/reactive@0.1.8",
  "opraying/tailwind@0.5.13",
  "opraying/ui@0.6.1",
  "opraying/ui-core@0.1.0",
  "opraying/ui-kit@0.7.33",
  "opraying/caps-ui@0.1.0",
}
