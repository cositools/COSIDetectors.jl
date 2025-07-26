# # Simulating COSI Detectors

# `COSIDetectors.jl` provides an easy-to-use interface to simulate COSI detectors with `SolidStateDetectors.jl`. 

using COSIDetectors

# In order to define a COSI SMEX detector, the user needs to define a name, the depletion voltage, the bias voltage, the detector thickness and the operating temperature.
# The values can be passed with units using the package `Unitful.jl`:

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

# `COSIDetectors.jl` also provides plot recipes to display the strip geometry defined in the package:

using Plots
plot(cosismex)
#jl savefig("cosismex.pdf") # hide
#md savefig("cosismex.pdf") # hide
#md savefig("cosismex.svg"); nothing # hide
#md # [![cosismex](cosismex.svg)](cosismex.pdf) 