"""Code that mypy accepts. See check_typing.py."""

from quest import Quest, QuestState


def advance() -> None:
    quest = Quest("Typed")
    quest.state = QuestState.MENTIONED


def copy_state_after_narrowing() -> None:
    source, target = Quest("Source"), Quest("Target")
    source.state = QuestState.MENTIONED
    state = source.state  # QuestState, which includes BOTCHED
    if state is not QuestState.BOTCHED:
        target.state = state  # narrowed to the five normal states


def skip_a_state() -> None:
    """The limit of the experiment: this type-checks, but raises at run time.

    The type says which states can be assigned, not which one comes next.
    """
    quest = Quest("Typed")
    quest.state = QuestState.COMPLETED
