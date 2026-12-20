# Use
#
# DOCUMENTER_DEBUG=true GKSwstype=100 julia --color=yes make.jl local [linkcheck] [fixdoctests]
#
# for local builds.

using Pkg
using Documenter
using Literate
using Plots
using COSIDetectors

function fix_literate_output(content)
    content = replace(content, "EditURL = \"@__REPO_ROOT_URL__/\"" => "")
    return content
end

gen_content_dir = joinpath(@__DIR__, "src", "tutorials")
for tut_lit_fn in filter(fn -> endswith(fn, "_lit.jl"), readdir(gen_content_dir))
    lit_src_fn = joinpath(gen_content_dir, tut_lit_fn)
    tut_basename = tut_lit_fn[1:end-7] # remove "_lit.jl"
    Literate.markdown(lit_src_fn, gen_content_dir, name = tut_basename, documenter = true, credit = true, postprocess = fix_literate_output)
    Literate.notebook(lit_src_fn, gen_content_dir, execute = false, name = tut_basename, documenter = true, credit = true)
    Literate.script(lit_src_fn, gen_content_dir, keep_comments = false, name = tut_basename, documenter = true, credit = false)
end


makedocs(
    sitename = "COSIDetectors.jl",
    modules = [COSIDetectors],
    pages = [
        "Home" => "index.md",
        "Tutorials" => [
            "tutorials/cosi_detectors.md"
        ],
        "API" => "api.md",
        "LICENSE" => "LICENSE.md",
    ],
    doctest   = ("fixdoctests" in ARGS) ? :fix : true,
    format    = Documenter.HTML(canonical = "https://cositools.github.io/COSIDetectors.jl/stable/", 
                 prettyurls = !("local" in ARGS), size_threshold = nothing, size_threshold_warn = nothing, example_size_threshold = nothing),
    linkcheck = ("linkcheck" in ARGS),
    warnonly  = ("nonstrict" in ARGS),
)

deploydocs(
    repo = "github.com/cositools/COSIDetectors.jl.git",
    devbranch = "main",
    devurl = "main",
    forcepush = true,
    push_preview = true,
)
