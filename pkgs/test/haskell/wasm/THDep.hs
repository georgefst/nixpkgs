-- A splice imported from another module: forces GHC to load this module's
-- code into the external interpreter (via dyld.mjs), which requires it to
-- have been compiled -dynamic-too.
--
-- The use of text is deliberate: it is a boot package that is *not* in
-- ghci's own dependency closure (unlike base or template-haskell, which the
-- interpreter loads at startup as NEEDED dependencies of libHSghci), so
-- evaluating the splice requires the loader to actually load a package's
-- shared library into the interpreter. This guards against regressions of
-- the -dynamic-system-linker/CAN_LOAD_DLL misconfiguration, where package
-- DLL loading silently became a no-op.
module THDep (greeting) where

import qualified Data.Text as T
import Language.Haskell.TH (Q, Exp, stringE)

greeting :: Q Exp
greeting = stringE (T.unpack (T.toUpper (T.pack "th")))
