//! The behavioral contract, tested through the public API.
//!
//! R6 is enforced by construction. See the `compile_fail` example on
//! `quest::Progress`.

use quest::{Progress, Quest, Rejection, State};

const ORDER: [Progress; 5] = [
    Progress::Unknown,
    Progress::Mentioned,
    Progress::Accepted,
    Progress::Achieved,
    Progress::Completed,
];

/// The states that can advance and be botched.
const UNFINISHED: [Progress; 4] = [
    Progress::Unknown,
    Progress::Mentioned,
    Progress::Accepted,
    Progress::Achieved,
];

fn quest_at(progress: Progress) -> Quest {
    let mut quest = Quest::new("Find the ring");
    for step in ORDER.into_iter().skip(1) {
        if quest.state() == State::Normal(progress) {
            break;
        }
        quest.advance_to(step).unwrap();
    }
    assert_eq!(quest.state(), State::Normal(progress));
    quest
}

fn botched_at(progress: Progress) -> Quest {
    let mut quest = quest_at(progress);
    quest.botch().unwrap();
    quest
}

/// R13, R14: the operation reports `why` and leaves the quest as it was.
fn assert_rejected(
    quest: &mut Quest,
    why: Rejection,
    operation: impl FnOnce(&mut Quest) -> Result<(), Rejection>,
) {
    let before = quest.clone();
    assert_eq!(operation(quest), Err(why));
    assert_eq!(*quest, before);
}

#[test]
fn r1_r2_a_new_quest_is_named_and_unknown() {
    let quest = Quest::new("Find the ring");
    assert_eq!(quest.name(), "Find the ring");
    assert_eq!(quest.state(), State::Normal(Progress::Unknown));
}

#[test]
#[should_panic(expected = "a quest needs a name")]
fn r1_a_name_cannot_be_empty() {
    Quest::new("");
}

#[test]
#[should_panic(expected = "a quest needs a name")]
fn r1_a_name_cannot_be_only_whitespace() {
    Quest::new(" \t\n");
}

#[test]
fn r1_a_name_is_kept_unchanged() {
    assert_eq!(Quest::new(" Find the ring ").name(), " Find the ring ");
}

#[test]
fn r3_r5_quests_advance_through_every_state_in_order() {
    let mut quest = Quest::new("Find the ring");
    for to in ORDER.into_iter().skip(1) {
        assert_eq!(quest.advance_to(to), Ok(()));
        assert_eq!(quest.state(), State::Normal(to));
    }
    assert_eq!(quest.name(), "Find the ring");
}

#[test]
fn r5_skips_regressions_and_repeats_are_rejected() {
    for (i, from) in UNFINISHED.into_iter().enumerate() {
        for (j, to) in ORDER.into_iter().enumerate() {
            if j != i + 1 {
                let why = Rejection::NotNextStep;
                assert_rejected(&mut quest_at(from), why, |q| q.advance_to(to));
            }
        }
    }
}

#[test]
fn r4_r7_r8_r10_botching_is_reversible_from_every_unfinished_state() {
    for progress in UNFINISHED {
        let before = quest_at(progress);
        let mut quest = before.clone();

        assert_eq!(quest.botch(), Ok(()));
        assert_eq!(quest.state(), State::Botched(progress));
        assert_eq!(quest.unbotch(), Ok(()));
        assert_eq!(quest.state(), State::Normal(progress));
        assert_eq!(quest, before);
    }
}

#[test]
fn r9_botched_quests_cannot_advance() {
    for progress in UNFINISHED {
        for to in ORDER {
            let mut quest = botched_at(progress);
            assert_rejected(&mut quest, Rejection::Botched, |q| q.advance_to(to));
        }
    }
}

#[test]
fn r11_repeated_botching_and_unbotching_are_rejected() {
    for progress in UNFINISHED {
        let mut quest = botched_at(progress);
        assert_rejected(&mut quest, Rejection::Botched, Quest::botch);

        quest.unbotch().unwrap();
        assert_rejected(&mut quest, Rejection::NotBotched, Quest::unbotch);

        // Never botched at all.
        let mut quest = quest_at(progress);
        assert_rejected(&mut quest, Rejection::NotBotched, Quest::unbotch);
    }
}

#[test]
fn r12_completed_is_terminal() {
    let mut quest = quest_at(Progress::Completed);
    for to in ORDER {
        assert_rejected(&mut quest, Rejection::Completed, |q| q.advance_to(to));
    }
    assert_rejected(&mut quest, Rejection::Completed, Quest::botch);
    assert_rejected(&mut quest, Rejection::NotBotched, Quest::unbotch);
}

#[test]
fn quests_are_independent() {
    let mut first = quest_at(Progress::Mentioned);
    let mut second = first.clone();
    let third = Quest::new("Return the ring");

    first.botch().unwrap();
    second.advance_to(Progress::Accepted).unwrap();

    assert_eq!(first.state(), State::Botched(Progress::Mentioned));
    assert_eq!(second.state(), State::Normal(Progress::Accepted));
    assert_eq!(third.state(), State::Normal(Progress::Unknown));
}
