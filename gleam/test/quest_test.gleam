import gleam/list
import gleeunit
import quest.{
  type Progress, type Quest, Accepted, Achieved, Botched, Completed, Mentioned,
  Normal, Unknown,
}

pub fn main() -> Nil {
  gleeunit.main()
}

const all_progress = [Unknown, Mentioned, Accepted, Achieved, Completed]

const unfinished = [Unknown, Mentioned, Accepted, Achieved]

/// Walks a new quest to `target` through the public API.
fn quest_at(target: Progress) -> Quest {
  let steps = case target {
    Unknown -> []
    Mentioned -> [Mentioned]
    Accepted -> [Mentioned, Accepted]
    Achieved -> [Mentioned, Accepted, Achieved]
    Completed -> [Mentioned, Accepted, Achieved, Completed]
  }
  let assert Ok(cat) = quest.new("Find the lost cat")
  let assert Ok(cat) = list.try_fold(steps, cat, quest.set_state)
  cat
}

fn botched_at(progress: Progress) -> Quest {
  let assert Ok(cat) = quest.botch(quest_at(progress))
  cat
}

// R1, R2
pub fn new_quest_has_name_and_is_unknown_test() {
  let assert Ok(cat) = quest.new("Find the lost cat")
  assert quest.name(cat) == "Find the lost cat"
  assert quest.state(cat) == Normal(Unknown)
}

// R1
pub fn blank_names_are_rejected_test() {
  assert quest.new("") == Error(Nil)
  assert quest.new(" \t\r\n") == Error(Nil)
}

// R1
pub fn name_is_kept_exactly_as_given_test() {
  let assert Ok(cat) = quest.new(" Find the lost cat ")
  assert quest.name(cat) == " Find the lost cat "
}

// R3, R5, R12, R14: of all 25 pairs, only the four single steps succeed.
pub fn only_single_forward_steps_are_allowed_test() {
  use from <- list.each(all_progress)
  use to <- list.each(all_progress)
  let result = quest.set_state(quest_at(from), to)
  case from, to {
    Unknown, Mentioned
    | Mentioned, Accepted
    | Accepted, Achieved
    | Achieved, Completed
    -> {
      let assert Ok(cat) = result
      assert quest.state(cat) == Normal(to)
      assert quest.name(cat) == "Find the lost cat"
    }
    _, _ -> {
      assert result == Error(Nil)
    }
  }
}

// R4, R7, R8, R10
pub fn botching_remembers_and_unbotching_restores_progress_test() {
  use progress <- list.each(unfinished)
  let before = quest_at(progress)
  let assert Ok(botched) = quest.botch(before)
  assert quest.state(botched) == Botched(from: progress)
  assert quest.name(botched) == "Find the lost cat"
  // Equality is structural, so this compares the name as well.
  assert quest.unbotch(botched) == Ok(before)
}

// R9
pub fn botched_quest_cannot_change_progress_test() {
  use progress <- list.each(unfinished)
  use target <- list.each(all_progress)
  assert quest.set_state(botched_at(progress), target) == Error(Nil)
}

// R11
pub fn botched_quest_cannot_be_botched_again_test() {
  use progress <- list.each(unfinished)
  assert quest.botch(botched_at(progress)) == Error(Nil)
}

// R11
pub fn quest_that_is_not_botched_cannot_be_unbotched_test() {
  use progress <- list.each(unfinished)
  assert quest.unbotch(quest_at(progress)) == Error(Nil)

  // Nor can one that was botched before.
  let assert Ok(recovered) = quest.unbotch(botched_at(progress))
  assert quest.unbotch(recovered) == Error(Nil)
}

// R5, R7, R10
pub fn recovered_quest_carries_on_test() {
  let assert Ok(cat) = quest.unbotch(botched_at(Mentioned))
  let assert Ok(cat) = quest.set_state(cat, Accepted)
  let assert Ok(cat) = quest.botch(cat)
  assert quest.state(cat) == Botched(from: Accepted)
}

// R12: set_state is covered by the 25 pairs above.
pub fn completed_quest_cannot_be_botched_or_unbotched_test() {
  assert quest.botch(quest_at(Completed)) == Error(Nil)
  assert quest.unbotch(quest_at(Completed)) == Error(Nil)
}

// R13: values are immutable, so a rejection cannot touch the original.
pub fn rejection_leaves_quest_usable_test() {
  let cat = quest_at(Accepted)
  let assert Error(Nil) = quest.set_state(cat, Unknown)
  let assert Error(Nil) = quest.unbotch(cat)
  assert cat == quest_at(Accepted)
  let assert Ok(cat) = quest.set_state(cat, Achieved)
  assert quest.state(cat) == Normal(Achieved)
}

pub fn quests_are_independent_test() {
  let assert Ok(cat) = quest.new("Find the lost cat")
  let assert Ok(dragon) = quest.new("Slay the dragon")
  let assert Ok(cat) = quest.botch(cat)
  let assert Ok(dragon) = quest.set_state(dragon, Mentioned)
  assert quest.state(cat) == Botched(from: Unknown)
  assert quest.state(dragon) == Normal(Mentioned)
  assert quest.name(cat) == "Find the lost cat"
  assert quest.name(dragon) == "Slay the dragon"
}
