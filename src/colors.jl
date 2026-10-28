# Colour maps for fields.
#
# Defaults are Crameri's Scientific Colour Maps (shipped with ColorSchemes.jl):
# perceptually uniform, readable for colour-blind readers and in grey scale.
# See https://www.fabiocrameri.ch/colourmaps/ for the full list (e.g. :lajolla,
# :devon, :oslo for sequential; :vik, :broc, :roma for diverging).

const CMAP_SEQUENTIAL = :batlow   # magnitudes: thickness, discharge, pressure
const CMAP_DIVERGING  = :vik      # anomalies, differences (white-ish at centre)
const CMAP_CYCLIC     = :romaO    # angles, phases

"""
    centered_colormap(colormap, lo, hi; center = 0.0, mode = :crop, n = 256)

Colours (a vector of length `n`) for a diverging `colormap` on the range
`(lo, hi)` such that the middle colour of the map sits at `center`, also when
the range is not symmetric (idea from `gencol_temp` in ModelAnalysis.jl).

- `mode = :crop` (default): the same colour means the same distance from
  `center` on both sides. For `(-30, 10)` the red side only reaches a third of
  its full intensity.
- `mode = :stretch`: both ends reach the full colour (two separate linear
  scales, like matplotlib's `TwoSlopeNorm`). Visually stronger, but equal
  colours no longer mean equal magnitudes.

If `center` is not inside `(lo, hi)` the colormap is returned unchanged.
"""
function centered_colormap(colormap, lo, hi; center = 0.0, mode = :crop, n = 256)
    g = cgrad(colormap)
    lo < center < hi || return [g[s] for s in range(0, 1; length = n)]
    vals = range(lo, hi; length = n)
    if mode === :crop
        m = max(center - lo, hi - center)
        pos = @. 0.5 + (vals - center) / (2m)
    elseif mode === :stretch
        pos = @. ifelse(vals < center, 0.5 * (vals - lo) / (center - lo),
                        0.5 + 0.5 * (vals - center) / (hi - center))
    else
        error("mode must be :crop or :stretch, got :$mode")
    end
    return [g[clamp(p, 0.0, 1.0)] for p in pos]
end
