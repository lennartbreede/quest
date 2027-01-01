(** A quest is an immutable value: each operation returns a new quest, or
    [None] if it is rejected. *)

type t

(** Normal progress, in order. *)
type progress =
  [ `Unknown  (** The player has not heard about the quest. *)
  | `Mentioned  (** The player knows about it but has not accepted it. *)
  | `Accepted  (** The player has agreed to undertake it. *)
  | `Achieved  (** The objective is fulfilled but not turned in. *)
  | `Completed  (** The quest has been turned in and is finished. *) ]

(** What callers observe: any normal progress, or botched. *)
type state = [ progress | `Botched ]

val make : string -> t option
(** A new, unknown quest. [None] if the name is empty or only ASCII
    whitespace. *)

val name : t -> string
val state : t -> state

val set_state : progress -> t -> t option
(** [None] unless the new progress directly follows the current state. *)

val botch : t -> t option
(** [None] if the quest is completed or already botched. *)

val unbotch : t -> t option
(** Restores the state from before botching. [None] if not botched. *)
