(** “From-world” version of the instrumented semantics.
*)

From Coq
Require Import ssreflect.

From compcert
Require Import InstrumentedSemantics ConstantTime.
Import Smallstep.

Section INSTRUMENTED_SEMANTICS_FROM_WORLD.

Context (L: semantics) (Lw: semantics_from_world L) (ι: instrumentation (genvtype L) (state L)).

Definition instrumented_initial_state_from_world (w: world) (s: state (instrumented_semantics L ι)) : Prop :=
  ι.(ghost_initial_state) = s /\ initial_state_from_world Lw w (state_of s).

Lemma instrumented_initial_state_from_world_is_functional w s s' :
  instrumented_initial_state_from_world w s ->
  instrumented_initial_state_from_world w s' ->
  s = s'.
Proof.
  case: s s' => [ _ s ] [ _ s' ] [/= <- h] [/= <- h'].
  by rewrite (initial_state_from_world_is_functional _ Lw _ _ _ h h').
Qed.

Lemma instrumented_initial_stateE s :
  instrumented_initial_state_from_world nil s <-> initial_state (instrumented_semantics L ι) s.
Proof. by rewrite /= /instrumented_initial_state_from_world (Lw.(initial_stateE)). Qed.

Definition instrumented_semantics_from_world : semantics_from_world (instrumented_semantics L ι) :=
  {|
    initial_state_from_world := instrumented_initial_state_from_world;
    initial_state_from_world_is_functional := instrumented_initial_state_from_world_is_functional;
    initial_stateE := instrumented_initial_stateE;
  |}.

End INSTRUMENTED_SEMANTICS_FROM_WORLD.
