# This file is a part of COSIDetectors.jl, licensed under the MIT License (MIT).

const STRIP_PITCH = 1.162u"mm"
const GUARD_RING_WIDTH = 2.0u"mm"
const GUARD_RING_RADIUS = 47.00u"mm"
const MAX_STRIP_LENGTH = 74.21u"mm"
const EDGE_STRIP_LENGTHS = (57.89u"mm", 60.76u"mm", 63.41u"mm", 65.87u"mm", 68.16u"mm", 70.30u"mm", 72.30u"mm")


struct COSISMEXDetector{T <: AbstractFloat}
    name::String
    Vdep::Unitful.Voltage{T}
    Vop::Unitful.Voltage{T}
    det_height::Unitful.Length{T}
    Temp::Unitful.Temperature{T}
    impurity::Unitful.Quantity{T, Unitful.𝐋^-3}
    COSISMEXDetector{T}(name::AbstractString, Vdep::Unitful.Voltage, Vop::Unitful.Voltage, det_height::Unitful.Length, Temp::Unitful.Temperature, impurity::Unitful.Quantity{<:Any, Unitful.𝐋^-3} = estimate_impurity_density(det_height, Vdep)) where {T} = new{T}(name, Vdep, Vop, det_height, Temp, impurity)
end

function COSISMEXDetector(
        name::AbstractString, 
        Vdep::Unitful.Voltage{T1}, 
        Vop::Unitful.Voltage{T2}, 
        det_height::Unitful.Length{T3},
        Temp::Unitful.Temperature{T4}, 
        impurity::Unitful.Quantity{T5, Unitful.𝐋^-3} = estimate_impurity_density(det_height, Vdep)
    ) where {T1,T2,T3,T4,T5}
    
    T = float(promote_type(T1, T2, T3, T4, T5))
    COSISMEXDetector{T}(name, T(Vdep), T(Vop), T(det_height), T(Temp), T(impurity))
end

output_name(c::COSISMEXDetector) = replace(join((
    c.name, 
    string(c.det_height), 
    round(typeof(1u"V"),c.Vop), 
    round(ustrip(u"cm^-3", c.impurity), sigdigits = 3), 
    string(round(typeof(1u"K"), c.Temp))
    ),"_"), " " => "")

function Base.print(io::IO, c::COSISMEXDetector)
    println(io, "╭─────────────────────────────╮ ┬ HV: $(string(c.Vop))")
    println(io, "│        $(rpad(c.name, 21))│ │")
    println(io, "│       $(rpad("N = " * string(round(u"cm^-3", c.impurity, sigdigits = 3)), 22))│ │ d = $(string(c.det_height))")
    println(io, "│         $(rpad("T = " * string(c.Temp), 20))│ │")
    println(io, "╰─────────────────────────────╯ ┴ LV: $(string(zero(c.Vop)))")
end

function Base.show(io::IO, c::COSISMEXDetector)
    print(io, c)
end

function Base.show(io::IO, ::MIME"text/plain", c::COSISMEXDetector)
    show(io, c)
end
