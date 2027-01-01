# Quest in Python

The quest system twice over: a conventional class, and an experimental version whose state is a paused generator. Both have the same operations and pass the same contract tests.

Written and tested with Python 3.14.7. Older versions are untested. Running and testing need only the standard library. The optional static check uses mypy 2.5.0, and the code is formatted with Black 26.5.1.

## Run and test

From this directory:

```sh
python demo.py                          # demo
python -m unittest                      # all run-time tests
python -m unittest test_differential    # only the comparison of both versions
python check_typing.py                  # the typing experiment; needs uv
black --check .                         # formatting
```

`check_typing.py` runs the command below, which can also be used directly. `uvx` downloads mypy into uv's cache the first time, without adding it to the project. The empty `--config-file=` makes mypy ignore any personal configuration, so the result is the same for everyone.

```sh
uvx mypy==2.5.0 --config-file= --strict --python-version 3.14 .
```

Used directly, it **should** report eight errors and exit with status 1, because [`typing_rejected.py`](typing_rejected.py) is wrong on purpose. The script succeeds only if mypy reports exactly those errors and no others.

## Tour

| File | Contents |
| --- | --- |
| [`quest.py`](quest.py) | The states, `TransitionError`, and `Quest`, the conventional version |
| [`generator_quest.py`](generator_quest.py) | `life_cycle`, the generator, and `GeneratorQuest`, which wraps it |
| [`demo.py`](demo.py) | The same story told with both versions |
| [`test_quest.py`](test_quest.py) | The contract, tested on both versions |
| [`test_differential.py`](test_differential.py) | A comparison of both versions on every short sequence of operations |
| [`typing_accepted.py`](typing_accepted.py), [`typing_rejected.py`](typing_rejected.py), [`check_typing.py`](check_typing.py) | The typing experiment |

The operations are reading `state`, assigning `state`, `botch()`, and `unbotch()`:

```python
quest = Quest("Rats in the Cellar")
quest.state = QuestState.MENTIONED
quest.botch()
quest.state = QuestState.ACCEPTED   # raises TransitionError
```

A rejected operation raises `TransitionError`, which carries the `current` and `attempted` states. Every check comes before the first assignment to the quest, so a rejected operation has nothing to undo.

`Quest` stores its progress and a botched flag separately. Botching only sets the flag, so there is no previous state to remember or restore.

### Properties and descriptors

