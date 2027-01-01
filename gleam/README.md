# Gleam

Written for Gleam 1.19.2 on Erlang/OTP 29. From this directory:

```sh
gleam dev   # run the demo
gleam test  # run the tests
```

The quest is in [src/quest.gleam](src/quest.gleam). It uses `gleam_stdlib`, the standard library, and the tests use `gleeunit`. Gleam downloads both on the first build.

## What is interesting here

**One type is both stored and reported.** `Botched(from: Progress)` carries the progress that `unbotch` restores, so there is no separate flag to keep in sync. `set_state` takes only a `Progress`, so asking it for `Botched` is a type error.

**The transition table is a pattern.** `set_state` matches on the current state and the target together, and lists the four legal steps as [alternative patterns](https://tour.gleam.run/flow-control/alternative-patterns/). Everything else is rejected.

**Rejection cannot damage a quest.** Gleam values are immutable, so each operation that changes a quest returns a [`Result`](https://tour.gleam.run/data-types/results/) with a new quest, and the original is still there after an `Error`. The error is `Nil`, which is [the convention](https://gleam.run/documentation/conventions-patterns-and-anti-patterns/) when there is nothing to add about a failure.

**Only the module can make a quest.** `Quest` is an [opaque type](https://tour.gleam.run/advanced-features/opaque-types/): other Gleam modules can hold one, but not construct it or access its fields.

Gleam is best known for concurrent processes on the Erlang virtual machine. They are not used here: a quest has no concurrency, and a process would only hide a plain value.

## Who enforces what

- **Compiler**: `new` requires a name (R1), `Botched` cannot be set directly (R6), and nothing can modify an existing quest (R13).
- **Run time**: the name is not blank (R1), plus the initial state and all the transition rules (R2, R4, R5, R7–R12). The tests cover these.
- **Caller**: continuing with the returned quest. Older values remain valid, so using one by mistake loses progress. The compiler warns when a `Result` is ignored altogether.

Blank means blank to [`string.trim`](https://hexdocs.pm/gleam_stdlib/gleam/string.html#trim), which does not count some Unicode spaces, such as the no-break space (U+00A0). A name made only of those is accepted.

`State` on its own can express `Botched(from: Completed)`, but no quest ever reaches it.
