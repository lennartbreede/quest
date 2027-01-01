"""The same quest, with its progress held by a suspended generator."""

from collections.abc import Generator
from enum import Enum, auto
from itertools import pairwise
from typing import NoReturn

from quest import (
    PROGRESSION,
    NormalState,
    QuestState,
    TransitionError,
    require_state,
    validated_name,
)


class Signal(Enum):
    """Commands that are not a target state."""

    BOTCH = auto()
    UNBOTCH = auto()


type Command = QuestState | Signal
type Reply = QuestState | None  # the new state, or None for a rejection


# Experiment: the quest's life is one function, and its state is that function's
# suspended execution: the `yield` it is paused at, and its local variables.
# Conventionally, an object would store its state in attributes, as Quest does.
def life_cycle() -> Generator[Reply, Command]:
    """Yield a reply to each command sent, starting with the initial state.

    Rejections are yielded, never raised: an exception that leaves a generator
    finishes it, which would destroy the quest.
    """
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
    while True:  # Completed: stay alive, and reject everything.
        yield None


class GeneratorQuest:
    """Gives the generator the same interface as Quest."""

    __slots__ = ("_name", "_life", "_state")

    def __init__(self, name: str) -> None:
        self._name = validated_name(name)
        self._life = life_cycle()
        # A new generator has not started. next() runs it to its first yield,
        # where it can receive a command; that yield reports UNKNOWN.
        next(self._life)
        # A cache of the last accepted reply: a generator cannot be asked for
        # its state without resuming it. No transition is decided from this.
        self._state: QuestState = QuestState.UNKNOWN

    def __repr__(self) -> str:
        return f"<{type(self).__name__} {self._name!r}: {self.state.value}>"

    def __copy__(self) -> NoReturn:
        # By default, a shallow copy would share the generator, so each quest
        # would advance the other. Deep copies and pickling already fail.
        raise TypeError(f"cannot copy a {type(self).__name__}")

    @property
    def name(self) -> str:
        return self._name

    @property
    def state(self) -> QuestState:
        return self._state

    @state.setter
    def state(self, new: NormalState) -> None:
        require_state(new)
        self._send(new, attempted=new)

    def botch(self) -> None:
        self._send(Signal.BOTCH, attempted=QuestState.BOTCHED)

    def unbotch(self) -> None:
        self._send(Signal.UNBOTCH, attempted=None)

    def _send(self, command: Command, attempted: QuestState | None) -> None:
        reply = self._life.send(command)
        if reply is None:
            raise TransitionError(self.state, attempted)
        self._state = reply
