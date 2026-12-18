# The dev shell's own inputs. The root flake's `dev` partition reads them
# through flake-parts, so they live in this lock and never in the root one,
# which every `nix build` of the package evaluates.
# Nothing here is built from this flake: update an input with
# `nix flake update --flake ./nix/dev <input>`.
{
  inputs = {
    # Live flake: cargo-crap is crates.io-only and built by this wrapper.
    cargo-crap-nix.url = "github:mlavrinenko/cargo-crap-nix";
    # QA tools direct from their own flakes, never through qahq. Revisions
    # match the compatible qahq lock pins; `inputs.qahq.follows = ""` cuts the
    # qahq input those flakes still declare for their own dev shells.
    ejectest = {
      url = "github:mlavrinenko/ejectest/86e68f75a19af0623e0ab89d7b9af7fa3ef27584";
      inputs.qahq.follows = "";
    };
    # Upstream 5.4.3 replaces the qahq-forked jscpd build.
    jscpd.url = "github:kucherenko/jscpd/v5.4.3";
    linecop.url = "github:mlavrinenko/linecop/591b37b1666566702cd9cfbca2bfd66a77991c52";
    mmz = {
      url = "github:mlavrinenko/mmz/80625202e9adb757f7f9708911348a43eaddef0c";
      inputs.qahq.follows = "";
    };
    outdatty = {
      url = "github:mlavrinenko/outdatty/9c001c528c684d90fcd9c57a613d252a41c3c644";
      inputs.qahq.follows = "";
    };
  };

  outputs = _: { };
}
