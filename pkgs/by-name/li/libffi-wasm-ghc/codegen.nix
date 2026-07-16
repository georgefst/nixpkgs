# Codegen tool written by GHC upstream to generate the C sources of their
# port of libffi for wasm. Used by the libffi-wasm-ghc package in this
# directory, see its package.nix for details.
#
# Not available on Hackage, hence written by hand (based on cabal2nix output
# for the in-repo cabal file; check the .cabal file when updating).
{
  mkDerivation,
  fetchFromGitLab,
  async,
  base,
  bytestring,
  language-c,
  lib,
  pretty,
  process,
}:
mkDerivation {
  pname = "libffi-wasm";
  version = "0.1.0.0-unstable-2025-03-06";
  src = fetchFromGitLab {
    domain = "gitlab.haskell.org";
    owner = "ghc";
    repo = "libffi-wasm";
    rev = "e2dbdd8ded953e7a4df42c192da65ab36b9f0345";
    hash = "sha256-GxC9G+LYRHwKArwXNeU9Enq7u4arvPbFfE4kQj1cHyc=";
  };
  isLibrary = false;
  isExecutable = true;
  # Dependencies of the internal library libffi-wasm-internal
  libraryHaskellDepends = [
    base
    bytestring
    language-c
    pretty
  ];
  executableHaskellDepends = [
    async
    base
    bytestring
    process
  ];
  doHaddock = false;
  # The repository carries no license file, but all of GHC's wasm backend
  # work is BSD-3 like GHC itself.
  license = lib.licenses.bsd3;
  maintainers = with lib.maintainers; [
    georgefst
    sternenseemann
  ];
  mainProgram = "libffi-wasm";
  homepage = "https://gitlab.haskell.org/ghc/libffi-wasm/";
}
