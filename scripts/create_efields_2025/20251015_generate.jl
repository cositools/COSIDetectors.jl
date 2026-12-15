using COSIDetectors
using SolidStateDetectors
using ProgressMeter
using Unitful
using YAML

using LegendHDF5IO
using CUDA
device_array_type = CuArray

c = COSISMEXDetector(
    # detector name
    "lbl_HP52216-1",
    # detector depletion voltage
    350u"V",
    # detector bias voltage
    700u"V",
    # detector height
    15.4u"mm",
    # detector temperature
    83u"K"
    # optionally pass the impurity density as additional last argument,
    # if nothing is given: calculated automatically
)

cd = create_config_dict(c)

# definitions
det_name = output_name(c)

# update 20251015: create directory on metis and symlink it
metis_dir = joinpath("/volumes/metis/COSI/SMEX/simulations", det_name)
!isdir(metis_dir) && mkdir(metis_dir)
!islink(det_name) && symlink(metis_dir, det_name)

!isdir(det_name) && @assert "Directory $(det_name) does not exist"
YAML.write_file(joinpath(det_name, det_name * ".yaml"), cd)

# plot(c)

SolidStateDetectors.material_properties[:HPGe] = (
    E_ionisation = 2.95u"eV",
    f_fano = 0.129, # https://doi.org/10.1103/PhysRev.163.238
    ϵ_r = 16.0,
    ρ = 5.323u"g*cm^-3",
    name = "High Purity Germanium",
    ml = 1.64,
    mt = 0.0819,
    De = 239u"cm^2/s", #De = 250u"cm^2/s",
    Dh = 279u"cm^2/s" # Dh = 310u"cm^2/s"
);

# read in the congiguration file
T = Float32
sim = Simulation{T}(create_config_dict(c));
det = sim.detector;

@show create_config_dict(c)["detectors"][1]["semiconductor"]["impurity_density"]["value"]

hZ = det.contacts[6 + 1].geometry.origin.z*1000
hX = det.contacts[64].geometry.origin.y*1000
println(hZ)
println(hX)

#This cell calculates the electric potential
!isdir(det_name) && @assert "Directory $(det_name) does not exist"
sim = if isfile(det_name*'/'*det_name*"_efields.h5")
    ssd_read(det_name*'/'*det_name*"_efields.h5", Simulation)
#run if not: 
else
    @time begin
        calculate_electric_potential!(
                   sim,
                   device_array_type= device_array_type,
                   convergence_limit = 1e-8,
                   refinement_limits = [0.1, 0.01],
                   depletion_handling = true,
                   # min_tick_distance = 0.025u"mm", # FH: avoid extremely fine grids
               )
    end
    CUDA.reclaim()
    !isdir(det_name) && @assert "Directory $(det_name) does not exist"
    ssd_write(det_name*'/'*det_name*"_efields.h5", sim)
    sim
end

# Check for deplesion
@assert is_depleted(sim.point_types)

# Calculate the electric field
calculate_electric_field!(sim)

# calculate weighting potential
# check if simulation already run:
if isfile(det_name*'/'*det_name*".h5")
    sim = ssd_read(det_name*'/'*det_name*".h5", Simulation)
#run if not:
else
    begin
        @showprogress for contact in sim.detector.contacts[vcat(31:35, (31:35) .+ 64)]
            calculate_weighting_potential!(
                sim,
                refinement_limits = [0.1,0.05],
                contact.id,
                device_array_type = device_array_type,
                verbose = false
                # verbose = true,
                # use_nthreads=30
            )
            CUDA.reclaim()
        end
        !isdir(det_name) && @assert "Directory $(det_name) does not exist"
        ssd_write(det_name*'/'*det_name*"_quick.h5", sim)
        
        @showprogress for contact in sim.detector.contacts
            calculate_weighting_potential!(
                sim,
                refinement_limits = [0.1,0.05],
                contact.id,
                device_array_type = device_array_type,
                verbose = false
                # verbose = true,
                # use_nthreads=30
            )
            CUDA.reclaim()
        end
        !isdir(det_name) && @assert "Directory $(det_name) does not exist"
        ssd_write(det_name*'/'*det_name*".h5", sim)
    end
end 
