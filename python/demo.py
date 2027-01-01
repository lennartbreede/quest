"""Run with: python demo.py"""

from generator_quest import GeneratorQuest
from quest import PROGRESSION, Quest, QuestState, TransitionError


def tell_story(quest: Quest | GeneratorQuest) -> None:
    print(quest)
    quest.state = QuestState.MENTIONED
    print("  heard about it:  ", quest.state.value)

    try:
        quest.state = QuestState.COMPLETED
    except TransitionError as error:
        print("  tried to skip:   ", error)

    quest.botch()
    print("  botched it:      ", quest.state.value)
    try:
        quest.state = QuestState.ACCEPTED
    except TransitionError as error:
        print("  tried to go on:  ", error)
    quest.unbotch()
    print("  recovered:       ", quest.state.value)

    for state in PROGRESSION[2:]:
        quest.state = state
        print("  advanced:        ", quest.state.value)
    try:
        quest.botch()
    except TransitionError as error:
        print("  tried to botch:  ", error)


if __name__ == "__main__":
    tell_story(Quest("Rats in the Cellar"))
    tell_story(GeneratorQuest("The Paused Dragon"))
