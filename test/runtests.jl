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

@testset "Shaper filter coefficients" begin
    # Test if fast shaper coefficients change
    fast_shaper = @test_nowarn COSIDetectors.fast_shaper_filter(1u"ns")
    @test fast_shaper.a.coeffs ≈ [-0.9192412547500339, 2.8359022696072236, -2.9166299698660314, 1.0]
    @test fast_shaper.b.coeffs ≈ [-0.004986138301456094, -0.004986138301456094, 0.004986138301456094, 0.004986138301456094]

    # Test if slow shaper coefficients change
    slow_shaper = @test_nowarn COSIDetectors.slow_shaper_filter(1u"ns")
    @test slow_shaper.a.coeffs ≈ [-0.993295957568531, 4.973163797391114, -9.959715613987937, 9.97312366604766, -4.993275891882296, 1.0]
    @test slow_shaper.b.coeffs ≈ [-9.67916371477528e-12, -2.903749114432584e-11, -1.935832742955056e-11, 1.935832742955056e-11, 2.903749114432584e-11, 9.67916371477528e-12]
end

@testset "Plotting" begin 
    @test_nowarn plot(cosismex)
end

@testset "SolidStateDetectors" begin
    config_dict = @test_nowarn create_config_dict(cosismex)
    sim = @test_nowarn Simulation{Float32}(config_dict)
    @test_nowarn calculate_electric_potential!(sim, refinement_limits = Float64[], max_n_iterations = 1, n_iterations_between_checks = 1)
end