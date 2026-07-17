# Tests for the wasm32-wasi cross GHC: compile and run (under wasmtime)
# programs exercising the RTS and, via Template Haskell, GHC's wasm dynamic
# linker (dyld.mjs, running under nodejs) end to end.
{
  lib,
  runCommand,
  pkgsCross,
  wasmtime,
}:

let
  ghc = pkgsCross.wasi32.haskell.packages.ghc9141.ghc;
  # N.B. we deliberately invoke the compiler via its full store path rather
  # than putting it into nativeBuildInputs: the haskell package set's ghc
  # attribute carries __spliced.buildHost pointing at a *native* GHC (nixpkgs'
  # splicing model doesn't track a compiler's target platform), so dependency
  # lists would silently swap the wasm cross compiler out for a native one.
  ghcCommand = "${ghc}/bin/${ghc.targetPrefix}ghc";
in
runCommand "haskell-wasm-test"
  {
    nativeBuildInputs = [
      wasmtime
    ];
    strictDeps = true;
    meta = {
      maintainers = [ lib.maintainers.georgefst ];
      # Untested on darwin; keep the Hydra job list small.
      platforms = [
        "x86_64-linux"
        "aarch64-linux"
      ];
    };
  }
  ''
    # wasmtime wants a writable cache directory.
    export HOME="$TMPDIR"

    cp ${./Stress.hs} Stress.hs
    cp ${./TH.hs} TH.hs
    cp ${./THDep.hs} THDep.hs

    # GC/allocation, native bignum, containers, exceptions, concurrency and
    # deep non-tail recursion (exercising --stack-first).
    ${ghcCommand} -Wall -o stress.wasm Stress.hs
    wasmtime run stress.wasm > stress.out
    diff -u ${./stress.expected} stress.out

    # A Template Haskell splice imported from another module: running it
    # requires the external interpreter, i.e. GHC's wasm dynamic linker
    # (dyld.mjs) loading the -dynamic-too build products under nodejs.
    ${ghcCommand} -Wall -o th.wasm TH.hs
    wasmtime run th.wasm > th.out
    [ "$(cat th.out)" = "TH" ]

    # ghci runs on the same dyld machinery.
    ${ghcCommand} --interactive -e '2 + 2' > ghci.out
    [ "$(cat ghci.out)" = "4" ]

    touch $out
  ''
