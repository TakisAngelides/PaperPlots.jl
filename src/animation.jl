# mp4 animations of 2-D fields.
#
# Uses CairoMakie's `record` (ffmpeg is bundled), so it runs headless on the
# cluster; GLMakie (needs a GPU / display) is not required.

_nframes(frames::AbstractArray{<:Number,3}) = size(frames, 3)
_nframes(frames::AbstractVector) = length(frames)
_frame(frames::AbstractArray{<:Number,3}, i) = frames[:, :, i]
_frame(frames::AbstractVector, i) = frames[i]

"""
    animate_field(path, x, y, frames; times, kwargs...)

Write an mp4 (or gif) of a field changing in time. `frames` is a 3-D array
`z[x, y, t]` or a vector of matrices. All frames share one colour range and
one colorbar (with clip triangles if any frame leaves the range), so colours
mean the same thing in every frame.

# Keywords
- `times = 1:nframes`: time of each frame, shown in the title.
- `title = t -> "t = \$t"`: function of the time giving the title.
- `label = ""`, `xlabel = ""`, `ylabel = ""`: colorbar and axis labels.
- `colorrange`, `scale`, `colormap`, `nbins`, ...: as in `heatmapclip!`
  (default colour range: over all frames).
- `width = :single`, `aspect = 0.75`: figure size as in `paperfigure`.
- `framerate = 12`, `dpi = 200`: frames per second and resolution.
- `axis = (;)`: extra keywords for the `Axis` (e.g. `aspect = DataAspect()`).

Returns `path`.
"""
function animate_field(path, x, y, frames; times = 1:_nframes(frames),
                       title = t -> "t = $t", label = "", xlabel = "", ylabel = "",
                       width = :single, aspect = 0.75, framerate = 12, dpi = 200,
                       axis = (;), kwargs...)
    n = _nframes(frames)
    length(times) == n || error("times has $(length(times)) entries, frames has $n")
    allframes = [_frame(frames, i) for i in 1:n]

    fig = paperfigure(width = width, aspect = aspect)
    ttl = Observable(title(times[1]))
    ax  = Axis(fig[1, 1]; title = ttl, xlabel = xlabel, ylabel = ylabel, axis...)
    z   = Observable(allframes[1])
    hm  = heatmapclip!(ax, x, y, z; clipdata = allframes, kwargs...)
    paper_colorbar(fig[1, 2], hm; label = label)

    mkpath(dirname(abspath(path)))
    record(fig, path, 1:n; framerate = framerate, px_per_unit = dpi / 72) do i
        z[]   = allframes[i]
        ttl[] = title(times[i])
    end
    println("Saved ", path)
    return path
end
