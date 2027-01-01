# Quest in Rust

The quest system twice over: a conventional version checked at run time, and an experimental layer on top that moves the checks into the type system.

Written and tested with Rust 1.100.1 (edition 2024). Older versions are untested. There are no dependencies.

## Build, run, and test

From this directory:

```sh
cargo run                    # demo
cargo test                   # all tests, including documentation examples
cargo clippy --all-targets   # linter
cargo fmt --check            # formatting
cargo doc --open             # API documentation
```

## Tour

| File | Contents |
| --- | --- |
| [`src/status.rs`](src/status.rs) | The transition rules, and their compile-time tests |
| [`src/quest.rs`](src/quest.rs) | `Quest`, the conventional API |
| [`src/typed.rs`](src/typed.rs) | `TypedQuest`, the typestate layer |
| [`src/main.rs`](src/main.rs) | The demo |
| [`tests/`](tests) | Conventional tests of both public APIs |

The four operations are `state`, `advance_to`, `botch`, and `unbotch`:

```rust
let mut quest = Quest::new("Find the ring")?;
quest.advance_to(Progress::Mentioned)?;
quest.botch()?;
assert_eq!(quest.advance_to(Progress::Accepted), Err(Rejection::Botched));
```

Each operation works out the new status before storing it. The `?` operator returns early on a rejection, so the assignment never happens and the quest is unchanged:

```rust
self.status = self.status.advance_to(to)?;
```

### Why four enums?

| Enum | Visible to | Answers |
| --- | --- | --- |
| `Progress` | Callers | Which state can I ask for? |
| `State` | Callers | What does the quest report? |
| `Stage` | This crate | How far along is an unfinished quest? |
| `Status` | This crate | What is stored? |

Each one leaves out something that would be wrong in its role:

- `Progress` has no `Botched`, so requesting it does not compile (R6).
- `State` has `Botched`, but says nothing about the progress behind it.
- `Stage` has no `Completed`, so `Status::Botched(stage)` cannot describe a quest that is both botched and completed (R12).

**The cost** is real. Four state names appear in both `Progress` and `Stage`, a function converts between them, and a reader has to learn which enum is which. Adding a state would mean changing several places, although the compiler points out most of them because a `match` must cover every case.

**The conventional alternative** is a struct with `progress` and `botched` fields, which needs neither `Stage` nor `Status`. It is shorter, and with private fields it would be just as correct from the outside. However, it can represent a botched, completed quest, so every function inside the crate has to avoid creating one.

For production code this small, either is reasonable. Here the duplication is worth it because it shows a central Rust habit: choose types that cannot hold an invalid value, and there is no invalid value to check for. `Progress` and `State` would be worth separating in either design.

## How the rules are enforced

| Rule | `Quest` | `TypedQuest` |
| --- | --- | --- |
| R1 name, R2 starts Unknown | Private fields and a single constructor | Same |
| R3 order, R5 one step | Run time | By construction: `advance` takes no target |
| R4, R8 Botched is observable, progress is kept | By construction: `Status::Botched` holds the stage | By construction: `Botched<S>` holds the state |
| R6 no setting Botched | By construction | By construction |
| R7 botch any unfinished quest | Run time | By construction |
| R9 no advancing while botched | Run time | By construction |
| R10 unbotching restores | Run time | By construction: returns to `S` |
| R11 no botching twice or unbotching when not botched, R12 Completed is final | Run time | By construction |
| R13 rejection changes nothing | Run time: computed before it is stored | Rejected code never runs |
| R14 rejection is distinguishable | `Result` with a reason | Compile error |

### An extra invariant: names cannot be blank

