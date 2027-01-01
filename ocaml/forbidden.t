These snippets must not compile against the quest interface.

  $ ocamlc -c quest.mli

R6: Botched is not a progress, so it cannot be set directly.

  $ echo 'let bad quest = Quest.set_state `Botched quest' > bad.ml
  $ ocamlc -c bad.ml
  File "bad.ml", line 1, characters 32-40:
  1 | let bad quest = Quest.set_state `Botched quest
                                      ^^^^^^^^
  Error: The constructor `Botched has type [> `Botched ]
         but an expression was expected of type Quest.progress
         The second variant type does not allow tag(s) `Botched
  [2]

R1, R2: The type is abstract, so make is the only way to create a quest.

  $ echo 'let bad : Quest.t = { name = ""; progress = `Completed; botched = true }' > bad.ml
  $ ocamlc -c bad.ml
  File "bad.ml", line 1, characters 22-26:
  1 | let bad : Quest.t = { name = ""; progress = `Completed; botched = true }
                            ^^^^
  Error: Unbound record field name
  [2]
