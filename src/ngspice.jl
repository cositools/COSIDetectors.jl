# This file is a part of COSIDetectors.jl, licensed under the MIT License (MIT).

import DelimitedFiles
import DSP
import GenericSchur # to create the filters using BigFloat
import OrderedCollections
import Unitful

using Unitful: @u_str

# export this to a function that takes dt ?
function fast_shaper_filter(dt::Unitful.Time = 1u"ns")
    fast_num = BigFloat[2.079785407725322e+16, 0.0]
    fast_den = BigFloat[1.0, 84205806.1938149, 2.70681858934226e+15, 3.23732093306659e+22]
    return DSP.PolynomialRatio{:z,Float64}(DSP.bilinear(DSP.PolynomialRatio{:s}(fast_num, fast_den), inv(Unitful.ustrip(u"s", dt))))
    # using ControlSystems
    # fast_Hd = c2d(tf(fast_num, fast_den), ustrip(u"s", dt), :tustin).matrix[1]
    # fast_filt_old = PolynomialRatio{:z,Float64}(reverse(fast_Hd.num.coeffs), reverse(fast_Hd.den.coeffs))
    # @assert fast_filt_old.a ≈ fast_filt.a && fast_filt_old.b ≈ fast_filt
end
   
function slow_shaper_filter(dt::Unitful.Time = 1u"ns")
    slow_num = BigFloat[1.5538826304640864e26, 0.0]
    slow_den = BigFloat[1.0, 6.72661570516333e6, 2.0116802898676e13, 3.29137116394819e19, 2.91100975233975e25, 1.1029932849034e31]
    return DSP.PolynomialRatio{:z,Float64}(DSP.bilinear(DSP.PolynomialRatio{:s}(slow_num, slow_den), inv(ustrip(u"s", dt))))
    # using ControlSystems
    # slow_Hd = c2d(tf(slow_num, slow_den), ustrip(u"s", dt), :tustin).matrix[1]
    # slow_filt_old = PolynomialRatio{:z,Float64}(reverse(slow_Hd.num.coeffs), reverse(slow_Hd.den.coeffs))
    # @assert slow_filt_old.a ≈ slow_filt.a && slow_filt_old.b ≈ slow_filt.b
end

function simpson(y::Vector{T}, x::AbstractRange) where {T}
    @assert length(x) == length(y)  || throw(ArgumentError("`x` and `y` length must be equal"))
    n = length(y)-1
    h = x.step
    s = sum(view(y,1:2:n-1) .+ 4*view(y,2:2:n) .+ view(y,3:2:n+1))
    return T(h/3 * s)
end

function make_gaussian_current_pulse(charge, center, start, stop, dt = 0.1e-9, sigma = 1e-9)
    time = range(start, stop, step = dt)
    gauss = exp.(-0.5 .* ((time .- center) .^ 2) ./ (sigma ^ 2))
    integral = simpson(gauss,time)
    gauss *= charge/integral
    return gauss, time
end

function gradient(charge::Vector{T}, time::AbstractVector{TT}) where {T,TT}
    current = similar(charge ./ oneunit(TT))
    for i in eachindex(current)
        current[i] = (charge[min(i+1,end)] - charge[max(i-1,1)]) ./ (time[min(i+1,end)] - time[max(i-1,1)])
    end
    current
end

function get_timing(x::AbstractVector{TX}, y::AbstractVector{TY}; peak_detect=true, threshold::TY=0.01*oneunit(TY)) where {TX,TY}
    idx = findfirst(y .> threshold)
    return if isnothing(idx) || idx == 1 # if never or always above threshold
        NaN * oneunit(TX)
    elseif !peak_detect
        (x[idx-1] + (x[idx] - x[idx-1]) * threshold / (y[idx] - y[idx-1]))
    else
        d = diff(y)[idx:end]
        idy = findfirst(d .< zero(eltype(d))) 
        
        # If it keeps on rising until the end: return the last time step
        # (or should this be NaN to indicate that the maximum is not reached within the given time window ?)
        isnothing(idy) && return x[end]

        # If if falls right after reaching the threshold: return the time stamp when passing the threshold
        idy == 1 && return x[idx]

        # Otherwise interpolate to determine the timing
        # NOTE: This result will determine the timing dt/2 too early to produce the exact same timing
        #       as the python software in multichannel_asic_sim.py
        x[idx+idy-2] - d[idy-1] * (x[idx+idy-1] - x[idx+idy-2])/(d[idy] - d[idy-1])
    end
