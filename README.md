# Quest

A small RPG quest state machine implemented in different programming languages.

The idea is to use the same familiar problem as a personal Hello World. Rather than learning a new language and solving a new problem at the same time, each implementation shows how that language approaches data modeling, state transitions, error handling, and testing.

Each implementation should be small enough to understand in its entirety, with around 100 lines of core code. Correctness and comprehensibility come first, then idiomatic usage, and only then the exploration of distinctive features. Some implementations include a small experiment, kept separate from the core.

This is a learning project, not a production game engine or a performance benchmark.

## Quest states

```text
Unknown -> Mentioned -> Accepted -> Achieved -> Completed
```

Any non-completed quest can be botched and subsequently restored to its previous state. Normal progression is strictly one step at a time.

The design is inspired by Tim Cain's quest system, with the deliberate addition of a quest name and stricter sequential progression. Cain describes forward-only progress, which allows skipping states, and a separate botched flag.

## Implementations

| Language | Directory |
| --- | --- |
| C | [c/](c/) |
| Rust | [rust/](rust/) |
| Python | [python/](python/) |
| Zig | [zig/](zig/) |
| Blood | [blood/](blood/) |
| Gleam | [gleam/](gleam/) |
| Swift | [swift/](swift/) |
| OCaml | [ocaml/](ocaml/) |
| Haskell | [haskell/](haskell/) |

The C implementation is the initial behavioral reference. Other languages are free to choose their own internal representation and idiomatic APIs.

### Running the C implementation

From the repository root:

```sh
cd c
cc -std=c99 -Wall -Wextra -Werror -pedantic main.c quest.c -o quest
./quest
```

### Limitations of the C implementation

The C operations follow the transition rules, but some invariants are left to the caller:

- `quest_init` checks the name and starts the quest as Unknown, but nothing forces callers to use it. `Quest q = {0};` starts as Unknown but has a null name.
- `quest_init` stores the pointer to the name, not a copy, so the text has to outlive the quest.
- The struct's fields are public, so code can bypass the operations and create states they would never produce, such as a quest that is both completed and botched.

These are limitations of this implementation, not exceptions to the contract. Other languages are encouraged to enforce these invariants more strongly where that stays simple.

## Adding a language

Start a fresh session, so that earlier conversations do not influence the design. In Claude Code, run:

```text
/implement-quest <language> [focus]
```

With another coding agent, ask it to follow [the workflow](.claude/skills/implement-quest/SKILL.md) for your chosen language. The workflow pauses after design for your approval, and includes a review by [an independent reviewer](.claude/agents/quest-reviewer.md), preferably in another fresh session.

## References

- [Tim Cain — Quest Implementation](https://www.youtube.com/watch?v=pw6tOlmwwYE)
- [Tim Cain — Botched Quests and Player Freedom](https://www.youtube.com/watch?v=2yUMsMuq1-w)
- [Arcanum Community Edition](https://github.com/alexbatalov/arcanum-ce) — a reverse-engineered implementation of the game engine, not Troika's original source.
  - [Quest header](https://github.com/alexbatalov/arcanum-ce/blob/main/src/game/quest.h)
  - [Quest implementation](https://github.com/alexbatalov/arcanum-ce/blob/main/src/game/quest.c)
- [Tim Cain's Arcanum editing guide](https://arcanumclub.org/workshop/manual/tim-cain-edit-guide)

See [CLAUDE.md](CLAUDE.md) for the behavioral specification and guidelines for coding agents.
