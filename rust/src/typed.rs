//! Experiment: the typestate pattern, where a quest's state is part of its
//! type.
//!
//! The conventional alternative is [`Quest`] alone. It suits quests whose state
//! is only known at run time, such as a list of quests in different states.
//!
//! ```
//! use quest::typed::{Botched, Mentioned, TypedQuest};
//!
//! let quest: TypedQuest<Mentioned> = TypedQuest::new("Find the ring")?.advance();
//! let quest: TypedQuest<Botched<Mentioned>> = quest.botch();
//! let quest: TypedQuest<Mentioned> = quest.unbotch();
//! # Ok::<(), quest::EmptyName>(())
//! ```
//!
//! # What does not compile
//!
//! Each example is a test that passes only if the code fails to compile.
//!
//! [`advance`](TypedQuest::advance) takes no target, so skipping a step cannot
//! even be expressed (R5). A completed quest has no next step (R12):
//!
//! ```compile_fail,E0599
//! # use quest::typed::TypedQuest;
//! let achieved = TypedQuest::new("Find the ring").unwrap().advance().advance().advance();
//! let completed = achieved.advance();
//! completed.advance();
//! ```
//!
//! It cannot be botched (R12):
//!
//! ```compile_fail,E0599
//! # use quest::typed::TypedQuest;
//! let achieved = TypedQuest::new("Find the ring").unwrap().advance().advance().advance();
//! let completed = achieved.advance();
//! completed.botch();
//! ```
//!
//! It cannot be unbotched (R12):
//!
//! ```compile_fail,E0599
//! # use quest::typed::TypedQuest;
//! let achieved = TypedQuest::new("Find the ring").unwrap().advance().advance().advance();
//! let completed = achieved.advance();
//! completed.unbotch();
//! ```
//!
//! A botched quest cannot advance (R9):
//!
//! ```compile_fail,E0599
//! # use quest::typed::TypedQuest;
//! let botched = TypedQuest::new("Find the ring").unwrap().botch();
//! botched.advance();
//! ```
//!
//! It cannot be botched again (R11):
//!
//! ```compile_fail,E0599
//! # use quest::typed::TypedQuest;
//! let botched = TypedQuest::new("Find the ring").unwrap().botch();
//! botched.botch();
//! ```
//!
//! A quest that is not botched cannot be unbotched (R11):
//!
//! ```compile_fail,E0599
//! # use quest::typed::TypedQuest;
//! let quest = TypedQuest::new("Find the ring").unwrap();
//! quest.unbotch();
//! ```
//!
//! Each step consumes the old quest, so a stale one cannot be reused:
//!
//! ```compile_fail,E0382
//! # use quest::typed::TypedQuest;
//! let quest = TypedQuest::new("Find the ring").unwrap();
//! let botched = quest.botch();
//! let mentioned = quest.advance();
//! ```

// `Sealed::STATUS` uses a private type on purpose: generic code in another crate
// can name the constant, but the compiler then rejects it for that type.
#![expect(private_interfaces, reason = "only this crate may use `STATUS`")]

use std::error::Error;
use std::fmt;
use std::marker::PhantomData;

use crate::status::{Stage, Status};
use crate::{EmptyName, Progress, Quest, State};

mod sealed {
    use crate::status::Status;

    /// Keeps other crates from adding states, and ties each marker type to the
    /// run-time status that it stands for.
    pub trait Sealed {
        const STATUS: Status;
    }
}

use sealed::Sealed;

/// A type that stands for a quest state. Sealed: other crates cannot add any.
pub trait QuestState: Sealed {}

/// A state that is neither botched nor completed.
pub trait Unfinished: QuestState {
    /// The state one step ahead (R5).
    type Next: QuestState;

    /// The same step, as the run-time value to ask [`Quest`] for.
    #[doc(hidden)]
    const TARGET: Progress;
}

// The markers are enums without variants: they exist only as types, and no
// value of them can ever be created.
macro_rules! marker {
    ($name:ident, $status:expr) => {
        #[doc = concat!("Marks a quest in the ", stringify!($name), " state.")]
        #[derive(Debug)]
        pub enum $name {}

        impl Sealed for $name {
            const STATUS: Status = $status;
        }

        impl QuestState for $name {}
    };
}

marker!(Unknown, Status::Open(Stage::Unknown));
marker!(Mentioned, Status::Open(Stage::Mentioned));
marker!(Accepted, Status::Open(Stage::Accepted));
marker!(Achieved, Status::Open(Stage::Achieved));
marker!(Completed, Status::Completed);

// The compiler needs to know the order of the types, so it has to be written
// here too. The assertion makes the build fail if it ever disagrees with the
// run-time rules.
macro_rules! step {
    ($from:ident => $to:ident) => {
        impl Unfinished for $from {
            type Next = $to;
            const TARGET: Progress = Progress::$to;
        }

        const _: () = assert!(
            matches!(
                $from::STATUS.advance_to($from::TARGET),
                Ok(next) if next.same($to::STATUS)
            ),
            "the typed step disagrees with the run-time rules"
        );
    };
}

step!(Unknown => Mentioned);
step!(Mentioned => Accepted);
step!(Accepted => Achieved);
step!(Achieved => Completed);

