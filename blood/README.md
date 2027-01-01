# Quest in Blood

[Blood](https://github.com/anomalyco/blood) is a young compiled language with ownership checking, typed failures, and services that functions must ask for. It calls itself early pre-alpha, so `package.blood` pins the version used here, **0.0.26**. It also needs Clang 16 or newer. From this directory:

```sh
blood run         # demo
blood test        # tests
./forbidden.sh    # code that breaks the contract must not compile
blood lint
```

## Design

[`quest.blood`](quest.blood) is the whole implementation.

```blood
let q = quest.Quest.new("Find the lost cat")?
q.set_state(.Mentioned)?
q.botch()?
assert q.state() == .Botched(.Mentioned)
```

- **The rules are one `match`.** `set_state` matches the current state and the requested one together, so its first four lines list every allowed step.
- **Enums carry data.** `Botched` holds the progress to return to, so nothing is saved separately.
- **Failures are part of the signature.** `fails { Rejected }` obliges the caller to pass the failure on with `?`, handle it with `catch`, or turn it into a `Result` with `try` ([effects][effects]).
- **`mut` borrows the quest.** `q.botch()` changes it in place, and a rejected operation never takes it away from the caller ([ownership][ownership]).
- **Side effects are declared too.** The demo can print only because it declares `needs { std.sys.Stdio }`. Nothing in `quest.blood` needs a service.

## How the rules are enforced

- **By the compiler**, and checked by `forbidden.sh`: a quest can only be made by `Quest.new` (R1, R2), its state cannot be written from outside (R5), Botched cannot be requested (R6), and a rejection has to be handled, or discarded explicitly (R14).
- **At run time**, and covered by `quest_tests.blood`: everything else, including that the name is not blank (R1).

## Experiment: a captured service

Since the demo has to ask for `Stdio`, a test can hand it a different one. The last test in `quest_tests.blood` provides an in-memory version and reads back what the demo printed, without any change to the demo ([testing][testing]).

[effects]: https://github.com/anomalyco/blood/blob/v0.0.26/docs/guide/effects.md
[ownership]: https://github.com/anomalyco/blood/blob/v0.0.26/docs/guide/ownership.md
[testing]: https://github.com/anomalyco/blood/blob/v0.0.26/docs/guide/testing.md
