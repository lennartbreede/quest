"""Differential test: both implementations must handle operations identically.

It needs no expected results, only agreement, so it can cover far more cases
than test_quest.py. A mistake that both implementations share would go unseen;
test_quest.py checks each of them against the contract.
"""

import unittest
from collections.abc import Iterable
from itertools import product
from random import Random

from generator_quest import GeneratorQuest, Signal
from quest import Quest, QuestState, TransitionError

type Operation = QuestState | Signal

OPERATIONS: tuple[Operation, ...] = (*QuestState, *Signal)

# Completed is four steps away, so six steps leave room for a botch and unbotch on
# the way, or for two operations after it. Each step is compared, so shorter
# sequences are covered as prefixes.
LENGTH = 6

# Long random sequences look for differences that only build up over time.
WALKS, WALK_LENGTH, SEED = 500, 200, 2026


def outcome(quest: Quest | GeneratorQuest, operation: Operation) -> tuple[object, ...]:
    """Everything a caller can observe about one operation."""
    rejection: tuple[object, ...] | None = None
    try:
        match operation:
            case Signal.BOTCH:
                quest.botch()
            case Signal.UNBOTCH:
                quest.unbotch()
            case _:
                setattr(quest, "state", operation)  # BOTCHED included
    except TransitionError as error:
        rejection = (error.current, error.attempted, str(error))
    return quest.name, quest.state, rejection


class DifferentialTest(unittest.TestCase):
    def compare(self, operations: Iterable[Operation]) -> QuestState:
        conventional, generator = Quest("Same"), GeneratorQuest("Same")
        self.assertIs(conventional.state, generator.state)
        done: list[Operation] = []
        for operation in operations:
            done.append(operation)
            expected = outcome(conventional, operation)
            actual = outcome(generator, operation)
            if expected != actual:
                self.fail(f"after {done}:\n{expected}\n{actual}")
        return conventional.state

    def test_every_short_sequence(self) -> None:
        final_states = set()
        count = 0
        for operations in product(OPERATIONS, repeat=LENGTH):
            final_states.add(self.compare(operations))
            count += 1
        self.assertEqual(count, 8**LENGTH)
        self.assertEqual(final_states, set(QuestState))

    def test_long_random_sequences(self) -> None:
        random = Random(SEED)
        for _ in range(WALKS):
            self.compare(random.choices(OPERATIONS, k=WALK_LENGTH))


if __name__ == "__main__":
    unittest.main()
