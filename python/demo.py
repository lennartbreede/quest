"""Walks one quest through its life. Run with: python demo.py"""

from quest import Quest, State, TransitionError


def main() -> None:
    quest = Quest("Rats in the Cellar")
    print(f"{quest.name}: {quest.state.value}")

    quest.state = State.MENTIONED
    print("heard about it:", quest.state.value)
    try:
        quest.state = State.COMPLETED
    except TransitionError as error:
        print("tried to skip:", error)

    quest.botch()
    print("botched it:", quest.state.value)
    quest.unbotch()
    print("recovered:", quest.state.value)

    for state in (State.ACCEPTED, State.ACHIEVED, State.COMPLETED):
        quest.state = state
        print("advanced:", quest.state.value)
    try:
        quest.botch()
    except TransitionError as error:
        print("tried to botch:", error)


if __name__ == "__main__":
    main()
