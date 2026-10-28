"""
    PaperPlots

One plotting style for all papers: a Makie theme sized for the Copernicus (GMD)
LaTeX template, colour-blind safe palettes, heatmaps with clip triangles and
log/diverging colour scales whose colorbars show real values, and mp4 animations.

Typical use:

```julia
using PaperPlots          # also loads CairoMakie and LaTeXStrings
set_paper_theme!()

fig = paperfigure(width = :single, aspect = 0.8)
ax  = Axis(fig[1, 1], xlabel = "x (km)", ylabel = "y (km)")
hm  = heatmapclip!(ax, x, y, q; scale = :log, colorrange = (1e-2, 1e2))
paper_colorbar(fig[1, 2], hm; label = "q (m² s⁻¹)")
savefig("figures/discharge", fig)        # writes .pdf and .png
```

See the README and the scripts in `examples/`.
"""
module PaperPlots

using Reexport
@reexport using CairoMakie     # Figure, Axis, lines!, heatmap!, ... for the user
@reexport using LaTeXStrings   # L"..." labels
using Makie
using ColorSchemes
using Printf

include("theme.jl")
include("colors.jl")
include("ticks.jl")
include("heatmaps.jl")
include("layout.jl")
include("animation.jl")

# Figure size, theme, saving
export COLUMN_WIDTH_MM, PAGE_WIDTH_MM, ONEHALF_WIDTH_MM, figsize, paperfigure
export theme_paper, set_paper_theme!, savefig
# Colours
export OKABE_ITO, CMAP_SEQUENTIAL, CMAP_DIVERGING, CMAP_CYCLIC, centered_colormap
# Ticks and labels
export nicenumber, logticks, logminorticks, symlogticks
# Heatmaps and colorbars
export heatmapclip!, paper_colorbar
# Layout helpers
export panel_labels!
# Animation
export animate_field

end # module
