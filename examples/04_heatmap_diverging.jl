# Diverging colour maps centred on zero.
#
# The anomaly ranges from -30 to +10. A diverging map must put its neutral
# middle colour at 0, not at the middle of the range (-10).
#
# (a) mode = :crop (default): same colour = same |value| on both sides; the
#     red side only reaches a third of its full strength.
# (b) mode = :stretch: both sides reach full colour (separate scales).
# (c) scale = :symlog: for signed differences spanning several decades; linear
#     within +-linthresh, logarithmic outside, colorbar in real values.
#
#     julia --project=. examples/04_heatmap_diverging.jl

using PaperPlots
set_paper_theme!()
include(joinpath(@__DIR__, "synthetic_data.jl"))
outdir = get(ENV, "PAPERPLOTS_OUTDIR", joinpath(@__DIR__, "output"))

dN = anomaly(x, y)
label = L"\Delta N\;(\mathrm{MPa})"

# A difference field spanning decades: model minus "observations" of discharge
q = discharge(x, y)
dq = q .- discharge(x, y; t = 0.7) .- 1e-3 .* sin.(2pi .* x ./ 20) .* cos.(2pi .* y' ./ 20)

fig = paperfigure(width = :double, aspect = 0.62)
mapaxis(pos; kw...) = Axis(pos; aspect = DataAspect(), xlabel = "x (km)", ylabel = "y (km)", kw...)

ax1 = mapaxis(fig[1, 1], title = "Centred, crop")
hm1 = heatmapclip!(ax1, x, y, dN; scale = :diverging, colorrange = (-30, 10))
paper_colorbar(fig[1, 2], hm1; label = label)

ax2 = mapaxis(fig[1, 3], title = "Centred, stretch", yticklabelsvisible = false, ylabel = "")
hm2 = heatmapclip!(ax2, x, y, dN; scale = :diverging, colorrange = (-20, 10),
                   mode = :stretch, nbins = 12)
paper_colorbar(fig[1, 4], hm2; label = label)

ax3 = mapaxis(fig[2, 1], title = "Symmetric log")
hm3 = heatmapclip!(ax3, x, y, dq; scale = :symlog, colorrange = (-10, 10), linthresh = 1e-3)
paper_colorbar(fig[2, 2], hm3; label = L"\Delta q\;(\mathrm{m^2\,s^{-1}})")

panel_labels!([ax1, ax2, ax3])
savefig(joinpath(outdir, "04_heatmap_diverging"), fig)
