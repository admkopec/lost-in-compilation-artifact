(** Complements about simulations.

Defines a type for lockstep forward simulations.
These particular simulations have more properties than general forward simulations.
*)

From Coq
Require Import Utf8 ssrbool ssrfun.
Import ssreflect.

Require Import Determinism.
Import Relations.
Import Integers AST Globalenvs Events.
Import Smallstep.

Set Primitive Projections.
Set Implicit Arguments.

Section STARN.
  Context (genv state: Type) (step: genv -> state -> trace -> state -> Prop).

  Lemma starNI ge n a tr z :
    starN step ge n a tr z ->
    if n is S n'
    then exists b t tr', [/\ step ge a t b, starN step ge n' b tr' z & tr = t ** tr' ]
    else z = a /\ tr = E0.
  Proof. by case; eauto using And3. Qed.

  Lemma starN_trans ge s1 n1 t1 s2 n2 t2 s3 :
    starN step ge n1 s1 t1 s2 ->
    starN step ge n2 s2 t2 s3 ->
    starN step ge (n1 + n2) s1 (t1 ** t2) s3.
  Proof.
    move => steps1; elim: steps1 n2 t2 => //= {s1 n1 t1 s2}.
    move => n0 s0 _ t1 s1 t2 s2 h0 hn0 ih -> n2 t3 hn2.
    rewrite Eapp_assoc; econstructor; eauto.
  Qed.

  Corollary starN_step_right ge n s t1 a t2 b :
    starN step ge n s t1 a ->
    step ge a t2 b ->
    starN step ge (S n) s (t1 ** t2) b.
  Proof.
    move => sa ab; rewrite -PeanoNat.Nat.add_1_r.
    apply: (starN_trans sa).
    econstructor; eauto using starN_refl, List.app_nil_r.
  Qed.

  Lemma starN_plus ge s n t s' :
    starN step ge (S n) s t s' ->
    plus step ge s t s'.
  Proof.
    move => h; elim: h (PeanoNat.Nat.neq_succ_0 n) => {n s t s'} //.
    case => [ | n ] s _ t s' t' s'' h hn ih -> _.
    + case/starNI: hn => -> ->; rewrite E0_right; exact: plus_one.
    + apply: (plus_left _ _ h) => //.
      apply: plus_star; exact: ih.
  Qed.

End STARN.

Arguments starNI {_ _ _ _ _ _ _ _}.

Section STARN_DETERMINISTIC.

  Context {L} (determL: sem_deterministic L).

  Lemma starN_deterministic {n p t q t' q'} :
    StarN L n p t q ->
    StarN L n p t' q' ->
    t = t' /\ q = q'.
  Proof.
    move => h; elim: h t' q' => {n p t q}.
    - by move => p ? ? /starNI [-> ->].
    - by move => n p _ t p' tr q ptp' p'trq ih -> t' q' /starNI [_] [_] [_] [] /(det_step _ determL _ _ _ _ _ ptp') [<- <-] /ih [<- <- <-].
  Qed.

End STARN_DETERMINISTIC.

Section LOCKSTEP_FORWARD_SIMULATION.

Context (P Q: semantics).

Section MIXIN.

Context (match_states: state P -> state Q -> Prop).

Record proto_forward_simulation_t :=
  {
    pfs_public_preserved : Senv.public_symbol (symbolenv Q) =1 Senv.public_symbol (symbolenv P);
    pfs_match_initial_states :
      forall p, initial_state P p -> exists2 q, initial_state Q q & match_states p q;
    pfs_match_final_states :
      forall p q r, match_states p q -> final_state P p r -> final_state Q q r;
  }.

End MIXIN.

Record lockstep_forward_simulation_t :=
  {
    lfs_match_states : state P -> state Q -> Prop;
    lfs_pfs :> proto_forward_simulation_t lfs_match_states;
    lfs_simulation :
      forall p t p',
        Step P p t p' ->
        forall q, lfs_match_states p q -> exists2 q', Step Q q t q' & lfs_match_states p' q';
  }.

Context (sim: lockstep_forward_simulation_t).

Let index : Type := nat.

Let order : relation index := lt.

Let ms : index -> state P -> state Q -> Prop :=
  λ _, sim.(lfs_match_states).

Theorem lockstep_fsim_properties : fsim_properties P Q index order ms.
Proof.
  split.
  - exact: Wf_nat.lt_wf.
  - by move => p /sim.(pfs_match_initial_states) [q init pq]; exists 0, q.
  - by move => i p q r /sim.(pfs_match_final_states) h /h.
  - move => p t p' /sim.(lfs_simulation) h i q /h{h} [q' qq' p'q']; exists 0, q'; split; last exact: p'q'.
    left; exact: plus_one.
  - exact: sim.(pfs_public_preserved).
Qed.

Corollary lockstep_forward_simulation : forward_simulation P Q.
Proof. econstructor; exact: lockstep_fsim_properties. Qed.

End LOCKSTEP_FORWARD_SIMULATION.
