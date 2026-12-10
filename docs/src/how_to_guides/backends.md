# [Select Plot Backends](@id change-backends)

`PowerGraphics.jl` supports two plotting backends through Julia package extensions.
Load the backend you want **before** or **alongside** `PowerGraphics`:

  - [CairoMakie](https://docs.makie.org/stable/) (recommended): static, publication-quality
    plots — `using CairoMakie`
  - [PlotlyLight](https://github.com/JuliaComputing/PlotlyLight.jl): lightweight interactive
    HTML plots — `using PlotlyLight`

```julia
using CairoMakie   # or PlotlyLight
using PowerGraphics
using PowerAnalytics
```

If neither backend is loaded, `PowerGraphics` prints a warning at load time and plotting
functions throw an `ArgumentError` when called.

## Pick the backend per plot

Every `plot_*` function takes a `backend` key word, defaulting to
[`CairoMakieBackend`](@ref)`()`. Pass [`PlotlyLightBackend`](@ref)`()` to render
interactive HTML instead.

```julia
plot_fuel(res)                                   # CairoMakie (default)
plot_fuel(res; backend = PlotlyLightBackend())   # PlotlyLight

# The same key word works for every plot function and its `!` form:
plot_demand(res; backend = PlotlyLightBackend())
plot_dataframe!(p, df, time_range; backend = PlotlyLightBackend())
```

Mutating `!` forms ([`plot_results!`](@ref), [`plot_fuel!`](@ref), …) overlay series onto
an existing plot handle created with the same backend.

The `*_plotly` functions are deprecated; use `backend = PlotlyLightBackend()` instead.

The backends do not render identically; see [Backend Differences](@ref).

## Saving plots

Use [`save_plot`](@ref) (or the `save` / `format` key words on plot calls):

  - CairoMakie: `"png"` (default), `"pdf"`, `"svg"`
  - PlotlyLight: `"html"` (default; other extensions are written as `.html` with a warning)

```julia
p = plot_fuel(res)
save_plot(p, "fuel.png")

p = plot_fuel(res; backend = PlotlyLightBackend())
save_plot(p, "fuel.html")
```

## Reports

[`report`](@ref) (requires [Weave.jl](https://weavejl.mpastell.com/stable/) plus a plotting
backend) builds HTML or PDF summaries from a `.jmd` template. Choose the plot backend with
the `backend` keyword (`CairoMakieBackend()` or `PlotlyLightBackend()`):

```julia
using Weave
report(
    res,
    out_path,
    template;
    doctype = "md2pdf",
    backend = CairoMakieBackend(),
)
```

See the [Gallery](@ref gallery) for CairoMakie plot archetypes, [Plot styling keywords](@ref plot-style-keywords)
for shared plot options, and the [Public API](@ref api) for function-specific keywords.
