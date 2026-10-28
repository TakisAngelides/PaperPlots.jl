# Tick positions and labels in real (physical) values.
#
# The colour of a log-scaled field is computed from log10(value), but the reader
# wants to read the value itself off the colorbar: "1, 10, 100" or
# "1, 2, 5, 10", never "0.75" meaning 10^0.75.

const MINUS = "−"   # typographic minus, as Makie and LaTeX use

"""
    nicenumber(v; lims = (1e-3, 1e5))

Short label for the tick value `v`: `0.01`, `2`, `500`, `20000`. Values whose
magnitude is outside `lims` become LaTeX powers of ten: `10^{-5}`,
`2\\times10^{6}`. Negative values get a proper minus sign.
"""
function nicenumber(v::Real; lims = (1e-3, 1e5))
    v == 0 && return "0"
    a = abs(v)
    sgn = v < 0 ? MINUS : ""
    if lims[1] <= a < lims[2]
        return sgn * @sprintf("%.6g", a)
    end
    k = floor(Int, log10(a))
    m = round(a / 10.0^k; sigdigits = 3)
    if m >= 10          # rounding pushed it to the next decade
        m /= 10; k += 1
    end
    mstr = m == 1 ? "" : @sprintf("%.6g", m) * "\\times"
    return latexstring((v < 0 ? "-" : "") * mstr * "10^{$k}")
end

# All labels must have the same type for Makie; if any label needed LaTeX,
# write all of them as LaTeX so they share one font.
function _labels(vals; kwargs...)
    labs = [nicenumber(v; kwargs...) for v in vals]
    any(l -> l isa LaTeXString, labs) || return String.(labs)
    return [l isa LaTeXString ? l : latexstring(replace(l, MINUS => "-")) for l in labs]
end

# 3 * 10^-2 written exactly (3 * 10.0^-2 is 0.030000000000000002)
_exact(m, k) = parse(Float64, "$(m)e$(k)")

"""
    logticks(lo, hi; maxticks = 7)

Ticks for a log10 colour (or axis) scale between `lo` and `hi` (both > 0).
Returns `(values, labels)`, with values in real units, ready for the `ticks`
keyword of `Colorbar` or `Axis`. Picks the first of

    1, 10, 100, ...      (every decade; every 2nd or 3rd if too many)
    1, 3, 10, 30, ...
    1, 2, 5, 10, ...
    1, 2, 3, ..., 9, 10

that gives at least three ticks in the range. `logminorticks(lo, hi)` gives
the matching unlabelled minor ticks.
"""
function logticks(lo, hi; maxticks = 7)
    lo > 0 && hi > lo || error("logticks needs 0 < lo < hi, got ($lo, $hi)")
    kmin = floor(Int, log10(lo)) - 1
    kmax = ceil(Int, log10(hi))
    inrange(t) = lo * (1 - 1e-6) <= t <= hi * (1 + 1e-6)
    cands(ms) = filter(inrange, [_exact(m, k) for k in kmin:kmax for m in ms])

    vals = cands((1,))
    if length(vals) > maxticks
        step = cld(length(vals), maxticks)
        vals = vals[1:step:end]
    elseif length(vals) < 3
        for ms in ((1, 3), (1, 2, 5), 1:9)
            vals = cands(ms)
            length(vals) >= 3 && break
        end
    end
    # Decades over a wide range: write all of them as powers of ten
    # (10^{-6}, 10^{-4}, 10^{-2}, 10^{0}) instead of mixing 0.01 and 10^{-4}.
    labs = _labels(vals)
    isdecade(v) = isinteger(round(log10(v); digits = 9))
    if eltype(labs) <: LaTeXString && all(isdecade, vals)
        labs = [latexstring("10^{$(round(Int, log10(v)))}") for v in vals]
    end
    return vals, labs
end

"""
    logminorticks(lo, hi; majors = logticks(lo, hi)[1])

Unlabelled minor ticks between `lo` and `hi` (for `minorticks`): at 2, ..., 9
x 10^k when the range spans at most three decades, otherwise only at the
decades that have no major tick (2-9 ticks over many decades look like hatching).
"""
function logminorticks(lo, hi; majors = logticks(lo, hi)[1])
    inrange(t) = lo * (1 - 1e-6) <= t <= hi * (1 + 1e-6)
    ks = (floor(Int, log10(lo)) - 1):ceil(Int, log10(hi))
    ms = log10(hi / lo) <= 3 ? (1:9) : (1,)
    cands = filter(inrange, [_exact(m, k) for k in ks for m in ms])
    return filter(t -> !any(isapprox(t, v; rtol = 1e-6) for v in majors), cands)
end

"""
    symlogticks(lo, hi, linthresh; maxticks = 9)

Ticks for a symmetric-log colour scale (`Makie.Symlog10(linthresh)`): `0`,
and `±linthresh * 10^k` within `(lo, hi)`, labelled with real values, e.g.
`-100, -10, -1, 0, 1, 10, 100`. Returns `(values, labels)`.
"""
function symlogticks(lo, hi, linthresh; maxticks = 9)
    k0 = floor(Int, log10(linthresh))
    kmax = ceil(Int, log10(max(abs(lo), abs(hi))))
    decades = [_exact(1, k) for k in k0:kmax]
    pos = filter(t -> t <= hi * (1 + 1e-6), decades)
    neg = filter(t -> -t >= lo * (1 + 1e-6), decades)
    vals = sort(vcat(-neg, (lo <= 0 <= hi ? [0.0] : Float64[]), pos))
    while length(vals) > maxticks      # thin out symmetrically around 0
        pos = pos[1:2:end]; neg = neg[1:2:end]
        vals = sort(vcat(-neg, (lo <= 0 <= hi ? [0.0] : Float64[]), pos))
    end
    return vals, _labels(vals)
end
