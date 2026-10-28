# Heatmap with a chosen range of interest and clip triangles.
#
# Left: the colour range is the full data range. The spikes stretch it, so
# most of the field is one or two colours.
# Right: the colour range is set to the range of interest (0.5-3.5 MPa). Values
# outside it take the end colours, and the colorbar shows a triangle at each
# end that is exceeded.
#
#     julia --project=. examples/02_heatmap_clipped.jl

using PaperPlots
set_paper_theme!()
include(joinpath(@__DIR__, "synthetic_data.jl"))
outdir = get(ENV, "PAPERPLOTS_OUTDIR", joinpath(@__DIR__, "output"))

N = effective_pressure(x, y)
label = L"N\;(\mathrm{MPa})"

fig = paperfigure(width = :double, aspect = 0.32)

# Map axes: equal scaling in x and y
mapaxis(pos; kw...) = Axis(pos; aspect = DataAspect(), xlabel = "x (km)", ylabel = "y (km)", kw...)

ax1 = mapaxis(fig[1, 1], title = "Full range")
hm1 = heatmapclip!(ax1, x, y, N)                       # no colorrange: no triangles
paper_colorbar(fig[1, 2], hm1; label = label)

ax2 = mapaxis(fig[1, 3], title = "Range of interest", yticklabelsvisible = false, ylabel = "")
hm2 = heatmapclip!(ax2, x, y, N; colorrange = (0.5, 3.5), nbins = 12)
paper_colorbar(fig[1, 4], hm2; label = label)

panel_labels!([ax1, ax2])
savefig(joinpath(outdir, "02_heatmap_clipped"), fig)
