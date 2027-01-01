"""The behavioral contract, tested on both implementations."""

import copy
import pickle
import unittest
from collections.abc import Callable
from inspect import GEN_CLOSED, GEN_SUSPENDED, getgeneratorstate
from typing import Any

import typing_accepted
import typing_rejected
from generator_quest import GeneratorQuest, life_cycle
from quest import PROGRESSION, Quest, QuestState, TransitionError

type AnyQuest = Quest | GeneratorQuest

UNFINISHED = PROGRESSION[:-1]


class QuestTest(unittest.TestCase):
    quest_type: type[AnyQuest] = Quest

    def quest_at(self, progress: QuestState) -> AnyQuest:
        quest = self.quest_type("Test")
        for state in PROGRESSION[1 : PROGRESSION.index(progress) + 1]:
            quest.state = state
        self.assertIs(quest.state, progress)
        return quest

    def assert_rejected(
        self,
        quest: AnyQuest,
        operation: Callable[[], None],
        attempted: QuestState | None,
    ) -> None:
        """R13, R14: the operation raises, and the quest does not change."""
        before = quest.state
        with self.assertRaises(TransitionError) as caught:
            operation()
        self.assertIs(quest.state, before)
        self.assertEqual(quest.name, "Test")
        self.assertIs(caught.exception.current, before)
        self.assertIs(caught.exception.attempted, attempted)

    def assert_assignment_rejected(self, quest: AnyQuest, state: QuestState) -> None:
        # setattr, because mypy would reject assigning a possibly botched state.
        self.assert_rejected(quest, lambda: setattr(quest, "state", state), state)

    def assert_botch_rejected(self, quest: AnyQuest) -> None:
        self.assert_rejected(quest, quest.botch, QuestState.BOTCHED)

    def assert_unbotch_rejected(self, quest: AnyQuest) -> None:
        self.assert_rejected(quest, quest.unbotch, None)

    def test_r1_has_a_name_that_cannot_be_replaced(self) -> None:
        quest = self.quest_type("  Rats ")
        self.assertEqual(quest.name, "  Rats ")
        with self.assertRaises(AttributeError):
            setattr(quest, "name", "Other")
        self.assertEqual(quest.name, "  Rats ")

    def test_r1_name_is_required(self) -> None:
        untyped: Any = self.quest_type
        with self.assertRaises(TypeError):
            untyped()
        for not_a_name in (None, 7, b"Rats"):
            with self.subTest(name=not_a_name), self.assertRaises(TypeError):
                untyped(not_a_name)

    def test_additional_invariant_name_is_not_blank(self) -> None:
        for blank in ("", " ", "\t\n"):
            with self.subTest(name=blank), self.assertRaises(ValueError):
                self.quest_type(blank)

    def test_r2_starts_unknown(self) -> None:
        self.assertIs(self.quest_type("Test").state, QuestState.UNKNOWN)

    def test_r2_initial_state_cannot_be_chosen(self) -> None:
        untyped: Any = self.quest_type
        with self.assertRaises(TypeError):
            untyped("Test", QuestState.ACCEPTED)

    def test_r3_progresses_in_order(self) -> None:
        quest = self.quest_type("Test")
        seen = [quest.state]
        for state in PROGRESSION[1:]:
            quest.state = state
            seen.append(quest.state)
        self.assertEqual(
            [state.value for state in seen],
            ["Unknown", "Mentioned", "Accepted", "Achieved", "Completed"],
        )

    def test_r5_r6_only_the_next_state_can_be_assigned(self) -> None:
        """Covers skipped, backward, and same-state moves, and BOTCHED."""
        for index, progress in enumerate(PROGRESSION):
            successor = PROGRESSION[index + 1 : index + 2]
            for target in QuestState:
                if target in successor:
                    continue
                with self.subTest(progress=progress, target=target):
                    self.assert_assignment_rejected(self.quest_at(progress), target)

    def test_r7_r8_r10_botch_and_recover(self) -> None:
        for index, progress in enumerate(UNFINISHED):
            with self.subTest(progress=progress):
                quest = self.quest_at(progress)
                for _ in range(2):  # recovery must not use the quest up
                    quest.botch()
                    self.assertIs(quest.state, QuestState.BOTCHED)
                    quest.unbotch()
                    self.assertIs(quest.state, progress)
                quest.state = PROGRESSION[index + 1]
                self.assertIs(quest.state, PROGRESSION[index + 1])

    def test_r9_botched_quest_cannot_advance(self) -> None:
        for progress in UNFINISHED:
            for target in QuestState:
                with self.subTest(progress=progress, target=target):
                    quest = self.quest_at(progress)
                    quest.botch()
                    self.assert_assignment_rejected(quest, target)
                    quest.unbotch()  # R8: the progress survived the rejection
                    self.assertIs(quest.state, progress)

    def test_r11_cannot_botch_twice(self) -> None:
        for progress in UNFINISHED:
            with self.subTest(progress=progress):
                quest = self.quest_at(progress)
                quest.botch()
                self.assert_botch_rejected(quest)
                quest.unbotch()
                self.assertIs(quest.state, progress)

    def test_r11_cannot_unbotch_unless_botched(self) -> None:
        for progress in UNFINISHED:
            with self.subTest(progress=progress):
                quest = self.quest_at(progress)
                self.assert_unbotch_rejected(quest)
                quest.botch()
                quest.unbotch()
                self.assert_unbotch_rejected(quest)

    def test_r12_completed_is_terminal(self) -> None:
        quest = self.quest_at(QuestState.COMPLETED)
        for _ in range(2):  # rejecting must not wear the quest out
            for target in QuestState:
                self.assert_assignment_rejected(quest, target)
            self.assert_botch_rejected(quest)
            self.assert_unbotch_rejected(quest)

    def test_non_states_are_type_errors(self) -> None:
        non_states: tuple[object, ...] = (None, "Mentioned", 1, [])
        for progress in PROGRESSION:
            for value in non_states:
                with self.subTest(progress=progress, value=value):
                    quest = self.quest_at(progress)
                    with self.assertRaises(TypeError):
                        setattr(quest, "state", value)
                    self.assertIs(quest.state, progress)

    def test_slots_catch_misspelled_attributes(self) -> None:
        with self.assertRaises(AttributeError):
            setattr(self.quest_type("Test"), "sate", QuestState.MENTIONED)

    def test_copies_are_independent(self) -> None:
        quest = self.quest_at(QuestState.MENTIONED)
        quest.botch()
        for duplicate in (copy.copy(quest), copy.deepcopy(quest)):
            duplicate.unbotch()
            self.assertIs(duplicate.state, QuestState.MENTIONED)
            self.assertIs(quest.state, QuestState.BOTCHED)

    def test_quests_are_independent(self) -> None:
        first, second = self.quest_type("First"), self.quest_type("Second")
        first.state = QuestState.MENTIONED
        second.botch()
        self.assertEqual((first.name, second.name), ("First", "Second"))
        self.assertIs(first.state, QuestState.MENTIONED)
        self.assertIs(second.state, QuestState.BOTCHED)
        second.unbotch()
        self.assertIs(first.state, QuestState.MENTIONED)
        self.assertIs(second.state, QuestState.UNKNOWN)


