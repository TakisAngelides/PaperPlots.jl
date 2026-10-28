# Line and scatter plots in the paper style.
#
# Run from the repository folder:
#     julia --project=. examples/01_lines_and_scatter.jl
# Output: examples/output/01_lines_and_scatter.{pdf,png}

using PaperPlots            # also loads CairoMakie (Figure, Axis, ...) and L"..."
set_paper_theme!()          # fonts, sizes, colours: call once per script

outdir = get(ENV, "PAPERPLOTS_OUTDIR", joinpath(@__DIR__, "output"))

# --- Data --------------------------------------------------------------------
t = range(0, 2, length = 200)                      # time (years)
melt = [0.5, 1.0, 2.0, 4.0]                        # melt rates for 4 runs
pw(t, m) = 0.9 - 0.25 * m^0.5 * sin(pi * t)^2 * exp(-0.3t)   # water pressure / overburden

obs   = 10 .^ range(-2, 2, length = 40)            # "observed" discharge
model = obs .* 10 .^ (0.25 .* sin.(1:40))          # "modelled" discharge

# --- Figure: double column, two panels ----------------------------------------
fig = paperfigure(width = :double, aspect = 0.33)

# (a) Lines: one per run. Colours come from the colour-blind safe palette
# automatically; add linestyles too so the figure survives grey-scale printing.
ax1 = Axis(fig[1, 1], xlabel = "Time (yr)", ylabel = L"p_w / p_i")
for (k, m) in enumerate(melt)
    lines!(ax1, t, pw.(t, m), label = L"\dot{m} = %$m\;\mathrm{m\,yr^{-1}}",
           linestyle = (:solid, :dash, :dashdot, :dot)[k])
end
hlines!(ax1, 1.0, color = :gray, linewidth = 0.6)  # flotation
ylims!(ax1, 0.2, 1.05)                             # room for the legend
axislegend(ax1, position = :lb, nbanks = 2)

# (b) Scatter on log axes. `logticks` labels the axes with real values
# (0.01, 0.1, 1, ...) instead of 10^-2, 10^-1, ...
lims = (5e-3, 300)
ax2 = Axis(fig[1, 2], xscale = log10, yscale = log10,
           xlabel = L"Q_\mathrm{obs}\;(\mathrm{m^3\,s^{-1}})",
           ylabel = L"Q_\mathrm{model}\;(\mathrm{m^3\,s^{-1}})",
           xticks = logticks(lims...), yticks = logticks(lims...),
           xminorticks = logminorticks(lims...), yminorticks = logminorticks(lims...),
           xminorticksvisible = true, yminorticksvisible = true)
lines!(ax2, collect(lims), collect(lims), color = :gray, linewidth = 0.6)   # 1:1 line
scatter!(ax2, obs, model, label = "runs")
limits!(ax2, lims..., lims...)

panel_labels!([ax1, ax2])                          # (a), (b)
savefig(joinpath(outdir, "01_lines_and_scatter"), fig)