The contract requires a name but does not say what counts as one. This implementation additionally rejects names that are empty or consist only of whitespace, as defined by [`str::trim`](https://doc.rust-lang.org/std/primitive.str.html#method.trim). That is a choice made here, not a contract rule. Other names are stored exactly as given, and invisible characters that are not whitespace, such as a zero-width space, are accepted.

## Idioms

- **Enums that carry data**, matched exhaustively.
- **`Result` for expected failures**, with error types that implement [`Error`](https://doc.rust-lang.org/std/error/trait.Error.html). The compiler warns if a caller ignores one.
- **Borrowing for control:** operations that change a quest take `&mut self`, so nothing else can be using it at that moment.
- **`From` for conversions that always work and `TryFrom` for those that may not.**
- **Examples in documentation are tests**, run by `cargo test`.

## Experiments

### 1. Typestate

In `TypedQuest<S>`, the state `S` is part of the type, so calling a forbidden operation does not compile:

```rust
let quest = TypedQuest::new("Find the ring")?  // TypedQuest<Unknown>
    .advance()                                 // TypedQuest<Mentioned>
    .botch();                                  // TypedQuest<Botched<Mentioned>>
// quest.advance();                            // error: trait bounds not satisfied
let quest = quest.unbotch();                   // TypedQuest<Mentioned>
```

Features to notice:

- **Ownership:** each step takes `self` by value, so the old quest cannot be used again. Without this, a stale `TypedQuest<Unknown>` could be advanced twice.
- **Associated types:** `Unfinished::Next` lets one `advance` method serve four states. `Completed` does not implement `Unfinished`, so it has no such method.
- **Types without values:** the markers are enums with no variants. [`PhantomData`](https://doc.rust-lang.org/std/marker/struct.PhantomData.html) mentions them without storing anything, so `TypedQuest` is the same size as `Quest`.
- **A [sealed trait](https://rust-lang.github.io/api-guidelines/future-proofing.html)** stops other crates from inventing states.

**The rules are not written twice.** `TypedQuest` wraps a `Quest` and calls its operations. The order of the steps does have to be repeated, because the compiler needs it in terms of types, but the build fails if it disagrees with the rules in `status.rs`.

**The conventional alternative** is `Quest` alone. Quests in different states have different types, so they cannot share a `Vec`, and a state loaded from a file is only known at run time. The Rust Book compares both approaches in [its chapter on the state pattern](https://doc.rust-lang.org/1.100.1/book/ch18-03-oo-design-patterns.html).

#### Where `derive` falls short

`TypedQuest` implements `Debug` by hand, although `#[derive(Debug)]` would compile. The derived version is roughly this:

```rust
impl<S: QuestState + Debug> Debug for TypedQuest<S> { /* ... */ }
```

`derive` adds the `Debug` bound to every type parameter, without checking whether the fields need it. Here they do not: no `S` is stored, and `PhantomData<S>` can be printed for any `S`. The extra bound goes unnoticed with a specific type such as `TypedQuest<Unknown>`, but breaks generic code:

```rust
fn print<S: QuestState>(quest: &TypedQuest<S>) {
    println!("{quest:?}"); // with derive: error, `S` doesn't implement `Debug`
}
```

Writing the implementation by hand leaves the bound out. The alternative is to make `Debug` a supertrait of `QuestState`, which is shorter but demands something of the markers only to satisfy `derive`. Other derivable traits behave the same way. The documentation for [`Clone`](https://doc.rust-lang.org/std/clone/trait.Clone.html#derivable) describes it.

#### Converting a botched `Quest`

`TypedQuest::<S>::try_from(quest)` checks the state once and then lets the compiler take over. On a mismatch, the error gives the quest back.

Botched quests look like a problem, since `state()` reports only `Botched` and not the progress needed to choose `Botched<S>`. That is a restriction of the public API, not an impossibility:

- The progress is still stored. The conversion is part of this crate, so it can read it and works for every state.
- Another crate could manage without that access by unbotching, converting, and botching again.

What remains impossible is having the compiler work out `S` from a run-time value. The caller has to name the state it expects.

Progress is unreported rather than secret: a caller can also find it by unbotching a copy or printing the quest with `{:?}`.

### 2. Testing during compilation

The transition rules are `const fn`, so a [constant](https://doc.rust-lang.org/1.100.1/reference/const_eval.html) in `status.rs` can run them over every status and operation while the crate compiles. Breaking a rule breaks the build:

```text
error[E0080]: evaluation panicked: R7, R8: botching keeps the stage
```

The code there uses `while` loops and a handwritten `same` function, because `for` and the derived `==` rely on traits that cannot be used in constants.

**The conventional alternative** is a unit test. This crate has ordinary tests as well, and they do not depend on the experiment: with the compile-time checks removed, they still caught every rule broken on purpose during review.

## What the checks do and do not show

These techniques are easy to confuse:

| Technique | What it establishes |
| --- | --- |
| Ordinary tests | The cases that were run behave as expected. |
| Compile-time tests | The same, but run by the compiler, so a failing crate cannot be built. |
| Type checking | No program that compiles, without `unsafe`, can make certain mistakes, such as advancing a `TypedQuest<Completed>`. |
| Formal verification | A tool proves that code meets a stated specification for all inputs it covers. |

**This project does not use formal verification.** The compile-time block executes each case and compares it with expectations written by hand. It happens to cover every case because there are only nine statuses and seven operations, counting each target of `advance_to` separately. That does not extend to larger problems, and it does not cover the code around the rules, such as `Quest::new`. Mistaken expectations would also go unnoticed.

Type checking does prove something about all programs, but only what the types express. It does not prove that they express the contract correctly. [Kani](https://model-checking.github.io/kani/) is a tool for formally verifying Rust. It was left out because it needs a separate installation and would add little for a state space this small.

**Limits of the `compile_fail` tests.** These pass if an example fails to compile for any reason, even a typo. Their error codes, such as `E0382`, are only checked by nightly Rust. On the version above, this runs the same check:

```sh
RUSTC_BOOTSTRAP=1 cargo test --doc
```

It enables unstable features in the stable compiler, so use it only as an occasional check. All the examples passed it when this was written.

## Alternatives considered

- **Typestate without `Quest` underneath:** purer, but it cannot handle states known only at run time.
- **Generating the enums with a macro:** less repetition, but it would hide the types this project exists to show. Small macros are used only for the repetitive marker types.
- **Async functions or coroutines:** Rust compiles these to state machines, but their current state cannot be inspected, which `state()` requires.

The design was based on the behavioral contract, but it was made in a session that had already read the C implementation, so it is not fully independent of it.
