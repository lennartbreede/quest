module Main (main) where

import Quest

main :: IO ()
main = do
  -- Each step runs only if the one before it succeeded.
  report "Accepted, then botched" $
    newQuest "Find the Water Chip" >>= setState Mentioned >>= setState Accepted >>= botch
  report "Botched, then unbotched" $
    newQuest "Find the Water Chip" >>= setState Mentioned >>= botch >>= unbotch
  report "Skipping ahead" $
    newQuest "Find the Water Chip" >>= setState Completed
  report "Blank name" $
    newQuest "   "

report :: String -> Maybe Quest -> IO ()
report label result = putStrLn (label ++ ": " ++ maybe "rejected" describe result)

describe :: Quest -> String
describe quest = name quest ++ " is " ++ show (state quest)
