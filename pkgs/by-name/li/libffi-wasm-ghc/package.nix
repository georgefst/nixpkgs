# GHC upstream's port of libffi for wasm, needed for GHC's wasm backend.
#
# This is not a fork of the usual libffi (which has no wasm32-wasi support),
# but a from-scratch implementation whose C sources are partially generated
# by a Haskell tool that lives in the same repository (see ./codegen.nix,
# exposed as haskellPackages.libffi-wasm).
#
# Originally packaged in https://github.com/NixOS/nixpkgs/pull/225000; this
# version follows the current upstream build recipe (.gitlab-ci.yml) which
# additionally produces a shared libffi.so (post-processed with binaryen's
# wasm-opt) for use with GHC's wasm dynamic linker / GHCi support.
{
  lib,
  stdenv,
  buildPackages,
  # clang-format is invoked by the codegen tool; spliced to a native package
  clang-tools,
  binaryen,
  runCommandCC,
  wasmtime,
}:

let
  # Codegen tool generating cbits/ffi_call.c and cbits/ffi_closure.c.
  # Always runs on the build platform.
  libffi-wasm = buildPackages.haskellPackages.libffi-wasm;
in

stdenv.mkDerivation (finalAttrs: {
  pname = "libffi-wasm-ghc";
  inherit (libffi-wasm) version src;

  nativeBuildInputs = [
    libffi-wasm
    clang-tools
    binaryen
  ];

  dontConfigure = true;

  env.CFLAGS = toString [
    "-Wall"
    "-Wextra"
    # Baseline wasm feature set, as upstream CI does; post-MVP features
    # would interfere with the wasm-opt post-processing below.
    "-mcpu=mvp"
    "-Oz"
    "-DNDEBUG"
    "-Icbits"
  ];

  # Based on https://gitlab.haskell.org/ghc/libffi-wasm/-/blob/master/.gitlab-ci.yml
  buildPhase = ''
    runHook preBuild

    set -x

    libffi-wasm

    for f in cbits/ffi cbits/ffi_call cbits/ffi_closure; do
      $CC $CFLAGS -c "$f.c" -o "$f.o"
    done

    $AR -rc libffi.a cbits/*.o

    $CC $CFLAGS -fPIC -fvisibility=default -shared \
      -Wl,--keep-section=target_features,--strip-debug \
      cbits/*.c -o libffi.unopt.so
    # Upstream CI additionally passes --converge and -O4 (with binaryen 122,
    # which it pins). With our binaryen (129 at the time of writing), either
    # of those flags makes wasm-opt loop forever on this input, so we leave
    # them out; the result validates and keeps the dylink.0/name/
    # target_features custom sections.
    # TODO: report the non-termination to binaryen upstream (and drop this
    # workaround once fixed).
    wasm-opt --low-memory-unused --debuginfo --flatten --rereloop \
      --gufa -Oz libffi.unopt.so -o libffi.so

    set +x

    runHook postBuild
  '';

  outputs = [
    "out"
    "dev"
  ];
  installPhase = ''
    runHook preInstall

    install -Dm644 -t "$dev/include" cbits/*.h
    install -Dm755 -t "$out/lib" libffi.a libffi.so

    runHook postInstall
  '';

  passthru.tests = {
    # Upstream's cbits_test: link small programs exercising ffi_call and
    # closures against the built library and run them with wasmtime.
    cbits-test =
      runCommandCC "libffi-wasm-ghc-cbits-test"
        {
          nativeBuildInputs = [ wasmtime ];
        }
        ''
          # wasmtime needs a writable cache directory
          export HOME=$TMPDIR

          mkdir -p "$out/bin"
          for f in call closure; do
            $CC -Wall -Wextra -mcpu=mvp -Oz -DNDEBUG \
              -I${finalAttrs.finalPackage.dev}/include \
              -L${finalAttrs.finalPackage}/lib -lffi \
              ${finalAttrs.finalPackage.src}/cbits_test/$f.c \
              -o "$out/bin/$f"
            wasmtime run "$out/bin/$f"
          done
        '';
  };

  meta = {
    inherit (libffi-wasm.meta) maintainers license homepage;
    description = "GHC upstream's port of libffi for the wasm backend";
    platforms = lib.platforms.wasi;
  };
})
