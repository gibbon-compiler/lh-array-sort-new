-- Talk demo: a lemma about GHC Lists from Array.List

{-@ LIQUID "--ple=false" @-} -- PLE off for this file
{-@ LIQUID "--ple-local" @-} --     and on only where we use {-@ ple ... @-}

module Proofs where

import           Language.Haskell.Liquid.ProofCombinators
import           Array.List (getList, setList)

--------------------------------------------------------------------------------
-- | The lemma: read index n after writing x at index n, and you get x back
--------------------------------------------------------------------------------

-- Array.List models an array as a list. We have reflected functions
-- for reading and writing one element:
--
--   getList :: [a] -> Int -> a
--   getList (x:_)  0 = x
--   getList (_:xs) n = getList xs (n-1)
--
--   setList :: [a] -> Int -> a -> [a]
--   setList (x:xs) 0 y = (y:xs)
--   setList (x:xs) n y = x:(setList xs (n-1) y)

--------------------------------------------------------------------------------
-- | Proof method 1: equational proof with every step written out (PLE off)
--------------------------------------------------------------------------------

-- Each line follows from the one above by unfolding getList or setList once,
-- or by the induction hypothesis. LiquidHaskell checks every step.

{-@ lma_gs_list_eq :: xs:_ -> n:{v:Nat | v < len xs } -> x:_
      -> { pf:_ | getList (setList xs n x) n = x } @-}
lma_gs_list_eq :: [a] -> Int -> a -> Proof
lma_gs_list_eq (y:ys) 0 x
  =   getList (setList (y:ys) 0 x) 0
  === getList (x:ys) 0                          -- setList: first equation
  === x                                         -- getList: first equation
  *** QED
lma_gs_list_eq (y:ys) n x
  =   getList (setList (y:ys) n x) n
  === getList (y : setList ys (n-1) x) n        -- setList: second equation
  === getList (setList ys (n-1) x) (n-1)        -- getList: second equation
      ? lma_gs_list_eq ys (n-1) x               -- induction hypothesis
  === x
  *** QED

--------------------------------------------------------------------------------
-- | Proof method 2: avoid intermediate steps with PLE
--------------------------------------------------------------------------------

-- PLE (proof by logical evaluation) does the unfolding (once) automatically. 
-- What remains of the proof is the shape of the inductive argument: 
-- the case split and the inductive hypothesis (recursive call).

{-@ ple lma_gs_list_ple @-}
{-@ lma_gs_list_ple :: xs:_ -> n:{v:Nat | v < len xs } -> x:_
      -> { pf:_ | getList (setList xs n x) n = x } @-}
lma_gs_list_ple :: [a] -> Int -> a -> Proof
lma_gs_list_ple (_:_)  0 _ = ()
lma_gs_list_ple (_:ys) n x = lma_gs_list_ple ys (n-1) x
