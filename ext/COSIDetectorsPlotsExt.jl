module COSIDetectorsPlotsExt

    using COSIDetectors
    using COSIDetectors: GUARD_RING_WIDTH, GUARD_RING_RADIUS,
                         MAX_STRIP_LENGTH, STRIP_PITCH, EDGE_STRIP_LENGTHS

    using RecipesBase

    @recipe function f(c::COSISMEXDetector)

        gap_width = STRIP_PITCH / 8
        strip_width = STRIP_PITCH * 7/8
        gr_width = MAX_STRIP_LENGTH+2*gap_width
        n_strips = 64

        ge_width = gr_width+2*GUARD_RING_WIDTH
        ge_radius = GUARD_RING_RADIUS+GUARD_RING_WIDTH

        @series begin
            size := (1200,600)
            layout := (1,2)
            []
        end
        
        for l in 1:2

            @series begin
                subplot := l
                linestyle := :dash
                linewidth := 1
                color := :gray
                [-1,1,1,-1,-1] .* ge_width/2, [-1,-1,1,1,-1] .* ge_width/2
            end

            @series begin
                subplot := l
                linestyle := :dash
                linewidth := 1
                color := :gray
                ge_radius .* cosd.(0:0.1:360), ge_radius .* sind.(0:0.1:360)
            end

            @series begin
                subplot := l
                color := :black
                clamp.(ge_radius .* cosd.(0:0.1:360), -ge_width/2, ge_width/2), 
                clamp.(ge_radius .* sind.(0:0.1:360), -ge_width/2, ge_width/2)
            end

            @series begin
                subplot := l
                linestyle := :dash
                linewidth := 1
                color := :gray
                [-1,1,1,-1,-1] .* gr_width/2, [-1,-1,1,1,-1] .* gr_width/2
            end

            @series begin
                subplot := l
                linestyle := :dash
                linewidth := 1
                color := :gray
                GUARD_RING_RADIUS .* cosd.(0:0.1:360), GUARD_RING_RADIUS .* sind.(0:0.1:360)
            end

            @series begin
                subplot := l
                color := :black
                clamp.(GUARD_RING_RADIUS .* cosd.(0:0.1:360), -gr_width/2, gr_width/2),
                clamp.(GUARD_RING_RADIUS .* sind.(0:0.1:360), -gr_width/2, gr_width/2)
            end

            for i in 1:n_strips
                center_pos = -MAX_STRIP_LENGTH/2  - gap_width/2 + STRIP_PITCH * (i - 0.5)
                xl = center_pos - strip_width/2
                xr = center_pos + strip_width/2
                j = min(i, n_strips+1-i)
                strip_length = j <= length(EDGE_STRIP_LENGTHS) ? EDGE_STRIP_LENGTHS[j] : MAX_STRIP_LENGTH
                x, y = ([-1,1,1,-1,-1] .* strip_width/2 .+ center_pos, [-1,-1,1,1,-1] .* strip_length / 2)[[l,3-l]]
                @series begin
                    subplot := l
                    linewidth := 1
                    color := i
                    ratio := 1
                    grid := false
                    showaxis := false
                    xlabel := ""
                    ylabel := ""
                    legend := false
                    x,y
                end
            end
        end
    end
end