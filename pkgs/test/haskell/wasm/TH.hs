{-# LANGUAGE TemplateHaskell #-}

module Main (main) where

import THDep (greeting)

main :: IO ()
main = putStrLn $(greeting)
