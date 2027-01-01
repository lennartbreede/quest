# Quest in Zig

Written and tested with Zig 0.17.1. Zig is pre-1.0 and changes between releases. From this directory:

```sh
zig run main.zig    # demo
zig test test.zig   # tests
```

A project this small needs no `build.zig`.

## Design

[`Quest.zig`](Quest.zig) is the whole implementation. The file has fields at its top level because [a Zig source file is a struct](https://ziglang.org/documentation/0.17.1/#Source-File-Structs).

```zig
var quest: Quest = .{ .name = "Find the ring" };
try quest.setState(.mentioned);
try quest.botch();
```

- **No constructor.** `name` has no default, so leaving it out does not compile. `state` defaults to unknown.
- **A [tagged union](https://ziglang.org/documentation/0.17.1/#Tagged-union) holds the state.** It is either `normal` or `botched`, and both carry the progress. Code can only reach the progress by saying which case it expects.
- **[Error unions](https://ziglang.org/documentation/0.17.1/#Errors) report rejection.** `Rejection!void` is either an error or nothing. Ignoring one does not compile.
- **`?Progress` is an optional.** `next()` returns `null` for completed, and `orelse` handles that case.

### A trap: reading a union while replacing it

```zig
quest.state = .{ .botched = quest.state.normal }; // wrong
```

The new value is built in place, so the tag changes before the old payload is read. `botch` avoids this by copying the payload first, with `|progress|`. See [result location semantics](https://ziglang.org/documentation/0.17.1/#Result-Location-Semantics).

## How the rules are enforced

R1 and R6 are enforced by the compiler: a missing name and `setState(.botched)` do not compile. The compiler also insists that a rejection is handled (R14). The other rules are checked at run time and covered by [`test.zig`](test.zig).

Two things are left to the caller:

- **The state can be overwritten.** Zig has no private fields, so `quest.state = ...` compiles anywhere, and so does starting a quest in another state.
- **The name is borrowed.** The quest stores a slice, not a copy, so the text has to outlive it.

## Experiment: running at compile time

Ordinary Zig functions can also run [during compilation](https://ziglang.org/documentation/0.17.1/#comptime). The last test in `test.zig` uses `comptime` to have the compiler advance and botch a quest, without any special version of the code.

The compiler also checks what it runs. With the trap above put back into `botch`, the tests no longer compile:

```text
error: access of union field 'normal' while field 'botched' is active
```
