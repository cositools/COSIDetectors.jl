module COSIDetectors

    using Unitful

    export COSISMEXDetector
    export estimate_impurity_density
    export output_name

    function create_config_dict end
    export create_config_dict

    function add_logo! end
    export add_logo!

    include("utils.jl")
    include("COSISMEXDetectors.jl")

end
