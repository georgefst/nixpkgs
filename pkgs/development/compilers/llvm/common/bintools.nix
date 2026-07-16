{
  lib,
  runCommand,
  stdenv,
  llvm,
  lld,
  version,
  release_version,
}:

let
  pname = "llvm-binutils";
  targetPrefix = lib.optionalString (
    stdenv.hostPlatform != stdenv.targetPlatform
  ) "${stdenv.targetPlatform.config}-";
in
runCommand "${pname}-${version}"
  {
    inherit pname version;
    preferLocalBuild = true;
    passthru = {
      isLLVM = true;
      inherit targetPrefix;
      inherit llvm lld;
    };
    meta = {
      inherit (llvm.meta) teams;
    };
  }
  ''
    mkdir -p $out/bin
    for prog in ${lld}/bin/*; do
      ln -s $prog $out/bin/${targetPrefix}$(basename $prog)
    done
    for prog in ${llvm}/bin/*; do
      ln -sf $prog $out/bin/${targetPrefix}$(basename $prog)
    done

    llvmBin="${llvm}/bin"

    ln -s $llvmBin/llvm-ar $out/bin/${targetPrefix}ar
    ln -s $llvmBin/llvm-ar $out/bin/${targetPrefix}dlltool
    ln -s $llvmBin/llvm-ar $out/bin/${targetPrefix}ranlib
    ln -s $llvmBin/llvm-cxxfilt $out/bin/${targetPrefix}c++filt
    ln -s $llvmBin/llvm-dwp $out/bin/${targetPrefix}dwp
    ln -s $llvmBin/llvm-nm $out/bin/${targetPrefix}nm
    ln -s $llvmBin/llvm-objcopy $out/bin/${targetPrefix}objcopy
    ln -s $llvmBin/llvm-objcopy $out/bin/${targetPrefix}strip
    ln -s $llvmBin/llvm-objdump $out/bin/${targetPrefix}objdump
    ln -s $llvmBin/llvm-readobj $out/bin/${targetPrefix}readelf
    ln -s $llvmBin/llvm-size $out/bin/${targetPrefix}size
    ln -s $llvmBin/llvm-strings $out/bin/${targetPrefix}strings
    ln -s $llvmBin/llvm-symbolizer $out/bin/${targetPrefix}addr2line

    if [ -e "$llvmBin/llvm-debuginfod" ]; then
      ln -s $llvmBin/llvm-debuginfod $out/bin/${targetPrefix}debuginfod
      ln -s $llvmBin/llvm-debuginfod-find $out/bin/${targetPrefix}debuginfod-find
    fi

    ${
      # LLD is a multi-target linker that dispatches on argv[0]: it enters wasm
      # linker mode only when the basename contains "wasm-ld" (e.g. "wasm-ld",
      # "wasm32-unknown-wasi-wasm-ld").  A plain symlink to "lld" with a name
      # like "wasm32-unknown-wasi-ld" does NOT match, so LLD falls back to ELF
      # mode and rejects wasm object files ("unknown file type").
      #
      # For wasm targets we create a tiny wrapper that execs wasm-ld, giving it
      # the correct argv[0].  Non-wasm targets keep the direct symlink to lld.
      if stdenv.targetPlatform.isWasm then
        ''
          printf '%s\n' '#!${stdenv.shell}' 'exec ${lld}/bin/wasm-ld "$@"' \
            > $out/bin/${targetPrefix}ld
          chmod +x $out/bin/${targetPrefix}ld
        ''
      else
        "ln -s ${lld}/bin/lld $out/bin/${targetPrefix}ld"
    }

    # Only >=13 show GNU windres compatible in help
    ln -s $llvmBin/llvm-rc $out/bin/${targetPrefix}windres
  ''
