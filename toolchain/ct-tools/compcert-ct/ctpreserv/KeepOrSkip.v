(** Keep or skip.

In this particular diagram, the “match-states” relation is parameterized by a natural number:
how many source steps ahead are skipped in the target execution.

When this number reaches zero, the [keep_or_skip] function tells what happens to
the next source step. It may be kept as is in the target execution (Keep), or
matched to a single step that do not produce a leakage (Erase) or matched to a
single step that will also simulate the next n+1 source steps (Skip n).

This [keep_or_skip] function takes as arguments the two (source and target)
current control-flow states and the [lh_depth] next leakage events in the source
execution.

*)

From Coq Require ssrbool.
Import ssreflect ssrfun ssrbool.

Require LookAhead.
Require Import Fu.
Import List.
Import Determinism Smallstep.
Import AST Events Globalenvs.
Import ConstantTime.
Import LookAhead.

Set Primitive Projections.
Set Implicit Arguments.
Unset Strict Implicit.

Section Section.

Context
  (P Q: semantics)
  (semP: semantics_leakage_compatible P)
  (semQ: semantics_leakage_compatible Q)
  (cfP cfQ: Type)
.

Variant kos :=
| Erase
| Keep
| Skip of nat
.

Definition kosT k tr :=
  if k is Erase then if leak_erase tr is nil then E0 else tr else tr.

Definition kosS k :=
  if k is Skip j then S j else O.


Record data := Data {
  cf_of_stateP: state P -> cfP;
  cf_of_stateQ: state Q -> cfQ;
  match_states: nat -> state P -> state Q -> Prop;
  lh_depth: nat;
  keep_or_skip: cfP -> cfQ -> list trace -> kos;
}.

Context (D: data).

Let keep_or_skip' p q : kos :=
  D.(keep_or_skip) (D.(cf_of_stateP) p) (D.(cf_of_stateQ) q) (lookahead D.(lh_depth) p).

Record spec := Spec {
  determP: sem_deterministic P;
  determQ: sem_deterministic Q;
  same_point_cfP : forall p p', same_point semP p p' <-> D.(cf_of_stateP) p = D.(cf_of_stateP) p';
  same_point_cfQ : forall q q', same_point semQ q q' <-> D.(cf_of_stateQ) q = D.(cf_of_stateQ) q';

  match_initial_states : forall w p,
      initial_state_from_world semP w p ->
      exists2 q,
        initial_state_from_world semQ w q &
         D.(match_states) O p q;

  match_final_states:
    forall i p q r,
      D.(match_states) i p q ->
      final_state P p r -> final_state Q q r;

  simulation:
    forall p t p' i q,
      Step P p t p' ->
      D.(match_states) i p q ->
      if i is S j
      then leak_erase t = E0 /\ D.(match_states) j p' q
      else
        let k := keep_or_skip' p q in
        exists2 q', Step Q q (kosT k t) q' & D.(match_states) (kosS k) p' q'
  ;

  public_preserved: Senv.public_symbol (symbolenv Q) =1 Senv.public_symbol (symbolenv P);
}.

Context (correct: spec).

Let NS i :=
  match i with
  | O => 1
  | S _ => O
  end.

Let MS i x y n k :=
  [/\ n = NS k, k = i & D.(match_states) i x y ].

Let HT p q h tr :=
  if h is S h'
    (* defensive check: when using HT on a non-zero argument, leak-erase tr is always E0 *)
  then (h', match leak_erase tr with nil => E0 | tr' => tr' end)
  else
    let k := keep_or_skip' p q in
    (kosS k, kosT k tr).

Theorem constant_time_preservation :
  ConstantTimePreserved semP semQ.
Proof.
  move => eq_world CT.
  eapply leak_transform_fsim_ct_preservation with
      (order := lt)
      (match_states := MS)
      (leak_context_init := O)
      (leak_context_init_world := fun _ => O)
      (leak_context_transformer := HT)
      (numstep_init := 1)
  .
  - exact: determP.
  - exact: determQ.
  - split.
    + exact: PeanoNat.Nat.lt_wf_0.
    + move => p /semP.(initial_stateE) /correct.(match_initial_states) [q] /semQ.(initial_stateE) q_initial ms_p_q.
      by exists 0, q.
    + by move => _ p q r _ h [_ <- pq] /(correct.(match_final_states) pq).
    + move => p tr p' p_tr_p' _ q _ h [-> <- pq].
      case: h {p_tr_p' pq} (correct.(simulation) p_tr_p' pq) => /=; last first.
      * move => j [] tr_no_leak p'q; exists (fst (HT p q (S j) tr)), q, E0, (NS (fst (HT p q (S j) tr))); split; split => //=.
          exact: starN_refl.
          Psatz.lia.
        by rewrite tr_no_leak.
      * set k := keep_or_skip' _ _.
        case => q' q_tr_q' p'q'.
        exists (kosS k), q', (kosT k tr), (NS (kosS k)); split => //; split => //.
        exact: starN_one.
    + move => _ p q _ h [_ <- pq] tr.
      rewrite /HT.
      case: h pq => [ | j ] pq /=; first case: keep_or_skip' => //=; first by case E: (leak_erase tr).
      by rewrite -{1} (leak_erase_is_idempotent tr); case: (leak_erase tr).
    + move => _ p q _ h [_ <- _] tr tr_leak_only; move: (tr_leak_only) => /leak_eraseE tr_leak_only'.
      rewrite /HT -tr_leak_only' /=; case: h => //=.
      by case: keep_or_skip' => //=; rewrite -tr_leak_only'.
    + exact: correct.(public_preserved).
  - exact: CT.
  - by move => w p /(correct.(match_initial_states)) [q ok_q pq]; exists 0, q.
  - by move => p q _ _ h p' q' _ _ [-> <- _] [-> <- _].
  - rewrite /HT /keep_or_skip' => p q _ _ h p' q' _ tr _ [_ <- _] [_ <- _] SP.
    rewrite (lookahead_deterministic D.(lh_depth) CT SP).
    by move/strongest_same_pointW: SP => /(correct.(same_point_cfP)) <- /(correct.(same_point_cfQ)) <-.
  - by [].
Qed.

End Section.
