module COSIDetectorsSolidStateDetectorsExt

    using COSIDetectors
    using COSIDetectors: GUARD_RING_RADIUS, GUARD_RING_WIDTH, STRIP_PITCH, MAX_STRIP_LENGTH, EDGE_STRIP_LENGTHS

    using SolidStateDetectors
    using OrderedCollections
    using Unitful
    using UnitfulParsableString


    function COSIDetectors.create_config_dict(c::COSISMEXDetector; dicttype = OrderedDict{String,Any})::dicttype

        strip_pitch = STRIP_PITCH # Strip pitch
        strip_width = strip_pitch*(7.)/(8.)
        gap_width = strip_pitch/(8.)
        n_strips = 64
        strip_thickness = 0.01u"mm" # Strip thickness
        #Note the exact thickness is not critical since this is just setting the surface voltage. 
        #Too thin will make the difference geometry function fail. -SEB

        max_strip_length = MAX_STRIP_LENGTH # Longest strip length
        guard_width = GUARD_RING_WIDTH

        #define the guard ring geometry (box - cylinder)
        gr_width = max_strip_length+2*gap_width
        gr_radius = GUARD_RING_RADIUS

        #define the germanium semiconductor geometry (box - cylinder)
        ge_width = gr_width+2*guard_width
        ge_radius = gr_radius+guard_width

        #define the individual strip lengths
        strip_length = fill(max_strip_length, n_strips) # Create array
        for (i,L) in enumerate(EDGE_STRIP_LENGTHS)
            strip_length[end+1-i] = strip_length[i] = L 
        end

        x = y = 0.5*(n_strips*strip_width + (n_strips+1)*gap_width +2*guard_width) # Detector half x
        z = c.det_height/2  # Detector half z
       
        # Calculate each strip position 
        strip_center = collect(range((-1.)*(0.5*n_strips-0.5)*strip_pitch,(0.5*n_strips-0.5)*strip_pitch,n_strips))
        gap_center = collect(range((-1.)*(0.5*n_strips-1)*strip_pitch,(0.5*n_strips-1)*strip_pitch,n_strips-1))
        
        config = dicttype()
        config["name"] = c.name
        config["units"] = dicttype(
            "length"      => "mm",
            "angle"       => "deg",
            "potential"   => "V",
            "temperature" => "K"
        )
        config["grid"] = dicttype(
            "coordinates" => "cartesian",
            "axes" => dicttype(
                "x" => dicttype(
                    "from" =>  -120,
                    "to" => 120,
                    "boundaries" => "infinite"
                ),
                "y" => dicttype(
                    "from" =>  -120,
                    "to" => 120,
                    "boundaries" => "infinite"
                ),
                "z" => dicttype(
                    "from" =>  -30,
                    "to" => 30,
                    "boundaries" => "infinite"
                )
            )
        )
        config["medium"] = "vacuum"
        config["detectors"] = [
            dicttype(
                "semiconductor" => dicttype(
                    "material" => "HPGe",
                    "temperature" => string(c.Temp),
                    "impurity_density" => dicttype(
                        "name" => "constant",
                        "value" => string(-c.impurity)
                    ),
                    "charge_drift_model" => dicttype(
                        "include" => joinpath(dirname(pathof(SolidStateDetectors)), "..", "examples", "example_config_files", "ADLChargeDriftModel", "drift_velocity_config.yaml")
                    ),
                    "geometry" => dicttype(
                        "intersection" => [
                            dicttype(
                                "box" => dicttype(
                                    "widths" => string.([ge_width, ge_width, 2*z])
                                )
                            ),
                            dicttype(
                                "tube" => dicttype(
                                    "r" => string(ge_radius),
                                    "h" => string(2*z)
                                )
                            )
                        ]
                    )
                ),
                "contacts" => vcat(
                    # AC strips
                    [
                        dicttype(
                            "material" => "HPGe",
                            "id" => i,
                            "potential" => string(c.Vop),
                            "geometry" => dicttype(
                                "box" => dicttype(
                                    "widths" => string.([strip_length[i], strip_width, strip_thickness]),
                                    "origin" => string.([zero(strip_width), strip_center[i], z+0.5*strip_thickness])
                                )
                            )
                        )
                        for i in 1:n_strips
                        
                    ],
                    # DC strips
                    [
                        dicttype(
                            "material" => "HPGe",
                            "id" => i+n_strips,
                            "potential" => "0V",
                            "geometry" => dicttype(
                                "box" => dicttype(
                                    "widths" => string.([strip_width, strip_length[i], strip_thickness]),
                                    "origin" => string.([strip_center[i], zero(strip_width), -(z+0.5*strip_thickness)])
                                 )
                            )
                        )
                        for i in 1:n_strips
                    ],
                    # guard rings
                    [
                        dicttype(
                            "material" => "HPGe",
                            "id" => 2*n_strips+i,
                            "potential" => string(c.Vop * (i == 1)),
                            "geometry" => dicttype(
                                "translate" => dicttype(
                                    "z" => string((z + 0.5*strip_thickness) * (i == 1 ? 1 : -1)),
                                    "difference" => [
                                        dicttype(
                                            "intersection" => [
                                                dicttype(
                                                    "box" => dicttype(
                                                        "widths" => string.([ge_width, ge_width, strip_thickness])
                                                    )
                                                ),
                                                dicttype(
                                                    "tube" => dicttype(
                                                        "r" => string(ge_radius),
                                                        "h" => string(strip_thickness)
                                                    )
                                                )
                                            ]
                                        ),
                                        dicttype(
                                            "intersection" => [
                                                dicttype(
                                                    "box" => dicttype(
                                                        "widths" => string.([gr_width, gr_width, 1.1*strip_thickness])
                                                    )
                                                ),
                                                dicttype(
                                                    "tube" => dicttype(
                                                        "r" => string(gr_radius),
                                                        "h" => string(1.1*strip_thickness)
                                                    )
                                                )
                                            ]
                                        )
                                    ]
                                )
                            )
                        )
                        for i in 1:2
                    ]
                )
            )
        ]
        
        # evaluate all include commands
        SolidStateDetectors.scan_and_merge_included_json_files!(config, "")
        
        return config
    end

end