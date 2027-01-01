"""The behavioral contract. Run with: python -m unittest"""

import unittest
from collections.abc import Callable
from itertools import pairwise

from generator_experiment import quest_life
from quest import PROGRESSION, Quest, State, TransitionError

UNFINISHED = PROGRESSION[:-1]


def quest_at(progress: State) -> Quest:
    quest = Quest("Test")
    for state in PROGRESSION[1 : PROGRESSION.index(progress) + 1]:
        quest.state = state
    return quest


def botched_at(progress: State) -> Quest:
    quest = quest_at(progress)
    quest.botch()
    return quest


class QuestTest(unittest.TestCase):
    def assert_rejected(self, quest: Quest, operation: Callable[[], None]) -> None:
        """R13, R14: the operation raises, and the quest does not change."""
        before = quest.state
        with self.assertRaises(TransitionError):
            operation()
        self.assertIs(quest.state, before)
        self.assertEqual(quest.name, "Test")

    def assert_cannot_become(self, quest: Quest, state: State) -> None:
        self.assert_rejected(quest, lambda: setattr(quest, "state", state))

    def test_r1_r2_new_quest_is_named_and_unknown(self) -> None:
        quest = Quest("Rats in the Cellar")
        self.assertEqual(quest.name, "Rats in the Cellar")
        self.assertIs(quest.state, State.UNKNOWN)

    def test_r1_name_is_required_and_read_only(self) -> None:
        with self.assertRaises(TypeError):
            Quest()
        with self.assertRaises(AttributeError):
            Quest("Test").name = "Other"

    def test_r1_name_cannot_be_blank(self) -> None:
        for name in ("", " \t\n"):
            with self.subTest(name=name), self.assertRaises(ValueError):
                Quest(name)

    def test_r1_name_is_kept_unchanged(self) -> None:
        self.assertEqual(Quest(" Test ").name, " Test ")

    def test_r3_r5_progresses_in_order(self) -> None:
        quest = Quest("Test")
        seen = [quest.state.value]
        for state in PROGRESSION[1:]:
            quest.state = state
            seen.append(quest.state.value)
        self.assertEqual(
            seen, ["Unknown", "Mentioned", "Accepted", "Achieved", "Completed"]
        )
        self.assertEqual(quest.name, "Test")

    def test_r5_r6_only_the_next_state_can_be_assigned(self) -> None:
        for index, progress in enumerate(UNFINISHED):
            for target in State:
                if target is not PROGRESSION[index + 1]:
                    with self.subTest(progress=progress, target=target):
                        self.assert_cannot_become(quest_at(progress), target)

    def test_r4_r7_r8_r10_botch_and_recover(self) -> None:
        for index, progress in enumerate(UNFINISHED):
            with self.subTest(progress=progress):
                quest = botched_at(progress)
                self.assertIs(quest.state, State.BOTCHED)
                quest.unbotch()
                self.assertIs(quest.state, progress)
                quest.state = PROGRESSION[index + 1]

    def test_r9_r11_botched_quest_rejects_all_but_unbotch(self) -> None:
        for progress in UNFINISHED:
            with self.subTest(progress=progress):
                quest = botched_at(progress)
                for target in State:
                    self.assert_cannot_become(quest, target)
                self.assert_rejected(quest, quest.botch)
                quest.unbotch()  # R8: the progress survived every rejection
                self.assertIs(quest.state, progress)

    def test_r11_cannot_unbotch_unless_botched(self) -> None:
        for progress in UNFINISHED:
            with self.subTest(progress=progress):
                quest = quest_at(progress)
                self.assert_rejected(quest, quest.unbotch)
                quest.botch()
                quest.unbotch()
                self.assert_rejected(quest, quest.unbotch)

    def test_r12_completed_is_terminal(self) -> None:
        quest = quest_at(State.COMPLETED)
        for target in State:
            self.assert_cannot_become(quest, target)
        self.assert_rejected(quest, quest.botch)
        self.assert_rejected(quest, quest.unbotch)

    def test_values_that_are_not_states_are_rejected(self) -> None:
        for progress in PROGRESSION:
            for value in (None, "Mentioned", 1, []):
                with self.subTest(progress=progress, value=value):
                    self.assert_cannot_become(quest_at(progress), value)

    def test_misspelled_attribute_is_an_error(self) -> None:
        with self.assertRaises(AttributeError):
            Quest("Test").sate = State.MENTIONED

    def test_quests_are_independent(self) -> None:
        first, second = Quest("First"), Quest("Second")
        first.state = State.MENTIONED
        second.botch()
        self.assertEqual((first.name, first.state), ("First", State.MENTIONED))
        self.assertEqual((second.name, second.state), ("Second", State.BOTCHED))


class GeneratorExperimentTest(unittest.TestCase):
    def test_follows_the_contract(self) -> None:
        """Every command, at every point in the quest's life."""
        commands = (*State, "botch", "unbotch")
        life = quest_life()
        self.assertIs(next(life), State.UNKNOWN)
        for current, successor in pairwise(PROGRESSION):
            for command in commands:
                if command not in (successor, "botch"):
                    self.assertIsNone(life.send(command))
            self.assertIs(life.send("botch"), State.BOTCHED)
            for command in commands:
                if command != "unbotch":
                    self.assertIsNone(life.send(command))
            self.assertIs(life.send("unbotch"), current)
            self.assertIs(life.send(successor), successor)
        for command in commands:
            self.assertIsNone(life.send(command))


if __name__ == "__main__":
    unittest.main()
