module Main (main) where

import Control.Concurrent
import Control.Exception
import qualified Data.Map.Strict as Map

-- Deep non-tail recursion (100k stack frames): exercises --stack-first, which
-- makes a shadow stack overflow trap instead of silently corrupting the data
-- sections.
deep :: Int -> Int
deep 0 = 0
deep n = 1 + deep (n - 1)
{-# NOINLINE deep #-}

main :: IO ()
main = do
  -- GC/allocation (Integer, so the result doesn't overflow 32-bit Int)
  print (foldl' (+) 0 [1 .. 1000000 :: Integer])
  -- native bignum
  print (length (show (2 ^ (100000 :: Int) :: Integer)))
  -- containers
  print (Map.toAscList (Map.fromListWith (+) [ (k `mod` 3, 1 :: Int) | k <- [1 .. 1000 :: Int] ]))
  -- exceptions
  r <- try (evaluate (1 `div` 0 :: Int))
  print (r :: Either ArithException Int)
  -- concurrency
  v <- newEmptyMVar
  _ <- forkIO (putMVar v "mvar")
  putStrLn =<< takeMVar v
  -- deep non-tail recursion
  print (deep 100000)
