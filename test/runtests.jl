# This file is a part of COSIDetectors.jl, licensed under the MIT License (MIT).

using Test
using COSIDetectors
using Unitful

# load all extensions
using SolidStateDetectors 
using Plots

cosismex = @test_nowarn COSISMEXDetector(
    # detector name
    "lbl_HP52400-1",
    # detector deplation voltage
    300u"V",
    # detector bias voltage
    600u"V",
    # detector height
    15.0u"mm",
    # detector temperature
    83u"K"
    # optionally pass the impurity density as additional last argument,
    # if nothing is given: calculated automatically
)

@testset "COSISMEXDetector" begin 
    @test cosismex.name == "lbl_HP52400-1"
    @test cosismex.Vdep == 300u"V"
    @test cosismex.Vop == 600u"V"
    @test cosismex.det_height == 15.0u"mm"
    @test cosismex.Temp == 83u"K"
    Base.show(cosismex)
end

@testset "Plotting" begin 
    @test_nowarn plot(cosismex)
end

@testset "SolidStateDetectors" begin
    config_dict = @test_nowarn create_config_dict(cosismex)
    sim = @test_nowarn Simulation{Float32}(config_dict)
    @test_nowarn calculate_electric_potential!(sim, refinement_limits = Float64[], max_n_iterations = 1, n_iterations_between_checks = 1)
end