# The dev shell. The root flake's `dev` partition loads this module with the
# inputs of nix/dev/flake.nix beside its own, so none of those tool inputs
# reach the root flake.lock.
{ inputs, ... }:
{
  perSystem =
    { pkgs, system, ... }:
    let
      # nixpkgs' rustc ships no `llvm-tools-preview` component, so
      # cargo-llvm-cov cannot find llvm-cov/llvm-profdata in the sysroot.
      # Point it at a standalone LLVM of the SAME major as rustc's — a
      # mismatched llvm-profdata rejects the profraw format.
      llvm = pkgs.llvmPackages_21.llvm;
    in
    {
      # For `nix develop`:
      devShells.default = pkgs.mkShell {
        # RUSTC_WRAPPER comes from the host session (e.g. a system-wide build
        # cache like kache); the dev shell inherits it and it never reaches the
        # `nix build` sandbox. No wrapper pinned here.
        nativeBuildInputs = [
          inputs.cargo-crap-nix.packages.${system}.default
          inputs.ejectest.packages.${system}.default
          inputs.jscpd.packages.${system}.default
          inputs.linecop.packages.${system}.default
          # Memoized command runner. Every arm of `just check` runs as
          # `mmz just <subgate>`, so an arm whose declared inputs are
          # unchanged since it last passed is skipped. Rules and their input
          # scopes live in .mmz/config.yaml. `mmz --is-fresh --tag gate`
          # asserts a prior pass without running anything.
          inputs.mmz.packages.${system}.default
          inputs.outdatty.packages.${system}.default
        ]
        ++ (with pkgs; [
          rustc
          cargo
          cargo-llvm-cov
          cargo-machete
          cargo-mutants
          cargo-deny
          # `just licenses` renders THIRD-PARTY-LICENSES.md from Cargo.lock;
          # the release workflow attaches it to the GitHub release.
          cargo-about
          # cargo-nextest is the test runner `just test` gates on — doctests
          # run in a separate `cargo test --doc` pass, which is why `just
          # test` spells out both. cargo-outdated is a dev aid, deliberately
          # not wired into `just check`: a new upstream release is not a
          # reason for a gate to go red.
          cargo-nextest
          cargo-outdated
          # `just count-tests` parses nextest's JSON listing with jq.
          jq
          clippy
          rustfmt
          just
          # `wt` forks and lands worktrees: `just fork` and `just land` run
          # it, and .config/wt.toml holds the hooks it fires.
          worktrunk
          # `just nix-fmt` and `just actionlint` gate the `.nix` files and the
          # workflows in `just check`; nixfmt is also the flake's `formatter`.
          nixfmt
          actionlint
          # `just renovate` lists outdated actions, crates and flake inputs
          # with Renovate, in a no-push dry run. A dev aid like cargo-outdated,
          # never a gate.
          renovate
          nixd
          rust-analyzer
        ]);
        shellHook = ''
          export LLVM_COV=${llvm}/bin/llvm-cov
          export LLVM_PROFDATA=${llvm}/bin/llvm-profdata
          # Wire the tracked pre-commit hook (.githooks/) on every shell
          # entry, so a fresh clone's first `nix develop` installs it and
          # a hooksPath edit is picked up live. Quiet: log noise would
          # print on every shell a contributor opens.
          just install-hooks > /dev/null 2>&1
        '';
      };
    };
}
