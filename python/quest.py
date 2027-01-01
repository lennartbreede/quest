"""A quest whose state follows the rules in the repository's CLAUDE.md."""

from enum import Enum
from itertools import pairwise
from typing import Literal


class QuestState(Enum):
    """Every state a caller can observe."""

    UNKNOWN = "Unknown"
    MENTIONED = "Mentioned"
    ACCEPTED = "Accepted"
    ACHIEVED = "Achieved"
    COMPLETED = "Completed"
    BOTCHED = "Botched"


# Experiment: a static type for the states a caller may assign, so that a type
# checker rejects BOTCHED (R6). Conventionally, the setter would simply take a
# QuestState. Python ignores the annotation, so the setter still validates.
type NormalState = Literal[
    QuestState.UNKNOWN,
    QuestState.MENTIONED,
    QuestState.ACCEPTED,
    QuestState.ACHIEVED,
    QuestState.COMPLETED,
]

PROGRESSION: tuple[NormalState, ...] = (
    QuestState.UNKNOWN,
    QuestState.MENTIONED,
    QuestState.ACCEPTED,
    QuestState.ACHIEVED,
    QuestState.COMPLETED,
)

# COMPLETED and BOTCHED have no successor.
_SUCCESSOR: dict[QuestState, QuestState] = dict(pairwise(PROGRESSION))


class TransitionError(Exception):
    """An operation was rejected, and the quest is unchanged.

    `attempted` is None for a rejected unbotch, which names no target state.
    """

    def __init__(self, current: QuestState, attempted: QuestState | None) -> None:
        super().__init__(current, attempted)
        self.current = current
        self.attempted = attempted

    def __str__(self) -> str:
        if self.attempted is None:
            return f"cannot unbotch a quest that is {self.current.value}"
        return f"rejected transition: {self.current.value} -> {self.attempted.value}"


def validated_name(name: str) -> str:
    """Return the name unchanged, or raise if it is not a non-blank string."""
    if not isinstance(name, str):
        raise TypeError(f"name must be a str, not {type(name).__name__}")
    if not name.strip():
        raise ValueError("name must not be blank")
    return name


def require_state(value: QuestState) -> None:
    """Raise TypeError for anything but a QuestState, including None."""
    if not isinstance(value, QuestState):
        raise TypeError(f"state must be a QuestState, not {type(value).__name__}")


class Quest:
    """A named quest that starts Unknown and advances one state at a time."""

    __slots__ = ("_name", "_progress", "_botched")

    def __init__(self, name: str) -> None:
        self._name = validated_name(name)
        self._progress: QuestState = QuestState.UNKNOWN
        self._botched = False

    def __repr__(self) -> str:
        return f"<{type(self).__name__} {self._name!r}: {self.state.value}>"

    @property
    def name(self) -> str:
        return self._name

    @property
    def state(self) -> QuestState:
        """The observable state. Assign the next normal state to advance."""
        return QuestState.BOTCHED if self._botched else self._progress

    @state.setter
    def state(self, new: NormalState) -> None:
        require_state(new)
        current = self.state
        if _SUCCESSOR.get(current) is not new:
            raise TransitionError(current, new)
        self._progress = new

    def botch(self) -> None:
        """Spoil the quest, keeping its progress for a later unbotch."""
        if self.state in (QuestState.BOTCHED, QuestState.COMPLETED):
            raise TransitionError(self.state, QuestState.BOTCHED)
        self._botched = True

    def unbotch(self) -> None:
        """Return a botched quest to the progress it had before."""
        if not self._botched:
            raise TransitionError(self.state, None)
        self._botched = False
