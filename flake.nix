{
  inputs = {
    flake-parts = {
      url = "github:hercules-ci/flake-parts/f20dc5d9b8027381c474144ecabc9034d6a839a3";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };
    # Package nixpkgs is locked independently of the dev tool inputs.
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
  };

  outputs =
    inputs@{ flake-parts, nixpkgs, ... }:
    let
      crate = (builtins.fromTOML (builtins.readFile ./Cargo.toml)).package;

      # The overlay is the one definition of the package, so `nix build`,
      # the flake check and a consumer's `pkgs.nix-why-build` build the same
      # derivation.
      overlay = final: _prev: {
        nix-why-build = final.rustPlatform.buildRustPackage {
          pname = crate.name;
          inherit (crate) version;
          src = ./.;
          cargoLock.lockFile = ./Cargo.lock;
          # `just check` gates the suite, so the package build skips it.
          doCheck = false;
          # nixpkgs' cargo hook turns Cargo.toml's `strip = true` off and leaves
          # stripping to stdenv, which drops only debug info; strip the
          # binary's symbols too.
          stripAllList = [ "bin" ];
          meta = {
            inherit (crate) description;
            homepage = crate.repository;
            license = final.lib.licenses.mit;
            mainProgram = crate.name;
          };
        };
      };
    in
    flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [ flake-parts.flakeModules.partitions ];

      # nixpkgs 26.11 dropped x86_64-darwin; keep the systems it still builds.
      systems = [
        "aarch64-darwin"
        "aarch64-linux"
        "x86_64-linux"
      ];

      # `nix develop` loads the dev partition, and with it nix/dev's tool
      # inputs; `nix build` and `nix run` never do.
      partitionedAttrs.devShells = "dev";
      partitions.dev = {
        extraInputsFlake = ./nix/dev;
        module = ./nix/dev/shell.nix;
      };

      perSystem =
        { system, ... }:
        let
          pkgs = (import nixpkgs) {
            inherit system;
            overlays = [ overlay ];
          };
        in
        {
          packages = {
            # For `nix build` & `nix run`.
            default = pkgs.nix-why-build;
          }
          // pkgs.lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
            # The Linux release binary: static musl, so it runs on NixOS (which
            # has no /lib64/ld-linux) and on any distro. `pkgsStatic` re-imports
            # nixpkgs with the same overlays, so this is the overlay's package
            # function, not a copy. `nix build .#static` reproduces the release.
            static = pkgs.pkgsStatic.nix-why-build;
          };

          # `nix flake check` builds the package `nix run` installs, so a
          # `Cargo.lock` the vendoring rejects, or a source file the build
          # misses, fails CI instead of the README's first install line.
          checks.package = pkgs.nix-why-build;

          # `nix fmt` formats the `.nix` files; `just nix-fmt` checks them.
          formatter = pkgs.nixfmt;
        };
    }
    // {
      # For a NixOS or home-manager configuration: add this to
      # `nixpkgs.overlays` and `pkgs.nix-why-build` appears. It sits outside
      # `perSystem` because an overlay is not per system.
      overlays.default = overlay;
    };
}
