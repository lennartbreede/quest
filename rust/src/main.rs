//! A short tour of both quest APIs.

use std::error::Error;

use quest::typed::{Accepted, Botched, TypedQuest};
use quest::{Progress, Quest, Rejection, State};

fn label(state: State) -> &'static str {
    match state {
        State::Normal(Progress::Unknown) => "Unknown",
        State::Normal(Progress::Mentioned) => "Mentioned",
        State::Normal(Progress::Accepted) => "Accepted",
        State::Normal(Progress::Achieved) => "Achieved",
        State::Normal(Progress::Completed) => "Completed",
        State::Botched => "Botched",
    }
}

fn report(action: &str, result: Result<(), Rejection>, quest: &Quest) {
    let state = label(quest.state());
    match result {
        Ok(()) => println!("{action:<24}{state}"),
        Err(why) => println!("{action:<24}{state} (rejected: {why})"),
    }
}

fn run_time() -> Result<(), Box<dyn Error>> {
    let mut quest = Quest::new("Find the ring")?;
    println!("Checked at run time: {}", quest.name());
    println!("{:<24}{}", "Start", label(quest.state()));

    let result = quest.advance_to(Progress::Accepted);
    report("Skip to Accepted", result, &quest);
    let result = quest.advance_to(Progress::Mentioned);
    report("Mention", result, &quest);
    let result = quest.botch();
    report("Botch", result, &quest);
    let result = quest.advance_to(Progress::Accepted);
    report("Accept while botched", result, &quest);
    let result = quest.unbotch();
    report("Unbotch", result, &quest);

    for (action, to) in [
        ("Accept", Progress::Accepted),
        ("Achieve", Progress::Achieved),
        ("Complete", Progress::Completed),
    ] {
        let result = quest.advance_to(to);
        report(action, result, &quest);
    }
    let result = quest.botch();
    report("Botch once completed", result, &quest);
    Ok(())
}

fn compile_time() -> Result<(), Box<dyn Error>> {
    let quest = TypedQuest::new("Return the ring")?;
    println!("Checked at compile time: {}", quest.name());

    let accepted: TypedQuest<Accepted> = quest.advance().advance();
    println!("{:<24}{}", "Advance twice", label(accepted.state()));
    let botched: TypedQuest<Botched<Accepted>> = accepted.botch();
    println!("{:<24}{}", "Botch", label(botched.state()));
    // `botched.advance()` would not compile here.

    let completed = botched.unbotch().advance().advance();
    println!("{:<24}{}", "Unbotch and finish", label(completed.state()));
    Ok(())
}

fn main() -> Result<(), Box<dyn Error>> {
    run_time()?;
    println!();
    compile_time()
}
