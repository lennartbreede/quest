-- | A quest that advances one step at a time and can be botched on the way.
--
-- Quests are immutable: an operation returns the changed quest, or 'Nothing'
-- if it is rejected. Either way, the caller still has the original.
module Quest
  ( Progress (..),
    State (..),
    Quest, -- without its constructor, so that only 'newQuest' can make one
    newQuest,
    name,
    state,
    setState,
    botch,
    unbotch,
  )
where

import Data.Char (isSpace)

-- | Normal progress, in order.
data Progress
  = -- | The player has not heard about the quest.
    Unknown
  | -- | The player knows about the quest but has not accepted it.
    Mentioned
  | -- | The player has agreed to undertake it.
    Accepted
  | -- | The objective is fulfilled but the quest has not been turned in.
    Achieved
  | -- | The quest has been turned in and is finished.
    Completed
  deriving (Eq, Ord, Show, Enum, Bounded)

-- | A botched quest remembers the progress that unbotching restores.
data State = Normal Progress | Botched Progress
  deriving (Eq, Show)

-- The fields are deliberately unnamed. Exporting a field called @name@ would
-- also let callers write @quest {name = ""}@.
data Quest = Quest String State
  deriving (Eq, Show)

-- | A new, unknown quest. Blank names are rejected.
newQuest :: String -> Maybe Quest
newQuest n
  | all isSpace n = Nothing
  | otherwise = Just (Quest n (Normal Unknown))

name :: Quest -> String
name (Quest n _) = n

state :: Quest -> State
state (Quest _ s) = s

-- | Advance to the next state. Any other target is rejected.
setState :: Progress -> Quest -> Maybe Quest
setState target (Quest n (Normal current))
  -- Not @succ current@, which is a run-time error for 'Completed'.
  | fromEnum target == fromEnum current + 1 = Just (Quest n (Normal target))
setState _ _ = Nothing

-- | Botch a quest that is neither completed nor already botched.
botch :: Quest -> Maybe Quest
botch (Quest n (Normal progress))
  | progress /= Completed = Just (Quest n (Botched progress))
botch _ = Nothing

-- | Restore the state from before the quest was botched.
unbotch :: Quest -> Maybe Quest
unbotch (Quest n (Botched progress)) = Just (Quest n (Normal progress))
unbotch _ = Nothing
