# Determines whether the Native Code Generation (NCG) backend of the given
# GHC `version` is supported for compiling to `stdenv.targetPlatform`.
{
  version,
  stdenv,
  lib,
}:

stdenv.targetPlatform.isx86
|| stdenv.targetPlatform.isPower
|| (lib.versionOlder version "9.4" && stdenv.targetPlatform.isSparc)
|| (lib.versionAtLeast version "9.2" && stdenv.targetPlatform.isAarch64)
|| (lib.versionAtLeast version "9.6" && stdenv.targetPlatform.isGhcjs)
# The wasm backend (merged in 9.6) brings along its own NCG, so LLVM is not
# needed: https://gitlab.haskell.org/ghc/ghc/-/blob/master/compiler/GHC/CmmToAsm/Wasm.hs
|| (lib.versionAtLeast version "9.6" && stdenv.targetPlatform.isWasm)
|| (lib.versionAtLeast version "9.12" && stdenv.targetPlatform.isRiscV64)
