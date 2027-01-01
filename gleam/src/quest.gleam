import gleam/string

/// The normal states, in order.
pub type Progress {
  /// The player has not heard about the quest.
  Unknown
  /// The player knows about the quest but has not accepted it.
  Mentioned
  /// The player has agreed to undertake it.
  Accepted
  /// The objective is fulfilled but the quest has not been turned in.
  Achieved
  /// The quest has been turned in and is finished.
  Completed
}

/// A botched quest remembers the progress that `unbotch` restores.
pub type State {
  Normal(Progress)
  Botched(from: Progress)
}

/// Opaque: other modules cannot construct a quest or access its fields, so
/// every quest comes from the functions below.
pub opaque type Quest {
  Quest(name: String, state: State)
}

/// Creates an unknown quest, unless the name is empty or only whitespace.
pub fn new(name: String) -> Result(Quest, Nil) {
  case string.trim(name) {
    "" -> Error(Nil)
    _ -> Ok(Quest(name:, state: Normal(Unknown)))
  }
}

pub fn name(quest: Quest) -> String {
  quest.name
}

pub fn state(quest: Quest) -> State {
  quest.state
}

/// Advances the quest to `target`, which must be the very next state.
pub fn set_state(quest: Quest, target: Progress) -> Result(Quest, Nil) {
  case quest.state, target {
    Normal(Unknown), Mentioned
    | Normal(Mentioned), Accepted
    | Normal(Accepted), Achieved
    | Normal(Achieved), Completed
    -> Ok(Quest(..quest, state: Normal(target)))
    _, _ -> Error(Nil)
  }
}

/// Botches any quest that is neither completed nor already botched.
pub fn botch(quest: Quest) -> Result(Quest, Nil) {
  case quest.state {
    Normal(Completed) | Botched(_) -> Error(Nil)
    Normal(progress) -> Ok(Quest(..quest, state: Botched(from: progress)))
  }
}

/// Returns a botched quest to its state from before it was botched.
pub fn unbotch(quest: Quest) -> Result(Quest, Nil) {
  case quest.state {
    Botched(from: progress) -> Ok(Quest(..quest, state: Normal(progress)))
    Normal(_) -> Error(Nil)
  }
}
