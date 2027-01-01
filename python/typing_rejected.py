"""Code that mypy must reject, and that also raises at run time.

Each faulty line ends with the mypy error code that check_typing.py expects.
"""

from generator_quest import GeneratorQuest
from quest import Quest, QuestState


def assign_botched() -> None:
    Quest("Typed").state = QuestState.BOTCHED  # expect: assignment


def assign_botched_to_generator_quest() -> None:
    GeneratorQuest("Typed").state = QuestState.BOTCHED  # expect: assignment


def copy_state_without_narrowing() -> None:
    source, target = Quest("Source"), Quest("Target")
    source.botch()
    target.state = source.state  # expect: assignment


def assign_string() -> None:
    Quest("Typed").state = "Mentioned"  # expect: assignment


def assign_none() -> None:
    Quest("Typed").state = None  # expect: assignment


def omit_name() -> None:
    Quest()  # expect: call-arg


def choose_initial_state() -> None:
    Quest("Typed", QuestState.COMPLETED)  # expect: call-arg


def rename() -> None:
    Quest("Typed").name = "Other"  # expect: misc
