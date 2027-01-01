# Agent instructions

## Purpose

This repository is a personal programming language exploration project. The quest system is a familiar problem used to study unfamiliar languages. The primary objective is to teach the developer about a language, not to implement the fastest, shortest, or most production-ready quest system.

Each implementation should be small enough to understand in its entirety, usually around 100 lines of primary code. This is a guideline, not a code-golf target: never trade clarity for lines. Tests, the demo, and separate experiments do not count towards it.

Within that size, prefer idiomatic code that shows what is distinctive about the language over a mechanical translation of the C implementation. Every type, abstraction, and check should earn its place by making the code clearer or teaching something about the language. Keep more elaborate experiments outside the primary implementation, and only where they teach enough to justify their complexity.

## Repository boundaries

- Work from the repository root. Each language has its own directory (e.g. `c/`, `rust/`, `swift/`).
- Read these instructions and the code you are changing before making changes. When implementing a new language, keep other implementations closed until verification, so that each design is independent.
- Only implement or modify the language or files explicitly requested. Do not refactor other implementations or create new language directories without instruction.
- Do not change the shared behavioral specification, reference implementation, or repository-wide conventions to accommodate a new language. Flag conflicts or propose changes first.
- Do not commit, push, open pull requests, or create remote repositories without explicit permission.
- Do not add dependencies merely for convenience, or generate unnecessary infrastructure. Explain any dependency or tooling requirement.
- Never overwrite or revert the developer's unrelated changes. Keep generated binaries and build artifacts out of version control.

## Behavioral specification

The following contract is independent of language, naming conventions, representation, and implementation strategy. Rule IDs are stable, so that tests and documentation can cite them.

- **R1**: Every quest has a name.
- **R2**: Every quest starts in the Unknown state.
- **R3**: The normal states are, in order:
  1. Unknown — the player has not heard about the quest.
  2. Mentioned — the player knows about the quest but has not accepted it.
  3. Accepted — the player has agreed to undertake it.
  4. Achieved — the objective is fulfilled but the quest has not been turned in.
  5. Completed — the quest has been turned in and is finished.
- **R4**: Botched is a special observable state, rather than another step in normal progress.

### Transitions

- **R5**: Normal progression advances exactly one state at a time. Backward transitions, skipped states, and attempts to set the current state do not change the quest.
- **R6**: Setting a quest's normal state directly to Botched is forbidden. Botching is a separate operation.
- **R7**: Any non-completed, non-botched quest can become Botched, including an Unknown quest.
- **R8**: Botching preserves its underlying progress, and querying a botched quest reports Botched.
- **R9**: While botched, a quest cannot advance.
- **R10**: Unbotching restores the state from immediately before botching.
- **R11**: Botching a quest that is already botched is rejected without changing it. So is unbotching a quest that is not currently botched, whether or not it has been botched before.
- **R12**: Completed is terminal: it cannot advance, regress, be botched, or be unbotched.
- **R13**: Rejected operations must leave the quest unchanged.
- **R14**: Callers can distinguish a rejected operation from a successful one, by any mechanism idiomatic to the language, including compile-time rejection.

The four semantic operations are: get state, set state, botch, and unbotch. Choose names, types, properties, functions, methods, and error handling appropriate to the target language. These are not mandated function signatures.

For a language with a type system that makes a forbidden operation unrepresentable, that is a valid enforcement of the contract; do not reintroduce invalid states just to simulate C.

### Design scope

Keep the quest independent of quest givers, NPCs, dialogue, persistence, global managers, and game-world entities. These are separate exercises unless requested.

The C implementation is a behavioral reference, not a representation or API template. The project deliberately requires one-step progression and adds a name. Enforce the contract's invariants, including the name and initial state, where the language makes that simple, even where C leaves them to the caller. Operations must never break a rule. If making an invalid value unrepresentable would need extra types or conversions, private state and tests are enough; document the limit. Do not add invariants that the contract does not ask for.

## Implementing a language

When asked to implement a language, follow [the implementation workflow](.claude/skills/implement-quest/SKILL.md). It covers research, design, implementation, verification, independent review, and documentation, and pauses for the developer's approval after design. In Claude Code, the developer starts it with `/implement-quest <language>`; other agents can read and follow the file directly.

The independent reviewer's instructions are in [quest-reviewer.md](.claude/agents/quest-reviewer.md).

For any change, report actual verification results, including failures and tooling limitations. Do not claim that a program compiles or tests pass unless verified. Leave final acceptance and Git commits to the developer.
