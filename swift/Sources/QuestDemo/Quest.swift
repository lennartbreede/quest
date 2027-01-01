/// The normal steps of a quest, in order. Being botched is not one of them.
enum Progress: Int, CaseIterable {
  /// The player has not heard about the quest.
  case unknown
  /// The player knows about the quest but has not accepted it.
  case mentioned
  /// The player has agreed to undertake the quest.
  case accepted
  /// The objective is fulfilled but the quest has not been turned in.
  case achieved
  /// The quest has been turned in and is finished.
  case completed
}

/// What a caller sees when looking at a quest.
enum QuestState: Equatable {
  case normal(Progress)
  /// Carries the progress that unbotching restores.
  case botched(Progress)
}

/// Thrown when an operation is rejected. The quest is then unchanged.
enum QuestError: Error {
  case cannotAdvance
  case cannotBotch
  case cannotUnbotch
}

struct Quest {
  let name: String
  private(set) var state = QuestState.normal(.unknown)

  // Checks the name, and replaces the generated initializer, which would also accept a `state`.
  /// Stops the program if `name` is empty or only whitespace.
  init(name: String) {
    precondition(!name.allSatisfy(\.isWhitespace), "A quest needs a name")
    self.name = name
  }

  /// Moves to `next`, which must directly follow the current progress.
  mutating func advance(to next: Progress) throws {
    guard case .normal(let current) = state, next.rawValue == current.rawValue + 1 else {
      throw QuestError.cannotAdvance
    }
    state = .normal(next)
  }

  /// Botches a quest that is neither completed nor already botched.
  mutating func botch() throws {
    guard case .normal(let progress) = state, progress != .completed else {
      throw QuestError.cannotBotch
    }
    state = .botched(progress)
  }

  /// Returns a botched quest to the progress it had before.
  mutating func unbotch() throws {
    guard case .botched(let progress) = state else {
      throw QuestError.cannotUnbotch
    }
    state = .normal(progress)
  }
}
