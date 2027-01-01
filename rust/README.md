# Quest in Rust

Written and tested with Rust 1.100.1 (edition 2024). There are no dependencies.

From this directory:

```sh
cargo run                       # demo
cargo run --example typestate   # experiment
cargo test                      # contract tests
cargo clippy --all-targets      # linter
cargo fmt --check               # formatting
```

## Design

The whole implementation is [`src/lib.rs`](src/lib.rs). [`src/main.rs`](src/main.rs) is a demo, and [`tests/contract.rs`](tests/contract.rs) covers the rules.

```rust
let mut quest = Quest::new("Find the ring");
quest.advance_to(Progress::Mentioned)?;
quest.botch()?;
assert_eq!(quest.state(), State::Botched(Progress::Mentioned));
assert_eq!(quest.advance_to(Progress::Accepted), Err(Rejection::Botched));
```

- **Enums carry data.** `State` is either `Normal(Progress)` or `Botched(Progress)`. Botching wraps the progress, so unbotching only has to unwrap it. There is no separate flag.
- **Two enums, two questions.** `Progress` is what a caller can ask for, and `State` is what a quest reports. `Progress` has no `Botched`, so asking for it does not compile.
- **`match` is exhaustive, up to a point.** A new `Progress` step does not compile until `next` handles it. `advance_to` and `botch` end in a catch-all arm, so they would accept it silently: a second final state would need its own arm there.
- **`Result` carries the reason for a rejection**, and the compiler warns if a caller ignores it. Implementing `Display` and `Error` lets `Rejection` work with `?` and other error types.
- **Nothing is stored on rejection.** Each operation returns before it assigns.
- **A blank name panics.** A `Result` is for failures that a caller is expected to handle. A blank name is a mistake in the calling code, so `new` stops the program instead.
- **Operations take `&mut self`**, so nothing else can be reading or changing the quest at that moment.

## How the rules are enforced

| Rules | Enforced by |
| --- | --- |
| R1 name, R2 starts Unknown | Private fields and a single constructor, which panics if the name is blank |
| R6 no setting Botched | The type of `advance_to`, shown by a `compile_fail` documentation test |
| R4, R8 botching keeps progress | The data in `State::Botched` |
| R3, R5, R7, R9–R13 | Run-time checks, covered by tests |
| R14 rejection is distinguishable | `Result` |

One limit is deliberate: `State::Botched(Progress::Completed)` can be written down, although no operation on a quest produces it. Ruling it out needs a second progress enum without `Completed`, which cost more in clarity than it gained.

## Experiment: typestate

[`examples/typestate.rs`](examples/typestate.rs) is a separate, self-contained version in which the state is a type parameter:

```rust
let quest = Quest::new("Find the ring"); // Quest<Unknown>
let quest = quest.advance();             // Quest<Mentioned>
let quest = quest.botch();               // Quest<Botched<Mentioned>>
// quest.advance();                      // does not compile
```

- **Ownership** rules out stale quests: each step consumes the old one, so it cannot be advanced again. (A library would also put `Quest` in its own module with private fields, so that callers could not construct one in any state they like.)
- **An associated type**, `Unfinished::Next`, lets one `advance` method serve four states. `Completed` does not implement `Unfinished`, so it has no such method.

The cost is that quests in different states have different types. They cannot share a `Vec`, and a state loaded from a file is not known to the compiler. That is why it is an experiment here and not the main design. The Rust Book [develops the same idea](https://doc.rust-lang.org/book/ch18-03-oo-design-patterns.html), starting from trait objects.

The forbidden calls are comments in the example's `main`. `cargo test` compiles the example but does not check that those calls fail.
