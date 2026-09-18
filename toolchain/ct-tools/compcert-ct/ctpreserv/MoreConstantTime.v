(** Complements on the constant-time properties.

Lockstep forward simulation implies constant-time preservation (for any
semantics-from-world, even if said semantics is not “leakage-compatible”).

*)
Require ConstantTime.
Require Import MoreSimulation.

Import Utf8 Relations.
Import ssreflect ssrbool.
Import Smallstep Determinism Events Integers.
Import ConstantTime.

Set Implicit Arguments.

(** Lockstep forward simulation preserves constant-time. *)
Section LOCKSTEP_FORWARD_CT_PRESERVATION.

Context
  (P Q: semantics)
  (sim: lockstep_forward_simulation_t P Q)
  (semP: semantics_from_world P)
  (semQ: semantics_from_world Q)
  (determQ: sem_deterministic Q)
  (match_init_from_world: forall w p, initial_state_from_world semP w p ->
                                      exists2 q, initial_state_from_world semQ w q & sim.(lfs_match_states) p q)
.

Let fsim: fsim_properties P Q _ _ _ :=
  lockstep_fsim_properties sim.

Lemma match_init_from_world' w p :
  initial_state_from_world semP w p ->
  exists (i: nat) q, initial_state_from_world semQ w q /\ sim.(lfs_match_states) p q.
Proof.
  by case/match_init_from_world => q init pq; exists 0, q.
Qed.

Lemma lockstep_forward_inherits_traces w n α tr ω:
  safe_world semP w ->
  initial_state_from_world semQ w α ->
  StarN Q n α tr ω ->
  exists2 a, initial_state_from_world semP w a &
  exists z, [/\ StarN P n a tr z, never_stuck P z & sim.(lfs_match_states) z ω].
Proof.
  move => ok_w ι αω.
  have [_ [a [i aα]]] := match_init match_init_from_world' ok_w ι.
  exists a; first exact: i.
  have : never_stuck P a
    by (apply: (reachable_from_safe_world_never_stuck semP _ 0 _ ok_w); econstructor; eauto using starN_refl).
  elim: n a α {ok_w ι i} tr αω aα.
  - by move => a α _ /starNI [] -> {ω} -> aα ok_a; exists a; split; eauto using starN_refl.
  - move => n ih a α _ /starNI [β] [t] [tr] [αβ βω ->] aα ok_a.
    case: (never_stuck_not_stuck _ _ ok_a).
    + case => r a_final.
      have α_final := sim.(pfs_match_final_states) _ _ _ aα a_final.
      by elim: (det_final_nostep _ determQ _ _ α_final _ _ αβ).
    + case => t' [b ab].
    have [β' αβ' bβ] := sim.(lfs_simulation) _ _ _ ab _ aα.
    have [??] := det_step _ determQ _ _ _ _ _ αβ αβ'.
    subst β' t' => {αβ'}.
    have [z [bz ok_z zω]] := ih _ _ _ βω bβ (never_stuck_step _ _ _ _ ab ok_a).
    exists z; split => //.
    econstructor; eauto.
Qed.

Lemma lockstep_forward_preserves_constant_time' (eq_world: SafeEqWorld semP) :
  constant_time eq_world semP ->
  constant_time eq_world semQ.
Proof.
  move => CT w w' α α' eq_ww' ι ι' n tr tr' ω ω' αω α'ω'.
  have [ok_w ok_w'] := eq_world_safe_world _ _ _ eq_ww'.
  have [a i [z [az ok_z zω]]] := lockstep_forward_inherits_traces ok_w ι αω.
  have [a' i' [z' [a'z' ok_z' z'ω']]] := lockstep_forward_inherits_traces ok_w' ι' α'ω'.
  exact: (CT w w' a a' eq_ww' i i' n tr tr' z z' az a'z').
Qed.

Theorem lockstep_forward_preserves_constant_time :
  ConstantTimePreserved semP semQ.
Proof.
  move => eq_world CT.
  exists (fsim_preserves_safe_world semP semQ eq_world determQ fsim match_init_from_world').
  exact: (lockstep_forward_preserves_constant_time' eq_world CT).
Qed.

End LOCKSTEP_FORWARD_CT_PRESERVATION.