class GeneratorQuestTest(QuestTest):
    """Runs the tests above on the generator version, except for copying."""

    quest_type = GeneratorQuest

    def test_copies_are_independent(self) -> None:
        """Overridden: a paused generator cannot be duplicated, so copying fails."""
        quest = self.quest_at(QuestState.MENTIONED)
        for duplicate in (copy.copy, copy.deepcopy, pickle.dumps):
            with self.subTest(duplicate.__name__), self.assertRaises(TypeError):
                duplicate(quest)
        quest.state = QuestState.ACCEPTED
        self.assertIs(quest.state, QuestState.ACCEPTED)


class LifeCycleTest(unittest.TestCase):
    """How the generator itself behaves."""

    def test_rejection_leaves_it_suspended(self) -> None:
        life = life_cycle()
        self.assertIs(next(life), QuestState.UNKNOWN)
        self.assertIsNone(life.send(QuestState.COMPLETED))
        self.assertEqual(getgeneratorstate(life), GEN_SUSPENDED)
        self.assertIs(life.send(QuestState.MENTIONED), QuestState.MENTIONED)

    def test_completion_leaves_it_suspended(self) -> None:
        life = life_cycle()
        next(life)
        for state in PROGRESSION[1:]:
            life.send(state)
        for target in QuestState:
            self.assertIsNone(life.send(target))
        self.assertEqual(getgeneratorstate(life), GEN_SUSPENDED)

    def test_an_escaping_exception_would_finish_it(self) -> None:
        """The trap that yielding rejections avoids."""
        life = life_cycle()
        next(life)
        with self.assertRaises(TransitionError):
            life.throw(TransitionError(QuestState.UNKNOWN, None))
        self.assertEqual(getgeneratorstate(life), GEN_CLOSED)
        with self.assertRaises(StopIteration):
            life.send(QuestState.MENTIONED)


class StaticTypingTest(unittest.TestCase):
    """Run-time validation does not depend on anyone running mypy."""

    def test_rejected_examples_also_raise(self) -> None:
        cases: list[tuple[Callable[[], None], type[Exception]]] = [
            (typing_rejected.assign_botched, TransitionError),
            (typing_rejected.assign_botched_to_generator_quest, TransitionError),
            (typing_rejected.copy_state_without_narrowing, TransitionError),
            (typing_rejected.assign_string, TypeError),
            (typing_rejected.assign_none, TypeError),
            (typing_rejected.omit_name, TypeError),
            (typing_rejected.choose_initial_state, TypeError),
            (typing_rejected.rename, AttributeError),
        ]
        for example, error in cases:
            with self.subTest(example.__name__), self.assertRaises(error):
                example()

    def test_accepted_examples(self) -> None:
        typing_accepted.advance()
        typing_accepted.copy_state_after_narrowing()
        with self.assertRaises(TransitionError):  # beyond what the types express
            typing_accepted.skip_a_state()


if __name__ == "__main__":
    unittest.main()
