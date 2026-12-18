#import "@local/mindtape:0.2.0": *
#import "../lib.typ": *

#show: task.with(
  title: "Retire qahq from the dev shell",
  kind: "dev",
  priority: ice(
    impact: 5,
    confidence: 0.8,
    ease: 5,
  ),
  difficulty: 3,
  tags: ("nwb", "tooling"),
  estimate: (src-files: 4),
  x-goals: (
    product: (
      store-independent: neutral,
      roots-first: neutral,
      names-requester: neutral,
      names-reason: neutral,
      fast: neutral,
      embeddable: neutral,
    ),
    process: (
      sound-codebase: helps[the dev shell takes each QA tool directly, so a qahq change cannot silently move the gates],
      docs-match-code: neutral,
    ),
  ),
  assignee: "agent",
  status: done(2026, 12, 18),
)

== Problem

+ Run `git grep qahq -- flake.nix flake.lock`.
+ 🔴 The dev shell takes cargo-crap, ejectest, jscpd, linecop, mmz and outdatty through the qahq re-export flake, and `flake.lock` carries qahq with its full input graph. Every tool pin waits on a qahq release.

== TO-BE

- 🟢 `flake.nix` declares only the package inputs (`flake-parts`, `nixpkgs`) and no qahq; the dev shell reads its tool inputs from `nix/dev/flake.nix`.
- 🟢 Each tool is a direct input pinned to its compatible qahq-locked revision, except live `github:mlavrinenko/cargo-crap-nix` and upstream `github:kucherenko/jscpd/v5.4.3`, with `inputs.qahq.follows = ""` on the tool flakes that still declare qahq.
- 🟢 `nix/dev/flake.lock` holds the dev-only tool locks and `flake.lock` holds none of them; the dev shell provides the same tool set.

== Changes

- `flake.nix`, `flake.lock`: drop qahq, adopt flake-parts with a `dev` partition for `devShells`, and keep the package overlay, static package, `checks.package` and `formatter`.
- `nix/dev/flake.nix`, `nix/dev/shell.nix`, `nix/dev/flake.lock`: direct tool inputs with compatible pins, and the dev shell consuming `packages.<system>.default` from each.
- `.mmz/config.yaml`, `outdatty.yaml`: track `nix/dev/**` in `gates-meta` and `dev-docs`.
- `.github/workflows/nix-cache.yml`: publish the runtime closures of `default` and `static` through the shared Nix cache workflow.

== Rollback

Revert the change and restore the previous qahq input and lock.

== Out of scope

- Upgrading pinned tools beyond the revisions the qahq lock supplied, apart from live cargo-crap-nix and upstream jscpd v5.4.3.
- Changing the package derivation, Rust sources or existing CI workflows.

== Dogfood

Not applicable: this is dev-shell plumbing.
