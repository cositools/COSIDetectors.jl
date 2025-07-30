module COSIDetectorsMakieExt

    using COSIDetectors
    import Makie

    import Dates
    import FileIO
    import Format

    function COSIDetectors.add_logo!(; fontsize = 15, textcolor = :black, logofile = COSIDetectors.COSILogo)

        fig = Makie.current_figure()
        ax = Makie.current_axis()
        
        figwidth, figheight = fig.scene.viewport[].widths
        axleft, axbot = ax.scene.viewport[].origin
        axright, axtop = ax.scene.viewport[].origin .+ ax.scene.viewport[].widths

        # Optimized for 13.5pt 
        refsize = 13.5

        # modify size using fontsize
        font_scale = fontsize/refsize * 0.022

        logo = FileIO.load(logofile)
        logowidth, logoheight = size(logo) .* font_scale
        legend_suffix = " COSI ⋅ " * 
            Format.format("{:02d}-{:04d}", Dates.month(Dates.today()), Dates.year(Dates.today()))


        img = Makie.image!(fig.scene, Makie.rot180(logo))
        Makie.scale!(img, font_scale, font_scale)
        Makie.translate!(img, (axright + fontsize * 0.2, axtop - logoheight))

        Makie.text!(fig.scene, legend_suffix, 
            position = ((axright + fontsize * 0.04), (axtop - logoheight)), 
            color = textcolor, fontsize = fontsize, font = :regular, rotation = 1.5π
        )
        fig
    end
end

