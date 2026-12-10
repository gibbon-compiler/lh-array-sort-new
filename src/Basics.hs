{-# LANGUAGE CPP #-}

module Basics where

import           Data.Word              (Word8)

import           Data.ByteString        (ByteString)
import qualified Data.ByteString        as BS   -- elements are Word8
import qualified Data.ByteString.Unsafe as BU

#ifdef MUTABLE_ARRAYS
import qualified Array.Mutable as A
#else
import qualified Array.List as A
#endif

import qualified Array as A

--------------------------------------------------------------------------------
-- | Refinement Types
--------------------------------------------------------------------------------

{- @ mean :: { xs:[Int] | len xs > 0 } -> _ @-}
mean :: [Int] -> Int
mean xs = sum xs `div` length xs 

--another_sum :: [Int] -> Int 
--another_sum xs = (mean xs) * (length xs)
{-
another_sum xs 
  | xs == []  = 0
  | otherwise = (mean xs) * (length xs)
-} {- 
another_sum xs = case xs of
  []    -> 0
  (_:_) -> (mean xs) * (length xs)
-}

--------------------------------------------------------------------------------
-- | Buffer bounds 
--------------------------------------------------------------------------------

{-@ windowSum :: _ -> Nat -> Nat -> _ @-}
{- @ windowSum :: xs:_ -> i:Nat -> { w:Nat | i+w <= size xs } -> _ @-}
windowSum :: A.Array Int -> Int -> Int -> Int
windowSum xs i w = sumFrom xs (i+w) i 0

-- add xs[j] to acc while j < hi
{-@ sumFrom :: _ -> hi:Nat -> { j:Nat | j <= hi } -> _ -> _ / [hi-j] @-}
{- @ sumFrom :: xs:_ -> { hi:Nat | hi <= size xs } -> { j:Nat | j <= hi } 
                     -> _ -> _ / [hi-j] @-}
sumFrom :: A.Array Int -> Int -> Int -> Int -> Int 
sumFrom xs hi j acc 
    | j == hi   = acc
    | otherwise = sumFrom xs hi (j+1) (acc + A.get xs j)

sum_example_1 :: Int
sum_example_1 = windowSum (A.make 16 0) 4 8

sum_example_2 :: Int
sum_example_2 = windowSum (A.make 16 0) 4 12

--{-@ fail sum_example_3 @-}
--sum_example_3 :: Int
--sum_example_3 = windowSum (A.make 16 0) 4 13

--------------------------------------------------------------------------------
-- | Frame parser
--------------------------------------------------------------------------------

-- Recall: data ByteString = BS !(ForeignPtr Word8) !Int -- address first byte, length
{-@ assume byteToInt :: Word8 -> {v:Int | 0 <= v && v < 256} @-}
byteToInt :: Word8 -> Int
byteToInt b = fromIntegral b

-- suppose the first byte is payload length; return the payload and the rest
{-@ parseFrame :: bs:_ -> Maybe (_, { r:_ | bslen r < bslen bs}) @-}
parseFrame :: ByteString -> Maybe (ByteString, ByteString)
parseFrame bs
    | BS.length bs < 1  = Nothing
    | otherwise         = 
        let n    = byteToInt (BU.unsafeIndex bs 0)
            body = BU.unsafeDrop 1 bs
        in  Just $ (BU.unsafeTake n body, BU.unsafeDrop n body)
--        in  if BS.length body < n then Nothing 
--            else Just $ (BU.unsafeTake n body, BU.unsafeDrop n body)  

--------------------------------------------------------------------------------
-- | Numeric ranges 
--------------------------------------------------------------------------------

{-@ type Channel = {v:Int | 0 <= v && v < 4} @-}

{-@ gain :: { t:_ | A.size t == 4 } -> Channel -> _ @-}
gain :: A.Array Int -> Int -> Int
gain t c = A.get t c 

{-@ nextChannel :: Channel -> Channel @-}
nextChannel :: Int -> Int
--nextChannel c = c+1          -- rejected: 4 is not a Channel
nextChannel c = (c + 1) `mod` 4

{-@ mkChannel :: Int -> Maybe Channel @-}
mkChannel :: Int -> Maybe Int
mkChannel n = if 0 <= n && n < 4 then Just n else Nothing

--------------------------------------------------------------------------------
-- | Free checks: totality and termination
--------------------------------------------------------------------------------

{-@ channelName :: Channel -> _ @-}
channelName :: Int -> String
channelName 0 = "zero"
channelName 1 = "one"
channelName 2 = "two"
channelName 3 = "three"

{-@ parseAll :: bs:_ -> _  / [bslen bs] @-}
parseAll :: ByteString -> [ByteString]
parseAll bs = case parseFrame bs of 
    Nothing     -> []
    Just (p, r) -> p : parseAll r
