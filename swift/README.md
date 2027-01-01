# Quest in Swift

Written for Swift 6.4.4. Run these in this directory:

```sh
swift run                                                  # the demo
swift test                                                 # the tests
swift format lint --strict -r Package.swift Sources Tests  # the style check
```

If mise installed Swift without activating it, put `mise exec swift@6.4.4 --` in front.

## Design

[`Quest.swift`](Sources/QuestDemo/Quest.swift) is the whole quest, and [`main.swift`](Sources/QuestDemo/main.swift) is the demo.

- **The state is a single value.** Swift's enum cases can [carry data](https://docs.swift.org/swift-book/documentation/the-swift-programming-language/enumerations#Associated-Values), so `.botched(.accepted)` says both that the quest is botched and where unbotching returns to. No separate flag has to be kept in sync.
- **Two enums rule out a mistake.** `advance(to:)` takes a `Progress`, which has no botched case, so setting Botched directly does not compile.
- **Rejection is a thrown error.** Swift requires `try` in front of every call that can throw, so a caller cannot overlook that an operation may be rejected. The error names the operation; `state` still tells why, because a rejected quest is unchanged.
- **Quests are values.** `Quest` is a [struct](https://docs.swift.org/swift-book/documentation/the-swift-programming-language/classesandstructures#Structures-and-Enumerations-Are-Value-Types), so assigning it to another variable creates an independent quest. Operations that change it are marked `mutating`, and cannot be called on a quest declared with `let`.
- **The initializer is written out for two reasons.** It checks the name, and it replaces the one Swift generates for structs, which would also accept a `state`, even though that property is `private(set)`.

## Where the rules are enforced

| Enforced by | Rules |
| --- | --- |
| Compiler | A name is given (R1), quests cannot be created in, or assigned, another state (R2), Botched cannot be set directly (R6), rejection cannot be overlooked (R14) |
| Run time | The name is not blank (R1), and all transition rules (R5, R7–R13) |

A blank name stops the program through [`precondition`](https://developer.apple.com/documentation/swift/precondition(_:_:file:line:)), since it is a mistake in the calling code. A caller that reads names from outside the program has to check them first. The tests cover this with [exit tests](https://developer.apple.com/documentation/testing/exit-testing), which run the crashing code in a separate process.
