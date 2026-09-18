(* *********************************************************************)
(*                                                                     *)
(*              The Compcert verified compiler                         *)
(*                                                                     *)
(*                  Xavier Leroy, INRIA Paris                          *)
(*                                                                     *)
(*  Copyright Institut National de Recherche en Informatique et en     *)
(*  Automatique.  All rights reserved.  This file is distributed       *)
(*  under the terms of the INRIA Non-Commercial License Agreement.     *)
(*                                                                     *)
(* *********************************************************************)

(** Correctness proof for x86-64 generation: main proof. *)

Require Import Coqlib Errors.
Require Import Integers Floats AST Linking.
Require Import Values Memory Events Globalenvs Smallstep.
Require Import Op Locations Mach Conventions Asm.
Require Import Asmgen Asmgenproof0 Asmgenproof1.
Import Fu MoreSimulation AsmGhost.

Definition match_prog (p: Mach.program) (tp: Asm.program) :=
  match_program (fun _ f tf => transf_fundef f = OK tf) eq p tp.

Lemma transf_program_match:
  forall p tp, transf_program p = OK tp -> match_prog p tp.
Proof.
  intros. eapply match_transform_partial_program; eauto.
Qed.

Section PRESERVATION.

Variable prog: Mach.program.
Variable tprog: Asm.program.
Hypothesis TRANSF: match_prog prog tprog.
Let ge := Genv.globalenv prog.
Let tge := Genv.globalenv tprog.

Lemma symbols_preserved:
  forall (s: ident), Genv.find_symbol tge s = Genv.find_symbol ge s.
Proof. exact (Genv.find_symbol_match TRANSF). Qed.

Lemma senv_preserved:
  Senv.equiv ge tge.
Proof. exact (Genv.senv_match TRANSF). Qed.

Lemma functions_translated:
  forall b f,
  Genv.find_funct_ptr ge b = Some f ->
  exists tf,
  Genv.find_funct_ptr tge b = Some tf /\ transf_fundef f = OK tf.
Proof. eapply (Genv.find_funct_ptr_transf_partial TRANSF). Qed.

Lemma functions_transl:
  forall fb f tf,
  Genv.find_funct_ptr ge fb = Some (Internal f) ->
  transf_function f = OK tf ->
  Genv.find_funct_ptr tge fb = Some (Internal tf).
