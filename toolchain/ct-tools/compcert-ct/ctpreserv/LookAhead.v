(** Run a program semantics from a given state.

Caveat: this is classical logic; it cannot be executed.

The [lookahead n p] function returns a possible trace of [n] steps starting
from [p]. It is specified only if the semantics is deterministic and the
execution not stuck (for the [n] steps after [p]).

*)

From Coq
Require Import ssreflect.

Require ConstantTime.

Import ClassicalEpsilon.
Import Coqlib.
Import Integers Events.
Import Smallstep.
Import ConstantTime.

Set Implicit Arguments.
Unset Strict Implicit.

Section Section.
  Context (P: semantics).

  Variant outcome : Type :=
  | Final of int
  | Running of trace & P.(state)
  .

Section EXEC.
  Context (p: P.(state)).

  Variant next_spec : outcome -> Prop :=
  | NextFinal r of P.(final_state) p r : next_spec (Final r)
  | NextRunning tr p' of P.(step) P.(globalenv) p tr p' : next_spec (Running tr p')
  .

  Definition next : outcome :=
    epsilon (inhabits (Final Int.zero)) next_spec.

  Lemma nextP :
    not_stuck P p ->
    next_spec next.
  Proof.
    move => ok_p; apply: epsilon_spec.
    case: ok_p => [ [ r p_r ] | [ tr [p' p_tr_p'] ] ].
    - by exists (Final r); constructor.
    - by exists (Running tr p'); constructor.
  Qed.

End EXEC.

Fixpoint lookahead (n: nat) (p: P.(state)) : list trace :=
  if n is S n' then
    match next p with
    | Final r => nil
    | Running tr p' => tr :: lookahead n' p'
    end
  else nil.

Lemma lookaheadE n p e p' :
  Determinism.sem_deterministic P ->
  P.(step) P.(globalenv) p e p' ->
  lookahead (S n) p = e :: lookahead n p'.
Proof.
  move => D p_e_p' /=.
  case: nextP; first by right; eauto.
  - by move => r /D.(Determinism.det_final_nostep P) K; elim: (K e p' p_e_p').
  - by move: p_e_p' => /D.(Determinism.det_step P) h _ _ /h{h} [<- <-].
Qed.

(* Weaker form requiring only determinism at p *)
Lemma lookahead_next n p e p' :
  P.(step) P.(globalenv) p e p' ->
  (forall r, ~ P.(final_state) p r) ->
  (forall e' p'', P.(step) P.(globalenv) p e' p'' -> e' = e /\ p'' = p') ->
  lookahead (S n) p = e :: lookahead n p'.
Proof.
  move => p_e_p' NF D /=.
  case: nextP; first by right; eauto.
  - by move => r /NF.
  - by move => _ _ /D [-> ->].
Qed.

Fixpoint valid_trace_ahead (p: P.(state)) n (tr: list trace) :=
  not_stuck P p ->
  if tr is e :: tr' then
    if n is S n' then
      exists2 p', P.(step) P.(globalenv) p e p' & valid_trace_ahead p' n' tr'
    else False
  else if n is O then True else exists r, P.(final_state) p r.

Lemma lookahead_valid_trace n p :
  valid_trace_ahead p n (lookahead n p).
Proof.
  elim: n p => //= n ih p ok_p.
  case: nextP. 1-2: eauto.
  by move => tr p' p_tr_p'; exists p'.
Qed.

Context (semP: semantics_leakage_compatible P).

Lemma lookahead_deterministic (eq_world: @SafeEqWorld P semP) p p' n :
  constant_time eq_world semP ->
  strongest_same_point eq_world semP p p' ->
  lookahead n p = lookahead n p'.
Proof.
  move => CT SP.
  case (strongest_same_point_never_stuck semP _ _ _ SP) => ok_p ok_p'.
  move: SP.
  move: (lookahead n p) (lookahead n p') ok_p ok_p' (lookahead_valid_trace n p) (lookahead_valid_trace n p').
  move => tr tr'; elim: tr tr' n p p'.
  - move => tr' []; case: tr' => // t tr;
      first by move => _ p' _ /never_stuck_not_stuck h _ /(_ h) //.
    move => n p p' ok_p ok_p'.
    move/never_stuck_not_stuck: ok_p => h /(_ h) {h} [r p_r].
    move/never_stuck_not_stuck: ok_p' => h /(_ h) {h} [q' p'_t_q'] _.
    by move => /strongest_same_pointW /(same_point_final_no_step _ semP) /(_ p_r) /(_ _ _ p'_t_q').
  - move => t tr ih tr' [] //=;
      first by move => p _ /never_stuck_not_stuck h _ /(_ h) //.
    move => n p p' ok_p ok_p'.
    move/never_stuck_not_stuck: (ok_p) => h /(_ h) {h} [q p_t_q rec].
    move/never_stuck_not_stuck: (ok_p') => h /(_ h) {h}.
    case: tr'.
    + by case => r p'_r /strongest_same_pointW /same_point_commutative /(same_point_final_no_step _ semP) /(_ p'_r) /(_ _ _ p_t_q).
    + move => t' tr' [q' p'_t'_q' rec'] eq_p_p'.
      have CTpp' := strongest_same_point_constant_time _ _ _ _ CT eq_p_p'.
      have ? := CTpp' _ t t' q q' (starN_one _ _ _ _ _ p_t_q) (starN_one _ _ _ _ _ p'_t'_q'); subst t'.
      congr (t :: _).
      apply: ih. 3-4: eassumption. 1-2: apply: never_stuck_step; eassumption.
      apply: strongest_same_point_step; eassumption.
Qed.

End Section.

Arguments lookahead : simpl never.
