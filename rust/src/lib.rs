//! A small RPG quest state machine, written to explore Rust.
//!
//! - [`Quest`] is the conventional implementation. Its state is a run-time
//!   value, and a forbidden operation returns a [`Rejection`].
//! - [`typed::TypedQuest`] is an experimental layer over it. The state is part
//!   of the type, and a forbidden operation does not compile.
//!
//! Rule IDs such as R5 refer to the behavioral contract in the repository's
//! `CLAUDE.md`.

mod quest;
mod status;
pub mod typed;

pub use quest::{EmptyName, Progress, Quest, Rejection, State};
