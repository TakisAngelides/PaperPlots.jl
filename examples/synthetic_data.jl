# Made-up fields used by the examples, so that each example script only shows
# plotting. Replace these with your model output (e.g. read from NetCDF).
#
# The fields mimic a subglacial hydrology model on a 60 km x 40 km domain:
# a channelised discharge q that spans many orders of magnitude, an effective
# pressure N, and an anomaly dN that is mostly negative.

x = range(0, 60, length = 241)     # km
y = range(0, 40, length = 161)     # km

# Discharge (m^2/s): a few meandering channels on a weak background sheet.
# Values span ~1e-5 to ~50, with exact zeros in a dry corner (no water).
function discharge(x, y; t = 1.0)
    q = zeros(length(x), length(y))
    for (i, xi) in enumerate(x), (j, yj) in enumerate(y)
        sheet = 1e-4 * exp(-((yj - 20) / 25)^2) * (1 + xi / 30)
        ch = 0.0
        for (y0, amp) in ((10, 3.0), (21, 40.0), (31, 8.0))
            yc = y0 + 2 * sin(2pi * xi / 25 + y0)
            ch += t * amp * (xi / 60)^2 * exp(-((yj - yc) / 0.8)^2)
        end
        q[i, j] = sheet + ch
        if xi < 6 && yj > 34            # dry corner: no water at all
            q[i, j] = 0.0
        end
    end
    return q
end

# Effective pressure (MPa): smooth, with a few sharp spikes that would
# otherwise dominate the colour range.
function effective_pressure(x, y)
    N = [2.0 + 1.2 * sin(2pi * xi / 60) * cos(2pi * yj / 80) - 0.02 * xi
         for xi in x, yj in y]
    for (x0, y0, a) in ((15, 10, 6.0), (45, 30, 5.0), (30, 5, -3.5))
        N .+= [a * exp(-((xi - x0)^2 + (yj - y0)^2) / 2) for xi in x, yj in y]
    end
    return N
end

# Anomaly (MPa): mostly negative (-30 ... +10), for diverging colour maps.
anomaly(x, y) = [-30 * exp(-((xi - 20)^2 + (yj - 25)^2) / 120) +
                  10 * exp(-((xi - 45)^2 + (yj - 12)^2) / 60) for xi in x, yj in y]
