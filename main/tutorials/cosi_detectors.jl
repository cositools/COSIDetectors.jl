using COSIDetectors

using Unitful
cosismex = COSISMEXDetector(
    # detector name
    "lbl_HP52358-1",
    # detector deplation voltage
    650u"V",
    # detector bias voltage
    850u"V",
    # detector height
    15.67u"mm",
    # detector temperature
    83u"K"
    # optionally pass the impurity density as additional last argument,
    # if nothing is given: calculated automatically
)

using Plots
plot(cosismex)
savefig("cosismex.pdf") # hide

using SolidStateDetectors
config_dict = create_config_dict(cosismex)
sim = Simulation{Float32}(config_dict)
plot(sim.detector, show_semiconductor = true, st = :samplesurface, n_samples = 40, markersize = 2,
    xunit = u"mm", yunit = u"mm", zunit = u"mm", legend = false, fmt = :png)
xlims!(-45,45); ylims!(-45,45); zlims!(-45,45)
savefig("cosismex3D.pdf") # hide
