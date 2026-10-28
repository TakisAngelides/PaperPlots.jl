# Log colour scale with real values on the colorbar.
#
# The data are passed as they are: no log10 by hand. `scale = :log` makes Makie
# choose colours from log10(q), and the colorbar is labelled 0.01, 0.1, 1, ...
# (not -2, -1, 0, and never 0.75 meaning 10^0.75).
#
# Left: continuous log scale over the full range (labels become powers of ten).
# Right: range of interest 0.01-30 with 8 discrete colours; values below
# (including the dry corner where q = 0) and above get clip triangles.
#
#     julia --project=. examples/03_heatmap_log.jl

using PaperPlots
set_paper_theme!()
include(joinpath(@__DIR__, "synthetic_data.jl"))
outdir = get(ENV, "PAPERPLOTS_OUTDIR", joinpath(@__DIR__, "output"))

q = discharge(x, y)
label = L"q\;(\mathrm{m^2\,s^{-1}})"

fig = paperfigure(width = :double, aspect = 0.32)
mapaxis(pos; kw...) = Axis(pos; aspect = DataAspect(), xlabel = "x (km)", ylabel = "y (km)", kw...)

ax1 = mapaxis(fig[1, 1], title = "Full range")
hm1 = heatmapclip!(ax1, x, y, q; scale = :log, colorrange = (1e-5, 100),
                   nonpositive = :nan, nan_color = :gray80)   # q = 0 drawn in grey
paper_colorbar(fig[1, 2], hm1; label = label)

ax2 = mapaxis(fig[1, 3], title = "Range of interest", yticklabelsvisible = false, ylabel = "")
hm2 = heatmapclip!(ax2, x, y, q; scale = :log, colorrange = (0.01, 30), nbins = 8,
                   colormap = :lajolla)
paper_colorbar(fig[1, 4], hm2; label = label)

panel_labels!([ax1, ax2])
savefig(joinpath(outdir, "03_heatmap_log"), fig)
