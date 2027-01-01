# Quest in Blood

[Blood](https://github.com/anomalyco/blood) is a young compiled language with ownership checking,
typed failures, and services that functions must ask for. It calls itself early pre-alpha, so this
package pins the compiler version it was written for: **0.0.26**.

## Build, run, test

You need Blood 0.0.26 and Clang 16 or newer. From this directory:

```sh
blood check                       # types and ownership
blood lint
blood test                        # fetches the test-only `verify` package the first time
./forbidden.sh                    # code that breaks the contract must not compile
blood run --dev                   # the demo
blood build --dev -o quest-demo   # the demo as a binary
```

`--dev` turns optimization off. Blood 0.0.26 warns that Clang 23.1.5, used here, can miscompile
optimized builds, and that 23.1.8 fixes it. Optimized builds have not been tested. Blood 0.0.26 has
no formatter command.

| File | Contents |
| --- | --- |
| `quest.blood` | The quest, with no input or output |
| `demo.blood` | The demo, and all wording shown to a user |
| `quest_tests.blood` | Example tests, citing rule IDs |
| `contract_tests.blood` | Experiment: model checking |
| `demo_tests.blood` | Experiment: captured output |
| `forbidden.sh` | Snippets that the compiler must refuse |

## The design

```blood
priv enum Stage { Unknown, Mentioned, Accepted, Achieved }
priv enum Standing { Open { at: Stage }, Botched { at: Stage }, Completed }
pub struct Quest { priv name: str, priv standing: Standing }
```

- **Enums that rule out bad states.** `Botched` carries the stage it interrupted, and `Completed` has
  none, so a quest that is both completed and botched cannot be written down. Blood's
  [style guide][style] recommends this under "Which states are possible?".
- **Two public enums.** `State` is what a caller can see. `Progress` is what a caller can ask for, and
  it has no `Botched`.
- **`priv` fields.** Only code in the package's own `quest` namespace can build a `Quest` or write its
  fields. Other packages cannot read them either ([visibility][language]).
- **`mut` borrows.** `q.botch()` borrows the quest exclusively and changes it in place, so a refused
  operation never takes the quest away from the caller ([ownership][ownership]).
- **Typed failures.** `fails { Rejected }` is part of a signature. A caller must pass the failure on with
  `?`, handle it with `catch`, or turn it into a `Result` with `try` ([effects][effects]).
- **Services.** The demo can print only because it declares `needs { std.sys.Stdio }`. Nothing in
  `quest.blood` needs a service.

## How each rule is enforced

| Rule | Enforced | How |
| --- | --- | --- |
| R1 | By construction, and at run time | `Quest.new` is the only way in; it refuses a blank name |
| R2 | By construction | `Quest.new` always starts at Unknown |
| R3, R4 | By construction | The `Progress` and `State` enums |
| R5, R7, R9, R11 | At run time | Exhaustive `match` on the current standing |
| R6 | At compile time | `Progress` has no `Botched` |
| R8, R10 | By construction | `Botched` carries the earlier stage |
| R12 | By construction, and at run time | Completed cannot hold a botch; every operation on it is refused |
| R13 | By construction | Each operation assigns only after every check has passed |
| R14 | At compile time | Ignoring a possible `Rejected` is a compile error |

Refusing blank names, including Unicode whitespace, goes beyond R1, which only says that a quest has a
name. A name is otherwise stored exactly as given.

`q.clone()` makes an independent copy, as for any ordinary Blood value. The contract does not forbid it.

## Idioms

- Enum payloads for state, private fields, and a constructor that can fail
- `fails` rows for expected refusals, rather than a `bool`
- Presentation kept in the demo. A derived `Show` prints `State.Unknown`, which suits test output better
  than users
- Tests in `*_tests.blood` files, which ordinary builds skip

## Experiments

- **Model checking** (`contract_tests.blood`). The contract is written a second time as a small finite
  model. Blood's [`verify`][verify] library walks all nine reachable states, tries every action in each
  one, and compares the real quest with the model, including that a refused action changes nothing. A
  second test plants mistakes in the model to show that a mismatch is noticed. The conventional choice is
  example tests, which are here too.
- **Captured output** (`demo_tests.blood`). The test hands the demo an in-memory `Stdio` and reads back
  what it printed, without changing the demo ([testing][testing]). The conventional choice is to leave a
  demo untested.

## Alternatives considered

- **Typestate.** With `Quest<Unknown>` and `Quest<Mentioned>` as separate types, skipping a step or
  reusing an old quest is a compile error. But quests in different states then have different types, so
  a mixed list needs a wrapper enum and "get state" has little left to do.
- **A `linear` quest.** The compiler would refuse to drop or clone a quest silently, but every caller
  would have to end each quest explicitly. The contract asks for neither.
- **A refined name type**, such as `type Name = str where ...`. In 0.0.26 a refined `str` can only trap on a
  bad value, not report it.
- **`requires` clauses.** These trap as well, so a caller could not handle a refusal (R14).

## How it was made

Claude designed this from the contract, without opening the other implementations. The C version was
read only during verification, and no behavioral disagreement with the contract was found. A fresh
agent, started from the same session without its conversation, reviewed the code. It did see two short
messages from the developer, and it reported not relying on them.

[style]: https://github.com/anomalyco/blood/blob/v0.0.26/docs/guide/style.md
[language]: https://github.com/anomalyco/blood/blob/v0.0.26/skills/blood/references/language.md
[ownership]: https://github.com/anomalyco/blood/blob/v0.0.26/docs/guide/ownership.md
[effects]: https://github.com/anomalyco/blood/blob/v0.0.26/docs/guide/effects.md
[testing]: https://github.com/anomalyco/blood/blob/v0.0.26/docs/guide/testing.md
[verify]: https://github.com/anomalyco/blood/blob/v0.0.26/pkg/verify/README.md
