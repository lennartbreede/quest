//! A small RPG quest state machine, written to explore Rust.
//!
//! Rule IDs such as R5 refer to the contract in the repository's `CLAUDE.md`.

use std::{error::Error, fmt};

/// Normal quest progress, in order (R3).
///
/// `Botched` is not a step here, so asking for it does not compile (R6):
///
/// ```compile_fail
/// let mut quest = quest::Quest::new("Find the ring");
/// let _ = quest.advance_to(quest::Progress::Botched);
/// ```
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Progress {
    /// The player has not heard about the quest.
    Unknown,
    /// The player knows about the quest but has not accepted it.
    Mentioned,
    /// The player has agreed to undertake the quest.
    Accepted,
    /// The objective is fulfilled, but the quest has not been turned in.
    Achieved,
    /// The quest has been turned in and is finished.
    Completed,
}

impl Progress {
    fn next(self) -> Option<Self> {
        match self {
            Self::Unknown => Some(Self::Mentioned),
            Self::Mentioned => Some(Self::Accepted),
            Self::Accepted => Some(Self::Achieved),
            Self::Achieved => Some(Self::Completed),
            Self::Completed => None,
        }
    }
}

/// What a quest stores and reports (R4).
///
/// Botching wraps the progress instead of replacing it, so nothing is lost (R8).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum State {
    /// The quest is somewhere along its normal progress.
    Normal(Progress),
    /// The quest is botched, and would return to this progress.
    Botched(Progress),
}

/// Why an operation was rejected (R14). The quest is unchanged (R13).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Rejection {
    Botched,
    NotBotched,
    Completed,
    NotNextStep,
}

impl fmt::Display for Rejection {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str(match self {
            Self::Botched => "the quest is botched",
            Self::NotBotched => "the quest is not botched",
            Self::Completed => "the quest is already completed",
            Self::NotNextStep => "that is not the next step",
        })
    }
}

impl Error for Rejection {}

/// A named quest. The fields are private, so every quest starts in `new` (R1, R2).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Quest {
    name: String,
    state: State,
}

impl Quest {
    /// Creates a quest in the Unknown state.
    ///
    /// # Panics
    ///
    /// If `name` is empty or only whitespace (R1).
    pub fn new(name: impl Into<String>) -> Self {
        let name = name.into();
        assert!(!name.trim().is_empty(), "a quest needs a name");
        Self {
            name,
            state: State::Normal(Progress::Unknown),
        }
    }

    pub fn name(&self) -> &str {
        &self.name
    }

    pub fn state(&self) -> State {
        self.state
    }

    /// Moves the quest to `to`, which must be exactly one step ahead (R5).
    pub fn advance_to(&mut self, to: Progress) -> Result<(), Rejection> {
        // `return` leaves before the assignment, so a rejection changes nothing.
        self.state = match self.state {
            State::Botched(_) => return Err(Rejection::Botched),
            State::Normal(Progress::Completed) => return Err(Rejection::Completed),
            State::Normal(now) if now.next() == Some(to) => State::Normal(to),
            State::Normal(_) => return Err(Rejection::NotNextStep),
        };
        Ok(())
    }

    /// Botches the quest, keeping its progress (R7, R8).
    pub fn botch(&mut self) -> Result<(), Rejection> {
        self.state = match self.state {
            State::Botched(_) => return Err(Rejection::Botched),
            State::Normal(Progress::Completed) => return Err(Rejection::Completed),
            State::Normal(progress) => State::Botched(progress),
        };
        Ok(())
    }

    /// Restores the state from immediately before botching (R10).
    pub fn unbotch(&mut self) -> Result<(), Rejection> {
        let State::Botched(progress) = self.state else {
            return Err(Rejection::NotBotched);
        };
        self.state = State::Normal(progress);
        Ok(())
    }
}
