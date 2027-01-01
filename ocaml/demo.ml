let describe = function
  | `Unknown -> "unknown"
  | `Mentioned -> "mentioned"
  | `Accepted -> "accepted"
  | `Achieved -> "achieved"
  | `Completed -> "completed"
  | `Botched -> "botched"

(* Runs one operation and returns the quest to continue with. *)
let attempt label operation quest =
  match operation quest with
  | Some updated ->
      Printf.printf "%-9s -> %s\n" label (describe (Quest.state updated));
      updated
  | None ->
      Printf.printf "%-9s -> rejected, still %s\n" label
        (describe (Quest.state quest));
      quest

let () =
  let quest = Option.get (Quest.make "Find the Water Chip") in
  Printf.printf "%s: %s\n" (Quest.name quest) (describe (Quest.state quest));
  quest
  |> attempt "mention" (Quest.set_state `Mentioned)
  |> attempt "complete" (Quest.set_state `Completed)
  |> attempt "botch" Quest.botch
  |> attempt "accept" (Quest.set_state `Accepted)
  |> attempt "unbotch" Quest.unbotch
  |> attempt "accept" (Quest.set_state `Accepted)
  |> attempt "achieve" (Quest.set_state `Achieved)
  |> attempt "complete" (Quest.set_state `Completed)
  |> attempt "botch" Quest.botch
  |> ignore