Proof.
  intros. exploit functions_translated; eauto. intros [tf' [A B]].
  monadInv B. rewrite H0 in EQ; inv EQ; auto.
Qed.

(** * Properties of control flow *)

Lemma transf_function_no_overflow:
  forall f tf,
  transf_function f = OK tf -> list_length_z (fn_code tf) <= Ptrofs.max_unsigned.
Proof.
  intros. monadInv H. destruct (zlt Ptrofs.max_unsigned (list_length_z (fn_code x))); monadInv EQ0.
  omega.
Qed.

Hint Resolve transf_function_no_overflow : PI.

Lemma exec_straight_exec:
  forall fb f c ep tf tc c' rs m n rs' m' gstk,
  transl_code_at_pc ge (rs PC) fb f c ep tf tc ->
  exec_straight tge tf tc rs m n c' rs' m' ->
  starN (@istep tprog) tge (length n) (GState gstk (State rs m)) (trace_of_leaks n) (GState gstk (State rs' m')).
Proof.
  intros. inv H.
  eapply exec_straight_steps_1; eauto.
  eapply transf_function_no_overflow; eauto.
  eapply functions_transl; eauto.
Qed.

Lemma exec_straight_at:
  forall fb f c ep tf tc c' ep' tc' rs m n rs' m',
  transl_code_at_pc ge (rs PC) fb f c ep tf tc ->
  transl_code f c' ep' = OK tc' ->
  exec_straight tge tf tc rs m n tc' rs' m' ->
  transl_code_at_pc ge (rs' PC) fb f c' ep' tf tc'.
Proof.
  intros. inv H.
  exploit exec_straight_steps_2; eauto.
  eapply transf_function_no_overflow; eauto.
  eapply functions_transl; eauto.
  intros [ofs' [PC' CT']].
  rewrite PC'. constructor; auto.
Qed.

(** The following lemmas show that the translation from Mach to Asm
  preserves labels, in the sense that the following diagram commutes:
<<
                          translation
        Mach code ------------------------ Asm instr sequence
            |                                          |
            | Mach.find_label lbl       find_label lbl |
            |                                          |
            v                                          v
        Mach code tail ------------------- Asm instr seq tail
                          translation
>>
  The proof demands many boring lemmas showing that Asm constructor
  functions do not introduce new labels.

  In passing, we also prove a "is tail" property of the generated Asm code.
*)

Section TRANSL_LABEL.

Remark mk_mov_label:
  forall rd rs k c, mk_mov rd rs k = OK c -> tail_nolabel k c.
Proof.
  unfold mk_mov; intros.
  destruct rd; try discriminate; destruct rs; TailNoLabel.
Qed.
Hint Resolve mk_mov_label: labels.

Remark mk_shrximm_label:
  forall n k c, mk_shrximm n k = OK c -> tail_nolabel k c.
Proof.
  intros. monadInv H; TailNoLabel.
Qed.
Hint Resolve mk_shrximm_label: labels.

Remark mk_shrxlimm_label:
  forall n k c, mk_shrxlimm n k = OK c -> tail_nolabel k c.
Proof.
  intros. monadInv H. destruct (Int.eq n Int.zero); TailNoLabel.
Qed.
Hint Resolve mk_shrxlimm_label: labels.

Remark mk_intconv_label:
  forall f r1 r2 k c, mk_intconv f r1 r2 k = OK c ->
  (forall r r', nolabel (f r r')) ->
  tail_nolabel k c.
Proof.
  unfold mk_intconv; intros. TailNoLabel.
Qed.
Hint Resolve mk_intconv_label: labels.

Remark mk_storebyte_label:
  forall addr r k c, mk_storebyte addr r k = OK c -> tail_nolabel k c.
Proof.
  unfold mk_storebyte; intros. TailNoLabel.
Qed.
Hint Resolve mk_storebyte_label: labels.

Remark loadind_label:
  forall base ofs ty dst k c,
  loadind base ofs ty dst k = OK c ->
  tail_nolabel k c.
Proof.
  unfold loadind; intros. destruct ty; try discriminate; destruct (preg_of dst); TailNoLabel.
Qed.

Remark storeind_label:
  forall base ofs ty src k c,
  storeind src base ofs ty k = OK c ->
  tail_nolabel k c.
Proof.
  unfold storeind; intros. destruct ty; try discriminate; destruct (preg_of src); TailNoLabel.
Qed.

Remark mk_setcc_base_label:
  forall xc rd k,
  tail_nolabel k (mk_setcc_base xc rd k).
Proof.
  intros. destruct xc; simpl; destruct (ireg_eq rd RAX); TailNoLabel.
Qed.

Remark mk_setcc_label:
  forall xc rd k,
  tail_nolabel k (mk_setcc xc rd k).
Proof.
  intros. unfold mk_setcc. destruct (Archi.ptr64 || low_ireg rd).
  apply mk_setcc_base_label.
  eapply tail_nolabel_trans. apply mk_setcc_base_label. TailNoLabel.
Qed.

Remark mk_jcc_label:
  forall xc lbl' k r,
  mk_jcc xc lbl' k = OK r ->
  tail_nolabel k r.
Proof.
  intros []; simpl; intros; TailNoLabel.
Qed.

Remark mk_sel_label:
  forall xc rd r2 k c,
  mk_sel xc rd r2 k = OK c ->
  tail_nolabel k c.
Proof.
  unfold mk_sel; intros; destruct xc; inv H; TailNoLabel.
Qed.

Remark transl_cond_label:
  forall cond args k c,
  transl_cond cond args k = OK c ->
  tail_nolabel k c.
Proof.
  unfold transl_cond; intros.
  destruct cond; TailNoLabel.
  destruct (Int.eq_dec n Int.zero); TailNoLabel.
  destruct (Int64.eq_dec n Int64.zero); TailNoLabel.
  destruct c0; simpl; TailNoLabel.
  destruct c0; simpl; TailNoLabel.
  destruct c0; simpl; TailNoLabel.
  destruct c0; simpl; TailNoLabel.
Qed.

Remark transl_op_label:
  forall op args r k c,
  transl_op op args r k = OK c ->
  tail_nolabel k c.
Proof.
  unfold transl_op; intros. destruct op; TailNoLabel.
  destruct (Int.eq_dec n Int.zero); TailNoLabel.
  destruct (Int64.eq_dec n Int64.zero); TailNoLabel.
  destruct (Float.eq_dec n Float.zero); TailNoLabel.
  destruct (Float32.eq_dec n Float32.zero); TailNoLabel.
  destruct (normalize_addrmode_64 x) as [am' [delta|]]; TailNoLabel.
  eapply tail_nolabel_trans. eapply transl_cond_label; eauto. eapply mk_setcc_label.
  unfold transl_sel in EQ2; destruct ireg_eq; monadInv EQ2.
  TailNoLabel.
  eapply tail_nolabel_trans. eapply transl_cond_label; eauto.
  eapply mk_sel_label; eauto.
Qed.

Remark transl_load_label:
  forall chunk addr args dest k c,
  transl_load chunk addr args dest k = OK c ->
  tail_nolabel k c.
Proof.
  intros. monadInv H. destruct chunk; TailNoLabel.
Qed.

Remark transl_store_label:
  forall chunk addr args src k c,
  transl_store chunk addr args src k = OK c ->
  tail_nolabel k c.
Proof.
  intros. monadInv H. destruct chunk; TailNoLabel.
Qed.

Lemma transl_instr_label:
  forall f i ep k c,
  transl_instr f i ep k = OK c ->
  match i with Mlabel lbl => c = Plabel lbl :: k | _ => tail_nolabel k c end.
Proof.
Opaque loadind.
  unfold transl_instr; intros; destruct i; TailNoLabel.
  eapply loadind_label; eauto.
  eapply storeind_label; eauto.
  eapply loadind_label; eauto.
  eapply tail_nolabel_trans; eapply loadind_label; eauto.
  eapply transl_op_label; eauto.
  eapply transl_load_label; eauto.
  eapply transl_store_label; eauto.
  destruct s0; TailNoLabel.
  destruct s0; TailNoLabel.
  eapply tail_nolabel_trans. eapply transl_cond_label; eauto. eauto using mk_jcc_label.
Qed.

Lemma transl_instr_label':
  forall lbl f i ep k c,
  transl_instr f i ep k = OK c ->
  find_label lbl c = if Mach.is_label lbl i then Some k else find_label lbl k.
Proof.
  intros. exploit transl_instr_label; eauto.
  destruct i; try (intros [A B]; apply B).
  intros. subst c. simpl. auto.
Qed.

Lemma transl_code_label:
  forall lbl f c ep tc,
  transl_code f c ep = OK tc ->
  match Mach.find_label lbl c with
  | None => find_label lbl tc = None
  | Some c' => exists tc', find_label lbl tc = Some tc' /\ transl_code f c' false = OK tc'
  end.
Proof.
  induction c; simpl; intros.
  inv H. auto.
  monadInv H. rewrite (transl_instr_label' lbl _ _ _ _ _ EQ0).
  generalize (Mach.is_label_correct lbl a).
  destruct (Mach.is_label lbl a); intros.
  subst a. simpl in EQ. exists x; auto.
  eapply IHc; eauto.
Qed.

Lemma transl_find_label:
  forall lbl f tf,
  transf_function f = OK tf ->
  match Mach.find_label lbl f.(Mach.fn_code) with
  | None => find_label lbl tf.(fn_code) = None
  | Some c => exists tc, find_label lbl tf.(fn_code) = Some tc /\ transl_code f c false = OK tc
  end.
Proof.
  intros. monadInv H. destruct (zlt Ptrofs.max_unsigned (list_length_z (fn_code x))); inv EQ0.
  monadInv EQ. simpl. eapply transl_code_label; eauto. rewrite transl_code'_transl_code in EQ0; eauto.
Qed.

End TRANSL_LABEL.

(** A valid branch in a piece of Mach code translates to a valid ``go to''
  transition in the generated PPC code. *)

Lemma find_label_goto_label:
  forall br f tf lbl rs m c' b ofs,
  Genv.find_funct_ptr ge b = Some (Internal f) ->
  transf_function f = OK tf ->
  rs PC = Vptr b ofs ->
  Mach.find_label lbl f.(Mach.fn_code) = Some c' ->
  exists tc', exists rs',
    goto_label br tf lbl rs m = NextLeak br rs' m
  /\ transl_code_at_pc ge (rs' PC) b f c' false tf tc'
  /\ forall r, r <> PC -> rs'#r = rs#r.
Proof.
  intros. exploit (transl_find_label lbl f tf); eauto. rewrite H2.
  intros [tc [A B]].
  exploit label_pos_code_tail; eauto. instantiate (1 := 0).
  intros [pos' [P [Q R]]].
  exists tc; exists (rs#PC <- (Vptr b (Ptrofs.repr pos'))).
  split. unfold goto_label. rewrite P. rewrite H1. auto.
  split. rewrite Pregmap.gss. constructor; auto.
  rewrite Ptrofs.unsigned_repr. replace (pos' - 0) with pos' in Q.
  auto. omega.
  generalize (transf_function_no_overflow _ _ H0). omega.
  intros. apply Pregmap.gso; auto.
Qed.

(** Existence of return addresses *)

Lemma return_address_exists:
  forall f sg ros c, is_tail (Mcall sg ros :: c) f.(Mach.fn_code) ->
  exists ra, return_address_offset f c ra.
Proof.
  intros. eapply Asmgenproof0.return_address_exists; eauto.
- intros. exploit transl_instr_label; eauto.
  destruct i; try (intros [A B]; apply A). intros. subst c0. repeat constructor.
- intros. monadInv H0.
  destruct (zlt Ptrofs.max_unsigned (list_length_z (fn_code x))); inv EQ0.
  monadInv EQ. rewrite transl_code'_transl_code in EQ0.
  exists x; exists true; split; auto. unfold fn_code. repeat constructor.
- exact transf_function_no_overflow.
Qed.

(** * Proof of semantic preservation *)

(** Semantic preservation is proved using simulation diagrams
  of the following form.
<<
           st1 --------------- st2
            |                   |
           t|                  *|t
            |                   |
            v                   v
           st1'--------------- st2'
>>
  The invariant is the [match_states] predicate below, which includes:
- The PPC code pointed by the PC register is the translation of
  the current Mach code sequence.
- Mach register values and PPC register values agree.
- Ghost ASM stack and Mach stack coïcide
*)

Definition ghost_stack_of_stack (stk: list Mach.stackframe) : list AsmGhost.stackframe :=
  map (fun f => let: Stackframe _ sp ra _ := f in SF sp ra) stk.

Local Notation "“ s ”" := (ghost_stack_of_stack s).

Lemma consistent_ghost_stack s :
  val_eqb (asm_parent_ra “ s ”) (parent_ra s) = true.
Proof.
  destruct s as [ | [] ]; auto; simpl.
  destruct (val_eqP retaddr retaddr); auto.
Qed.

Lemma consistent_ghost_sp s :
  asm_parent_sp “s” = parent_sp s.
Proof. destruct s as [ | [] ]; reflexivity. Qed.

Inductive match_states: Mach.state -> AsmGhost.state tprog -> Prop :=
  | match_states_intro:
      forall s fb sp c ep ms m m' rs f tf tc
        (STACKS: match_stack ge s)
        (FIND: Genv.find_funct_ptr ge fb = Some (Internal f))
        (MEXT: Mem.extends m m')
        (AT: transl_code_at_pc ge (rs PC) fb f c ep tf tc)
        (AG: agree ms sp rs)
        (AXP: ep = true -> rs#RAX = parent_sp s),
      match_states (Mach.State s fb sp c ms m)
                   (GState (sp, “s”) (Asm.State rs m'))
  | match_states_call:
      forall s fb ms m m' rs
        (STACKS: match_stack ge s)
        (MEXT: Mem.extends m m')
        (AG: agree ms (parent_sp s) rs)
        (ATPC: rs PC = Vptr fb Ptrofs.zero)
        (ATLR: rs RA = parent_ra s),
      match_states (Mach.Callstate s fb ms m)
                   (GState (asm_parent_sp “s”, “s”) (Asm.State rs m'))
  | match_states_return:
      forall s ms m m' rs
        (STACKS: match_stack ge s)
        (MEXT: Mem.extends m m')
        (AG: agree ms (parent_sp s) rs)
        (ATPC: rs PC = parent_ra s),
      match_states (Mach.Returnstate s ms m)
                   (GState (asm_parent_sp “s”, tl “s”) (Asm.State rs m')).

Lemma exec_straight_steps n q :
  q = length n ->
  forall s fb f rs1 i c ep tf tc m1' m2 m2' sp ms2,
  match_stack ge s ->
  Mem.extends m2 m2' ->
  Genv.find_funct_ptr ge fb = Some (Internal f) ->
  transl_code_at_pc ge (rs1 PC) fb f (i :: c) ep tf tc ->
  (forall k c (TR: transl_instr f i ep k = OK c),
   exists rs2,
       exec_straight tge tf c rs1 m1' n k rs2 m2'
    /\ agree ms2 sp rs2
    /\ (it1_is_parent ep i = true -> rs2#RAX = parent_sp s)) ->
  exists2 st',
  starN istep tge q (GState (sp, “s”) (State rs1 m1')) (trace_of_leaks n) st' &
  match_states (Mach.State s fb sp c ms2 m2) st'.
Proof.
  intros -> s fb f rs1 i c ep tf tc m1' m2 m2' sp ms2 H H0 H1 H2 H3.
  inversion H2. subst. monadInv H7.
  exploit H3; eauto. intros [rs2 [A [B C]]].
  exists (GState (sp, “s”) (State rs2 m2')).
  eapply exec_straight_exec; eauto.
  econstructor; eauto. eapply exec_straight_at; eauto.
Qed.

(** We need to show that, in the simulation diagram, we cannot
  take infinitely many Mach transitions that correspond to zero
  transitions on the PPC side.  Actually, all Mach transitions
  correspond to at least one Asm transition, except the
  transition from [Mach.Returnstate] to [Mach.State].
  So, the following integer measure will suffice to rule out
  the unwanted behaviour. *)

Definition measure (s: Mach.state) : nat :=
  match s with
  | Mach.State _ _ _ _ _ _ => 0%nat
  | Mach.Callstate _ _ _ _ => 0%nat
  | Mach.Returnstate _ _ _ => 1%nat
  end.

Lemma plus_left_under_exists n si t tr (P: _ -> Prop) :
  (exists2 sp, istep tge si (t :: nil) sp & exists2 sf, starN istep tge n sp tr sf & P sf) ->
  exists2 sf, starN (@istep tprog) tge (1 + n) si (t :: tr) sf & P sf.
Proof.
  intros [ sp H [ sf H' Hp ] ].
  eauto using starN_step.
Qed.

(** Predict the target (ASM) leakage *)
Definition this_link_ofs (f: block) : ptrofs :=
  match Genv.find_funct_ptr ge f with
  | Some (Internal f) => f.(fn_link_ofs)
  | _ => Ptrofs.zero (* absurd case *)
  end.

Definition rsp (s': AsmGhost.control_flow_state) : val :=
  fst (fst (fst s')).

Ltac rsp :=
  match goal with
  | h : agree _ ?sp ?rs |- context[ rsp ?x ] =>
    replace (rsp _) with (rs RSP) by exact (agree_sp _ _ _ h)
  | h : Genv.find_funct_ptr _ ?b = Some (Internal ?f) |- context[ this_link_ofs ?b ] =>
    unfold this_link_ofs; rewrite h
  end.

Definition stack_leak sp ofs ty :=
  LeakMemAddress (chunk_of_type ty) (Val.offset_ptr sp ofs).

Definition trace_of_leaks' :=
  map (fun k => Some (Event_leak k)).

Lemma trace_of_leaks'_cat p q :
  trace_of_leaks' (p ++ q) = trace_of_leaks' p ++ trace_of_leaks' q.
Proof. apply map_app. Qed.

Lemma omap_trace_of_leaks' p :
  omap id (trace_of_leaks' p) = trace_of_leaks (map Some p).
Proof. induction p as [ | x p ih ]; [ | simpl; rewrite ih ]; reflexivity. Qed.

Lemma length_trace_of_leaks' p :
  length (trace_of_leaks' p) = length (map Some p).
Proof. induction p as [ | x p ih ]; [ | simpl; rewrite ih ]; reflexivity. Qed.

Definition asm_next_instr (s': AsmGhost.control_flow_state) : Asm.instruction :=
  match snd (fst s') with
  | Vptr b ofs =>
    match Genv.find_funct_ptr tge b with
    | Some (Internal f) =>
      match find_instr (Ptrofs.unsigned ofs) f.(fn_code) with
      | Some i => i
      | _ => Pnop end
    | _ => Pnop end
  | _ => Pnop end.

Definition guess_ep (s': AsmGhost.control_flow_state) : bool :=
  match base_of_loadind (asm_next_instr s') with
  | RAX => true
  | _ => false end.

Definition alloc_frame_leakage (s': AsmGhost.control_flow_state) :=
  match asm_next_instr s' with
  | Pallocframe _ ofs_ra ofs_link =>
    let ptra := Vptr (snd s') ofs_link in
    let ptrb := Vptr (snd s') ofs_ra in
    Some (Event_leak (LeakMemAccess (map (MemLeak (size_chunk_nat Mptr)) (ptra :: ptrb :: nil))))
  | _ => None (* Absurd case *) end.

Definition free_frame_leakage (s': AsmGhost.control_flow_state) :=
  match asm_next_instr s' with
  | Pfreeframe _ ofs_ra ofs_link =>
    let ptra := Val.offset_ptr (rsp s') ofs_ra in
    let ptrb := Val.offset_ptr (rsp s') ofs_link in
    Some (Event_leak (LeakMemAccess (map (MemLeak (size_chunk_nat Mptr)) (ptra :: ptrb :: nil))))
  | _ => None (* Absurd case *) end.

Definition asm_leakage
           (s: Mach.control_flow_state)
           (s': AsmGhost.control_flow_state)
           (tr: trace)
  : list (option event) :=
  match s with
  | CState stk f c _ =>
    match c with
    | i :: _ =>
      match i with
      | Mgetstack ofs ty _
      | Msetstack _ ofs ty
        => trace_of_leaks' (stack_leak (rsp s') ofs ty :: nil)
      | Mgetparam ofs ty _ =>
         trace_of_leaks' ((if guess_ep s' then nil else stack_leak (rsp s') (this_link_ofs f) Tptr :: nil)
        ++ stack_leak (asm_parent_sp (snd (fst (fst s')))) ofs ty :: nil)
      | Mop op args dst => repeat None (num_steps_op op args dst)
      | Mcond _ _ _
        => None :: hd_error tr :: nil
      | Mtailcall _ _ => free_frame_leakage s' :: hd_error tr :: nil
      | Mreturn => free_frame_leakage s' :: None :: nil
      | _ => hd_error tr :: nil end
    | nil => None :: nil end (* Absurd case *)
  | CCall _ fb _ =>
    match Genv.find_funct_ptr ge fb with
    | Some (Internal _) => alloc_frame_leakage s' :: nil (* internal call *)
    | _ => hd_error tr :: nil (* external call *)
    end
  | CReturn _ _ => nil
  end.

Lemma omap_id_hd_error {A} (m: list A) :
  (length m <= 1)%nat ->
  omap id (hd_error m :: nil) = m.
Proof. destruct m as [ | e [ ] ]; simpl; reflexivity || Lia.lia. Qed.

(** This is the simulation diagram.  We prove it by case analysis on the Mach transition. *)

Theorem step_simulation:
  forall S1 t S2, Mach.step return_address_offset ge S1 t S2 ->
  forall S1' (MS: match_states S1 S1'),
    let cf1 := Mach.control_flow_of_state S1 in
    let cf1' := AsmGhost.control_flow_of_state S1' in
    let n := asm_leakage cf1 cf1' t in
    if is_nil n
    then (measure S2 < measure S1)%nat /\ t = E0 /\ match_states S2 S1'
    else
      let t' := omap id n in
      leak_erase t = leak_erase t' /\
      exists2 S2', starN istep tge (length n) S1' t' S2' & match_states S2 S2'.
Proof.
  induction 1; intros; inv MS; try (refine (conj eq_refl _)).

- (* Mlabel *)
  eapply (exec_straight_steps (None :: nil)); eauto; intros.
  monadInv TR. econstructor; split. apply exec_straight_one. exact I. simpl; eauto. auto.
  split. apply agree_nextinstr; auto. simpl; congruence.

- (* Mgetstack *)
  unfold load_stack in H.
  exploit Mem.loadv_extends; eauto. intros [v' [A B]].
  rewrite (sp_val _ _ _ AG) in A.
  eapply (exec_straight_steps (Some _ :: nil)); eauto.
  intros k c0 TR; simpl in TR.
  exploit loadind_correct; eauto. intros [rs' [P [Q R]]].
  simpl in *.
  exists rs'; split. rsp; eassumption.
  split. eapply agree_set_mreg; eauto. congruence.
  simpl; congruence.

- (* Msetstack *)
  unfold store_stack in H.
  assert (Val.lessdef (rs src) (rs0 (preg_of src))). eapply preg_val; eauto.
  exploit Mem.storev_extends; eauto. intros [m2' [A B]].
  eapply (exec_straight_steps (Some _ :: nil)); eauto.
  rewrite (sp_val _ _ _ AG) in A. intros. simpl in TR.
  exploit storeind_correct; eauto. intros [rs' [P Q]].
  exists rs'; split. rsp; eassumption.
  split. eapply agree_undef_regs; eauto.
  simpl; intros. rewrite Q; auto with asmgen.
Local Transparent destroyed_by_setstack.
  destruct ty; simpl; intuition congruence.

- (* Mgetparam *)
  assert (f0 = f) by congruence; subst f0.
  unfold load_stack in *.
  exploit Mem.loadv_extends. eauto. eexact H0. auto.
  intros [parent' [A B]]. rewrite (sp_val _ _ _ AG) in A.
  exploit lessdef_parent_sp; eauto. clear B; intros B; subst parent'.
  exploit Mem.loadv_extends. eauto. eexact H1. auto.
  intros [v' [C D]].
  subst n; simpl; rewrite trace_of_leaks'_cat, is_nil_cat, andb_false_r.
  split. destruct (guess_ep _); reflexivity.
  rewrite <- trace_of_leaks'_cat.
  rewrite omap_trace_of_leaks', length_trace_of_leaks'.
  rsp.
  eapply exec_straight_steps; eauto; intros.
Opaque loadind.
  assert (DIFF: negb (mreg_eq dst AX) = true -> IR RAX <> preg_of dst).
    intros. change (IR RAX) with (preg_of AX). red; intros.
    destruct (mreg_eq dst AX); try discriminate.
    elim n. eapply preg_of_injective; eauto.
  destruct ep; simpl in TR.
(* RAX contains parent *)
  exploit loadind_correct. eexact TR.
  instantiate (2 := rs0). rewrite AXP; eauto.
  intros [rs1 [P [Q R]]].
  rewrite (AXP eq_refl), <- consistent_ghost_sp in P.
  replace (guess_ep _) with true.
  exists rs1; split. exact P.
  split. eapply agree_set_mreg. eapply agree_set_mreg; eauto. congruence. auto.
  simpl; intros. rewrite R; auto.
  unfold guess_ep, asm_next_instr; simpl.
  inv AT.
  rewrite (functions_transl _ _ _ H3 H4).
  apply bind_inversion in H5. destruct H5 as [ k' [ _ H5 ] ]; apply base_of_loadindP in H5.
  destruct tc as [ | i tc ]; [ easy | ].
  rewrite (find_instr_tail _ _ _ _ H6), H5.
  reflexivity.
(* RAX does not contain parent *)
  monadInv TR.
  exploit loadind_correct. eexact EQ0. eauto. intros [rs1 [P [Q R]]]. simpl in Q.
  exploit loadind_correct. eexact EQ. instantiate (2 := rs1). rewrite Q. eauto.
  intros [rs2 [S [T U]]].
  rewrite Q, <- consistent_ghost_sp in S. rsp.
  replace (guess_ep _) with false.
  exists rs2; split. eapply exec_straight_trans with (n1 := Some _ :: nil); eauto.
  split. eapply agree_set_mreg. eapply agree_set_mreg; eauto. congruence. auto.
  simpl; intros. rewrite U; auto.
  unfold guess_ep, asm_next_instr; simpl.
  inv AT.
  rewrite (functions_transl _ _ _ H3 H4).
  apply bind_inversion in H5. destruct H5 as [ k' [ _ H5 ] ].
  apply bind_inversion in H5. destruct H5 as [ k'' [ _ H5 ] ].
  apply base_of_loadindP in H5.
  destruct tc as [ | i tc ]; [ easy | ].
  rewrite (find_instr_tail _ _ _ _ H6), H5.
  reflexivity.

- (* Mop *)
  assert (eval_operation tge sp op rs##args m = Some v).
    rewrite <- H. apply eval_operation_preserved. exact symbols_preserved.
  exploit eval_operation_lessdef. eapply preg_vals; eauto. eauto. eexact H0.
  intros [v' [A B]]. rewrite (sp_val _ _ _ AG) in A.
  change n with (repeat (@None event) (num_steps_op op args res)).
  rewrite omap_repeat.
  apply (conj eq_refl).
  replace nil with (trace_of_leaks (repeat None (num_steps_op op args res))).
  eapply (exec_straight_steps (repeat None _)); eauto.
  rewrite !repeat_length; reflexivity.
  intros k c0 TR; simpl in TR.
  exploit transl_op_correct; eauto. intros [rs2 [P [Q R]]].
  assert (S: Val.lessdef v (rs2 (preg_of res))) by (eapply Val.lessdef_trans; eauto).
  exists rs2; split. eauto.
  split. eapply agree_set_undef_mreg; eauto.
  simpl; congruence.
  unfold trace_of_leaks. rewrite omap_repeat. reflexivity.

- (* Mload *)
  assert (eval_addressing tge sp addr rs##args = Some a).
    rewrite <- H. apply eval_addressing_preserved. exact symbols_preserved.
  exploit eval_addressing_lessdef. eapply preg_vals; eauto. eexact H1.
  intros [a' [A B]]. rewrite (sp_val _ _ _ AG) in A.
  apply (mem_loadv_lessdef H0) in B; subst a'.
  exploit Mem.loadv_extends; eauto. intros [v' [C D]].
  eapply (exec_straight_steps (Some _ :: nil)); eauto.
  intros k c0 TR; simpl in TR.
  exploit transl_load_correct; eauto. intros [rs2 [P [Q R]]].
  exists rs2; split. eassumption.
  split. eapply agree_set_undef_mreg; eauto. congruence.
  simpl; congruence.

- (* Mstore *)
  assert (eval_addressing tge sp addr rs##args = Some a).
    rewrite <- H. apply eval_addressing_preserved. exact symbols_preserved.
  exploit eval_addressing_lessdef. eapply preg_vals; eauto. eexact H1.
  intros [a' [A B]]. rewrite (sp_val _ _ _ AG) in A.
  apply (mem_storev_lessdef H0) in B; subst a'.
  assert (Val.lessdef (rs src) (rs0 (preg_of src))). eapply preg_val; eauto.
  exploit Mem.storev_extends; eauto. intros [m2' [C D]].
  eapply (exec_straight_steps (Some _ :: nil)); eauto.
  intros k c0 TR; simpl in TR.
  exploit transl_store_correct; eauto. intros [rs2 [P Q]].
  exists rs2; split. eauto.
  split. eapply agree_undef_regs; eauto.
  simpl; congruence.

- (* Mcall *)
  assert (f0 = f) by congruence.  subst f0.
  inv AT.
  assert (NOOV: list_length_z tf.(fn_code) <= Ptrofs.max_unsigned).
    eapply transf_function_no_overflow; eauto.
  assert (FIND' := functions_transl _ _ _ FIND H4).
  destruct ros as [rf|fid]; simpl in H; monadInv H5.
+ (* Indirect call *)
  assert (rs rf = Vptr f' Ptrofs.zero).
    destruct (rs rf); try discriminate.
    revert H; predSpec Ptrofs.eq Ptrofs.eq_spec i Ptrofs.zero; intros; congruence.
  assert (rs0 x0 = Vptr f' Ptrofs.zero).
    exploit ireg_val; eauto. rewrite H5; intros LD; inv LD; auto.
  generalize (code_tail_next_int _ _ _ _ NOOV H6). intro CT1.
  assert (TCA: transl_code_at_pc ge (Vptr fb (Ptrofs.add ofs Ptrofs.one)) fb f c false tf x).
    econstructor; eauto.
  exploit return_address_offset_correct; eauto. intros; subst ra.
  eexists (GState _ _).
  assert (INSTR := find_instr_tail _ _ _ _ H6).
  apply starN_one. unfold n; rewrite H5; simpl.
  econstructor.
  prove_invariant.
  eapply exec_step_internal; eauto.
  simpl; unfold jmp_r; rewrite H7, Ptrofs.eq_true; reflexivity.
  reflexivity.
  prove_invariant. reflexivity.
  econstructor; eauto.
  econstructor; eauto.
  eapply agree_sp_def; eauto.
  simpl. eapply agree_exten; eauto. intros. Simplifs.
  Simplifs. rewrite <- H2. auto.
+ (* Direct call *)
  generalize (code_tail_next_int _ _ _ _ NOOV H6). intro CT1.
  assert (TCA: transl_code_at_pc ge (Vptr fb (Ptrofs.add ofs Ptrofs.one)) fb f c false tf x).
    econstructor; eauto.
  exploit return_address_offset_correct; eauto. intros; subst ra.
  eexists (GState _ _).
  apply starN_one.
  econstructor. prove_invariant. eapply exec_step_internal; eauto.
  eapply find_instr_tail; eauto.
  simpl. unfold Genv.symbol_address, block_of_symbol. rewrite symbols_preserved. rewrite H. eauto.
  simpl; unfold block_of_symbol; rewrite H; reflexivity.
  econstructor.
  prove_invariant.
  econstructor; eauto.
  econstructor; eauto.
  eapply agree_sp_def; eauto.
  simpl. eapply agree_exten; eauto. intros. Simplifs.

- (* Mtailcall *)
  assert (f0 = f) by congruence.  subst f0.
  subst n; simpl; unfold free_frame_leakage, asm_next_instr; simpl.
  inv AT.
  assert (NOOV: list_length_z tf.(fn_code) <= Ptrofs.max_unsigned).
    eapply transf_function_no_overflow; eauto.
  rewrite (sp_val _ _ _ AG) in *. unfold load_stack in *.
  exploit Mem.loadv_extends. eauto. eexact H1. auto. simpl. intros [parent' [A B]].
  exploit Mem.loadv_extends. eauto. eexact H2. auto. simpl. intros [ra' [C D]].
  exploit lessdef_parent_sp; eauto. intros. subst parent'. clear B.
  exploit lessdef_parent_ra; eauto. intros. subst ra'. clear D.
  exploit Mem.free_parallel_extends; eauto. intros [m2' [E F]].
  assert (FIND' := functions_transl _ _ _ FIND H6).
  destruct ros as [rf|fid]; simpl in H; monadInv H7.
+ (* Indirect call *)
  assert (rs rf = Vptr f' Ptrofs.zero).
    destruct (rs rf); try discriminate.
    revert H; predSpec Ptrofs.eq Ptrofs.eq_spec i Ptrofs.zero; intros; congruence.
  assert (rs0 x0 = Vptr f' Ptrofs.zero).
    exploit ireg_val; eauto. rewrite H7; intros LD; inv LD; auto.
  generalize (code_tail_next_int _ _ _ _ NOOV H8). intro CT1.
  prove_invariant; apply (conj eq_refl).
  rewrite H7; simpl.
  apply plus_left_under_exists.
  eexists (GState _ (State _ _)).
  econstructor. 3: simpl; eauto; fail.
  prove_invariant.
  eapply exec_step_internal; eauto. 
  eapply find_instr_tail; eauto.
  simpl. replace (chunk_of_type Tptr) with Mptr in * by (unfold Tptr, Mptr; destruct Archi.ptr64; auto).
  unfold exec_freeframe.
  rewrite C. rewrite A. rewrite <- (sp_val _ _ _ AG). rewrite E. eauto.
  reflexivity.
  assert (INSTR := find_instr_tail _ _ _ _ CT1).
  assert (NI : nextinstr (rs0 # RSP <- (parent_sp s)) # RA <- (parent_ra s) x0 = (Vptr f' Ptrofs.zero)). {
    Simplifs. rewrite Pregmap.gso; auto.
    generalize (preg_of_not_SP rf). rewrite (ireg_of_eq _ _ EQ1). congruence.
  }
  eexists (Istate _ _).
  apply starN_one.
  econstructor. 3: exact eq_refl.
  prove_invariant.
  eapply exec_step_internal; eauto.
    transitivity (Val.offset_ptr rs0#PC Ptrofs.one); auto; rewrite <- H4; simpl; eauto.
  simpl; unfold jmp_r; rewrite NI, Ptrofs.eq_true; eauto.
  reflexivity.
  prove_invariant. econstructor; eauto.
  apply agree_set_other; auto. apply agree_nextinstr. apply agree_set_other; auto.
  eapply agree_change_sp; eauto. eapply parent_sp_def; eauto.
+ (* Direct call *)
  generalize (code_tail_next_int _ _ _ _ NOOV H8). intro CT1.
  prove_invariant. apply (conj eq_refl).
  eexists (Istate _ _).
  eapply starN_step with (s' := Istate _ _).
  econstructor.
  prove_invariant.
  eapply exec_step_internal; eauto.
  eapply find_instr_tail; eauto.
  simpl. replace (chunk_of_type Tptr) with Mptr in * by (unfold Tptr, Mptr; destruct Archi.ptr64; auto).
  unfold exec_freeframe.
  rewrite C. rewrite A. rewrite <- (sp_val _ _ _ AG). rewrite E. eauto.
  reflexivity.
  apply starN_one. econstructor. prove_invariant. eapply exec_step_internal; eauto.
  transitivity (Val.offset_ptr rs0#PC Ptrofs.one). auto. rewrite <- H4. simpl. eauto.
  eapply find_instr_tail; eauto.
  simpl. reflexivity. reflexivity.
  unfold block_of_symbol; rewrite symbols_preserved; reflexivity.
prove_invariant. econstructor; eauto.
  apply agree_set_other; auto. apply agree_nextinstr. apply agree_set_other; auto.
  eapply agree_change_sp; eauto. eapply parent_sp_def; eauto.
  rewrite Pregmap.gss. unfold Genv.symbol_address. rewrite symbols_preserved. rewrite H. auto.

- (* Mbuiltin *)
  inv AT. monadInv H4.
  exploit functions_transl; eauto. intro FN.
  generalize (transf_function_no_overflow _ _ H3); intro NOOV.
  exploit builtin_args_match; eauto. intros [vargs' [P Q]].
  exploit external_call_mem_extends; eauto.
  intros [vres' [m2' [A [B [C D]]]]].
  intros t'; subst n t'; simpl asm_leakage; rewrite omap_id_hd_error
    by eauto using external_call_trace_length;
  apply (conj eq_refl).
  eexists (Istate _ _). apply starN_one.
  econstructor.
  prove_invariant.
  eapply exec_step_builtin. eauto. eauto.
  eapply find_instr_tail; eauto.
  erewrite <- sp_val by eauto.
  eapply eval_builtin_args_preserved with (ge1 := ge); eauto. exact symbols_preserved.
  eapply external_call_symbols_preserved; eauto. apply senv_preserved.
  reflexivity.
  prove_invariant. econstructor; eauto.
  simpl. econstructor; eauto.
  unfold nextinstr_nf, nextinstr. rewrite Pregmap.gss.
  rewrite undef_regs_other. rewrite set_res_other. rewrite undef_regs_other_2.
  rewrite <- H1. simpl. econstructor; eauto.
  eapply code_tail_next_int; eauto.
  rewrite preg_notin_charact. intros. auto with asmgen.
  auto with asmgen.
  simpl; intros. intuition congruence.
  apply agree_nextinstr_nf. eapply agree_set_res; auto.
  eapply agree_undef_regs; eauto. intros; apply undef_regs_other_2; auto.
  congruence.

- (* Mgoto *)
  assert (f0 = f) by congruence. subst f0.
  inv AT. monadInv H4.
  assert (FIND' := functions_transl _ _ _ FIND H3).
  exploit (find_label_goto_label None); eauto. intros [tc' [rs' [GOTO [AT2 INV]]]].
  eexists (Istate _ (State rs' m')).
  apply starN_one. econstructor. prove_invariant. eapply exec_step_internal; eauto.
  eapply find_instr_tail; eauto.
  simpl; eauto.
  reflexivity.
  reflexivity.
  prove_invariant.
  econstructor; eauto.
  eapply agree_exten; eauto with asmgen.
  congruence.

- (* Mcond true *)
  assert (f0 = f) by congruence. subst f0.
  exploit eval_condition_lessdef. eapply preg_vals; eauto. eauto. eauto. intros EC.
  inversion AT. subst. monadInv H5.
  assert (FIND' := functions_transl _ _ _ FIND H4).
  assert (NOOV := transf_function_no_overflow _ _ H4).
  destruct (transl_cond_correct tge tf cond args _ _ rs0 m' EQ2) as [rs' [A [B C]]].
  rewrite EC in B. destruct B as [B _].
  exploit exec_straight_steps_2; eauto.
  intros [ofs' [PC2 CT2]].
  exploit exec_straight_steps_1; eauto.
  intros P1.
  exploit find_label_goto_label; eauto.
  intros [tc' [rs3 [GOTO [AT' OTH]]]].
  destruct (testcond_for_condition cond); inv EQ1; simpl in *.
(* simple jcc *)
  eexists (Istate _ _).
  eapply starN_trans with (n1 := 1%nat) (t1 := nil); eauto.
  eapply starN_one. econstructor. prove_invariant.
  eapply exec_step_internal; eauto.
  eapply find_instr_tail; eauto.
  simpl. rewrite B. rewrite GOTO; eauto; reflexivity.
  reflexivity.
  reflexivity.
  prove_invariant.
  econstructor; eauto.
  apply agree_exten with rs'; auto with asmgen.
  eapply agree_undef_regs2; eauto.
  congruence.

- (* Mcond false *)
  exploit eval_condition_lessdef. eapply preg_vals; eauto. eauto. eauto. intros EC.
  inversion AT. subst. monadInv H3.
  assert (FIND' := functions_transl _ _ _ FIND H2).
  destruct (transl_cond_correct tge tf cond args _ _ rs0 m' EQ2) as [rs' [A [B C]]].
  rewrite EC in B. destruct B as [B _].
  exploit exec_straight_steps_2; eauto.
  eapply transf_function_no_overflow; eauto.
  intros [ofs' [PC2 CT2]].
  exploit exec_straight_steps_1; eauto.
  eapply transf_function_no_overflow; eauto.
  intros P1.
  destruct (testcond_for_condition cond); inv EQ1; simpl in *.
(* simple jcc *)
  eexists (Istate _ _).
  eapply starN_trans with (n1 := 1%nat) (t1 := nil); eauto.
  eapply starN_one. econstructor. prove_invariant. eapply exec_step_internal; eauto.
  eapply find_instr_tail; eauto.
  simpl. rewrite B. eauto.
  reflexivity.
  reflexivity.
  prove_invariant.
  econstructor; eauto.
  rewrite nextinstr_pc. rewrite PC2. simpl.
  econstructor; eauto.
  eapply code_tail_next_int; eauto.
  eapply transf_function_no_overflow; eauto.
  eapply agree_nextinstr. eapply agree_exten; eauto.
  simpl; congruence.

- (* Mjumptable *)
  assert (f0 = f) by congruence. subst f0.
  inv AT. monadInv H6.
  exploit functions_transl; eauto. intro FN.
  generalize (transf_function_no_overflow _ _ H5); intro NOOV.
  set (rs1 := rs0 #RAX <- Vundef #RDX <- Vundef).
  exploit (find_label_goto_label (Some (LeakSwitch (Z.to_nat (Int.unsigned n)))) f tf lbl rs1); eauto.
  intros [tc' [rs' [A [B C]]]].
  exploit ireg_val; eauto. rewrite H. intros LD; inv LD.
  eexists (Istate _ _).
  apply starN_one. econstructor. prove_invariant. eapply exec_step_internal; eauto.
  eapply find_instr_tail; eauto.
  simpl. rewrite <- H9.  unfold Mach.label in H0; unfold label; rewrite H0.
  eexact A.
  reflexivity.
  reflexivity.
  prove_invariant.
  econstructor; eauto.
Transparent destroyed_by_jumptable.
  apply agree_undef_regs with rs0; auto.
  simpl; intros. destruct H8. rewrite C by auto with asmgen. unfold rs1; Simplifs.
  congruence.

- (* Mreturn *)
  assert (f0 = f) by congruence. subst f0.
  subst n; simpl; unfold free_frame_leakage, asm_next_instr; simpl.
  inv AT.
  assert (NOOV: list_length_z tf.(fn_code) <= Ptrofs.max_unsigned).
    eapply transf_function_no_overflow; eauto.
  rewrite (sp_val _ _ _ AG) in *. unfold load_stack in *.
  replace (chunk_of_type Tptr) with Mptr in * by (unfold Tptr, Mptr; destruct Archi.ptr64; auto).
  exploit Mem.loadv_extends. eauto. eexact H0. auto. simpl. intros [parent' [A B]].
  exploit lessdef_parent_sp; eauto. intros. subst parent'. clear B.
  exploit Mem.loadv_extends. eauto. eexact H1. auto. simpl. intros [ra' [C D]].
  exploit lessdef_parent_ra; eauto. intros. subst ra'. clear D.
  exploit Mem.free_parallel_extends; eauto. intros [m2' [E F]].
  monadInv H6.
  exploit code_tail_next_int; eauto. intro CT1.
  assert (FIND' := functions_transl _ _ _ FIND H5).
  prove_invariant. apply (conj eq_refl).
  eexists (Istate _ _).
  eapply starN_step with (s' := Istate _ _). econstructor. prove_invariant. eapply exec_step_internal; eauto.
  eapply find_instr_tail; eauto.
  simpl. unfold exec_freeframe. rewrite C. rewrite A. rewrite <- (sp_val _ _ _ AG). rewrite E. reflexivity.
  reflexivity.
  apply starN_one. prove_invariant. econstructor. prove_invariant.
    unfold nextinstr; gs. simpl. apply (consistent_ghost_stack).
  eapply exec_step_internal; eauto.
  transitivity (Val.offset_ptr rs0#PC Ptrofs.one). auto. rewrite <- H3. reflexivity.
  eapply find_instr_tail; eauto.
  reflexivity. reflexivity. traceEq.
  prove_invariant.
  constructor; auto.
  apply agree_set_other; auto. apply agree_nextinstr. apply agree_set_other; auto.
  eapply agree_change_sp; eauto. eapply parent_sp_def; eauto.

- (* internal function *)
  exploit functions_translated; eauto. intros [tf [A B]]. monadInv B.
  generalize EQ; intros EQ'. monadInv EQ'.
  destruct (zlt Ptrofs.max_unsigned (list_length_z (fn_code x0))); inv EQ1.
  monadInv EQ0. rewrite transl_code'_transl_code in EQ1.
  unfold store_stack in *.
  exploit Mem.alloc_extends. eauto. eauto. apply Z.le_refl. apply Z.le_refl.
  intros [m1' [C D]].
  exploit Mem.storev_extends. eexact D. eexact H1. eauto. eauto.
  intros [m2' [F G]].
  exploit Mem.storev_extends. eexact G. eexact H2. eauto. eauto.
  intros [m3' [P Q]].
  subst n; simpl; unfold alloc_frame_leakage, asm_next_instr.
  prove_invariant; apply (conj eq_refl).
  eexists (Istate _ _).
  apply starN_one. econstructor. prove_invariant. econstructor; eauto.
  reflexivity.
  simpl. unfold exec_allocframe. rewrite C. simpl in F, P.
  replace (chunk_of_type Tptr) with Mptr in F, P by (unfold Tptr, Mptr; destruct Archi.ptr64; auto).
  rewrite (sp_val _ _ _ AG) in F. simpl in *. rewrite F.
  rewrite ATLR. rewrite P. reflexivity.
  rewrite !Ptrofs.add_zero_l, (Mem.alloc_result _ _ _ _ _ C); reflexivity.
  econstructor; eauto.
  prove_invariant. simpl in *.
  do 2 replace (Vptr _ _) with sp by (subst sp; f_equal; eauto using Mem.alloc_result).
  econstructor; eauto.
  unfold nextinstr. gs. rewrite ATPC. simpl. constructor; eauto.
  unfold fn_code. eapply code_tail_next_int. simpl in g. omega.
  constructor.
  apply agree_nextinstr. eapply agree_change_sp; eauto.
Transparent destroyed_at_function_entry.
  apply agree_undef_regs with rs0; eauto.
  simpl; intros. apply Pregmap.gso; auto with asmgen. tauto.
  subst sp; congruence.
  intros. Simplifs. eapply agree_sp; eauto.

- (* external function *)
  exploit functions_translated; eauto.
  intros [tf [A B]]. simpl in B. inv B.
  exploit extcall_arguments_match; eauto.
  intros [args' [C D]].
  exploit external_call_mem_extends; eauto.
  intros [res' [m2' [P [Q [R S]]]]].
  subst n; simpl asm_leakage; rewrite H, omap_id_hd_error
    by eauto using external_call_trace_length;
  apply (conj eq_refl).
  eexists (Istate _ _).
  apply starN_one. econstructor. prove_invariant. rewrite ATLR. apply consistent_ghost_stack.
  eapply exec_step_external; eauto.
  eapply external_call_symbols_preserved; eauto. apply senv_preserved.
  reflexivity.
  prove_invariant.
  econstructor; eauto.
  unfold loc_external_result. apply agree_set_other; auto. apply agree_set_pair; auto.
  apply agree_undef_caller_save_regs; auto.

- (* return *)
  inv STACKS. simpl in *.
  split. omega. split. auto.
  econstructor; eauto. rewrite ATPC; eauto. congruence.
Qed.

Lemma transf_initial_states:
  forall st1, Mach.initial_state prog st1 ->
  exists st2, Asm.initial_state tprog st2 /\ match_states st1 (GState (Vnullptr, nil) st2).
Proof.
  intros. inversion H. unfold ge0 in *.
  econstructor; split.
  econstructor.
  eapply (Genv.init_mem_transf_partial TRANSF); eauto.
  replace (Genv.symbol_address (Genv.globalenv tprog) (prog_main tprog) Ptrofs.zero)
     with (Vptr fb Ptrofs.zero).
  econstructor; eauto.
  constructor.
  apply Mem.extends_refl.
  split. reflexivity. simpl.
  unfold Vnullptr; destruct Archi.ptr64; congruence.
  intros. rewrite Regmap.gi. auto.
  unfold Genv.symbol_address.
  rewrite (match_program_main TRANSF).
  rewrite symbols_preserved.
  unfold ge; rewrite H1. auto.
Qed.

Lemma transf_final_states:
  forall st1 st2 g2 r,
  match_states st1 (GState g2 st2) -> Mach.final_state st1 r -> Asm.final_state st2 r.
Proof.
  intros. inv H0. inv H. constructor. auto.
  assert (r0 = AX).
  { unfold loc_result in H1; destruct Archi.ptr64; compute in H1; congruence. }
  subst r0.
  generalize (preg_val _ _ _ AX AG). rewrite H2. intros LD; inv LD. auto.
Qed.

Lemma transf_program_correct_with_ghost:
  forward_simulation
    (leak_erased_semantics (Mach.semantics return_address_offset prog))
    (leak_erased_semantics (AsmGhost.semantics_with_ghost tprog)).
Proof.
  eapply forward_simulation_star with (measure := measure) (match_states := match_states).
  + apply senv_preserved.
  + simpl. intros x hx; destruct (transf_initial_states x hx) as [y [hy hxy]].
    eexists; split; eauto. econstructor; eauto.
  + simpl. intros x [g y] r hxy hx.
    destruct (transf_final_states x y g r hxy hx). constructor; assumption.
  + intros s1 t s1' H s2 ?.
    inv H; exploit step_simulation; eauto.
    simpl.
    destruct (asm_leakage _ _).
    * intros [LT [-> MS]]; right; eauto.
    * intros [ -> [ S2' HA MS ] ]; left; exists S2'.
      split; eauto.
      apply leak_erased_plus.
      exact (starN_plus HA).
Qed.

Theorem transf_program_correct:
  forward_simulation
    (leak_erased_semantics (Mach.semantics return_address_offset prog))
    (leak_erased_semantics (Asm.semantics tprog)).
Proof.
  eapply compose_forward_simulations.
    exact transf_program_correct_with_ghost.
  eapply compose_forward_simulations.
    apply leak_erase_with_ghost.
  apply (MoreSimulation.lockstep_forward_simulation (instrumented_simulation _ _)).
Qed.

End PRESERVATION.