/// Marks a botched quest, remembering the state `S` to return to.
#[derive(Debug)]
pub struct Botched<S: Unfinished>(PhantomData<S>);

impl<S: Unfinished> Sealed for Botched<S> {
    // Derived from the run-time rules rather than restating them.
    const STATUS: Status = match S::STATUS.botch() {
        Ok(status) => status,
        Err(_) => panic!("every unfinished quest can be botched"),
    };
}

impl<S: Unfinished> QuestState for Botched<S> {}

/// A quest whose state `S` is known to the compiler.
///
/// It wraps an ordinary [`Quest`] and delegates to it, so the transition rules
/// are not implemented twice. `S` takes up no memory.
#[must_use = "each step returns a new quest and consumes the old one"]
pub struct TypedQuest<S: QuestState> {
    quest: Quest,
    state: PhantomData<S>,
}

// `#[derive(Debug)]` would generate `impl<S: QuestState + Debug>`. It adds the
// bound to every type parameter, whether or not a field needs it, so code that
// is generic over `S: QuestState` could not print a quest. No `S` is stored
// here, and `PhantomData<S>` is printable for any `S`, so the bound is left out.
impl<S: QuestState> fmt::Debug for TypedQuest<S> {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.debug_struct("TypedQuest")
            .field("quest", &self.quest)
            .field("state", &self.state)
            .finish()
    }
}

impl TypedQuest<Unknown> {
    /// Creates a quest in the Unknown state (R1, R2).
    ///
    /// # Errors
    ///
    /// Returns [`EmptyName`] if the name is empty or only whitespace.
    pub fn new(name: impl Into<String>) -> Result<Self, EmptyName> {
        Quest::new(name).map(Self::wrap)
    }
}

impl<S: QuestState> TypedQuest<S> {
    fn wrap(quest: Quest) -> Self {
        debug_assert_eq!(quest.status(), S::STATUS, "type and value disagree");
        Self {
            quest,
            state: PhantomData,
        }
    }

    /// The quest's name.
    #[must_use]
    pub fn name(&self) -> &str {
        self.quest.name()
    }

    /// The quest's observable state, as a run-time value.
    #[must_use]
    pub fn state(&self) -> State {
        self.quest.state()
    }
}

// The `expect` calls below cannot fail, and each is backed by a check during
// compilation. For `advance` it is the assertion in `step!`, and for `botch` it
// is `Botched<S>::STATUS`. For `unbotch` it is the block in `status.rs`, which
// shows that every botched status can be unbotched.
#[expect(clippy::missing_panics_doc, reason = "the panics are unreachable")]
impl<S: Unfinished> TypedQuest<S> {
    /// Moves the quest exactly one step ahead (R5).
    pub fn advance(mut self) -> TypedQuest<S::Next> {
        self.quest
            .advance_to(S::TARGET)
            .expect("typed steps follow the run-time rules");
        TypedQuest::wrap(self.quest)
    }

    /// Botches the quest, keeping its state in the type (R7, R8).
    pub fn botch(mut self) -> TypedQuest<Botched<S>> {
        self.quest
            .botch()
            .expect("every unfinished quest can be botched");
        TypedQuest::wrap(self.quest)
    }
}

#[expect(clippy::missing_panics_doc, reason = "the panic is unreachable")]
impl<S: Unfinished> TypedQuest<Botched<S>> {
    /// Returns the quest to the exact state it was botched in (R10).
    pub fn unbotch(mut self) -> TypedQuest<S> {
        self.quest
            .unbotch()
            .expect("every botched quest can be unbotched");
        TypedQuest::wrap(self.quest)
    }
}

/// Forgets the compile-time state. This always works.
impl<S: QuestState> From<TypedQuest<S>> for Quest {
    fn from(typed: TypedQuest<S>) -> Self {
        typed.quest
    }
}

/// Recovers the compile-time state by checking it once at run time.
///
/// This works for every state, including `Botched<S>`. [`Quest::state`] does not
/// report a botched quest's progress, but this crate can see it.
///
/// ```
/// use quest::Quest;
/// use quest::typed::{Botched, Mentioned, TypedQuest, Unknown};
///
/// let mut quest = Quest::new("Find the ring")?;
/// quest.botch()?;
///
/// // A wrong guess returns the quest instead of losing it.
/// let error = TypedQuest::<Botched<Mentioned>>::try_from(quest).unwrap_err();
/// let quest = TypedQuest::<Botched<Unknown>>::try_from(error.into_quest())?;
/// # Ok::<(), Box<dyn std::error::Error>>(())
/// ```
impl<S: QuestState> TryFrom<Quest> for TypedQuest<S> {
    type Error = WrongState;

    fn try_from(quest: Quest) -> Result<Self, WrongState> {
        if quest.status() == S::STATUS {
            Ok(Self::wrap(quest))
        } else {
            Err(WrongState(quest))
        }
    }
}

/// A [`Quest`] was not in the state requested by a conversion.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct WrongState(Quest);

impl WrongState {
    /// Takes back the quest, unchanged.
    #[must_use]
    pub fn into_quest(self) -> Quest {
        self.0
    }
}

impl fmt::Display for WrongState {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "quest {:?} is not in the requested state", self.0.name())
    }
}

impl Error for WrongState {}
