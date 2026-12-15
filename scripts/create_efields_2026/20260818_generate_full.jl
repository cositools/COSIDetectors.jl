# Change from 20260818: Update to SolidStateDetectors v0.11 for proper temperature handling
import Pkg; Pkg.activate("/volumes/mobius/users/felix/Simulation/GeD_Simulations")

using COSIDetectors
using SolidStateDetectors
using Unitful
using Printf
using YAML
using ProgressMeter

using LegendHDF5IO
using CUDA
device_array_type = CuArray


# overwrite output name to fix digits of values
COSIDetectors.output_name(c::COSISMEXDetector) = replace(join((
    c.name, 
    Printf.format(Printf.Format("%.3f"), c.det_height),
    round(typeof(1u"V"),c.Vop),
    Printf.format(Printf.Format("%.2f"), ustrip(u"cm^-3", c.impurity)/1e9) * "e9", 
    Printf.format(Printf.Format("%.1f"), c.Temp)
    ),"_"), " " => "")


for c in (
#     COSISMEXDetector("Q2L3_HP52358-1", 650u"V",  850u"V", 15.686u"mm", 89.6u"K"),
#     COSISMEXDetector("Q1L0_HP52542-1", 400u"V",  800u"V", 15.806u"mm", 90.7u"K"),
#     COSISMEXDetector("Q1L1_HP52358-3", 600u"V", 1000u"V", 15.616u"mm", 90.6u"K"),
#     COSISMEXDetector("Q1L2_HP52434-1", 750u"V", 1150u"V", 15.634u"mm", 90.4u"K"),
#     COSISMEXDetector("Q1L3_HP52406-1", 700u"V", 1000u"V", 15.859u"mm", 90.1u"K"),
#     COSISMEXDetector("Q2L0_HP52542-2", 400u"V",  800u"V", 16.016u"mm", 90.6u"K"),
#     COSISMEXDetector("Q2L1_HP52407-3", 300u"V",  700u"V", 15.885u"mm", 90.4u"K"),
#     COSISMEXDetector("Q2L2_HP52379-1", 300u"V",  700u"V", 15.449u"mm", 90.1u"K"),
#     COSISMEXDetector("Q2L3_HP52358-1", 650u"V",  850u"V", 15.686u"mm", 89.6u"K"),
#     COSISMEXDetector("Q3L0_HP52434-2", 600u"V", 1000u"V", 15.977u"mm", 88.6u"K"),
#     COSISMEXDetector("Q3L1_HP52361-1", 400u"V",  800u"V", 15.473u"mm", 88.5u"K"),
#     COSISMEXDetector("Q3L2_61618-FM3", 400u"V",  750u"V", 15.283u"mm", 88.3u"K"),
#     COSISMEXDetector("Q3L3_HP52406-3", 600u"V",  850u"V", 15.820u"mm", 88.1u"K")    
#     COSISMEXDetector("Q3L1_HP52361-1", 400u"V",  700u"V", 15.473u"mm", 88.5u"K"),
#     COSISMEXDetector("Q3L1_HP52361-1", 400u"V",  600u"V", 15.473u"mm", 88.5u"K"),
    COSISMEXDetector("Q0L2_HP52432-1", 300u"V", 500u"V", 15.760u"mm", 88.4u"K"),
)


cd = create_config_dict(c)

# definitions
det_name = output_name(c)
println(det_name)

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
    Dh = 279u"cm^2/s"  #Dh = 310u"cm^2/s"
);

# read in the congiguration file
T = Float32
sim = Simulation{T}(create_config_dict(c));
det = sim.detector;

@show create_config_dict(c)["detectors"][1]["semiconductor"]["impurity_density"]["value"]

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
    if device_array_type == CuArray; CUDA.reclaim() end
    !isdir(det_name) && @assert "Directory $(det_name) does not exist"
    ssd_write(det_name*'/'*det_name*"_efields.h5", sim)
    sim
end

# Check for deplesion
@assert is_depleted(sim.point_types)

# Calculate the electric field
calculate_electric_field!(sim)

# Calculate weighting potential

# check if simulation already run:
if isfile(det_name*'/'*det_name*".h5")
    sim = ssd_read(det_name*'/'*det_name*".h5", Simulation)
#run if not:
else
    # check if the weighting potentials have already been calculated for another detector
    r = Regex("^" .* replace(det_name,
        r"^lbl_([a-zA-Z0-9-]+)" => "([a-zA-Z0-9-_]+)",
        r"^dummy" => "([a-zA-Z0-9-_]+)",
        "$(Int(ustrip(u"V", c.Vop)))V" => "\\d+V", # any bias voltage 
        string(round(ustrip(u"cm^-3", c.impurity), sigdigits = 3)) => "\\d.\\d{1,2}e\\d{1,2}" # any impurity density
    ) .* "\$")
    existing = filter!(!isnothing, map(d -> match(r,d), readdir()))
    existing = map(d -> d.match, existing)
    filter!(d -> d != det_name, existing)
    filter!(existing_det_name -> isfile(existing_det_name*'/'*existing_det_name*".h5"), existing)
    if length(existing) > 0
        # don't use the one we're trying to create
        existing_det_name = first(existing)
        sim_existing = ssd_read(existing_det_name*'/'*existing_det_name*".h5", Simulation)
        sim.weighting_potentials = sim_existing.weighting_potentials
    else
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
    end
    !isdir(det_name) && @assert "Directory $(det_name) does not exist"
    ssd_write(det_name*'/'*det_name*".h5", sim)
end
end