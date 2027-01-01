//! The transition rules, kept apart from names, ownership, and presentation.
//!
//! This is the only place that decides what is allowed. [`Quest`] and the
//! typestate layer both delegate here.
//!
//! [`Quest`]: crate::Quest

use crate::{Progress, Rejection, State};

/// Progress of an unfinished quest: [`Progress`] without `Completed`.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum Stage {
    Unknown,
    Mentioned,
    Accepted,
    Achieved,
}

/// A quest's complete internal state.
///
/// Only the variants of unfinished quests carry a [`Stage`], so a quest that
/// is both completed and botched cannot be written down (R12).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum Status {
    Open(Stage),
    Botched(Stage),
    Completed,
}

impl Stage {
    const fn progress(self) -> Progress {
        match self {
            Self::Unknown => Progress::Unknown,
            Self::Mentioned => Progress::Mentioned,
            Self::Accepted => Progress::Accepted,
            Self::Achieved => Progress::Achieved,
        }
    }
}

impl Status {
    pub(crate) const fn state(self) -> State {
        match self {
            Self::Open(stage) => State::Normal(stage.progress()),
            Self::Botched(_) => State::Botched,
            Self::Completed => State::Normal(Progress::Completed),
        }
    }

    pub(crate) const fn advance_to(self, to: Progress) -> Result<Self, Rejection> {
        match (self, to) {
            (Self::Open(Stage::Unknown), Progress::Mentioned) => Ok(Self::Open(Stage::Mentioned)),
            (Self::Open(Stage::Mentioned), Progress::Accepted) => Ok(Self::Open(Stage::Accepted)),
            (Self::Open(Stage::Accepted), Progress::Achieved) => Ok(Self::Open(Stage::Achieved)),
            (Self::Open(Stage::Achieved), Progress::Completed) => Ok(Self::Completed),
            (Self::Open(stage), to) => Err(Rejection::NotNextStep {
                from: stage.progress(),
                to,
            }),
            (Self::Botched(_), _) => Err(Rejection::Botched),
            (Self::Completed, _) => Err(Rejection::Completed),
        }
    }

    pub(crate) const fn botch(self) -> Result<Self, Rejection> {
        match self {
            Self::Open(stage) => Ok(Self::Botched(stage)),
            Self::Botched(_) => Err(Rejection::Botched),
            Self::Completed => Err(Rejection::Completed),
        }
    }

    pub(crate) const fn unbotch(self) -> Result<Self, Rejection> {
        match self {
            Self::Botched(stage) => Ok(Self::Open(stage)),
            Self::Open(_) => Err(Rejection::NotBotched),
            Self::Completed => Err(Rejection::Completed),
        }
    }

    /// Equality for `const` code, where the derived `==` cannot be called.
    pub(crate) const fn same(self, other: Self) -> bool {
        match (self, other) {
            (Self::Open(a), Self::Open(b)) | (Self::Botched(a), Self::Botched(b)) => {
                a as u8 == b as u8
            }
            (Self::Completed, Self::Completed) => true,
            _ => false,
        }
    }
}

// Experiment: test the rules during compilation.
//
// Building the crate runs this block over every status and every operation. If
// a rule is broken, `cargo build` fails with the message of the failed
// assertion. The conventional alternative is a unit test.
//
// This is exhaustive testing, not formal verification: it executes each case
// and compares it with expectations written by hand. That is complete here only
// because there are so few cases.
//
// `while` loops and `matches!` stand in for iterators and `==`, which rely on
// traits that cannot be used in constants.
const _: () = {
    const STAGES: [Stage; 4] = [
        Stage::Unknown,
        Stage::Mentioned,
        Stage::Accepted,
        Stage::Achieved,
    ];
    const TARGETS: [Progress; 5] = [
        Progress::Unknown,
        Progress::Mentioned,
        Progress::Accepted,
        Progress::Achieved,
        Progress::Completed,
    ];

    let mut from = 0;
    while from < STAGES.len() {
        let open = Status::Open(STAGES[from]);
        let botched = Status::Botched(STAGES[from]);

        let mut to = 0;
        while to < TARGETS.len() {
            match open.advance_to(TARGETS[to]) {
                Ok(next) => {
                    assert!(to == from + 1, "R5: only the next step is allowed");
                    let expected = if to < STAGES.len() {
                        Status::Open(STAGES[to])
                    } else {
                        Status::Completed
                    };
                    assert!(next.same(expected), "R5: advancing reaches the target");
                }
                Err(_) => assert!(to != from + 1, "R5: the next step is allowed"),
            }
            assert!(
                matches!(botched.advance_to(TARGETS[to]), Err(Rejection::Botched)),
                "R9: a botched quest cannot advance"
            );
            to += 1;
        }

        assert!(
            matches!(open.botch(), Ok(next) if next.same(botched)),
            "R7, R8: botching keeps the stage"
        );
        assert!(
            matches!(botched.unbotch(), Ok(next) if next.same(open)),
            "R10: unbotching restores the stage"
        );
        assert!(
            matches!(botched.botch(), Err(Rejection::Botched)),
            "R11: botching twice is rejected"
        );
        assert!(
            matches!(open.unbotch(), Err(Rejection::NotBotched)),
            "R11: unbotching a quest that is not botched is rejected"
        );
        assert!(
            matches!(botched.state(), State::Botched),
            "R8: a botched quest reports Botched"
        );
        assert!(
            matches!(open.state(), State::Normal(p) if p as usize == from),
            "R3: an open quest reports its progress"
        );
        from += 1;
    }

    let done = Status::Completed;
    let mut to = 0;
    while to < TARGETS.len() {
        assert!(
            matches!(done.advance_to(TARGETS[to]), Err(Rejection::Completed)),
            "R12: a completed quest cannot move"
        );
        to += 1;
    }
    assert!(
        matches!(done.botch(), Err(Rejection::Completed))
            && matches!(done.unbotch(), Err(Rejection::Completed)),
        "R12: a completed quest cannot be botched or unbotched"
    );
    assert!(
        matches!(done.state(), State::Normal(Progress::Completed)),
        "R3: a completed quest reports Completed"
    );
};
