# # Simulating COSI Detectors

# `COSIDetectors.jl` provides an easy-to-use interface to simulate COSI detectors with `SolidStateDetectors.jl`. 

using COSIDetectors

# In order to define a COSI SMEX detector, the user needs to define a name, the depletion voltage, the bias voltage, the detector thickness and the operating temperature.
# The values can be passed with units using the package `Unitful.jl`:

using Unitful
cosismex = COSISMEXDetector(
    ## detector name
    "lbl_HP52358-1",
    ## detector deplation voltage
    650u"V",
    ## detector bias voltage
    850u"V",
    ## detector height
    15.67u"mm",
    ## detector temperature
    83u"K"
    ## optionally pass the impurity density as additional last argument,
    ## if nothing is given: calculated automatically
)

# `COSIDetectors.jl` also provides plot recipes to display the strip geometry defined in the package:

using Plots
plot(cosismex)
#jl savefig("cosismex.pdf") # hide
#md savefig("cosismex.pdf") # hide
#md savefig("cosismex.svg"); nothing # hide
#md # [![cosismex](cosismex.svg)](cosismex.pdf) 

# `COSIDetectors.jl` also provides an interface to `SolidStateDetectors.jl` by creating config files from the information provided in `COSISmexDetector`:

using SolidStateDetectors
config_dict = create_config_dict(cosismex)
sim = Simulation{Float32}(config_dict)
plot(sim.detector, show_semiconductor = true, st = :samplesurface, n_samples = 40, markersize = 2, 
    xunit = u"mm", yunit = u"mm", zunit = u"mm", legend = false, fmt = :png)
xlims!(-45,45); ylims!(-45,45); zlims!(-45,45)
#jl savefig("cosismex3D.pdf") # hide
#md savefig("cosismex3D.pdf") # hide
#md savefig("cosismex3D.svg"); nothing # hide
#md # [![cosismex3D](cosismex3D.svg)](cosismex3D.pdf) 

