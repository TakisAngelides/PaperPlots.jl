# mp4 animation of a field changing in time.
#
# All frames share one colour range and one colorbar, so a colour means the
# same value in every frame. Clip triangles are decided from all frames.
#
#     julia --project=. examples/05_animation.jl
# Output: examples/output/05_animation.mp4

using PaperPlots
set_paper_theme!()
include(joinpath(@__DIR__, "synthetic_data.jl"))
outdir = get(ENV, "PAPERPLOTS_OUTDIR", joinpath(@__DIR__, "output"))

times  = range(0.1, 1.5, length = 36)              # years
frames = [discharge(x, y; t = t) for t in times]   # vector of matrices (or a 3-D array)

animate_field(joinpath(outdir, "05_animation.mp4"), x, y, frames;
              times = times,
              title = t -> "t = $(round(t, digits = 2)) yr",
              scale = :log, colorrange = (1e-3, 30),
              label = L"q\;(\mathrm{m^2\,s^{-1}})",
              xlabel = "x (km)", ylabel = "y (km)",
              axis = (aspect = DataAspect(),),
              framerate = 12)
