//! Walks one quest through its life, including some rejected operations.

use quest::{Progress, Quest, Rejection};

fn report(action: &str, result: Result<(), Rejection>, quest: &Quest) {
    let state = quest.state();
    match result {
        Ok(()) => println!("{action:<22}{state:?}"),
        Err(why) => println!("{action:<22}{state:?} (rejected: {why})"),
    }
}

fn main() {
    let mut quest = Quest::new("Find the ring");
    println!("{}: {:?}\n", quest.name(), quest.state());

    report(
        "Skip to Accepted",
        quest.advance_to(Progress::Accepted),
        &quest,
    );
    report("Mention", quest.advance_to(Progress::Mentioned), &quest);
    report("Botch", quest.botch(), &quest);
    report(
        "Accept while botched",
        quest.advance_to(Progress::Accepted),
        &quest,
    );
    report("Unbotch", quest.unbotch(), &quest);

    for to in [Progress::Accepted, Progress::Achieved, Progress::Completed] {
        report("Advance", quest.advance_to(to), &quest);
    }
    report("Botch once completed", quest.botch(), &quest);
}
