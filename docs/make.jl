using Documenter
import DataStructures: OrderedDict
using PowerGraphics
using DocumenterInterLinks
using Literate


links = InterLinks(
    "PowerSystems" => "https://sienna-platform.github.io/PowerSystems.jl/stable/",
    "PowerSimulations" => "https://sienna-platform.github.io/PowerSimulations.jl/stable/",
    "InfrastructureSystems" => "https://sienna-platform.github.io/InfrastructureSystems.jl/stable/",
    "PowerAnalytics" => "https://sienna-platform.github.io/PowerAnalytics.jl/stable/",
    "DataFrames" => "https://dataframes.juliadata.org/stable/",
)

include(joinpath(@__DIR__, "make_tutorials.jl"))
make_tutorials()

include(joinpath(@__DIR__, "gallery", "write_gallery_page.jl"))
write_gallery_page()

if haskey(ENV, "GITHUB_ACTIONS")
    ENV["JULIA_DEBUG"] = "Documenter"
end

pages = OrderedDict(
    "Welcome" => "index.md",
    "How to..." => Any["Select Plot Backends"=>"how_to_guides/backends.md"],
    # "Explanation" => Any["stub" => "explanation/stub.md"],
    "Reference" => Any[
        "Gallery"=>"gallery/index.md",
        "Plot styling keywords"=>"reference/plot_keywords.md",
        "Public API"=>"reference/public.md",
        "Backend Differences"=>"reference/backend_differences.md",
        "Developers"=>[
            "Developer Guidelines"=>"reference/developer_guidelines.md",
            "Internals"=>"reference/internal.md",
        ],
    ],
)

makedocs(;
    modules = [PowerGraphics],
    format = Documenter.HTML(
        prettyurls = haskey(ENV, "GITHUB_ACTIONS"),
        assets = ["assets/gallery.css"],
    ),
    sitename = "PowerGraphics.jl",
    authors = "Clayton Barrows",
    pages = Any[p for p in pages],
    draft = false,
    plugins = [links],
)

Documenter.deploydocs(;
    repo = "github.com/Sienna-Platform/PowerGraphics.jl.git",
    target = "build",
    branch = "gh-pages",
    devbranch = "main",
    devurl = "dev",
    push_preview = true,
    versions = ["stable" => "v^", "v#.#"],
)
