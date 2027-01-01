# Quest in Python

Written and tested with Python 3.14.7, using only the standard library. From this directory:

```sh
python demo.py                   # demo
python -m unittest               # tests
python generator_experiment.py   # experiment
```

## Design

[`quest.py`](quest.py) is the whole implementation.

```python
quest = Quest("Rats in the Cellar")
quest.state = State.MENTIONED
quest.botch()
quest.state = State.ACCEPTED   # raises TransitionError
```

- **Assignment can run code.** `state` is a [property](https://docs.python.org/3.14/library/functions.html#property), so `quest.state = ...` calls a method that can refuse. `name` has no setter, which makes it read-only. An `advance_to()` method would make it more obvious that the call can fail.
- **The rules are data.** `pairwise(PROGRESSION)` produces every allowed move, and the setter only looks up whether the requested one is among them. That also rejects `None` and strings such as `"Mentioned"`.
- **Exceptions report rejection.** An ignored return value is easy to miss; an ignored exception is not. Every check comes before the assignment, so there is nothing to undo.
- **A separate flag marks a botched quest.** The progress is never touched, so there is nothing to save or restore.
- **`__slots__` guards against typos.** Normally, `quest.sate = ...` would silently create a new attribute.

## How the rules are enforced

Everything is checked at run time and covered by [`test_quest.py`](test_quest.py).

Python has no private attributes. The leading underscore in `_progress` asks callers to stay away, but does not stop them. Type hints are not checked when the program runs either: `Quest(None)` fails only because `None` has no `strip()`, which the check for a blank name calls.

## Experiment: a quest as a paused function

In [`generator_experiment.py`](generator_experiment.py), a quest is a [generator](https://docs.python.org/3.14/reference/expressions.html#yield-expressions): a function that stops at each `yield` and keeps its local variables until it is resumed. `command = yield reply` hands a reply to the caller, pauses, and continues with whatever the caller passes to `send()`.

There is no botched flag. The outer loop's variables hold the progress, and a botched quest is one that is paused in the `"botch"` branch, waiting for `"unbotch"`. The outer loop is still where it was when that branch ends, so nothing has to be restored. Rejections are yielded rather than raised, because an exception that leaves a generator finishes it for good.

It reads like a story, but the class is the better choice: a generator cannot report its state without being resumed, and cannot be copied or saved.
