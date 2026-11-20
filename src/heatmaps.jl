# Heatmaps with clip triangles and log / diverging colour scales.
#
# Idea from `heatmapclip!` in ModelAnalysis.jl (A. Robinson): choose the colour
# range that shows the interesting part of the field, and let values outside
# it take the end colours of the map. The colorbar then gets a triangle at
# that end, so the reader sees that the field goes beyond the range. Triangles
# are only drawn at ends where the data really are outside the range.
#
# Log scales: the data are passed as they are (no log10 by hand). Makie applies
# log10 when it picks the colour (`colorscale = log10`), and the colorbar axis
# is logarithmic too, so its ticks are real values: 0.1, 1, 10, not -1, 0, 1.

# All finite values of `data` (an array, or a vector of arrays such as the
# frames of an animation) as one vector.
_finite(data::AbstractArray{<:Number}) = filter(isfinite, vec(data))
_finite(data) = filter(isfinite, reduce(vcat, (vec(d) for d in data)))

# Discrete map with `nbins` colours, equally wide in the colour scale.
# Makie's `cgrad(cmap, n; categorical = true)` places its bins in linear data
# space even with `colorscale = log10` (one bin would cover 0.01-3.8 on a
# 0.01-30 log scale), so build a stepped colour vector instead: each bin colour
# repeated 64 times. The first and last bin get the end colours of the map.
function _binned(cmap, nbins)
    g = cgrad(cmap)
    cols = [g[s] for s in range(0, 1; length = nbins)]
    return repeat(cols; inner = 64)
end

"""
    heatmapclip!(ax, [x, y,] z; colorrange, scale = :linear, colormap, nbins, kwargs...)

Heatmap of `z` on axis `ax` whose colour range can be narrower than the data.
Values below / above `colorrange` take the first / last colour of the map, and
`paper_colorbar` then shows a triangle at that end. Returns the heatmap plot
(pass it to `paper_colorbar`).

# Keywords
- `colorrange = nothing`: `(lo, hi)` in data units. Default: the data range
  (positive values only for `:log`; symmetric about `center` for `:diverging`
  and `:symlog`).
- `scale = :linear`: how values map to colours.
    - `:linear`
    - `:log`: log10 colour scale, colorbar labelled 1, 10, 100 (or 1, 2, 5, 10).
    - `:diverging`: the middle colour of a diverging map sits at `center`,
      also for an asymmetric range (see `centered_colormap` and `mode`).
    - `:symlog`: symmetric log scale for signed data spanning decades (e.g.
      differences): linear within `±linthresh`, log outside.
- `colormap`: any Makie colormap (`:batlow`, `:vik`, `cgrad(...)`, vector of
  colours). Default `CMAP_SEQUENTIAL`, or `CMAP_DIVERGING` for `:diverging`
  and `:symlog`.
- `nbins = nothing`: an integer gives a discrete map with `nbins` colours
  (equally spaced in the colour scale, so in log10 for `:log`).
- `center = 0.0`, `mode = :crop`: centre value and centring mode (`:crop` or
  `:stretch`) for `:diverging` and `:symlog`.
- `linthresh`: linear range of `:symlog`. Default: 1e-3 of the largest |value|.
- `nonpositive = :clip`: for `:log`, values <= 0 are shown in the low-clip
  colour (`:clip`) or left blank (`:nan`).
- `clipdata = nothing`: data used to decide which triangles are needed
  (default `z`). `animate_field` passes all frames so triangles do not flicker.
- `lowclip`, `highclip`: override the clip colours (e.g. `:magenta`).
- `tol = 1e-6`: relative tolerance when comparing data and range.
- Other keywords go to `heatmap!` (e.g. `nan_color = :lightgray`,
  `interpolate`, `rasterize`).

`z` may be an `Observable` (for animations).
"""
function heatmapclip!(ax, args...; colorrange = nothing, colormap = nothing, scale = :linear,
                      nbins = nothing, center = 0.0, mode = :crop, linthresh = nothing,
                      nonpositive = :clip, clipdata = nothing, tol = 1e-6,
                      lowclip = nothing, highclip = nothing, kwargs...)
    length(args) in (1, 3) || error("use heatmapclip!(ax, z) or heatmapclip!(ax, x, y, z)")
    scale in (:linear, :log, :diverging, :symlog) ||
        error("scale must be :linear, :log, :diverging or :symlog, got :$scale")
    z = args[end]
    vals = _finite(isnothing(clipdata) ? to_value(z) : clipdata)
    if scale === :log && nonpositive === :nan
        vals = filter(>(0), vals)
    end
    isempty(vals) && error("heatmapclip!: no finite values to plot")
    dlo, dhi = extrema(vals)

    # 1. Colour range
    if isnothing(colorrange)
        if scale === :log
            pos = filter(>(0), vals)
            isempty(pos) && error("scale = :log needs positive values")
            colorrange = extrema(pos)
        elseif scale in (:diverging, :symlog)
            m = maximum(v -> abs(v - center), vals)
            colorrange = (center - m, center + m)
        else
            colorrange = (dlo, dhi)
        end
    end
    lo, hi = Float64.(colorrange)
    lo < hi || error("colorrange must be increasing, got ($lo, $hi)")
    scale === :log && lo <= 0 && error("scale = :log needs colorrange[1] > 0, got $lo")

    # 2. Colour scale (applied by Makie when picking colours)
    cscale = if scale === :log
        log10
    elseif scale === :symlog
        Makie.Symlog10(something(linthresh, max(abs(lo), abs(hi)) / 1e3))
    else
        identity
    end

    # 3. Colours: centre diverging maps, optionally make them discrete
    cmap = something(colormap, scale in (:diverging, :symlog) ? CMAP_DIVERGING : CMAP_SEQUENTIAL)
    if scale in (:diverging, :symlog)
        cmap = centered_colormap(cmap, cscale(lo), cscale(hi); center = cscale(center), mode = mode)
    end
    cg = isnothing(nbins) ? cgrad(cmap) : _binned(cmap, nbins)

    # 4. log10 of values <= 0 is undefined: send them below the range or hide them.
    #    NaN fails both v > 0 and v <= 0, so test v <= 0 and NaN cells stay NaN (nan_color).
    prepare(zz) = scale === :log ?
        map(v -> v <= 0 ? (nonpositive === :clip ? lo / 10 : NaN) : v, zz) : zz
    zplot = z isa Observable ? lift(prepare, z) : prepare(z)

    # 5. Clip colours only where the data leave the range
    ends = Makie.to_colormap(cg)
    tolabs = tol * (hi - lo)
    lowclip  = something(lowclip,  dlo < lo - tolabs ? ends[1]   : Makie.automatic)
    highclip = something(highclip, dhi > hi + tolabs ? ends[end] : Makie.automatic)

    return heatmap!(ax, args[1:end-1]..., zplot; colormap = cg, colorrange = (lo, hi),
                    colorscale = cscale, lowclip = lowclip, highclip = highclip, kwargs...)
