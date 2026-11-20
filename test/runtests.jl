# Run with:  julia --project=. -e 'using Pkg; Pkg.test()'
# Everything is headless (CairoMakie), so this works on a cluster login node.

using PaperPlots
using Test

@testset "PaperPlots" begin

    @testset "figure sizes" begin
        w, h = figsize(:single; aspect = 0.5)
        @test w ≈ 85 * 72 / 25.4           # 85 mm in pt
        @test h ≈ w / 2
        @test figsize(:double)[1] ≈ 177 * 72 / 25.4
        @test figsize(100; height = 50) == (100 * 72 / 25.4, 50 * 72 / 25.4)
    end

    @testset "tick labels are real values" begin
        @test logticks(1, 1000) == ([1, 10, 100, 1000], ["1", "10", "100", "1000"])
        @test logticks(0.01, 100)[2] == ["0.01", "0.1", "1", "10", "100"]
        @test logticks(1, 8)[2] == ["1", "2", "5"]
        @test logticks(2, 40)[2] == ["3", "10", "30"]
        # Wide range: powers of ten throughout, never fractional exponents
        labs = logticks(1e-6, 1e3)[2]
        @test all(l -> occursin(r"^\$10\^\{-?\d+\}\$$", l), labs)
        @test nicenumber(-2.5) == "−2.5"
        @test nicenumber(3e6) == L"3\times10^{6}"
        vals, labs = symlogticks(-300, 50, 1.0)
        @test vals == [-100, -10, -1, 0, 1, 10]
        @test labs[1] == "−100"
        @test 0.001 ∉ logminorticks(1e-3, 30)          # majors are not repeated
    end

    @testset "clip triangles only where the data leave the range" begin
        z = reshape(collect(range(0, 10, length = 100)), 10, 10)
        fig = Figure(); ax = Axis(fig[1, 1])
        hm_none = heatmapclip!(ax, z)                              # full range
        hm_both = heatmapclip!(ax, z; colorrange = (2, 8))
        hm_high = heatmapclip!(ax, z; colorrange = (0, 8))
        @test hm_none.lowclip[] === Makie.automatic && hm_none.highclip[] === Makie.automatic
        @test hm_both.lowclip[] !== Makie.automatic && hm_both.highclip[] !== Makie.automatic
        @test hm_high.lowclip[] === Makie.automatic && hm_high.highclip[] !== Makie.automatic

        # log scale: colours from log10, data untouched, zeros go to lowclip
        q = [0.0 0.01; 1.0 100.0]
        hm = heatmapclip!(ax, q; scale = :log, colorrange = (0.1, 10))
        @test hm.colorscale[] === log10
        @test hm.lowclip[] !== Makie.automatic && hm.highclip[] !== Makie.automatic
        cb = paper_colorbar(fig[1, 2], hm)
        @test cb.ticks[][2] == ["0.1", "1", "10"]

        # NaN cells stay NaN (drawn in nan_color) under either nonpositive choice; only values <= 0 move
        qn = [NaN 0.0; 1.0 100.0]
        zc = heatmapclip!(ax, 1:2, 1:2, qn; scale = :log, colorrange = (0.1, 10), nonpositive = :clip)[3][]
        zn = heatmapclip!(ax, 1:2, 1:2, qn; scale = :log, colorrange = (0.1, 10), nonpositive = :nan)[3][]
        @test isnan(zc[1, 1]) && zc[1, 2] < 0.1 && zc[2, :] == [1.0, 100.0]
        @test isnan(zn[1, 1]) && isnan(zn[1, 2]) && zn[2, :] == [1.0, 100.0]
    end

    @testset "diverging maps are centred" begin
        cols = centered_colormap(:vik, -30, 10; n = 401)
        mid = cgrad(:vik)[0.5]
        @test cols[301] ≈ mid                  # value 0 sits at index 301 of 401
        cols = centered_colormap(:vik, -30, 10; n = 401, mode = :stretch)
        @test cols[301] ≈ mid && cols[end] ≈ cgrad(:vik)[1.0]
    end

    @testset "examples run" begin
        outdir = mktempdir()
        ENV["PAPERPLOTS_OUTDIR"] = outdir
        exdir = joinpath(@__DIR__, "..", "examples")
        for f in sort(filter(f -> occursin(r"^\d\d_.*\.jl$", f), readdir(exdir)))
            @testset "$f" begin
                # each example in its own module so they do not share variables
                m = Module(Symbol(splitext(f)[1]))
                Core.eval(m, :(include(x) = Base.include($m, x)))
                Base.include(m, joinpath(exdir, f))
                @test true
            end
        end
        files = readdir(outdir)
        for name in ("01_lines_and_scatter", "02_heatmap_clipped", "03_heatmap_log",
                     "04_heatmap_diverging")
            @test "$name.pdf" in files && "$name.png" in files
        end
        @test "05_animation.mp4" in files
        @test filesize(joinpath(outdir, "05_animation.mp4")) > 10_000
    end
end
