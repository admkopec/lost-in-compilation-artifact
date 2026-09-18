(* *********************************************************************)
(*                                                                     *)
(*              The Compcert verified compiler                         *)
(*                                                                     *)
(*          Xavier Leroy, INRIA Paris-Rocquencourt                     *)
(*                                                                     *)
(*  Copyright Institut National de Recherche en Informatique et en     *)
(*  Automatique.  All rights reserved.  This file is distributed       *)
(*  under the terms of the INRIA Non-Commercial License Agreement.     *)
(*                                                                     *)
(* *********************************************************************)

(** Correctness proof for constant propagation. *)

Require Import Coqlib Maps Integers Floats Lattice Kildall.
Require Import AST Linking.
Require Import Values Events Memory Globalenvs Smallstep.
Require Compopts Machregs.
Require Import Op Registers RTL.
Require Import Liveness ValueDomain ValueAOp ValueAnalysis.
Require Import ConstpropOp ConstpropOpproof Constprop.
Require Import KeepOrSkip.
Import LookAhead.

Opaque num_iter.

Definition match_prog (prog tprog: program) :=
  match_program (fun cu f tf => tf = transf_fundef (romem_for cu) f) eq prog tprog.

Lemma transf_program_match:
  forall prog, match_prog prog (transf_program prog).
Proof.
  intros. eapply match_transform_program_contextual. auto.
Qed.

Section PRESERVATION.

Variable prog: program.
Variable tprog: program.
Hypothesis TRANSL: match_prog prog tprog.
Let ge := Genv.globalenv prog.
Let tge := Genv.globalenv tprog.

(** * Correctness of the code transformation *)

(** We now show that the transformed code after constant propagation
  has the same semantics as the original code. *)

Lemma symbols_preserved:
  forall (s: ident), Genv.find_symbol tge s = Genv.find_symbol ge s.
Proof (Genv.find_symbol_match TRANSL).

Lemma senv_preserved:
  Senv.equiv ge tge.
Proof (Genv.senv_match TRANSL).

Lemma functions_translated:
  forall (v: val) (f: fundef),
  Genv.find_funct ge v = Some f ->
  exists cunit, Genv.find_funct tge v = Some (transf_fundef (romem_for cunit) f) /\ linkorder cunit prog.
Proof.
  intros. exploit (Genv.find_funct_match TRANSL); eauto.
  intros (cu & tf & A & B & C). subst tf. exists cu; auto.
Qed.

Lemma function_ptr_translated:
  forall (b: block) (f: fundef),
  Genv.find_funct_ptr ge b = Some f ->
  exists cunit, Genv.find_funct_ptr tge b = Some (transf_fundef (romem_for cunit) f) /\ linkorder cunit prog.
Proof.
  intros. exploit (Genv.find_funct_ptr_match TRANSL); eauto.
  intros (cu & tf & A & B & C). subst tf. exists cu; auto.
Qed.

Lemma sig_function_translated:
  forall rm f,
  funsig (transf_fundef rm f) = funsig f.
Proof.
  intros. destruct f; reflexivity.
Qed.

Lemma init_regs_lessdef:
  forall rl vl1 vl2,
  Val.lessdef_list vl1 vl2 ->
  regs_lessdef (init_regs vl1 rl) (init_regs vl2 rl).
Proof.
  induction rl; simpl; intros.
  red; intros. rewrite Regmap.gi. auto.
  inv H. red; intros. rewrite Regmap.gi. auto.
  apply set_reg_lessdef; auto.
Qed.

Lemma transf_ros_correct:
  forall bc rs ae ros f rs',
  genv_match bc ge ->
  ematch bc rs ae ->
  find_function ge ros rs = Some f ->
  regs_lessdef rs rs' ->
  exists cunit,
     find_function tge (transf_ros ae ros) rs' = Some (transf_fundef (romem_for cunit) f)
  /\ linkorder cunit prog.
Proof.
  intros until rs'; intros GE EM FF RLD. destruct ros; simpl in *.
- (* function pointer *)
  generalize (EM r); fold (areg ae r); intro VM. generalize (RLD r); intro LD.
  assert (DEFAULT:
    exists cunit,
       find_function tge (inl _ r) rs' = Some (transf_fundef (romem_for cunit) f)
    /\ linkorder cunit prog).
  {
    simpl. inv LD. apply functions_translated; auto. rewrite <- H0 in FF; discriminate.
  }
  destruct (areg ae r); auto. destruct p; auto.
  predSpec Ptrofs.eq Ptrofs.eq_spec ofs Ptrofs.zero; intros; auto.
  subst ofs. exploit vmatch_ptr_gl; eauto. intros LD'. inv LD'; try discriminate.
  rewrite H1 in FF. unfold Genv.symbol_address in FF.
  simpl. rewrite symbols_preserved.
  destruct (Genv.find_symbol ge id) as [b|]; try discriminate.
  simpl in FF. rewrite dec_eq_true in FF.
  apply function_ptr_translated; auto.
  rewrite <- H0 in FF; discriminate.
