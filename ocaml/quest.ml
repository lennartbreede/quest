type progress = [ `Unknown | `Mentioned | `Accepted | `Achieved | `Completed ]
type state = [ progress | `Botched ]

(* Botching only sets the flag, so the progress survives it. *)
type t = { name : string; progress : progress; botched : bool }

let make name =
  if String.for_all Char.Ascii.is_white name then None
  else Some { name; progress = `Unknown; botched = false }

let name quest = quest.name

let state quest =
  (* [:>] widens progress to state, its supertype. *)
  if quest.botched then `Botched else (quest.progress :> state)

let next : progress -> progress option = function
  | `Unknown -> Some `Mentioned
  | `Mentioned -> Some `Accepted
  | `Accepted -> Some `Achieved
  | `Achieved -> Some `Completed
  | `Completed -> None

let set_state progress quest =
  if (not quest.botched) && next quest.progress = Some progress then
    Some { quest with progress }
  else None

let botch quest =
  if quest.botched || quest.progress = `Completed then None
  else Some { quest with botched = true }

let unbotch quest =
  if quest.botched then Some { quest with botched = false } else None