end

function get_maximum(y::AbstractVector{TY}; peak_detect=true, threshold::TY=0.01*oneunit(TY)) where {TY}
    idx = findfirst(y .> threshold)
    return if isnothing(idx)
        NaN * oneunit(TY)
    elseif !peak_detect
        y[idx]
    else
        maximum(view(y, idx:length(y)))
    end
end

function calculate_tac(res::AbstractDict, n_strips::Int = 5; peak_detect::Bool = true, threshold = 0.01, polarity = 1)
    time_bins = res["time"]
    return [last(time_bins) - get_timing(time_bins, res["fast_out$(i)"]*polarity; peak_detect, threshold) for i in 0:n_strips-1]
end

function calculate_keV(res::AbstractDict, n_strips::Int = 5; peak_detect::Bool = true, threshold = 0.005, polarity = 1)
    return [get_maximum(res["slow_out$(i)"]*polarity; peak_detect, threshold) for i in 0:n_strips - 1]
end


# const INPUT_NETLIST = """
# * multi_asic_channel
# XC0 input0 fast_out0 slow_out0 preamp_out0 channel
# AI0 %i([input0]) src0
# .model src0 filesource(file="current0.pwl" amploffset=[0] amplscale=[1])

# XC1 input1 fast_out1 slow_out1 preamp_out1 channel
# AI1 %i([input1]) src1
# .model src1 filesource(file="current1.pwl" amploffset=[0] amplscale=[1])

# XC2 input2 fast_out2 slow_out2 preamp_out2 channel
# AI2 %i([input2]) src2
# .model src2 filesource(file="current2.pwl" amploffset=[0] amplscale=[1])

# XC3 input3 fast_out3 slow_out3 preamp_out3 channel
# AI3 %i([input3]) src3
# .model src3 filesource(file="current3.pwl" amploffset=[0] amplscale=[1])

# XC4 input4 fast_out4 slow_out4 preamp_out4 channel
# AI4 %i([input4]) src4
# .model src4 filesource(file="current4.pwl" amploffset=[0] amplscale=[1])
# """


const CIRCUIT_NETLIST = """
.subckt channel input fast_out slow_out preamp_out
XP1 input preamp_out PREAMP
XFS preamp_out fast_out FAST_SHAPER
RL1 fast_out 0 10k
XSS preamp_out slow_out SLOW_SHAPER
RL2 slow_out 0 10k
.ends
"""

const PREAMP_NETLIST = """
.subckt PREAMP input output
E1 N003 0 0 input 35000
C4 output input 0.3p
R4 N004 N003 1
C5 N004 0 5.305u
E3 output 0 N004 0 1
* R3 output input 1G
R5 output 0 1k
.ends
"""

const FAST_SHAPER_NETLIST = """
.subckt FAST_SHAPER input output
a1 input nnn asic_fast_shaper 
.model asic_fast_shaper s_xfer(num_coeff=[1 0] den_coeff=[1 84205806.1938149 2.70681858934226e+15 3.23732093306659e+22])
a2 nnn output gain_block_fast
.model gain_block_fast gain(gain=2.079785407725322e+16)
RL output 0 10k
.ends
"""

const SLOW_SHAPER_NETLIST = """
.subckt SLOW_SHAPER input output
a1 input nnn asic_slow_2us_shaper 
.model asic_slow_2us_shaper s_xfer(num_coeff=[1 0] den_coeff=[1 6726615.70516333 20116802898676.0 3.29137116394819e+19 2.91100975233975e+25 1.1029932849034e+31])
a2 nnn output gain_block_slow
.model gain_block_slow gain(gain=1.5538826304640864e+26)
RL output 0 10k
.ends
"""

