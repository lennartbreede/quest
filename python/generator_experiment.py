"""Experiment: a quest as a paused function. Run: python generator_experiment.py

The paused function remembers the quest's progress in its loop variables, and
whether it is botched by where it is paused. The conventional alternative is the
class in quest.py.
"""

from collections.abc import Generator
from itertools import pairwise

from quest import PROGRESSION, State

type Command = State | str  # a state to advance to, "botch", or "unbotch"


def quest_life() -> Generator[State | None, Command]:
    """Yield the new state after each command, or None if it was rejected."""
    command = yield State.UNKNOWN
    for current, successor in pairwise(PROGRESSION):
        while command is not successor:
            if command == "botch":
                command = yield State.BOTCHED
                while command != "unbotch":
                    command = yield None
                command = yield current  # the loop never moved, so nothing was lost
            else:
                command = yield None
        command = yield successor
    while True:  # Completed: reject everything, forever
        yield None


if __name__ == "__main__":
    life = quest_life()
    print(next(life))  # run to the first yield, where it can receive a command
    for command in (
        State.ACCEPTED,
        State.MENTIONED,
        "botch",
        State.ACCEPTED,
        "unbotch",
        State.ACCEPTED,
    ):
        print(f"{command} -> {life.send(command) or 'rejected'}")
