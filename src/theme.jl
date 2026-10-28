# Figure sizes, the paper theme and saving.
#
# Units: a Makie figure is sized in "units". `savefig` writes vector files with
# 1 unit = 1 pt (pt_per_unit = 1), so a figure that is 241 units wide prints at
# 241 pt = 85 mm, and fontsize = 8 means 8 pt in the paper. This is why all
# sizes below are converted from mm to pt.

const PT_PER_MM = 72 / 25.4

# Copernicus (GMD) final two-column layout, from copernicus.cls:
# \textwidth = 177 mm, \columnsep = 7 mm  =>  \columnwidth = 85 mm.
const COLUMN_WIDTH_MM  = 85.0    # single column: \includegraphics[width=\columnwidth]
const PAGE_WIDTH_MM    = 177.0   # double column (figure*): width=\textwidth
const ONEHALF_WIDTH_MM = 120.0   # 1.5 column, Copernicus' intermediate figure width

_width_mm(w::Real) = Float64(w)
function _width_mm(w::Symbol)
    w === :single  && return COLUMN_WIDTH_MM
    w === :double  && return PAGE_WIDTH_MM
    w === :onehalf && return ONEHALF_WIDTH_MM
    error("width must be :single, :onehalf, :double or a number in mm, got :$w")
end

"""
    figsize(width = :single; height = nothing, aspect = 0.75)

Figure size `(w, h)` in pt (Makie units). `width` is `:single` (85 mm),
`:onehalf` (120 mm), `:double` (177 mm) or a number in mm. Give either the
`height` in mm or the `aspect` = height / width.
"""
function figsize(width = :single; height = nothing, aspect = 0.75)
    w = _width_mm(width)
    h = isnothing(height) ? aspect * w : Float64(height)
    return (w * PT_PER_MM, h * PT_PER_MM)
end

"""
    paperfigure(; width = :single, height = nothing, aspect = 0.75, kwargs...)

A `Figure` with the printed size of a Copernicus single (`:single`) or double
(`:double`) column figure. Extra keywords go to `Figure`.
"""
paperfigure(; width = :single, height = nothing, aspect = 0.75, kwargs...) =
    Figure(; size = figsize(width; height = height, aspect = aspect), kwargs...)

# Colour-blind safe line colours (Okabe & Ito 2008), ordered so that the
# first few are distinct also in grey scale. Yellow is last: weak on white.
const OKABE_ITO = [
    colorant"#0072B2",  # blue
    colorant"#D55E00",  # vermillion
    colorant"#009E73",  # bluish green
    colorant"#E69F00",  # orange
    colorant"#CC79A7",  # reddish purple
    colorant"#56B4E9",  # sky blue
    colorant"#000000",  # black
    colorant"#F0E442",  # yellow
]

"""
    theme_paper(; fontsize = 8, font = :serif)

The house style. Text is 8 pt (tick labels 7 pt) at the printed size, lines
are 1 pt, axes have no grid and outward ticks, colours cycle through
`OKABE_ITO`. `font = :serif` uses New Computer Modern, the LaTeX font, so
plain text and `L"..."` labels match each other and the paper; `font = :sans`
keeps Makie's TeX Gyre Heros (Helvetica-like).

Use `set_paper_theme!()` once at the top of a script, or
`with_theme(theme_paper()) do ... end` for a single figure.
"""
function theme_paper(; fontsize = 8, font = :serif)
    small = fontsize - 1
    lw    = 0.6   # spines and ticks
    base = Theme(
        fontsize = fontsize,
        figure_padding = 4,
        palette = (color = OKABE_ITO, patchcolor = OKABE_ITO,
                   marker = [:circle, :rect, :utriangle, :diamond, :dtriangle, :cross]),
        Axis = (
            titlesize = fontsize, titlefont = :regular, titlegap = 3,
            xlabelsize = fontsize, ylabelsize = fontsize,
            xticklabelsize = small, yticklabelsize = small,
            xgridvisible = false, ygridvisible = false,
            spinewidth = lw, xtickwidth = lw, ytickwidth = lw,
            xticksize = 3, yticksize = 3,
            xminortickwidth = lw, yminortickwidth = lw,
            xminorticksize = 1.5, yminorticksize = 1.5,
            xlabelpadding = 2, ylabelpadding = 2,
        ),
        Colorbar = (
            labelsize = fontsize, ticklabelsize = small,
            size = 6, spinewidth = lw, tickwidth = lw, ticksize = 3,
            minortickwidth = lw, minorticksize = 1.5,
            labelpadding = 2,
        ),
        Legend = (
            framevisible = false, labelsize = small, titlesize = fontsize,
            titlefont = :regular, patchsize = (12, 6), rowgap = 0, padding = (2, 2, 2, 2),
        ),
        Label = (fontsize = fontsize,),
        Lines = (linewidth = 1.0,),
        Scatter = (markersize = 4, strokewidth = 0),
        ScatterLines = (linewidth = 1.0, markersize = 4, strokewidth = 0),
        Errorbars = (linewidth = 0.6, whiskerwidth = 3),
        Contour = (linewidth = 0.6,),
    )
    if font === :serif
        return merge(base, Makie.theme_latexfonts())
    elseif font === :sans
        return base
    else
        error("font must be :serif or :sans")
    end
end

"""
    set_paper_theme!(; kwargs...)

Activate CairoMakie and `theme_paper(; kwargs...)` for the rest of the session.
"""
function set_paper_theme!(; kwargs...)
    CairoMakie.activate!()
    set_theme!(theme_paper(; kwargs...))
    return nothing
end

"""
    savefig(path, fig; dpi = 300, formats = (:pdf, :png))

Save `fig` at its printed size. Vector formats (pdf, svg, eps) are written with
1 unit = 1 pt; raster formats (png) with `dpi` dots per inch. If `path` has no
extension, one file per entry of `formats` is written (default: pdf for the
paper, png for slides and quick viewing). Missing folders are created.
Returns the list of written files.

Note: Makie's own `save` uses 1 unit = 0.75 pt for pdf, so the figure would
print 25 % too small; use `savefig` instead.
"""
function savefig(path::AbstractString, fig; dpi = 300, formats = (:pdf, :png))
    root, ext = splitext(path)
    paths = isempty(ext) ? [root * "." * string(f) for f in formats] : [path]
    mkpath(dirname(abspath(path)))
    for p in paths
        e = lowercase(splitext(p)[2])
        if e in (".pdf", ".svg", ".eps")
            save(p, fig; pt_per_unit = 1)
        else
            save(p, fig; px_per_unit = dpi / 72)
        end
        println("Saved ", p)
    end
    return paths
end