# # write to file
# OUTPUT_NETLIST = """
# .control
#     run
#     set wr_singlescale
#     set wr_vecnames
#     wrdata wrfile.dat slow_out0 fast_out0 slow_out1 fast_out1 slow_out2 fast_out2 slow_out3 fast_out3 slow_out4 fast_out4
# .endc

# .end
# """

# print to stdout
const OUTPUT_NETLIST = """
.control
    run
    set width = 1000
    set numdgt = 9
    set wr_singlescale
    set nobreak
    set nopage
    print slow_out0 fast_out0 slow_out1 fast_out1 slow_out2 fast_out2 slow_out3 fast_out3 slow_out4 fast_out4
.endc
"""


function apply_electronics(data::Matrix{<:Unitful.Charge}, s::Int;
        show_ngspice_warnings = false, write_to_file = false, dt = 1u"ns", strip_capacitance = "15p")
    
    netlist = join((
        "* multi_asic_channel",

        # Define input
        (
            begin
                inp = 2*i+s+1
                pad = 100
                charge = data[vcat(fill(1,pad), 1:end, fill(end,pad)),inp]
                time = range(zero(dt), length = length(charge), step = dt)
                current = gradient(charge, time) 
                if write_to_file
                    # write to file and make sure ngspice reads is as input
                    DelimitedFiles.writedlm("current$(i).pwl", hcat(Unitful.ustrip.(u"s", time), Unitful.ustrip.(u"A", current)), ' ')
                    """
                    XC$(i) input$(i) fast_out$(i) slow_out$(i) preamp_out$(i) channel
                    AI$(i) %i([input$(i)]) src$(i)
                    .model src$(i) filesource(file="current$(i).pwl" amploffset=[0] amplscale=[1])
                    """
                else
                    # instead of writing this to a file -> pass it directly to ngspice using an IOBuffer
                    """
                    XC$(i) input$(i) fast_out$(i) slow_out$(i) preamp_out$(i) channel
                    AI$(i) %i(input$(i)) src$(i)
                    .model src$(i) pwlts(x_array=[$(join(float.(Unitful.ustrip.(u"s", time)), " "))] y_array=[$(join(float.(Unitful.ustrip.(u"A", current)), " "))])
                    """
                end
            end 
            for i in 0:4
        )..., 

        # Define capacitances between the strips
        (
            "C$(i)$(i+1) input$(i) input$(i+1) $(strip_capacitance)"
            for i in 0:3
        )...,

        # Define the circuit
        CIRCUIT_NETLIST,
        PREAMP_NETLIST,
        FAST_SHAPER_NETLIST,
        SLOW_SHAPER_NETLIST,
        ".tran 2n 4u",

        # Print output to console
        OUTPUT_NETLIST,
        ".end"

    ), "\n")

    # Run ngspice and print output to stdout, to be collected by this
    ngspice_warnings = IOBuffer()
    raw_output = try 
        read(pipeline(`ngspice -b`, stdin = IOBuffer(netlist), stderr = ngspice_warnings), String)
    catch e
        write(stderr, take!(ngspice_warnings))
        rethrow(e)
    end
    show_ngspice_warnings && write(stderr, String(take!(ngspice_warnings)))

    # Filter only the lines that look like actual data (start with index)
    data_lines = split(raw_output, '\n')
    filter!(line -> startswith(line, r"^\s*\d"), data_lines)

    # Parse each line into a tuple of Float64
    sim_data = Matrix{Float64}(undef, length(data_lines), 11)
    for i in eachindex(data_lines)
        sim_data[i,:] .= parse.(Float64, view(split(strip(data_lines[i])),2:12))
    end

    # Store the results in a dictionary
    results = OrderedCollections.OrderedDict{String, Vector{Float64}}(
        "time" => sim_data[:,1],
        ("slow_out$(i)" => sim_data[:,2*i+2] for i in 0:4)...,
        ("fast_out$(i)" => sim_data[:,2*i+3] for i in 0:4)...
    )
end