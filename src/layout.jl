# Layout helpers.

"""
    panel_labels!(axes; labels = nothing, style = "(%s)", inside = false, kwargs...)

Label the panels of a figure (a), (b), (c), ... in the order of `axes`.
By default the label sits above the top-left corner of each axis, outside the
data (so it is readable on top of heatmaps). `inside = true` puts it inside
the axis instead. `labels` overrides the letters, `style` the format
(e.g. `"%s)"` gives a), b)). Other keywords go to `Label` / `text!`
(e.g. `font = :bold`).
"""
function panel_labels!(axes; labels = nothing, style = "(%s)", inside = false, kwargs...)
    for (i, ax) in enumerate(axes)
        lab = isnothing(labels) ? string('a' + i - 1) : string(labels[i])
        txt = replace(style, "%s" => lab)
        if inside
            text!(ax, 0, 1; text = txt, space = :relative, align = (:left, :top),
                  offset = (3, -3), kwargs...)
        else
            gc = Makie.GridLayoutBase.gridcontent(ax)
            Label(gc.parent[gc.span.rows, gc.span.cols, TopLeft()], txt;
                  halign = :left, valign = :bottom, padding = (0, 0, 2, 0),
                  tellwidth = false, kwargs...)
        end
    end
    return nothing
end
