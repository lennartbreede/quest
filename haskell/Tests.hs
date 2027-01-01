module Main (main) where

import Control.Monad (unless)
import Data.Maybe (isNothing)
import Quest
import System.Exit (exitFailure)

main :: IO ()
main = do
  results <- mapM check tests
  unless (and results) exitFailure

check :: (String, Bool) -> IO Bool
check (label, passed) = do
  putStrLn ((if passed then "ok    " else "FAIL  ") ++ label)
  pure passed

-- Operations return new quests, so a rejected one cannot change the original
-- (R13). Setting Botched directly (R6) does not compile.
tests :: [(String, Bool)]
tests =
  [ ( "R1: blank names are rejected",
      all (isNothing . newQuest) ["", " ", "   ", "\t", "\n", "\t\n", " \t\r\n "]
    ),
    ( "R1: valid names are kept unchanged",
      all
        (\n -> (name <$> newQuest n) == Just n)
        ["x", "Find the Water Chip", " Find the Water Chip ", "\tFind\n"]
    ),
    ( "R2: a new quest is Unknown",
      (state <$> newQuest "x") == Just (Normal Unknown)
    ),
    ( "R3, R5: each state advances to the next",
      [(from, to) | from <- everyProgress, to <- everyProgress, accepts from to]
        == [ (Unknown, Mentioned),
             (Mentioned, Accepted),
             (Accepted, Achieved),
             (Achieved, Completed)
           ]
    ),
    ( "R5: advancing reaches the requested state",
      and [(state <$> at p) == Just (Normal p) | p <- everyProgress]
    ),
    ( "R7, R8: every unfinished quest can be botched, keeping its progress",
      and [(state <$> botchedAt p) == Just (Botched p) | p <- unfinished]
    ),
    ( "R9: a botched quest cannot advance",
      and [rejects (setState to) (botchedAt p) | p <- unfinished, to <- everyProgress]
    ),
    ( "R10: unbotching restores the exact quest",
      and [(botchedAt p >>= unbotch) == at p | p <- unfinished]
    ),
    ( "R10: an unbotched quest can advance again",
      (state <$> (botchedAt Accepted >>= unbotch >>= setState Achieved))
        == Just (Normal Achieved)
    ),
    ( "R11: a botched quest cannot be botched again",
      and [rejects botch (botchedAt p) | p <- unfinished]
    ),
    ( "R11: a botched, unbotched, and botched quest cannot be botched again",
      and [rejects botch (botchedAt p >>= unbotch >>= botch) | p <- unfinished]
    ),
    ( "R11: a quest that was never botched cannot be unbotched",
      and [rejects unbotch (at p) | p <- unfinished]
    ),
    ( "R11: a quest cannot be unbotched twice",
      and [rejects unbotch (botchedAt p >>= unbotch) | p <- unfinished]
    ),
    ( "R12: a completed quest rejects every operation",
      all (`rejects` at Completed) (botch : unbotch : map setState everyProgress)
    ),
    ( "operations keep the name",
      (name <$> (botchedAt Mentioned >>= unbotch)) == Just " Find the Water Chip "
    ),
    ( "quests are independent",
      case (newQuest "a", newQuest "b") of
        (Just a, Just b) ->
          (state <$> botch a) == Just (Botched Unknown)
            && state a == Normal Unknown
            && state b == Normal Unknown
        _ -> False
    )
  ]

everyProgress, unfinished :: [Progress]
everyProgress = [minBound ..]
unfinished = [Unknown .. Achieved]

-- | A quest that was advanced step by step to the given progress.
at :: Progress -> Maybe Quest
at progress = foldl advance (newQuest " Find the Water Chip ") [Mentioned .. progress]
  where
    advance quest next = quest >>= setState next

botchedAt :: Progress -> Maybe Quest
botchedAt progress = at progress >>= botch

accepts :: Progress -> Progress -> Bool
accepts from to = not (rejects (setState to) (at from))

-- | Whether the operation fails on a quest that itself was set up successfully.
rejects :: (Quest -> Maybe Quest) -> Maybe Quest -> Bool
rejects operation = maybe False (isNothing . operation)