end

"""
    paper_colorbar(pos, plt; label = "", ticks = nothing, kwargs...)

`Colorbar` for a plot made with `heatmapclip!` (or any plot with a colormap)
at layout position `pos`, e.g. `fig[1, 2]`. Ticks are chosen from the plot's
colour scale and always show real values:

- log10 scale: `logticks` (1, 10, 100 or 1, 2, 5, 10) plus minor ticks;
- symlog scale: `symlogticks` (-10, -1, 0, 1, 10);
- linear: Makie's default ticks.

Clip triangles appear automatically when the plot has `lowclip`/`highclip`.
`ticks` overrides the choice: a vector of values, or `(values, labels)`.
Other keywords go to `Colorbar` (e.g. `vertical = false`, `flipaxis`).
"""
function paper_colorbar(pos, plt; label = "", ticks = nothing, kwargs...)
    sc = to_value(plt.colorscale)
    lo, hi = Float64.(to_value(plt.colorrange))
    extra = (;)
    if isnothing(ticks)
        if sc === log10
            ticks = logticks(lo, hi)
            extra = (minorticks = logminorticks(lo, hi; majors = ticks[1]), minorticksvisible = true)
        elseif sc isa Makie.Symlog10
            ticks = symlogticks(lo, hi, sc.upper)
        else
            ticks = Makie.automatic
        end
    end
    # Makie keeps the colour range in Float32 (0.001 becomes 0.00100000005), so a
    # tick exactly at a limit can fall just outside and vanish: pull it inside.
    if ticks isa Tuple && ticks[1] isa AbstractVector{<:Real}
        ticks = (clamp.(ticks[1], lo, hi), ticks[2])
    end
    return Colorbar(pos, plt; label = label, ticks = ticks, extra..., kwargs...)
end
