"""A small RPG quest state machine, written to explore Python.

Rule IDs such as R5 refer to the contract in the repository's CLAUDE.md.
"""

from enum import Enum
from itertools import pairwise


class State(Enum):
    """What a quest can report. All but BOTCHED are normal progress, in order (R3)."""

    UNKNOWN = "Unknown"
    MENTIONED = "Mentioned"
    ACCEPTED = "Accepted"
    ACHIEVED = "Achieved"
    COMPLETED = "Completed"
    BOTCHED = "Botched"


PROGRESSION = tuple(state for state in State if state is not State.BOTCHED)

# The allowed moves: (UNKNOWN, MENTIONED), (MENTIONED, ACCEPTED), and so on (R5).
STEPS = tuple(pairwise(PROGRESSION))


class TransitionError(Exception):
    """An operation was rejected (R14), and the quest is unchanged (R13)."""


class Quest:
    """A named quest. Assign the next state to `state` to advance it."""

    # Without this, a typo such as `quest.sate = ...` would pass silently.
    __slots__ = ("_name", "_progress", "_botched")

    def __init__(self, name: str) -> None:
        if not name.strip():
            raise ValueError("a quest needs a name")  # R1
        self._name = name
        self._progress = State.UNKNOWN
        self._botched = False

    @property
    def name(self) -> str:
        return self._name

    @property
    def state(self) -> State:
        return State.BOTCHED if self._botched else self._progress

    @state.setter
    def state(self, new: State) -> None:
        # BOTCHED is in no step, so it can be neither left nor entered here (R6, R9).
        if (self.state, new) not in STEPS:
            raise TransitionError(f"cannot go from {self.state} to {new}")
        self._progress = new

    def botch(self) -> None:
        """Spoil the quest. Its progress is kept for `unbotch` (R7, R8)."""
        if self.state in (State.BOTCHED, State.COMPLETED):
            raise TransitionError(f"cannot botch a quest in {self.state}")
        self._botched = True

    def unbotch(self) -> None:
        """Return the quest to the state it was botched in (R10)."""
        if not self._botched:
            raise TransitionError(f"cannot unbotch a quest in {self.state}")
        self._botched = False
