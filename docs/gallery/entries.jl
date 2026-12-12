# Gallery card source of truth: (title, image basename without .png, code, @ref target).
# Shared by write_gallery_page.jl and generate_gallery.jl.

const GALLERY_ENTRIES = [
    (
        title = "Demand stack",
        image = "demand_stack",
        code = "plot_demand(...; aggregate=\"System\", stack=true)",
        ref = "plot_demand",
    ),
    (
        title = "Fuel",
        image = "fuel",
        code = "plot_fuel(res)",
        ref = "plot_fuel",
    ),
    (
        title = "Lines",
        image = "powerdata_line",
        code = "plot_results(results; label_fn=label_component)",
        ref = "plot_results",
    ),
    (
        title = "Stack",
        image = "powerdata_stack",
        code = "plot_results(results; stack=true, label_fn=label_component)",
        ref = "plot_results",
    ),
    (
        title = "Stair",
        image = "powerdata_stair",
        code = "plot_results(results; stair=true, label_fn=label_component)",
        ref = "plot_results",
    ),
    (
        title = "Bar",
        image = "powerdata_bar",
        code = "plot_results(results; bar=true, label_fn=label_component)",
        ref = "plot_results",
    ),
    (
        title = "Stacked bar",
        image = "powerdata_bar_stack",
        code = "plot_results(results; bar=true, stack=true, label_fn=label_component)",
        ref = "plot_results",
    ),
    (
        title = "DataFrame",
        image = "dataframe",
        code = "plot_dataframe(df, time)",
        ref = "plot_dataframe",
    ),
]
