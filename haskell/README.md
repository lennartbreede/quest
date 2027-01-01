# Quest in Haskell

Written for GHC 9.10.3, which [GHCup](https://www.haskell.org/ghcup/) installs. It needs only the `base` library that comes with GHC. From this directory:

```sh
runghc Demo.hs
runghc Tests.hs
```

[`runghc`](https://downloads.haskell.org/ghc/9.10.3/docs/users_guide/runghc.html) runs a program without leaving build artifacts. GHC ships no test framework, so the tests are a small program that exits with an error if a check fails.

## Design

**Operations return new quests.** Quests are immutable, so an operation has the type `Quest -> Maybe Quest`: `Nothing` means it was rejected, and the caller still has the original. The quest comes last, so that `>>=` can chain operations and stop at the first rejection:

```haskell
newQuest "Find the Water Chip" >>= setState Mentioned >>= botch
```

**A botched quest carries its progress.** `state` returns `Normal Accepted` or `Botched Accepted`, so there is no separate flag, and callers can see what unbotching would restore. `setState` takes only the `Progress` part, which has no botched value.

**The module hides the constructor.** `Quest` is an [abstract datatype](https://www.haskell.org/onlinereport/haskell2010/haskellch5.html#x11-1150005.8): other modules can name the type, but only `newQuest` makes one. Record syntax would undermine this. An exported field called `name` can be read, but also [updated](https://www.haskell.org/onlinereport/haskell2010/haskellch3.html#x8-540003.15.3) with `quest {name = ""}`, even if the constructor is hidden. `name` is therefore a plain function.

**`succ` is partial.** `succ Completed` type-checks but fails at run time, so `setState` compares positions with `fromEnum` instead.

**States are not tracked in the type.** With `DataKinds` and type families, advancing a completed quest could be a compile error. But a state known only at run time would then need an extra wrapper, and botching more type-level machinery. That is too much for five states.

## Enforcement

- **Compiler:** callers cannot make a quest without `newQuest` (R1, R2), set Botched directly (R6), or change an existing quest (R13).
- **Run time:** blank names (R1) and the other transition rules (R5, R7 to R12). Blank is decided by [`isSpace`](https://hackage.haskell.org/package/base-4.20.2.0/docs/Data-Char.html#v:isSpace), which includes Unicode spaces.
- **Left to the caller:** using the returned quest. Ignoring a result compiles, and the old quest stays valid.

`Botched Completed` is a `State` that callers can write down, but no operation puts it into a quest.
