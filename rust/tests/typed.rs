//! Run-time tests for the typestate layer.
//!
//! What it forbids is tested by the `compile_fail` examples in `quest::typed`.

use quest::typed::{
    Accepted, Achieved, Botched, Completed, Mentioned, QuestState, TypedQuest, Unfinished, Unknown,
};
use quest::{EmptyName, Progress, Quest, State};

fn start() -> TypedQuest<Unknown> {
    TypedQuest::new("Find the ring").unwrap()
}

#[test]
fn r1_r2_a_new_quest_is_named_and_unknown() {
    assert_eq!(start().name(), "Find the ring");
    assert_eq!(start().state(), State::Normal(Progress::Unknown));
    assert_eq!(TypedQuest::new(" ").unwrap_err(), EmptyName);
}

#[test]
fn r3_r5_types_and_values_advance_together() {
    let mentioned: TypedQuest<Mentioned> = start().advance();
    assert_eq!(mentioned.state(), State::Normal(Progress::Mentioned));
    let accepted: TypedQuest<Accepted> = mentioned.advance();
    assert_eq!(accepted.state(), State::Normal(Progress::Accepted));
    let achieved: TypedQuest<Achieved> = accepted.advance();
    assert_eq!(achieved.state(), State::Normal(Progress::Achieved));
    let completed: TypedQuest<Completed> = achieved.advance();
    assert_eq!(completed.state(), State::Normal(Progress::Completed));
}

/// Botches and restores a quest, and converts it to a `Quest` and back in both
/// states.
fn botch_and_convert<S: Unfinished>(quest: TypedQuest<S>) -> TypedQuest<S> {
    let before = quest.state();
    let botched: TypedQuest<Botched<S>> = round_trip(quest).botch();
    assert_eq!(botched.state(), State::Botched);
    let restored: TypedQuest<S> = round_trip(botched).unbotch();
    assert_eq!(restored.state(), before);
    restored
}

fn round_trip<S: QuestState>(quest: TypedQuest<S>) -> TypedQuest<S> {
    TypedQuest::try_from(Quest::from(quest))
        .unwrap_or_else(|_| panic!("the quest is still in the same state"))
}

#[test]
fn r7_r8_r10_botching_and_conversion_work_from_every_state() {
    let mentioned = botch_and_convert(start()).advance();
    let accepted = botch_and_convert(mentioned).advance();
    let achieved = botch_and_convert(accepted).advance();
    let completed = round_trip(botch_and_convert(achieved).advance());
    assert_eq!(completed.state(), State::Normal(Progress::Completed));
}

#[test]
fn a_failed_conversion_returns_the_quest_unchanged() {
    let mut quest = Quest::new("Find the ring").unwrap();
    quest.advance_to(Progress::Mentioned).unwrap();
    quest.botch().unwrap();
    let before = quest.clone();

    // Botched, but at a different stage.
    let error = TypedQuest::<Botched<Accepted>>::try_from(quest).unwrap_err();
    // At the right stage, but botched.
    let error = TypedQuest::<Mentioned>::try_from(error.into_quest()).unwrap_err();
    assert_eq!(error.into_quest(), before);
}

/// Another crate does not need the conversion's privileged access: it can
/// unbotch, convert, and botch again.
#[test]
fn a_botched_quest_can_also_be_converted_by_way_of_unbotching() {
    let mut quest = Quest::from(start().advance().botch());
    quest.unbotch().unwrap();
    let typed = TypedQuest::<Mentioned>::try_from(quest).unwrap().botch();
    assert_eq!(typed.state(), State::Botched);
}

#[test]
fn the_state_parameter_takes_no_space() {
    assert_eq!(
        size_of::<TypedQuest<Botched<Achieved>>>(),
        size_of::<Quest>()
    );
}

/// Compiles only because `Debug` is implemented by hand: the derived version
/// would also need `S: Debug` here.
#[test]
fn generic_code_can_print_a_typed_quest() {
    fn print<S: QuestState>(quest: &TypedQuest<S>) -> String {
        format!("{quest:?}")
    }

    assert!(print(&start()).contains("Find the ring"));
    assert!(print(&start().botch()).contains("Botched"));
}
