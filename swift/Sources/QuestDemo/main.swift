var quest = Quest(name: "Find the lost sword")
print("\(quest.name): \(quest.state)")

try quest.advance(to: .mentioned)
try quest.advance(to: .accepted)
print("Agreed to help: \(quest.state)")

try quest.botch()
print("Dropped the sword in a lake: \(quest.state)")

do {
  try quest.advance(to: .achieved)
} catch {
  print("Tried to carry on: \(error)")
}

try quest.unbotch()
print("Fished it out again: \(quest.state)")

try quest.advance(to: .achieved)
try quest.advance(to: .completed)
print("Returned the sword: \(quest.state)")
