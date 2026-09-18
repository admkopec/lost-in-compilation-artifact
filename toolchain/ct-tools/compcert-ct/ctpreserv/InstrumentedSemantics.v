(** Instrumented Semantics

The semantics state can be enriched with a ghost state and the small-step
transition be restricted by a predicate on initial states.

This is meant as a convenient way to state, prove, and use invariants.

*)

From Coq
Require Import Utf8 ssreflect.

Require Import MoreSimulation.
Import Integers Values Globalenvs Events Smallstep Determinism.

Set Primitive Projections.

Section DEF.

Context (genv state: Type).

Record instrumentation := Instrumentation {
    ghost_state: Type;
    invariant: genv → state → ghost_state → bool;
    ghost_initial_state: ghost_state;
    ghost_step: genv → ghost_state → state → trace → ghost_state;
  }.

Context (ι: instrumentation).

Record instrumented_state := Istate { ghost_of :> ghost_state ι ; state_of :> state }.

End DEF.

Arguments ghost_state {genv state} _.
Arguments invariant {genv state} _ _ _.
Arguments ghost_initial_state {genv state} _.
Arguments ghost_step {genv state} _ _ _ _.

Arguments instrumented_state {genv state} ι.
Arguments Istate {genv state ι} _ _.
Arguments ghost_of {genv state ι} _.
Arguments state_of {genv state ι} _.

Section Section.

Context (L: semantics) (ι: instrumentation (genvtype L) (state L)).

Definition instrumented_initial_state (x: instrumented_state ι) : Prop :=
  ghost_initial_state ι = x /\ initial_state L (state_of x).

Variant instrumented_step (ge: genvtype L) (x: instrumented_state ι) (tr: trace) (y: instrumented_state ι) : Prop :=
| Istep
    `(invariant ι ge (state_of x) x = true)
    `(step L ge (state_of x) tr (state_of y))
    `(ghost_step ι ge x (state_of x) tr = y)
.


Definition instrumented_semantics : semantics :=
  {|
    state := instrumented_state ι;
    genvtype := genvtype L;
    step := instrumented_step;
    initial_state := instrumented_initial_state;
    final_state x r := final_state L (state_of x) r;
    globalenv := globalenv L;
    symbolenv := symbolenv L;
  |}.

Section DETERMINACY.

  Context (D: determinate L).

  Theorem instrumented_determinate : determinate instrumented_semantics.
  Proof.
    split.
    - (* determ *)
      move => /= s t1 [gs1 s1] t2 [gs2 s2] [i1 /= h1 gh1] [i2 /= h2 gh2].
      have [m e] := sd_determ D _ t1 s1 t2 s2 h1 h2.
      split => // et.
      by rewrite -gh1 -gh2 et (e et).
    - (* traces *)
      move => /= s tr s' [_ h _].
      exact: (sd_traces D _ _ _ h).
    - (* initial *)
      move => /= [gs1 s1] [gs2 s2] [/= <- h1] [/= <- h2]; f_equal.
      exact: (sd_initial_determ D _ _ h1 h2).
    - (* final nostep *)
      move => [gs s] /= r /(sd_final_nostep D) ns tr [gs' s'] [_ /= k _].
      exact: (ns tr s' k).
    - (* final determ *)
      move => [gs s] /= r1 r2 /(sd_final_determ D); auto.
  Qed.

End DETERMINACY.

Section RECEPTIVENESS.
  Context (R: receptive L).

  Theorem instrumented_receptive : receptive instrumented_semantics.
  Proof.
    split.
    - (* receptive *)
      move => /= s t1 s1 t2 [/= i h gh] m.
      have [s2 h2] := sr_receptive R _ _ h m.
      eexists (Istate _ s2).
      exact: Istep.
    - (* traces *)
      move => [gs s] tr s' [/= _ h _].
      exact: (sr_traces R s tr _ h).
  Qed.

End RECEPTIVENESS.

Section DETERMINISM.
  Context (D: sem_deterministic L).

  Theorem instrumented_deterministic : sem_deterministic instrumented_semantics.
  Proof.
    split.
    - (* step *)
      move => [gs s] /= t1 [gs1 s1] t2 [gs2 s2] [_ /= step1 <-] [_ /= step2 <-].
      by have [-> ->] := det_step _ D _ _ _ _ _ step1 step2.
    - (* initial *)
      move => [gs1 s1] [gs2 s2] [/= <- i1] [/= <- i2].
      by rewrite (det_initial_state _ D _ _ i1 i2).
    - (* final value *)
      case => ??; exact: (det_final_state _ D).
    - (* final nostep *)
      case => gs s r /(det_final_nostep _ D) NS t s' [_ X _]; exact: (NS _ _ X).
  Qed.

End DETERMINISM.

Section FORWARD_SIMULATION.

  Definition instrumented_match_states (x: instrumented_state ι) (y: state L) : Prop :=
    state_of x = y.

  Lemma instrumented_proto_simulation : proto_forward_simulation_t instrumented_semantics L instrumented_match_states.
  Proof.
    split.
    - (* public symbols preserved *)
      hnf. reflexivity.
    - (* match initial *)
      move => [_ s] [/= <- h].
      by exists s.
    - (* match final *)
      by move => [gs s] _ r /= <-.
  Qed.

  Lemma instrumented_step_simulation :
    ∀ (p : instrumented_state ι) (t : trace) (p' : instrumented_state ι),
      Step instrumented_semantics p t p' →
      ∀ q : state L,
        instrumented_match_states p q →
        exists2 q' : state L, Step L q t q' & instrumented_match_states p' q'.
  Proof.
    move => [gs1 s1] tr [gs1' s1'] [/= i1 h1 gh1] _ <- /=.
    by exists s1'.
  Qed.

  Definition instrumented_simulation : lockstep_forward_simulation_t instrumented_semantics L :=
    {| lfs_pfs := instrumented_proto_simulation ; lfs_simulation := instrumented_step_simulation |}.

End FORWARD_SIMULATION.

End Section.
