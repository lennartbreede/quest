import gleam/io
import quest.{
  type Progress, type Quest, Accepted, Achieved, Botched, Completed, Mentioned,
  Normal, Unknown,
}

pub fn main() -> Nil {
  let assert Ok(cat) = quest.new("Find the lost cat")
  print(cat)

  let assert Ok(cat) = quest.set_state(cat, Mentioned)
  print(cat)

  // A rejected step returns an error, and the old quest is still there.
  let assert Error(Nil) = quest.set_state(cat, Completed)
  io.println("Skipping ahead was rejected.")

  let assert Ok(cat) = quest.botch(cat)
  print(cat)

  let assert Ok(cat) = quest.unbotch(cat)
  print(cat)
}

fn print(cat: Quest) -> Nil {
  let state = case quest.state(cat) {
    Normal(progress) -> progress_to_string(progress)
    Botched(from: progress) ->
      "Botched (was " <> progress_to_string(progress) <> ")"
  }
  io.println(quest.name(cat) <> ": " <> state)
}

fn progress_to_string(progress: Progress) -> String {
  case progress {
    Unknown -> "Unknown"
    Mentioned -> "Mentioned"
    Accepted -> "Accepted"
    Achieved -> "Achieved"
    Completed -> "Completed"
  }
}
