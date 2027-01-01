import Testing

@testable import QuestDemo

/// Creates a quest and advances it, one step at a time, to `progress`.
func makeQuest(at progress: Progress) throws -> Quest {
  var quest = Quest(name: "Test")
  for next in Progress.allCases.dropFirst() where next.rawValue <= progress.rawValue {
    try quest.advance(to: next)
  }
  return quest
}

let unfinished = Progress.allCases.filter { $0 != .completed }

@Test("R1, R2: a new quest has its name and is unknown")
func newQuest() {
  let quest = Quest(name: "Find the sword")
  #expect(quest.name == "Find the sword")
  #expect(quest.state == .normal(.unknown))
}

// A failed precondition ends the process, so each of these runs in its own.
@Test("R1: a name cannot be empty or only whitespace")
func blankNames() async {
  await #expect(processExitsWith: .failure) { _ = Quest(name: "") }
  await #expect(processExitsWith: .failure) { _ = Quest(name: " \t\n") }
}

@Test("R1: a name is kept unchanged")
func nameIsKept() {
  #expect(Quest(name: " Find the sword ").name == " Find the sword ")
}

@Test("R3, R5: a quest advances through every state in order")
func normalProgression() throws {
  var quest = Quest(name: "Test")
  for next in [Progress.mentioned, .accepted, .achieved, .completed] {
    try quest.advance(to: next)
    #expect(quest.state == .normal(next))
  }
}

@Test(
  "R5, R12, R13, R14: skipped, backward and same-state moves are rejected",
  arguments: Progress.allCases, Progress.allCases)
func invalidMoves(from current: Progress, to target: Progress) throws {
  if target.rawValue == current.rawValue + 1 { return }  // the one valid move
  var quest = try makeQuest(at: current)
  #expect(throws: QuestError.cannotAdvance) { try quest.advance(to: target) }
  #expect(quest.state == .normal(current))
}

@Test("R4, R7, R8, R10: botching and unbotching keep the progress", arguments: unfinished)
func botchAndUnbotch(at progress: Progress) throws {
  var quest = try makeQuest(at: progress)
  try quest.botch()
  #expect(quest.state == .botched(progress))
  try quest.unbotch()
  #expect(quest.state == .normal(progress))
}

@Test(
  "R9, R11, R13, R14: a botched quest can only be unbotched",
  arguments: unfinished, Progress.allCases)
func botchedQuest(at progress: Progress, to target: Progress) throws {
  var quest = try makeQuest(at: progress)
  try quest.botch()
  #expect(throws: QuestError.cannotAdvance) { try quest.advance(to: target) }
  #expect(throws: QuestError.cannotBotch) { try quest.botch() }
  #expect(quest.state == .botched(progress))
}

@Test("R11, R13, R14: only a botched quest can be unbotched", arguments: unfinished)
func unbotchWithoutBotch(at progress: Progress) throws {
  var quest = try makeQuest(at: progress)
  #expect(throws: QuestError.cannotUnbotch) { try quest.unbotch() }
  #expect(quest.state == .normal(progress))

  try quest.botch()
  try quest.unbotch()
  #expect(throws: QuestError.cannotUnbotch) { try quest.unbotch() }
  #expect(quest.state == .normal(progress))
}

@Test("R7, R10: a quest can be botched again and still be finished")
func botchTwice() throws {
  var quest = try makeQuest(at: .accepted)
  try quest.botch()
  try quest.unbotch()
  try quest.advance(to: .achieved)
  try quest.botch()
  #expect(quest.state == .botched(.achieved))
  try quest.unbotch()
  try quest.advance(to: .completed)
  #expect(quest.state == .normal(.completed))
}

// `invalidMoves` covers advancing a completed quest.
@Test("R12, R13, R14: a completed quest cannot be botched or unbotched")
func completedQuest() throws {
  var quest = try makeQuest(at: .completed)
  #expect(throws: QuestError.cannotBotch) { try quest.botch() }
  #expect(throws: QuestError.cannotUnbotch) { try quest.unbotch() }
  #expect(quest.state == .normal(.completed))
}

@Test("Quests are independent, even when one is a copy of the other")
func independentQuests() throws {
  var original = try makeQuest(at: .accepted)
  var copy = original
  try original.botch()
  try copy.advance(to: .achieved)
  #expect(original.state == .botched(.accepted))
  #expect(copy.state == .normal(.achieved))
}
