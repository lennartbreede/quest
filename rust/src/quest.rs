//! The conventional implementation: one type, checked at run time.

use std::error::Error;
use std::fmt;

use crate::status::{Stage, Status};

/// Normal quest progress, in order (R3).
///
/// There is no `Botched` here, so asking [`Quest::advance_to`] for it does not
/// compile (R6):
///
/// ```compile_fail,E0599
/// use quest::{Progress, Quest};
///
/// let mut quest = Quest::new("Find the ring").unwrap();
/// let _ = quest.advance_to(Progress::Botched);
/// ```
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash)]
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

/// What a caller sees when asking a quest for its state.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum State {
    /// The quest is somewhere along its normal progress.
    Normal(Progress),
    /// The quest is botched. Its progress is kept but not reported (R4, R8).
    Botched,
}

/// Why an operation was rejected. The quest is unchanged (R13, R14).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum Rejection {
    /// The quest is botched, so it can neither advance nor be botched again.
    Botched,
    /// The quest is not botched, so there is nothing to undo.
    NotBotched,
    /// The quest is completed, which is final.
    Completed,
    /// The requested progress is not exactly one step ahead.
    NotNextStep {
        /// The quest's current progress.
        from: Progress,
        /// The progress that was requested.
        to: Progress,
    },
}

impl fmt::Display for Rejection {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Botched => f.write_str("the quest is botched"),
            Self::NotBotched => f.write_str("the quest is not botched"),
            Self::Completed => f.write_str("the quest is already completed"),
            Self::NotNextStep { from, to } => {
                write!(f, "{to:?} is not the next step after {from:?}")
            }
        }
    }
}

impl Error for Rejection {}

/// The given quest name was empty or only whitespace.
///
/// The contract only requires a name (R1). Rejecting blank ones is an extra
/// invariant of this implementation.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub struct EmptyName;

impl fmt::Display for EmptyName {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str("a quest needs a name that is not blank")
    }
}

impl Error for EmptyName {}

/// A named quest whose state is checked at run time.
///
/// ```
/// use quest::{Progress, Quest, Rejection, State};
///
/// let mut quest = Quest::new("Find the ring")?;
/// quest.advance_to(Progress::Mentioned)?;
/// quest.botch()?;
/// assert_eq!(quest.state(), State::Botched);
/// assert_eq!(quest.advance_to(Progress::Accepted), Err(Rejection::Botched));
///
/// quest.unbotch()?;
/// assert_eq!(quest.state(), State::Normal(Progress::Mentioned));
/// # Ok::<(), Box<dyn std::error::Error>>(())
/// ```
///
/// The fields are private, so [`Quest::new`] is the only way to make a quest
/// from scratch, and the name cannot be removed later (R1, R2):
///
/// ```compile_fail,E0616
/// use quest::Quest;
///
/// let mut quest = Quest::new("Find the ring").unwrap();
/// quest.name = String::new();
/// ```
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Quest {
    name: String,
    status: Status,
}

impl Quest {
    /// Creates a quest in the Unknown state (R2).
    ///
    /// The name is stored exactly as given, including surrounding whitespace.
    ///
    /// # Errors
    ///
    /// Returns [`EmptyName`] if the name is empty or only whitespace.
    pub fn new(name: impl Into<String>) -> Result<Self, EmptyName> {
        let name = name.into();
        if name.trim().is_empty() {
            return Err(EmptyName);
        }
        Ok(Self {
            name,
            status: Status::Open(Stage::Unknown),
        })
    }

    /// The quest's name.
    #[must_use]
    pub fn name(&self) -> &str {
        &self.name
    }

    /// The quest's observable state.
    #[must_use]
    pub fn state(&self) -> State {
        self.status.state()
    }

    /// Moves the quest to `to`, which must be exactly one step ahead (R5).
    ///
    /// # Errors
    ///
    /// Returns a [`Rejection`] if the quest is botched or completed, or if
    /// `to` is not the next step.
    pub fn advance_to(&mut self, to: Progress) -> Result<(), Rejection> {
        // `?` returns before the assignment, so a rejection changes nothing.
        self.status = self.status.advance_to(to)?;
        Ok(())
    }

    /// Botches the quest, keeping its progress (R7, R8).
    ///
    /// # Errors
    ///
    /// Returns a [`Rejection`] if the quest is already botched or completed.
    pub fn botch(&mut self) -> Result<(), Rejection> {
        self.status = self.status.botch()?;
        Ok(())
    }

    /// Restores the state from immediately before botching (R10).
    ///
    /// # Errors
    ///
    /// Returns a [`Rejection`] if the quest is not botched.
    pub fn unbotch(&mut self) -> Result<(), Rejection> {
        self.status = self.status.unbotch()?;
        Ok(())
    }

    pub(crate) fn status(&self) -> Status {
        self.status
    }
}
