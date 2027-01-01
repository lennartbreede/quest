(* Operations return new values, so a rejected one cannot change the quest
   (R13). [None] is what distinguishes rejection (R14). *)

let all : Quest.progress list =
  [ `Unknown; `Mentioned; `Accepted; `Achieved; `Completed ]

(* Option.get raises if an operation that should succeed is rejected. *)
let make name = Option.get (Quest.make name)
let set progress quest = Option.get (Quest.set_state progress quest)
let botch quest = Option.get (Quest.botch quest)
let unbotch quest = Option.get (Quest.unbotch quest)

(* A quest that advanced normally to the given progress. *)
let quest_at : Quest.progress -> Quest.t = function
  | `Unknown -> make "Quest"
  | `Mentioned -> make "Quest" |> set `Mentioned
  | `Accepted -> make "Quest" |> set `Mentioned |> set `Accepted
  | `Achieved ->
      make "Quest" |> set `Mentioned |> set `Accepted |> set `Achieved
  | `Completed ->
      make "Quest" |> set `Mentioned |> set `Accepted |> set `Achieved
      |> set `Completed

let blank_names_are_rejected () =
  (* R1 *)
  List.iter
    (fun name -> assert (Quest.make name = None))
    [ ""; " "; "   "; "\t"; "\n"; "\t\n"; " \t\r\n\x0B\x0C" ]

let names_are_kept_unchanged () =
  (* R1 *)
  let name = " Find the Water Chip " in
  assert (Quest.name (make name) = name);
  assert (Quest.name (make name |> set `Mentioned |> botch |> unbotch) = name)

let quests_start_unknown () =
  (* R2 *)
  assert (Quest.state (make "Quest") = `Unknown)

let only_single_steps_forward_succeed () =
  (* R3, R5, R12: every pair of current and requested progress *)
  let allowed =
    [
      (`Unknown, `Mentioned);
      (`Mentioned, `Accepted);
      (`Accepted, `Achieved);
      (`Achieved, `Completed);
    ]
  in
  List.iter
    (fun from ->
      List.iter
        (fun target ->
          let result = Quest.set_state target (quest_at from) in
          if List.mem (from, target) allowed then
            assert (Quest.state (Option.get result) = (target :> Quest.state))
          else assert (result = None))
        all)
    all

let botching_keeps_progress () =
  (* R4, R7, R8, R9, R10, R11 *)
  List.iter
    (fun progress ->
      let quest = quest_at progress in
      let botched = botch quest in
      assert (Quest.state botched = `Botched);
      assert (Quest.botch botched = None);
      List.iter
        (fun target -> assert (Quest.set_state target botched = None))
        all;
      assert (Quest.state (unbotch botched) = (progress :> Quest.state));
      assert (unbotch botched = quest))
    [ `Unknown; `Mentioned; `Accepted; `Achieved ]

let only_botched_quests_can_be_unbotched () =
  (* R11, R12: never botched, then botched before *)
  List.iter (fun p -> assert (Quest.unbotch (quest_at p) = None)) all;
  let recovered = make "Quest" |> botch |> unbotch in
  assert (Quest.unbotch recovered = None);
  (* A recovered quest carries on as usual. *)
  let advanced = recovered |> botch |> unbotch |> set `Mentioned in
  assert (Quest.state advanced = `Mentioned)

let completed_quests_cannot_be_botched () =
  (* R12; advancing and unbotching are covered above *)
  assert (Quest.botch (quest_at `Completed) = None)

let quests_are_independent () =
  let first = make "First" and second = make "Second" in
  let advanced = set `Mentioned first and botched = botch second in
  assert (Quest.state advanced = `Mentioned);
  assert (Quest.state botched = `Botched);
  assert (Quest.state first = `Unknown);
  assert (Quest.state second = `Unknown)

let () =
  blank_names_are_rejected ();
  names_are_kept_unchanged ();
  quests_start_unknown ();
  only_single_steps_forward_succeed ();
  botching_keeps_progress ();
  only_botched_quests_can_be_unbotched ();
  completed_quests_cannot_be_botched ();
  quests_are_independent ();
  print_endline "All tests passed."
