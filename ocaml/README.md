# OCaml

Written for OCaml 5.5.0 and dune 3.25.0. From this directory:

```sh
dune exec ./demo.exe  # run the demo
dune test             # run the tests
```

dune skips tests whose inputs have not changed, so a repeated `dune test` prints nothing. Use `dune test --force` to run them anyway.

The quest is in [quest.ml](quest.ml), and its public interface in [quest.mli](quest.mli). There are no dependencies beyond the standard library.

## What is interesting here

**The observable states extend the progress states.** `progress` and `state` are [polymorphic variants](https://ocaml.org/manual/5.5/polyvariant.html), and `state` is defined as `` [ progress | `Botched ] ``. Every progress is therefore also a state, without a wrapper or a second set of names. The compiler only needs to be told where to widen one into the other: `(quest.progress :> state)`. Ordinary variants could not share their constructors this way. They are still the better default, because polymorphic variants are checked less strictly: without a type annotation, a misspelled tag may simply be inferred as a new one.

**The interface hides the representation.** `quest.mli` declares `type t` without saying what it is, which makes it an [abstract type](https://ocaml.org/docs/modules). Other modules can hold a quest, but only `make` can create one, and the `botched` flag cannot be changed directly.

**Rejection is `None`.** Values are immutable, so an operation returns a new quest in an `option`, and the original is still there after a rejection. OCaml also has `result`, which can carry a reason, but the contract only asks that callers can tell rejection from success.

**A test for code that must not compile.** [forbidden.t](forbidden.t) is a [cram test](https://dune.readthedocs.io/en/stable/reference/cram.html), a shell transcript that dune replays and compares. It records the compiler's error messages, so a new compiler version may word them differently. If so, check the difference and accept it with `dune promote`.

OCaml's generalized algebraic data types could track each quest's progress in its type, so that skipping a step would not compile. They are not used: a quest whose progress is only known at run time would need another wrapper type, and run-time checks anyway.

## Who enforces what

- **Compiler**: `` `Botched `` cannot be set directly (R6), nothing can modify an existing quest (R13), and every quest comes from `make`.
- **Run time**: the name is not blank (R1), plus the initial state and the transition rules (R2, R4, R5, R7–R12). The tests cover these.
- **Caller**: continuing with the returned quest. Older values remain valid, so using one by mistake loses progress.

Blank means only ASCII whitespace, as defined by [`Char.Ascii.is_white`](https://ocaml.org/manual/5.5/api/Char.Ascii.html). A name made only of Unicode spaces, such as the no-break space (U+00A0), is accepted.
