# PaperPlots.jl

One plotting style for all my papers. It is a small Julia package on top of
[Makie](https://docs.makie.org) (CairoMakie) that gives:

- **one theme**: LaTeX font, 8 pt text, consistent line widths and ticks, sized
  for the Copernicus (GMD) single and double column;
- **colour-blind safe colours**: Okabe–Ito for lines, Crameri's scientific
  colour maps for fields;
- **`heatmapclip!`**: pick a range of interest; values outside it get the end
  colours and the colorbar gets triangles at those ends;
- **log, diverging and symmetric-log colour scales** whose colorbars show real
  values (`0.01, 0.1, 1, 10` or `1, 2, 5`), never exponents like `0.75`;
- **`animate_field`**: mp4 of a field in time, with a shared colour range;
- helpers for saving at the printed size, panel labels (a), (b), ...

The clip and log-colour ideas follow `heatmapclip!` and `gencol_log` in
[ModelAnalysis.jl](https://github.com/fesmc/ModelAnalysis.jl) (Alexander Robinson).

![log colour scale example](docs/03_heatmap_log.png)
![clipped heatmap example](docs/02_heatmap_clipped.png)

## Install

Requires Julia ≥ 1.10. In the Julia environment of a paper (e.g. `julia --project=.`
in the paper's repository), add it from GitHub:

```julia
using Pkg
Pkg.add(url = "https://github.com/TakisAngelides/PaperPlots.jl")
```

To work on the package itself, clone it and add it as a development package, so that
changes are picked up without reinstalling:

```bash
git clone https://github.com/TakisAngelides/PaperPlots.jl.git ~/PaperPlots.jl
```

```julia
Pkg.develop(path = expanduser("~/PaperPlots.jl"))
```

To check that it works, run the tests (they also run all the examples):

```bash
cd ~/PaperPlots.jl
julia --project=. -e 'using Pkg; Pkg.instantiate(); Pkg.test()'
```

The first run compiles Makie and takes a few minutes; later runs are fast.

## Quick start

```julia
using PaperPlots            # also loads CairoMakie (Figure, Axis, lines!, ...) and L"..."
set_paper_theme!()          # once at the top of every plotting script

fig = paperfigure(width = :single, aspect = 0.75)     # 85 mm wide
ax  = Axis(fig[1, 1], xlabel = "x (km)", ylabel = "y (km)", aspect = DataAspect())
hm  = heatmapclip!(ax, x, y, q; scale = :log, colorrange = (1e-2, 30))
paper_colorbar(fig[1, 2], hm; label = L"q\;(\mathrm{m^2\,s^{-1}})")
savefig("figures/discharge", fig)    # writes figures/discharge.pdf and .png
```

In LaTeX, include the pdf at its natural width so that 8 pt stays 8 pt:

```latex
\includegraphics[width=\columnwidth]{figures/discharge.pdf}   % width = :single
\includegraphics[width=\textwidth]{figures/discharge.pdf}     % width = :double, in figure*
```

## Examples

Each script in `examples/` makes one figure and is commented line by line.
Run one from the repository folder; output goes to `examples/output/`.

```bash
julia --project=. examples/03_heatmap_log.jl
```

| Script | Shows |
|---|---|
| `01_lines_and_scatter.jl` | line plot with legend and LaTeX labels; scatter on log axes with real-value ticks |
| `02_heatmap_clipped.jl` | full range vs. range of interest with clip triangles; discrete colours (`nbins`) |
| `03_heatmap_log.jl` | log colour scale with real-value colorbar; zeros shown in grey or as low clip |
| `04_heatmap_diverging.jl` | diverging map centred on 0 for an asymmetric range (`:crop`, `:stretch`); symmetric log |
| `05_animation.jl` | mp4 of a field in time |
| `synthetic_data.jl` | made-up fields used by the examples (replace with model output) |

## Conventions

These are the rules the package encodes. Keep to them so all papers look alike.

**Size.** Make figures at the size they are printed: `paperfigure(width = :single)`
(85 mm, `\columnwidth`), `:onehalf` (120 mm) or `:double` (177 mm, `\textwidth`).
Widths come from `copernicus.cls` (final layout: text width 177 mm, column gap 7 mm).
Set the height with `aspect` (height/width) or `height` in mm.

**Saving.** Always use `savefig`, not Makie's `save`: `savefig` writes pdf with
1 unit = 1 pt (Makie's default is 0.75 pt, which would print everything 25 %
smaller) and png at 300 dpi. Use the pdf in the paper, the png for slides.

**Text.** 8 pt labels, 7 pt tick labels, font New Computer Modern (the LaTeX font),
so `"plain text"` and `L"math"` look the same as in the paper. Write units in
parentheses: `"Time (yr)"`, `L"q\;(\mathrm{m^2\,s^{-1}})"` (upright units via
`\mathrm`). `set_paper_theme!(font = :sans)` switches to a Helvetica-like font
if a journal wants sans serif.

**Lines.** 1 pt lines, 0.6 pt axes, no grid, colours from `OKABE_ITO` in order
(automatic). When lines may be printed in grey, also vary `linestyle`.

**Panels.** Label panels with `panel_labels!([ax1, ax2, ...])` → (a), (b), ...

**Colour maps for fields.**

| Field | Use | Default map |
|---|---|---|
| magnitude (thickness, pressure) | `scale = :linear` | `:batlow` |
| spans decades (discharge, velocity) | `scale = :log` | `:batlow` |
| anomaly / difference, sign matters | `scale = :diverging` | `:vik` |
| signed and spans decades | `scale = :symlog` | `:vik` |

Other good maps: `:lajolla`, `:devon`, `:oslo` (sequential), `:broc`, `:roma`
(diverging), `:romaO` (cyclic). Avoid `:jet` and `:rainbow`.

## Field plots in detail

### `heatmapclip!(ax, [x, y,] z; kwargs...)`

Choose `colorrange` as the range you want the reader to read precisely. Values
outside it take the first/last colour, and `paper_colorbar` draws a triangle at
that end. Triangles appear **only** if the data really go beyond the range, so
the colorbar always tells the truth. Returns the heatmap; pass it to
`paper_colorbar`.

```julia
heatmapclip!(ax, x, y, N; colorrange = (0.5, 3.5))           # linear, clipped
heatmapclip!(ax, x, y, N; colorrange = (0.5, 3.5), nbins = 12) # 12 discrete colours
heatmapclip!(ax, x, y, q; scale = :log, colorrange = (1e-2, 30))
heatmapclip!(ax, x, y, dN; scale = :diverging, colorrange = (-30, 10))
heatmapclip!(ax, x, y, dq; scale = :symlog, colorrange = (-10, 10), linthresh = 1e-3)
```

Main keywords (see `?heatmapclip!` for all):

- `colorrange = (lo, hi)` in data units. Default: data range (symmetric about 0
  for `:diverging`/`:symlog`).
- `scale`: `:linear`, `:log`, `:diverging` or `:symlog`.
- `colormap`: any Makie colormap. `nbins`: number of discrete colours (equally
  spaced in the colour scale, so per factor of ten for `:log`).
- `mode` (`:diverging`, `:symlog`): `:crop` (default) keeps equal colours for
  equal |value| on both sides of 0; `:stretch` lets both sides reach full
  colour.
- `nonpositive` (`:log`): `:clip` shows values ≤ 0 in the low-clip colour,
  `:nan` leaves them empty (then `nan_color = :gray80` shows them grey).
- Any `heatmap!` keyword, e.g. `nan_color`, `interpolate`.

**Do not take log10 of the data yourself.** Pass the real values with
`scale = :log`. Makie computes the colour from log10 internally, and the
colorbar is a log axis with real-value ticks (`logticks`): `1, 10, 100` when
the range spans several decades, `1, 3, 10, 30` or `1, 2, 5` when it is short,
and `10⁻⁶, 10⁻⁴, ...` only when values are far from 1.

### `paper_colorbar(pos, hm; label, ticks, kwargs...)`

A `Colorbar` with ticks matched to the colour scale (log, symlog or linear)
and minor ticks on log scales. Give `ticks = [1, 5, 10]` or
`ticks = ([1, 5, 10], ["1", "5", "10"])` to choose them yourself, and
`vertical = false, flipaxis = false` for a horizontal bar.

The tick helpers can be used on normal axes too:

```julia
Axis(fig[1, 1], xscale = log10, xticks = logticks(1e-2, 1e2),
     xminorticks = logminorticks(1e-2, 1e2), xminorticksvisible = true)
```

## Animations

```julia
animate_field("figures/q.mp4", x, y, frames;      # frames: z[x, y, t] or vector of matrices
              times = t, title = t -> "t = $(round(t, digits = 1)) yr",
              scale = :log, colorrange = (1e-3, 30), label = L"q\;(\mathrm{m^2\,s^{-1}})",
              axis = (aspect = DataAspect(),), framerate = 12)
```

The colour range and clip triangles are fixed over all frames. It uses
CairoMakie's `record` with the bundled ffmpeg, so it works on albedo without a
display or GPU. For long or large animations run it on a compute node, e.g.
`srun -p smp --time=01:00:00 julia --project=. make_movie.jl`.

## Adapting for a paper

For variables you plot often in a paper, write small wrappers in that paper's
plotting script rather than in this package, e.g.

```julia
plot_discharge!(ax, x, y, q) = heatmapclip!(ax, x, y, q; scale = :log, colorrange = (1e-3, 30))
```

When a wrapper proves useful in several papers, move it into `src/`.

## Package layout

```
src/PaperPlots.jl   module, exports
src/theme.jl        sizes, theme_paper, set_paper_theme!, savefig, OKABE_ITO
src/colors.jl       default colour maps, centered_colormap
src/ticks.jl        nicenumber, logticks, logminorticks, symlogticks
src/heatmaps.jl     heatmapclip!, paper_colorbar
src/layout.jl       panel_labels!
src/animation.jl    animate_field
examples/           one script per figure type
test/runtests.jl    unit tests + runs all examples headless
```

## Licence

MIT, see `LICENSE`.