`quest.state = ...` looks like a plain assignment, but calls a method. `state` is a [property](https://docs.python.org/3.14/library/functions.html#property), and properties are one use of a more general mechanism, the [descriptor protocol](https://docs.python.org/3.14/howto/descriptor.html).

A descriptor is an object stored on a class that defines `__get__`, `__set__`, or `__delete__`. When Python looks up `quest.state`, it finds the property object on `Quest` and calls its `__get__`, which calls the getter. Assignment goes through `__set__`, which calls the setter. A property always defines both methods, so a missing setter means that `__set__` raises `AttributeError`. That is why `name` is read-only.

`__slots__` uses the same protocol: Python [creates a descriptor](https://docs.python.org/3.14/reference/datamodel.html#slots) for each listed name. Writing a custom descriptor pays off when several attributes or classes share the same access logic. Here only `state` needs it, so a property is enough.

## The generator experiment

This is the heart of `life_cycle`:

```python
command = yield QuestState.UNKNOWN
for current, successor in pairwise(PROGRESSION):
    while command is not successor:
        if command is Signal.BOTCH:
            command = yield QuestState.BOTCHED
            while command is not Signal.UNBOTCH:
                command = yield None
            command = yield current
        else:
            command = yield None
    command = yield successor
while True:
    yield None
```

### Suspension represents progress

Calling a generator function does not run its body. It returns a generator, which runs until it reaches a `yield` and then [stops there](https://docs.python.org/3.14/reference/expressions.html#yield-expressions), keeping its local variables and its position in the code.

That suspended execution *is* the quest's state. Two parts of it matter:

- The **position** says whether the quest is botched. A botched quest is waiting at one of the two `yield`s in the botched block.
- The **loop** holds the progress, through its local variables and how far `pairwise` has been consumed.

Neither part is enough alone. A Mentioned quest and an Accepted quest can wait at the same `yield successor`, and differ only in the loop's variables. And one state can wait in several places: a quest that is Mentioned waits at `yield successor` when it gets there, but at the last `yield None` in the loop after a rejection.

What disappears is the bookkeeping. There is no botched flag, and no code saves or restores progress. Botching enters a nested block, and the surrounding loop is simply still where it was when that block ends.

### `yield` and `send()` carry commands and replies

`yield` works in both directions. In `command = yield reply`, the reply goes out to the caller and the function pauses. When the caller [sends](https://docs.python.org/3.14/reference/expressions.html#generator.send) a value, the function resumes and that value becomes the result of the `yield`.

| `GeneratorQuest` calls | The generator | `send()` returns |
| --- | --- | --- |
| `next(life)` | runs to its first `yield` | `UNKNOWN` |
| `life.send(MENTIONED)` | leaves the `while` loop and reaches `yield successor` | `MENTIONED` |
| `life.send(Signal.BOTCH)` | enters the botched block | `BOTCHED` |
| `life.send(ACCEPTED)` | stays in the botched block | `None`, a rejection |
| `life.send(Signal.UNBOTCH)` | leaves the botched block | `MENTIONED` |

The initial `next()` is required because a new generator is not waiting at a `yield` yet, so it has nothing to receive a value with.

### Rejections are yielded, not raised

An exception that leaves a generator finishes it. Every later `send()` raises `StopIteration`, so raising `TransitionError` inside `life_cycle` would destroy the quest it was meant to protect.

The generator therefore yields `None` and keeps waiting in the same place. `GeneratorQuest` turns that `None` into a `TransitionError` outside the generator. Callers see the usual exception, and the generator never does. `test_an_escaping_exception_would_finish_it` demonstrates the trap.

### Completed never returns

A generator that reaches the end of its function is also finished, and `send()` then raises `StopIteration`. That would be a tempting way to represent Completed, but it signals the end of iteration rather than a rejected operation.

Instead, the final `while True: yield None` keeps a completed quest alive and answers every command with a rejection. No path leads out of that loop, so Completed is terminal because of the shape of the code.

### Compared with the conventional class

| | `Quest` | `GeneratorQuest` |
| --- | --- | --- |
| State lives in | attributes | a paused function |
| Rules are organized by | operation: each method asks which state it is in | state: each pause decides which commands it accepts |
| Rules are expressed as | a successor table and conditions | control flow |
| Reading the state | is computed from the attributes | needs a cached copy of the last accepted reply, because a generator can only answer by resuming |
| Adding an operation | add a method | handle a new command at every relevant pause |
| Copying and pickling | work | raise `TypeError`, because a paused generator cannot be duplicated |

The last row needed care. Deep copies and pickling fail by themselves, but `copy.copy()` copies only the reference to the generator. Two quests would then advance each other, so `GeneratorQuest` defines `__copy__` to refuse. In a game, the generator would also make quests harder to save. The generator reads well as a story, from start to finish, but the class is easier to inspect, debug, and extend. That makes the class the better everyday choice.

## The typing experiment

`state` returns any `QuestState`, but its setter accepts only `NormalState`, a [`Literal`](https://typing.python.org/en/latest/spec/literal.html) type that lists the five normal states. mypy therefore reports this line before the program runs:

```python
quest.state = QuestState.BOTCHED
```

It also rejects `target.state = source.state`, since the source could be botched. Checking first [narrows](https://typing.python.org/en/latest/spec/narrowing.html) the type and satisfies mypy:

```python
state = source.state
if state is not QuestState.BOTCHED:
    target.state = state
```

Types cannot help with everything. `quest.state = QuestState.COMPLETED` always passes, even on a new quest, because the type does not record which state comes next.

Python ignores these annotations when it runs, so the setter still validates everything. The tests run the rejected examples and check that each also raises an exception.

## How the tests work

`test_quest.py` checks both versions against the contract, and its test names cite the rules. `GeneratorQuestTest` inherits the tests of `QuestTest` and runs them on the generator version. It overrides only the one about copying, where the two versions differ.

`test_differential.py` runs both versions side by side and compares the name, state, and any rejection after every step. It covers:

- All 262,144 sequences of six operations. There are eight operations: assigning each of the six states, botching, and unbotching. Shorter sequences are covered as the beginnings of longer ones.
- 500 random sequences of 200 operations, with a fixed seed so that every run is the same.

Agreement alone does not prove correctness, because both versions could share a mistake. They do share the order of the states and the input validation. The contract tests cover that gap.

## Contract rules

| Rules | Enforcement |
| --- | --- |
| R1 | Run time: the constructor requires a string, and `name` has no setter |
| R2 | By construction: the constructor has no parameter for the state |
| R3, R5 | Run time: only the next state in `PROGRESSION` is accepted |
| R4, R8, R10 | By construction: a separate flag in `Quest`, and a nested block in `GeneratorQuest` |
| R6 | Run time, and also by mypy if it is used |
| R7, R9, R11, R12 | Run time: conditions in `Quest`, and control flow in `GeneratorQuest` |
| R13 | By construction: `Quest` checks before it assigns, and `GeneratorQuest` updates its cached state only after an accepted reply |
| R14 | Run time: `TransitionError`, or `TypeError` for a value that is not a `QuestState` |

All of this depends on a **convention**: callers leave names that start with an underscore alone. Python does not prevent `quest._progress = QuestState.COMPLETED`.

**An additional invariant, not in the contract:** a name cannot be blank. R1 requires a name but does not say whether an empty one counts. Both versions raise `ValueError` for a name that is empty or only whitespace, and keep any other name exactly as given.

## Idioms

- Exceptions for rejected operations, since an unchecked return value is easy to miss.
- Properties instead of `get_state()` and `set_state()`. A method such as `advance_to()` would be a reasonable alternative, and would make it more obvious that the call can fail.
- A plain `Enum`. Members of an `IntEnum` equal ordinary integers, so `1` could pass for a state.
- Comparing enum members with `is`.
- `__slots__`, so that a typo such as `quest.sate = ...` raises an exception instead of creating an attribute. Many Python classes do without it.

The explicit `TypeError` for values that are not states is less common in Python, but it guards against a real trap. `_SUCCESSOR.get(current)` returns `None` when there is no next state, so assigning `None` to a completed quest would otherwise be accepted.

## Experiments

- **Generator as a state machine.** The conventional alternative is `Quest`.
- **A narrower type for the setter.** The conventional alternative is a setter that accepts any `QuestState` and relies on validation alone.

Both are marked with `Experiment:` in the code.

## Alternatives considered

- **A frozen dataclass**, where every operation returns a new quest. Rejection could never damage the old one. But [`dataclasses.replace`](https://docs.python.org/3.14/library/dataclasses.html#dataclasses.replace) can set any field directly, which bypasses the transition rules.
- **A custom descriptor** instead of a property. It would show how properties work, at the cost of a less readable class.
- **Structural pattern matching** for the transitions. A successor table is shorter.

## Verification and review

The code was checked with the commands above. In addition:

- A one-off comparison with the C implementation found the same result and state after every step of all 262,144 six-operation sequences, for both Python versions.
- The review was done by a fresh agent that did not see the implementation conversation, although its context included the developer's message approving the design. It found that shallow copies of `GeneratorQuest` shared a generator. After the fix, the same agent did a follow-up review of it and its regression tests, and confirmed that the bug is gone and that the test fails without the fix.

### The mutation that no test caught

To test the tests, 12 small faults were introduced one at a time in a scratch copy. The tests caught 11. The remaining one made the `state` setter of `Quest` also clear the botched flag when advancing to Accepted:

```python
self._progress = new
self._botched = False if new is QuestState.ACCEPTED else self._botched
```

This is an *equivalent mutant*: no sequence of operations can reveal it, so no test is missing. The setter reaches these lines only if `new` is the successor of the observable state. A botched quest reports Botched, which has no successor, so its assignment has already been rejected. The flag is therefore always false here, and clearing it changes nothing.

The guard that this depends on is tested. Looking up the successor of `self._progress` instead of `self.state` would let a botched quest advance, and the tests do catch that mutation.
