module COSIDetectors

    using Unitful

    export COSISMEXDetector
    export estimate_impurity_density
    export output_name

    function create_config_file end
    export create_config_file

    include("utils.jl")
    include("COSISMEXDetectors.jl")

end
