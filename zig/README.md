# Quest in Zig

Written for and tested with Zig 0.17.1. Zig is pre-1.0, and its language and
build system change between releases. There are no dependencies.

From this directory:

```sh
zig build run               # run the demo
zig build test              # unit tests, the demo's build, and code that must not compile
zig build test --summary all
```

Add `-Doptimize=safe`, `fast`, or `small` to use another optimization mode.

## Layout

| File | Contents |
| --- | --- |
| [src/Quest.zig](src/Quest.zig) | the quest, and its unit tests |
| [src/proof.zig](src/proof.zig) | experiment: the rules checked during compilation |
| [src/typed.zig](src/typed.zig) | experiment: the status as part of the type |
| [src/root.zig](src/root.zig) | the public module |
| [src/main.zig](src/main.zig) | the demo |
| [test/must_not_compile.zig](test/must_not_compile.zig) | forbidden code, and the expected compiler messages |

## Design

```zig
pub const Status = union(enum) {
    in_progress: Unfinished,
    botched: Unfinished,
    completed,
};
```

`Status` is a [tagged union](https://ziglang.org/documentation/0.17.1/#Tagged-union).
A botched quest carries the progress to return to, and `Unfinished` has no
`completed`, so a quest that is both botched and completed cannot be written
down. Two more enums separate what a caller may request (`Progress`) from what
a caller may observe (`State`, which adds `botched`).

`setState`, `botch`, and `unbotch` change the quest in place and return an
[error union](https://ziglang.org/documentation/0.17.1/#Errors). Each has its
own error set, so a caller can handle exactly the rejections that are possible.
Zig refuses to compile code that ignores an error, even with `_ =`.

`Quest.zig` has fields at its top level, because
[a Zig source file is a struct](https://ziglang.org/documentation/0.17.1/#Source-File-Structs).

### Limits

- **No private fields.** `quest.status = .completed` compiles anywhere. The
  [style guide](https://ziglang.org/documentation/0.17.1/#Refrain-from-Underscore-Prefixes)
  says to document invariants instead of pretending that a field is private.
- **The name is borrowed.** The quest stores a slice, not a copy. If the caller
  frees or changes that memory, the name goes with it.

### A trap: reading a union while replacing it

```zig
quest.status = .{ .botched = quest.status.in_progress }; // wrong
```

The new value is built directly in `quest.status`, so the tag changes before
the old payload is read. In 0.17.1 this panics in the `debug` and `safe` modes.
In `fast` and `small` the check is gone, and it only appeared to work when
tried. `botch` and `unbotch` capture the payload in a `switch` first. See
[result location semantics](https://ziglang.org/documentation/0.17.1/#Result-Location-Semantics).

## How the contract is enforced

| Rule | Enforcement |
| --- | --- |
| R1 | Omitting the name does not compile. `init` rejects an empty one at run time. Keeping the text alive is a convention. |
| R2 | `init` always starts at unknown. A struct literal must state a status, but can state any: using `init` is a convention. |
| R3, R4 | By construction: `Progress` and `State`. |
| R5, R7, R9, R11 | At run time, by the operations. |
| R6 | By construction: `setState(.botched)` does not compile. |
| R8, R10 | By construction: the earlier progress is the payload of `botched`. |
| R12 | By construction for botched-and-completed. Otherwise at run time. |
| R13 | At run time: each operation checks first, then makes one assignment. |
| R14 | Error unions. Ignoring a rejection does not compile. |

All run-time rules hold only for callers that leave `status` alone. The proof
below checks the operations, not their callers.

An empty name is treated as no name. The contract does not say so explicitly.

## Idioms

- a tagged union and exhaustive `switch`, without `else`
- a specific error set for each operation
- a file as a struct, with its tests beside the code
- no default for `status`, since
  [a default must not hide an invariant](https://ziglang.org/documentation/0.17.1/#Faulty-Default-Field-Values)
- output through a `*std.Io.Writer` that the caller supplies

Checking code that must not compile is less common in applications, but uses
the build system's own `expect_errors`. Two control cases must compile, which
shows that the others fail because of their bodies and not the template.

## Experiments

### Compile-time proof

Ordinary Zig code can run
[during compilation](https://ziglang.org/documentation/0.17.1/#comptime).
`proof.zig` runs the real operations on all nine statuses that the types can
represent, and compares them with a separate model. If a transition rule
breaks, every program that uses `Quest` stops compiling:

```text
error: R5, R9, R12: setState(.accepted) on unknown was accepted
```

It is exhaustive for transitions because the state space is tiny. Names are
unlimited, so for R1 it only tries one valid name and an empty one. The conventional alternative
is run-time tests, which are also here.

### Typestate

In `typed.zig` the status is a parameter of the type. Each operation returns a
quest of another type, and a forbidden one does not compile:

```text
error: setState(.accepted) rejected: NotNextState
```

The return type is computed by running `Quest`'s own operations during
compilation, so the rules are not written twice. At run time only the name
remains.

Two limits make this an experiment. The status must be known at compile time,
so it does not suit a quest driven by player input. And Zig has no move
semantics: the old value stays usable after an operation, so a caller can take
two conflicting paths from it. A test demonstrates this. As with `Quest`, a
struct literal such as `TypedQuest(.completed){ .name = "" }` also bypasses
`init`.

## Alternatives considered

- **An `opaque` handle** would hide the fields, and so protect R2 and R5 from
  direct assignment. It needs an allocation, a `destroy`, and pointer casts,
  which is unusual for such a small value.
- **An owned name** would end the lifetime convention, but needs an allocator
  and `deinit`. Copying the struct could then free the name twice.
- **Zig's built-in fuzzer** can test random sequences of operations. The proof
  already covers every status, so it would add little here.
- **Generating `Unfinished`** from `Progress` by reflection works, but is
  harder to read than four names.
- **A labeled `switch`** suits state machines that drive themselves in a loop.
  Here, callers decide each transition.

Sources: the [language reference](https://ziglang.org/documentation/0.17.1/),
the [0.17.0 release notes](https://ziglang.org/download/0.17.0/release-notes.html),
and the standard library source shipped with the compiler.
