//! Experiment: the typestate pattern, where a quest's state is part of its type.
//!
//! A forbidden operation is not rejected at run time: it does not compile. The
//! conventional alternative is `Quest` in `src/lib.rs`, which suits quests whose
//! state is only known at run time.

use std::fmt::Debug;

#[derive(Debug)]
struct Unknown;
#[derive(Debug)]
struct Mentioned;
#[derive(Debug)]
struct Accepted;
#[derive(Debug)]
struct Achieved;
#[derive(Debug)]
struct Completed;

/// Wraps the state to return to (R8, R10).
#[derive(Debug)]
struct Botched<S>(S);

/// A state that can advance and be botched: all but `Completed` and `Botched`.
trait Unfinished {
    /// The type of the following state, for use in signatures.
    type Next;
    /// The value of that type, to store in the quest.
    const NEXT: Self::Next;
}

impl Unfinished for Unknown {
    type Next = Mentioned;
    const NEXT: Mentioned = Mentioned;
}

impl Unfinished for Mentioned {
    type Next = Accepted;
    const NEXT: Accepted = Accepted;
}

impl Unfinished for Accepted {
    type Next = Achieved;
    const NEXT: Achieved = Achieved;
}

impl Unfinished for Achieved {
    type Next = Completed;
    const NEXT: Completed = Completed;
}

struct Quest<S> {
    name: String,
    state: S,
}

impl Quest<Unknown> {
    fn new(name: impl Into<String>) -> Self {
        let name = name.into();
        assert!(!name.trim().is_empty(), "a quest needs a name");
        Quest {
            name,
            state: Unknown,
        }
    }
}

// Every step takes `self` by value, so the old quest cannot be used again.
impl<S: Unfinished> Quest<S> {
    fn advance(self) -> Quest<S::Next> {
        Quest {
            name: self.name,
            state: S::NEXT,
        }
    }

    fn botch(self) -> Quest<Botched<S>> {
        Quest {
            name: self.name,
            state: Botched(self.state),
        }
    }
}

impl<S> Quest<Botched<S>> {
    fn unbotch(self) -> Quest<S> {
        Quest {
            name: self.name,
            state: self.state.0,
        }
    }
}

fn show<S: Debug>(quest: &Quest<S>) {
    println!("{}: {:?}", quest.name, quest.state);
}

// Uncomment any of the forbidden calls to see the compiler reject it.
fn main() {
    let mentioned: Quest<Mentioned> = Quest::new("Find the ring").advance();
    show(&mentioned);
    // mentioned.unbotch(); // R11: it is not botched

    let botched: Quest<Botched<Mentioned>> = mentioned.botch();
    show(&botched);
    // mentioned.advance(); // `botch` consumed this quest
    // botched.advance(); // R9
    // botched.botch(); // R11

    let completed: Quest<Completed> = botched.unbotch().advance().advance().advance();
    show(&completed);
    // completed.advance(); // R12
    // completed.botch(); // R12
    // completed.unbotch(); // R12
}
