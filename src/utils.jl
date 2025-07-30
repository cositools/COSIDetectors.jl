estimate_impurity_density(d::Unitful.Length, Vdep::Unitful.Voltage) = uconvert(u"cm^-3", 2 * Unitful.ϵ0 * 16.0 * Vdep / (Unitful.q * d^2))

const COSILogo = joinpath(@__DIR__, "logo", "COSI_logo.png")