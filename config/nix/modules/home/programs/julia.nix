{ pkgs, lib, ... }:
let
  julia = "${pkgs.julia-bin}/bin/julia";

  # Installs the Julia apps that are missing; with `--update`, also updates the
  # ones already installed. Activation runs it without the flag, so switching
  # stays offline once everything is installed.
  juliaApps = pkgs.writeText "julia-apps.jl" ''
    using Pkg, TOML

    const UPDATE = "--update" in ARGS

    # :missing, :stale or :ok. Each app records the absolute path of the julia
    # that installed it; after julia-bin changes that store path is gone, so
    # the app has to be installed again.
    function app_state(name::AbstractString)
        manifest = Pkg.Apps.app_manifest_file()
        isfile(manifest) || return :missing
        entries = get(get(TOML.parsefile(manifest), "deps", Dict{String, Any}()), name, nothing)
        entries === nothing && return :missing
        julia = joinpath(Sys.BINDIR, "julia")
        for entry in entries, app in values(get(entry, "apps", Dict{String, Any}()))
            get(app, "julia_command", julia) == julia || return :stale
        end
        return :ok
    end

    # `Pkg.Apps.update` errors out when the package is not in the app manifest,
    # so installation goes through `Pkg.Apps.add`. `add_kwargs` is only used
    # there: `update` reuses the url/rev recorded in the app manifest.
    function ensure_app(name::AbstractString; add_kwargs...)
        state = app_state(name)
        if state == :stale
            Pkg.Apps.rm(name)
        end
        if state != :ok
            isempty(add_kwargs) ? Pkg.Apps.add(name) : Pkg.Apps.add(; add_kwargs...)
        elseif UPDATE
            Pkg.Apps.update(name)
        end
    end

    ensure_app("JETLS"; url="https://github.com/aviatesk/JETLS.jl", rev="release")
    ensure_app("Runic")
  '';

  julia-apps-update = pkgs.writeShellScriptBin "julia-apps-update" ''
    exec ${julia} -q ${juliaApps} --update
  '';
in
{
  home.packages = [
    (pkgs.julia-bin.withPackages [
      "LinearAlgebra"
      "CairoMakie"
    ])
    julia-apps-update
  ];

  home.shellAliases.julia = "julia --banner=no";

  home.activation.installJuliaApps = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${julia} -q ${juliaApps}
  '';
}