- (* function symbol *)
  rewrite symbols_preserved.
  destruct (Genv.find_symbol ge i) as [b|]; try discriminate.
  apply function_ptr_translated; auto.
Qed.

Lemma const_for_result_correct:
  forall a op bc v sp m,
  const_for_result a = Some op ->
  vmatch bc v a ->
  bc sp = BCstack ->
  genv_match bc ge ->
  exists v', eval_operation tge (Vptr sp Ptrofs.zero) op nil m = Some v' /\ Val.lessdef v v'.
Proof.
  intros. exploit ConstpropOpproof.const_for_result_correct; eauto. intros (v' & A & B).
  exists v'; split.
  rewrite <- A; apply eval_operation_preserved. exact symbols_preserved.
  auto.
Qed.

Inductive match_pc (f: function) (rs: regset) (m: mem): nat -> node -> node -> Prop :=
  | match_pc_base: forall pc,
      match_pc f rs m 0 pc pc
  | match_pc_nop: forall n pc s pcx,
      f.(fn_code)!pc = Some (Inop s) ->
      match_pc f rs m n s pcx ->
      match_pc f rs m (S n) pc pcx
  | match_pc_cond: forall n pc cond args s1 s2 pcx,
      f.(fn_code)!pc = Some (Icond cond args s1 s2) ->
      (forall b,
        eval_condition cond rs##args m = Some b ->
        match_pc f rs m n (if b then s1 else s2) pcx) ->
      match_pc f rs m (S n) pc pcx.

(** Guess the number of skipped execution steps. *)
Section KEEP_OR_SKIP.
  Context (f tf: function).

  Section REC.
    Context (found: node -> bool).

  Fixpoint keep_or_skip_rec (n: nat) (s: node) (tr: list trace) : nat :=
    if found s then O else
    match n with
    | O => O
    | S n' =>
      match f.(fn_code) ! s with
      | Some (Inop s') => S (keep_or_skip_rec n' s' (tl tr))
      | Some (Icond cond args s1 s2) =>
        S match tr with
        | (Event_leak (LeakBranching b) :: nil) :: tr' => keep_or_skip_rec n' (if b then s1 else s2) tr'
        | _ => (* absurd case *) O end
      | _ => O end
    end.

  End REC.

  Definition keep_or_skip_aux t s tr :=
    match keep_or_skip_rec (Pos.eqb t) num_iter s tr with
    | S j => Skip j
    | O => Keep end.

  Definition keep_or_skip_at (pc: node) (tr: list trace) : kos :=
    match f.(fn_code) ! pc with
    | Some (Iop _ _ _ s) =>
      match tf.(fn_code) ! pc with
      | Some (Iop _ _ _ t) => keep_or_skip_aux t s (tl tr)
      | _ => Keep end (* absurd case *)
    | Some (Iload _ _ _ _ _ | Icond _ _ _ _ | Ijumptable _ _) =>
      match tf.(fn_code) ! pc with
      | Some (Inop _ | Iop _ _ _ _) => Erase
      | _ => Keep end
    | _ => Keep end.

End KEEP_OR_SKIP.

Definition keep_or_skip (p q: rtl_control_flow_state) (tr: list trace) : kos :=
  match p with
  | CState _ f _ pc _ =>
    match q with
    | CState _ tf _ _ _ => keep_or_skip_at f tf pc tr
    | _ => (* absurd case *) Keep end
  | _ => Keep end.

Section SSR.
Import ssreflect.
Import ConstantTime.

Lemma match_successor:
  forall f rs m bc ae pc stk sp,
    ematch bc rs ae ->
    match_pc f rs m
      (kosS (keep_or_skip_aux f (successor f ae pc) pc
                        (lookahead (P := leak_only_semantics (semantics prog)) num_iter (State stk f sp pc rs m))
      )) pc (successor f ae pc).
Proof.
  set (P := leak_only_semantics _).
  intros f rs m bc ae pc stk sp EM.
  set (p := State _ _ _ _ _ _).
  unfold successor, keep_or_skip_aux.
  set X := keep_or_skip_rec _ _ _ _ _.
  replace (kosS _) with X by by case: X.
  subst X.
  generalize (lookahead_valid_trace num_iter (P := P) p).
  generalize (lookahead (P := P) num_iter p).
  subst p.
  move: pc.
  elim: num_iter;
    first by move => pc _ _ /=; rewrite Pos.eqb_refl; exact: match_pc_base.
  move => n ih pc tr ok_tr /=.
  case: Pos.eqb_spec; first by move => ->; exact: match_pc_base.
  move => NE.
  destruct (_ ! _) as [ [] | ] eqn: Hi.
  all: try exact: match_pc_base.
  + apply: match_pc_nop. eassumption.
    have : not_stuck P (State stk f sp pc rs m).
    { right; eexists (leak_only E0), _. econstructor. reflexivity. apply: exec_Inop; eassumption. }
    move: ok_tr => /= h /h{h}; case: tr.
    * case => r K; inversion K.
    * move => e tr [p' pep']; inv pep'; inv H; try congruence.
      move => /ih /=; congruence.
  + case R: resolve_branch NE => [ b' | ] // NE.
    apply: match_pc_cond. eassumption.
    move => b ok_b.
    have AM := aregs_sound _ _ _ l EM.
    have := eval_static_condition_sound _ c _ m _ AM.
    rewrite ok_b => CM.
    have ? := resolve_branch_sound _ _ _ CM R; subst b'.
    have : not_stuck P (State stk f sp pc rs m).
    { right; eexists (leak_only (Event_leak (LeakBranching b) :: nil)), _.
      econstructor. reflexivity. eapply exec_Icond. eassumption. assumption. reflexivity. }
    move: ok_tr => /= h /h{h}; case: tr.
    * case => r K; inversion K.
    * move => e tr [p' pep']; inv pep'; inv H; try congruence.
      rewrite Hi in H8; inv H8.
      rewrite ok_b in H9; inv H9.
      by move => /ih.
Qed.

End SSR.

Lemma builtin_arg_reduction_correct:
  forall bc sp m rs ae, ematch bc rs ae ->
  forall a v,
  eval_builtin_arg ge (fun r => rs#r) sp m a v ->
  eval_builtin_arg ge (fun r => rs#r) sp m (builtin_arg_reduction ae a) v.
Proof.
  induction 2; simpl; eauto with barg.
- specialize (H x). unfold areg. destruct (AE.get x ae); try constructor.
  + inv H. constructor.
  + inv H. constructor.
  + destruct (Compopts.generate_float_constants tt); [inv H|idtac]; constructor.
  + destruct (Compopts.generate_float_constants tt); [inv H|idtac]; constructor.
- destruct (builtin_arg_reduction ae hi); auto with barg.
  destruct (builtin_arg_reduction ae lo); auto with barg.
  inv IHeval_builtin_arg1; inv IHeval_builtin_arg2. constructor.
Qed.

Lemma builtin_arg_strength_reduction_correct:
  forall bc sp m rs ae a v c,
  ematch bc rs ae ->
  eval_builtin_arg ge (fun r => rs#r) sp m a v ->
  eval_builtin_arg ge (fun r => rs#r) sp m (builtin_arg_strength_reduction ae a c) v.
Proof.
  intros. unfold builtin_arg_strength_reduction.
  destruct (builtin_arg_ok (builtin_arg_reduction ae a) c).
  eapply builtin_arg_reduction_correct; eauto.
  auto.
Qed.

Lemma builtin_args_strength_reduction_correct:
  forall bc sp m rs ae, ematch bc rs ae ->
  forall al vl,
  eval_builtin_args ge (fun r => rs#r) sp m al vl ->
  forall cl,
  eval_builtin_args ge (fun r => rs#r) sp m (builtin_args_strength_reduction ae al cl) vl.
Proof.
  induction 2; simpl; constructor.
  eapply builtin_arg_strength_reduction_correct; eauto.
  apply IHlist_forall2.
Qed.

Lemma debug_strength_reduction_correct:
  forall bc sp m rs ae, ematch bc rs ae ->
  forall al vl,
  eval_builtin_args ge (fun r => rs#r) sp m al vl ->
  exists vl', eval_builtin_args ge (fun r => rs#r) sp m (debug_strength_reduction ae al) vl'.
Proof.
  induction 2; simpl.
- exists (@nil val); constructor.
- destruct IHlist_forall2 as (vl' & A).
  assert (eval_builtin_args ge (fun r => rs#r) sp m
             (a1 :: debug_strength_reduction ae al) (b1 :: vl'))
  by (constructor; eauto).
  destruct a1; try (econstructor; eassumption).
  destruct (builtin_arg_reduction ae (BA x)); repeat (eauto; econstructor).
Qed.

Lemma builtin_strength_reduction_correct:
  forall sp bc ae rs ef args vargs m t vres m',
  ematch bc rs ae ->
  eval_builtin_args ge (fun r => rs#r) sp m args vargs ->
  external_call ef ge vargs m t vres m' ->
  exists vargs',
     eval_builtin_args ge (fun r => rs#r) sp m (builtin_strength_reduction ae ef args) vargs'
  /\ external_call ef ge vargs' m t vres m'.
Proof.
  intros.
  assert (DEFAULT: forall cl,
    exists vargs',
       eval_builtin_args ge (fun r => rs#r) sp m (builtin_args_strength_reduction ae args cl) vargs'
    /\ external_call ef ge vargs' m t vres m').
  { exists vargs; split; auto. eapply builtin_args_strength_reduction_correct; eauto. }
  unfold builtin_strength_reduction.
  destruct ef; auto.
  exploit debug_strength_reduction_correct; eauto. intros (vargs' & P).
  exists vargs'; split; auto.
  inv H1; constructor.
Qed.

(** The proof of semantic preservation is a simulation argument
  based on "option" diagrams of the following form:
<<
                 n
       st1 --------------- st2
        |                   |
       t|                   |t or (? and n' < n)
        |                   |
        v                   v
       st1'--------------- st2'
                 n'
>>
  The left vertical arrow represents a transition in the
  original RTL code.  The top horizontal bar is the [match_states]
  invariant between the initial state [st1] in the original RTL code
  and an initial state [st2] in the transformed code.
  This invariant expresses that all code fragments appearing in [st2]
  are obtained by [transf_code] transformation of the corresponding
  fragments in [st1].  Moreover, the state [st1] must match its compile-time
  approximations at the current program point.
  These two parts of the diagram are the hypotheses.  In conclusions,
  we want to prove the other two parts: the right vertical arrow,
  which is a transition in the transformed RTL code, and the bottom
  horizontal bar, which means that the [match_state] predicate holds
  between the final states [st1'] and [st2']. *)

Inductive match_stackframes: stackframe -> stackframe -> Prop :=
   match_stackframe_intro:
      forall res sp pc rs f rs' cu pc0,
      linkorder cu prog ->
      regs_lessdef rs rs' ->
    match_stackframes
        (Stackframe res f sp pc0 pc rs)
        (Stackframe res (transf_function (romem_for cu) f) sp pc0 pc rs').

Inductive match_states: nat -> state -> state -> Prop :=
  | match_states_intro:
      forall s sp pc rs m f s' pc' rs' m' cu n
           (LINK: linkorder cu prog)
           (STACKS: list_forall2 match_stackframes s s')
           (PC: match_pc f rs m n pc pc')
           (REGS: regs_lessdef rs rs')
           (MEM: Mem.extends m m'),
      match_states n (State s f sp pc rs m)
                    (State s' (transf_function (romem_for cu) f) sp pc' rs' m')
  | match_states_call:
      forall s f args m s' args' m' cu
           (LINK: linkorder cu prog)
           (STACKS: list_forall2 match_stackframes s s')
           (ARGS: Val.lessdef_list args args')
           (MEM: Mem.extends m m'),
      match_states O (Callstate s f args m)
                     (Callstate s' (transf_fundef (romem_for cu) f) args' m')
  | match_states_return:
      forall s v m s' v' m'
           (STACKS: list_forall2 match_stackframes s s')
           (RES: Val.lessdef v v')
           (MEM: Mem.extends m m'),
      list_forall2 match_stackframes s s' ->
      match_states O (Returnstate s v m)
                     (Returnstate s' v' m').

Lemma match_states_succ:
  forall s f sp pc rs m s' rs' m' cu,
  linkorder cu prog ->
  list_forall2 match_stackframes s s' ->
  regs_lessdef rs rs' ->
  Mem.extends m m' ->
  match_states O (State s f sp pc rs m)
                 (State s' (transf_function (romem_for cu) f) sp pc rs' m').
Proof.
  intros. apply match_states_intro; auto. constructor.
Qed.

Lemma transf_instr_at:
  forall rm f pc i,
  f.(fn_code)!pc = Some i ->
  (transf_function rm f).(fn_code)!pc = Some(transf_instr f (analyze rm f) rm pc i).
Proof.
  intros. simpl. rewrite PTree.gmap. rewrite H. auto.
Qed.

Ltac TransfInstr :=
  match goal with
  | H1: (PTree.get ?pc (fn_code ?f) = Some ?instr),
    H2: (analyze ?rm ?f)#?pc = VA.State ?ae ?am |- _ =>
      generalize (transf_instr_at rm _ _ _ H1); unfold transf_instr; rewrite H2
  end.

(** The proof of simulation proceeds by case analysis on the transition
  taken in the source code. *)

Definition simulation_data : KeepOrSkip.data (leak_only_semantics (RTL.semantics prog)) (leak_only_semantics (RTL.semantics tprog)) rtl_control_flow_state rtl_control_flow_state :=
  @KeepOrSkip.Data
    (leak_only_semantics (semantics prog)) (leak_only_semantics (semantics tprog))
    rtl_control_flow_state rtl_control_flow_state
    rtl_control_flow_of_state
    rtl_control_flow_of_state
    (fun n x y => sound_state prog x /\ match_states n x y)
    (S num_iter)
    keep_or_skip
.

Let step_history (p: Smallstep.state (leak_only_semantics (RTL.semantics prog))) q : kos :=
  keep_or_skip (rtl_control_flow_of_state p) (rtl_control_flow_of_state q) (lookahead (S num_iter) p).

Lemma step_historyE stk f sp pc rs m i stk' tf sp' pc' rs' m' :
  f.(fn_code) ! pc = Some i ->
  match i with Iop _ _ _ _ | Iload _ _ _ _ _ | Icond _ _ _ _ | Ijumptable _ _ => False | _ => True end ->
  step_history (State stk f sp pc rs m) (State stk' tf sp' pc' rs' m') = Keep.
Proof.
  unfold step_history; simpl; unfold keep_or_skip_at.
  now intros ->; destruct i.
Qed.

Lemma transf_step_correct:
  forall s1 t s2,
  step ge s1 t s2 ->
  forall n1 s1' (SS: sound_state prog s1) (MS: match_states n1 s1 s1'),
  match n1 with
  | S n1' => leak_erase t = E0 /\ match_states n1' s2 s1'
  | O =>
    let k := step_history s1 s1' in
    exists2 s2', step tge s1' (kosT k t) s2' & match_states (kosS k) s2 s2'
  end.
Proof.
  intros s1 t s2 STEP n1 s1' SS MS; inv STEP; inv MS; try InvSoundState; try (inv PC; try congruence);
  try match goal with
  | H : (fn_code _) ! _ = Some ?i |- _ => rewrite (step_historyE _ _ _ _ _ _ i _ _ _ _ _ _ H Logic.I)
  end.

- (* Inop, preserved *)
  TransfInstr; intros trans_instr.
   eexists.
  eapply exec_Inop; eauto.
  eapply match_states_succ; eauto.

- (* Inop, skipped over *)
  assert (s0 = pc') by congruence. subst s0.
  split. auto.
  constructor; eauto.

- (* Iop *)
  TransfInstr.
  set (a := eval_static_operation op (aregs ae args)).
  set (ae' := AE.set res a ae).
  assert (VMATCH: vmatch bc v a) by (eapply eval_static_operation_sound; eauto with va).
  assert (MATCH': ematch bc (rs#res <- v) ae') by (eapply ematch_update; eauto).
  destruct (const_for_result a) as [cop|] eqn:?; intros.
+ (* constant is propagated *)
  (* This part is duplicated. *)
  unfold step_history; simpl; unfold keep_or_skip_at; rewrite H, H1; simpl.
  erewrite lookahead_next with (e := leak_only E0).
  2: { econstructor. reflexivity. eapply exec_Iop; eauto. }
  2: intros r K; inv K.
  2: { intros e' p'' K; inv K; inv H2; rewrite H in H11; inv H11. split. reflexivity.
       simpl in *. subst ge. congruence. }
  replace (kosT _ _) with E0. 2: destruct (keep_or_skip_aux); reflexivity.
  (* End duplicated part. *)
  exploit const_for_result_correct; eauto. intros (v' & A & B).
  eexists.
  eapply exec_Iop; eauto.
  apply match_states_intro; eauto.
  eapply match_successor; eauto.
  apply set_reg_lessdef; auto.
+ (* operator is strength-reduced *)
  assert(OP:
     let (op', args') := op_strength_reduction op args (aregs ae args) in
     exists v',
        eval_operation ge (Vptr sp0 Ptrofs.zero) op' rs ## args' m = Some v' /\
        Val.lessdef v v').
  { eapply op_strength_reduction_correct with (ae := ae); eauto with va. }
  destruct (op_strength_reduction op args (aregs ae args)) as [op' args'].
  destruct OP as [v' [EV' LD']].
  assert (EV'': exists v'', eval_operation ge (Vptr sp0 Ptrofs.zero) op' rs'##args' m' = Some v'' /\ Val.lessdef v' v'').
  { eapply eval_operation_lessdef; eauto. eapply regs_lessdef_regs; eauto. }
  destruct EV'' as [v'' [EV'' LD'']].
  (* This part is duplicated. *)
  unfold step_history; simpl; unfold keep_or_skip_at; rewrite H, H1; simpl.
  erewrite lookahead_next with (e := leak_only E0).
  2: { econstructor. reflexivity. eapply exec_Iop; eauto. }
  2: intros r K; inv K.
  2: { intros e' p'' K; inv K; inv H2; rewrite H in H11; inv H11. split. reflexivity.
       simpl in *. subst ge. congruence. }
  replace (kosT _ _) with E0. 2: destruct (keep_or_skip_aux); reflexivity.
  (* End duplicated part. *)
  eexists.
  eapply exec_Iop; eauto.
  erewrite eval_operation_preserved. eexact EV''. exact symbols_preserved.
  econstructor; eauto.
  eapply match_successor; eauto.
  apply set_reg_lessdef; auto. eapply Val.lessdef_trans; eauto.

- (* Iload *)
  TransfInstr.
  set (aa := eval_static_addressing addr (aregs ae args)).
  assert (VM1: vmatch bc a aa) by (eapply eval_static_addressing_sound; eauto with va).
  set (av := loadv chunk (romem_for cu) am aa).
  assert (VM2: vmatch bc v av) by (eapply loadv_sound; eauto).
  destruct (const_for_result av) as [cop|] eqn:?; intros.
+ (* constant-propagated *)
  unfold step_history; simpl; unfold keep_or_skip_at; rewrite H, H2; simpl.
  exploit const_for_result_correct; eauto. intros (v' & A & B).
  econstructor.
  eapply exec_Iop; eauto.
  eapply match_states_succ; eauto.
  apply set_reg_lessdef; auto.
+ (* strength-reduced *)
  assert (ADDR:
     let (addr', args') := addr_strength_reduction addr args (aregs ae args) in
     exists a',
        eval_addressing ge (Vptr sp0 Ptrofs.zero) addr' rs ## args' = Some a' /\
        Val.lessdef a a').
  { eapply addr_strength_reduction_correct with (ae := ae); eauto with va. }
  destruct (addr_strength_reduction addr args (aregs ae args)) as [addr' args'].
  destruct ADDR as (a' & P & Q).
  exploit eval_addressing_lessdef. eapply regs_lessdef_regs; eauto. eexact P.
  intros (a'' & U & V).
  assert (W: eval_addressing tge (Vptr sp0 Ptrofs.zero) addr' rs'##args' = Some a'').
  { rewrite <- U. apply eval_addressing_preserved. exact symbols_preserved. }
  exploit Mem.loadv_extends. eauto. eauto. apply Val.lessdef_trans with a'; eauto.
  intros (v' & X & Y).
  unfold step_history; simpl; unfold keep_or_skip_at; rewrite H, H2; simpl.
  pose proof (Fu.mem_loadv_lessdef H1 (Val.lessdef_trans _ _ _ Q V)); subst a''.
  eexists.
  eapply exec_Iload; eauto.
  eapply match_states_succ; eauto. apply set_reg_lessdef; auto.

- (* Istore *)
  TransfInstr.
  assert (ADDR:
     let (addr', args') := addr_strength_reduction addr args (aregs ae args) in
     exists a',
        eval_addressing ge (Vptr sp0 Ptrofs.zero) addr' rs ## args' = Some a' /\
        Val.lessdef a a').
  { eapply addr_strength_reduction_correct with (ae := ae); eauto with va. }
  destruct (addr_strength_reduction addr args (aregs ae args)) as [addr' args'].
  destruct ADDR as (a' & P & Q).
  exploit eval_addressing_lessdef. eapply regs_lessdef_regs; eauto. eexact P.
  intros (a'' & U & V).
  assert (W: eval_addressing tge (Vptr sp0 Ptrofs.zero) addr' rs'##args' = Some a'').
  { rewrite <- U. apply eval_addressing_preserved. exact symbols_preserved. }
  exploit Mem.storev_extends. eauto. eauto. apply Val.lessdef_trans with a'; eauto. apply REGS.
  intros (m2' & X & Y).
  intros Ti.
  pose proof (Fu.mem_storev_lessdef H1 (Val.lessdef_trans _ _ _ Q V)); subst a''.
  eexists.
  eapply exec_Istore; eauto.
  eapply match_states_succ; eauto.

- (* Icall *)
  exploit transf_ros_correct; eauto. intros (cu' & FIND & LINK').
  TransfInstr; intro.
  eexists.
  eapply exec_Icall; eauto. apply sig_function_translated; auto.
  destruct ros as [ r | id ]; simpl.
  simpl in H0. generalize (REGS r). intros HA.
  generalize (Genv.find_funct_inv _ _ H0). intros [b Hb].
  rewrite Hb in *. inv HA.
  generalize (EM r). fold (areg ae r). intros VM.
  destruct (areg ae r); try (rewrite <- H4; rewrite invert_preserved; auto); try congruence.
  destruct p; try (rewrite <- H4; reflexivity).
  predSpec Ptrofs.eq Ptrofs.eq_spec ofs Ptrofs.zero; try (rewrite <- H4; reflexivity).
  subst ofs. exploit vmatch_ptr_gl; eauto. rewrite Hb.
  intros HA. inv HA. unfold Genv.symbol_address in H5.
  unfold Fu.block_of_symbol. rewrite symbols_preserved.
  unfold ge. case_eq (Genv.find_symbol (Genv.globalenv prog) id); intros; rewrite H2 in H5; inv H5; auto.
  unfold Fu.block_of_symbol. rewrite symbols_preserved. reflexivity.
  constructor; auto. constructor; auto.
  econstructor; eauto.
  apply regs_lessdef_regs; auto.

- (* Itailcall *)
  exploit Mem.free_parallel_extends; eauto. intros [m2' [A B]].
  exploit transf_ros_correct; eauto. intros (cu' & FIND & LINK').
  TransfInstr; intro.
  eexists.
  eapply exec_Itailcall; eauto. apply sig_function_translated; auto.
  destruct ros; simpl.
  simpl in H0. generalize (REGS r). intros HA.
  generalize (Genv.find_funct_inv _ _ H0). intros [b Hb].
  rewrite Hb in *. inv HA.
  generalize (EM r). fold (areg ae r). intros VM.
  destruct (areg ae r); try (rewrite <- H5; reflexivity).
  destruct p; try (rewrite <- H5; reflexivity).
  predSpec Ptrofs.eq Ptrofs.eq_spec ofs Ptrofs.zero; try (rewrite <- H5; reflexivity).
  subst ofs. exploit vmatch_ptr_gl; eauto. rewrite Hb.
  intros HA. inv HA. unfold Genv.symbol_address in H6.
  unfold Fu.block_of_symbol; rewrite symbols_preserved.
  unfold ge. case_eq (Genv.find_symbol (Genv.globalenv prog) id); intros; rewrite H3 in H6; inv H6; auto.
  unfold Fu.block_of_symbol; rewrite symbols_preserved. reflexivity.
  constructor; auto.
  apply regs_lessdef_regs; auto.

- (* Ibuiltin *)
  TransfInstr; intros.
Opaque builtin_strength_reduction.
  exploit builtin_strength_reduction_correct; eauto. intros (vargs' & P & Q).
  exploit (@eval_builtin_args_lessdef _ ge (fun r => rs#r) (fun r => rs'#r)).
    apply REGS. eauto. eexact P.
  intros (vargs'' & U & V).
  exploit external_call_mem_extends; eauto.
  intros [v' [m2' [A [B [C D]]]]].
  eexists.
  eapply exec_Ibuiltin; eauto.
  eapply eval_builtin_args_preserved. eexact symbols_preserved. eauto.
  eapply external_call_symbols_preserved; eauto. apply senv_preserved.
  auto.
  eapply match_states_succ; eauto.
  apply set_res_lessdef; auto.

- (* Icond, preserved *)
  TransfInstr.
  set (ac := eval_static_condition cond (aregs ae args)).
  assert (C: cmatch (eval_condition cond rs ## args m) ac)
  by (eapply eval_static_condition_sound; eauto with va).
  rewrite H0 in C.
  generalize (cond_strength_reduction_correct bc ae rs m EM cond args (aregs ae args) (eq_refl _)).
  destruct (cond_strength_reduction cond args (aregs ae args)) as [cond' args'].
  intros EV1 TCODE.
  unfold step_history. simpl. unfold keep_or_skip_at. rewrite H, TCODE.
  destruct (resolve_branch ac) eqn: RB.
  {
  eexists (State s' (transf_function (romem_for cu) f) (Vptr sp0 Ptrofs.zero) (if b then ifso else ifnot) rs' m').
  assert (b0 = b) by (eapply resolve_branch_sound; eauto). subst b0.
  eapply exec_Inop; eauto.
  eapply match_states_succ; eauto.
  }
  {
  eexists (State s' (transf_function (romem_for cu) f) (Vptr sp0 Ptrofs.zero) (if b then ifso else ifnot) rs' m').
  * eapply exec_Icond; eauto.
    eapply eval_condition_lessdef with (vl1 := rs##args'); eauto. eapply regs_lessdef_regs; eauto. congruence.
  * eapply match_states_succ; eauto.
  }

- (* Icond, skipped over *)
  rewrite H1 in H; inv H.
  eexists;
  econstructor; eauto.

- (* Ijumptable *)
  rename pc'0 into pc.
  assert (A: (fn_code (transf_function (romem_for cu) f))!pc = Some(Ijumptable arg tbl)
             \/ (fn_code (transf_function (romem_for cu) f))!pc = Some(Inop pc')).
  { TransfInstr.
    destruct (areg ae arg) eqn:A; auto.
    generalize (EM arg). fold (areg ae arg); rewrite A.
    intros V; inv V. replace n0 with n by congruence.
    rewrite H1. auto. }
  assert (rs'#arg = Vint n).
  { generalize (REGS arg). rewrite H0. intros LD; inv LD; auto. }
  unfold step_history; simpl; unfold keep_or_skip_at; rewrite H.
  destruct A as [ A | A ]; rewrite A;
  eexists (State s' (transf_function (romem_for cu) f) (Vptr sp0 Ptrofs.zero) pc' rs' m').
  eapply exec_Ijumptable; eauto.
  eapply match_states_succ; eauto.
  eapply exec_Inop; eauto.
  eapply match_states_succ; eauto.

- (* Ireturn *)
  exploit Mem.free_parallel_extends; eauto. intros [m2' [A B]].
  exists (Returnstate s' (regmap_optget or Vundef rs') m2').
  eapply exec_Ireturn; eauto. TransfInstr; auto.
  constructor; auto.
  destruct or; simpl; auto.

- (* internal function *)
  exploit Mem.alloc_extends. eauto. eauto. apply Z.le_refl. apply Z.le_refl.
  intros [m2' [A B]].
  simpl. unfold transf_function.
  eexists.
  eapply exec_function_internal; simpl; eauto.
  simpl. econstructor; eauto using match_pc_base.
  apply init_regs_lessdef; auto.

- (* external function *)
  exploit external_call_mem_extends; eauto.
  intros [v' [m2' [A [B [C D]]]]].
  eexists.
  eapply exec_function_external; eauto.
  eapply external_call_symbols_preserved; eauto. apply senv_preserved.
  constructor; auto.

- (* return *)
  inv H4. inv H1.
  eexists.
  eapply exec_return; eauto.
  econstructor; eauto using match_pc_base. apply set_reg_lessdef; auto.
Qed.

Lemma transf_initial_states_from_world:
  forall w st1, initial_state_from_world prog w st1 ->
           exists2 st2, initial_state_from_world tprog w st2 & match_states O st1 st2.
Proof.
  intros. inversion H.
  exploit function_ptr_translated; eauto. intros (cu & FIND & LINK).
  exists (Callstate nil (transf_fundef (romem_for cu) f) nil m0).
  econstructor; eauto.
  eapply ConstantTime.init_mem_match_from_world with (1 := TRANSL); eauto.
  intros. inv H5; constructor; auto.
  replace (prog_main tprog) with (prog_main prog).
  rewrite symbols_preserved. eauto.
  symmetry; eapply match_program_main; eauto.
  rewrite <- H3. apply sig_function_translated.
  constructor. auto. constructor. constructor. apply Mem.extends_refl.
Qed.

Corollary transf_initial_states:
  forall st1, initial_state prog st1 ->
  exists2 st2, initial_state tprog st2 & match_states O st1 st2.
Proof.
  pattern (initial_state prog), (initial_state tprog).
  apply (ConstantTime.initial_stateW (RTL_semantics_from_world prog) (RTL_semantics_from_world tprog)).
  2: exact transf_initial_states_from_world.
  simpl; intros a b C d e F; split; intros H x X.
  all: destruct (H x) as [ y Y Z ]; [ now apply C | exists y; [ now apply F | exact Z ] ].
Qed.

Lemma transf_final_states:
  forall n st1 st2 r,
  match_states n st1 st2 -> final_state st1 r -> final_state st2 r.
Proof.
  intros. inv H0. inv H. inv STACKS. inv RES. constructor.
Qed.

(** The preservation of the observable behavior of the program then
  follows. *)

Theorem transf_program_weak:
  weak_forward_simulation (RTL.semantics prog) (RTL.semantics tprog).
Proof.
  apply Weak_forward_simulation with lt (fun n s1 s2 nstep => sound_state prog s1 /\ match_states n s1 s2 /\ nstep = match n with O => S O | _ => O end) 1%nat; constructor.
- apply lt_wf.
- simpl; intros. exploit transf_initial_states; eauto. intros [ st2 A B ].
  exists O, st2; intuition. eapply sound_initial; eauto.
- simpl. intros i s1 s2 r nstep (A & B & C) H.
  eapply transf_final_states; eauto.
- intros s1 t s1' H i s2 nstep (? & ? & ?).
  assert (sound_state prog s1') by (eapply sound_step; eauto).
  (* fold ge; fold tge. *)
  exploit transf_step_correct; eauto.
  destruct i as [ | i ]; subst nstep; simpl.
  + intros [ s2' A B ].
    exists (kosS (step_history s1 s2)), s2', (kosT (step_history s1 s2) t), (match kosS (step_history s1 s2) with O => S O | _ => O end).
    split; split.
    * apply starN_one; assumption.
    * Psatz.lia.
    * destruct step_history; simpl; eauto.
      destruct (leak_erase _); auto.
    * easy.
  + intros [ t_no_leak MS ].
    eexists _, _, _, _; split; split; eauto using starN_refl.
- apply senv_preserved.
Qed.

Theorem transf_program_correct:
  forward_simulation (leak_erased_semantics (RTL.semantics prog)) (leak_erased_semantics (RTL.semantics tprog)).
Proof.
  eapply weak_fsim_to_leak_erased_fsim.
  eapply transf_program_weak.
Qed.

End PRESERVATION.

Require Import ConstantTime.
Require Import Determinism.

Section CONSTANT_TIME_PRESERVATION.

  Variable prog: RTL.program.

  Definition tprog: RTL.program := transf_program prog.

  Definition MATCH: match_prog prog tprog := transf_program_match _.

  Definition prog_compatible: semantics_leakage_compatible (leak_only_semantics (RTL.semantics prog)) :=
    rtl_semantics_leakage_compatible prog.
  Definition tprog_compatible: semantics_leakage_compatible (leak_only_semantics (RTL.semantics tprog)) :=
    rtl_semantics_leakage_compatible tprog.

  Theorem ct_preservation: ConstantTimePreserved prog_compatible tprog_compatible.
  Proof.
    eapply KeepOrSkip.constant_time_preservation with (semP := prog_compatible) (semQ := tprog_compatible) (D := simulation_data _ _); split.
    - eapply leak_only_sem_deterministic; eauto.
      eapply semantics_determinate.
    - eapply leak_only_sem_deterministic; eauto.
      eapply semantics_determinate.
    - apply rtl_same_pointE.
    - apply rtl_same_pointE.
    - simpl.
      intros w p H; destruct (transf_initial_states_from_world _ _ MATCH w p H) as [ q A B ].
      exists q; eauto using sound_initial_from_world.
    - simpl.
      intros i p q r [? H]. revert H. apply (transf_final_states prog).
    - simpl.
      intros p t p' i q H [H0 H1]. inv H.
      generalize (transf_step_correct _ _ MATCH _ _ _ H2 _ _ H0 H1).
      destruct i as [ | i ].
      + intros [ q' STEP MS]; exists q'.
        2: eauto using sound_step.
        revert STEP.
        destruct keep_or_skip; simpl.
        * apply leak_eraseE in Hleak_only.
          rewrite <- Hleak_only, leak_erase_leak_only. simpl.
          change E0 with (leak_only E0).
          econstructor; eauto.
        * econstructor; eauto.
        * econstructor; eauto.
      + rewrite Hleak_only. intuition eauto using sound_step.
    - intros h; apply senv_preserved, MATCH.
  Qed.

End CONSTANT_TIME_PRESERVATION.
