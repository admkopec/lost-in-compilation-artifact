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

(** The LTL intermediate language: abstract syntax and semantics.

  LTL (``Location Transfer Language'') is the target language
  for register allocation and the source language for linearization. *)

Require Import Coqlib Maps.
Require Import AST Integers Values Events Memory Globalenvs Smallstep.
Require Import Op Locations Conventions.
Require Import Fu.

(** * Abstract syntax *)

(** LTL is close to RTL, but uses machine registers and stack slots
  instead of pseudo-registers.  Also, the nodes of the control-flow
  graph are basic blocks instead of single instructions. *)

Definition node := positive.

Inductive instruction: Type :=
  | Lop (op: operation) (args: list mreg) (res: mreg)
  | Lload (chunk: memory_chunk) (addr: addressing) (args: list mreg) (dst: mreg)
  | Lgetstack (sl: slot) (ofs: Z) (ty: typ) (dst: mreg)
  | Lsetstack (src: mreg) (sl: slot) (ofs: Z) (ty: typ)
  | Lstore (chunk: memory_chunk) (addr: addressing) (args: list mreg) (src: mreg)
  | Lcall (sg: signature) (ros: mreg + ident)
  | Ltailcall (sg: signature) (ros: mreg + ident)
  | Lbuiltin (ef: external_function) (args: list (builtin_arg loc)) (res: builtin_res mreg)
  | Lbranch (s: node)
  | Lcond (cond: condition) (args: list mreg) (s1 s2: node)
  | Ljumptable (arg: mreg) (tbl: list node)
  | Lreturn.

Definition bblock := list instruction.

Definition code: Type := PTree.t bblock.

Record function: Type := mkfunction {
  fn_sig: signature;
  fn_stacksize: Z;
  fn_code: code;
  fn_entrypoint: node
}.

Definition fundef := AST.fundef function.

Definition program := AST.program fundef unit.

Definition funsig (fd: fundef) :=
  match fd with
  | Internal f => fn_sig f
  | External ef => ef_sig ef
  end.

(** * Operational semantics *)

Definition genv := Genv.t fundef unit.
Definition locset := Locmap.t.

(** Calling conventions are reflected at the level of location sets
  (environments mapping locations to values) by the following two
  functions.

  [call_regs caller] returns the location set at function entry,
  as a function of the location set [caller] of the calling function.
- Machine registers have the same values as in the caller.
- Incoming stack slots (used for parameter passing) have the same
  values as the corresponding outgoing stack slots (used for argument
  passing) in the caller.
- Local and outgoing stack slots are initialized to undefined values.
*)

Definition call_regs (caller: locset) : locset :=
  fun (l: loc) =>
    match l with
    | R r => caller (R r)
    | S Local ofs ty => Vundef
    | S Incoming ofs ty => caller (S Outgoing ofs ty)
    | S Outgoing ofs ty => Vundef
    end.

(** [return_regs caller callee] returns the location set after
  a call instruction, as a function of the location set [caller]
  of the caller before the call instruction and of the location
  set [callee] of the callee at the return instruction.
- Callee-save machine registers have the same values as in the caller
  before the call.
- Caller-save machine registers have the same values as in the callee.
- Local and Incoming stack slots have the same values as in the caller.
- Outgoing stack slots are set to Vundef to  reflect the fact that they
  may have been changed by the callee.
*)

Definition return_regs (caller callee: locset) : locset :=
  fun (l: loc) =>
    match l with
    | R r => if is_callee_save r then caller (R r) else callee (R r)
    | S Outgoing ofs ty => Vundef
    | S sl ofs ty => caller (S sl ofs ty)
    end.

(** [undef_caller_save_regs ls] models the effect of calling
    an external function: caller-save registers and outgoing locations
    can change unpredictably, hence we set them to [Vundef]. *)

Definition undef_caller_save_regs (ls: locset) : locset :=
  fun (l: loc) =>
    match l with
    | R r => if is_callee_save r then ls (R r) else Vundef
    | S Outgoing ofs ty => Vundef
    | S sl ofs ty => ls (S sl ofs ty)
    end.

(** LTL execution states. *)

Inductive stackframe : Type :=
  | Stackframe:
      forall (f: function)      (**r calling function *)
             (sp: val)          (**r stack pointer in calling function *)
             (ls: locset)       (**r location state in calling function *)
             (bb: bblock),      (**r continuation in calling function *)
      stackframe.

Inductive state : Type :=
  | State:
      forall (stack: list stackframe) (**r call stack *)
             (f: function)            (**r function currently executing *)
             (sp: val)                (**r stack pointer *)
             (pc: node)               (**r current program point *)
             (ls: locset)             (**r location state *)
             (m: mem),                (**r memory state *)
      state
  | Block:
      forall (stack: list stackframe) (**r call stack *)
             (f: function)            (**r function currently executing *)
             (sp: val)                (**r stack pointer *)
             (bb: bblock)             (**r current basic block *)
             (ls: locset)             (**r location state *)
             (m: mem),                (**r memory state *)
      state
  | Callstate:
      forall (stack: list stackframe) (**r call stack *)
             (f: fundef)              (**r function to call *)
             (ls: locset)             (**r location state of caller *)
             (m: mem),                (**r memory state *)
      state
  | Returnstate:
      forall (stack: list stackframe) (**r call stack *)
             (ls: locset)             (**r location state of callee *)
             (m: mem),                (**r memory state *)
      state.


Section RELSEM.

Variable ge: genv.

Definition reglist (rs: locset) (rl: list mreg) : list val :=
  List.map (fun r => rs (R r)) rl.

Fixpoint undef_regs (rl: list mreg) (rs: locset) : locset :=
  match rl with
  | nil => rs
  | r1 :: rl => Locmap.set (R r1) Vundef (undef_regs rl rs)
  end.

Definition destroyed_by_getstack (s: slot): list mreg :=
  match s with
  | Incoming => temp_for_parent_frame :: nil
  | _        => nil
  end.

Definition find_function (ros: mreg + ident) (rs: locset) : option fundef :=
  match ros with
  | inl r => Genv.find_funct ge (rs (R r))
  | inr symb =>
      match Genv.find_symbol ge symb with
      | None => None
      | Some b => Genv.find_funct_ptr ge b
      end
  end.

(** [parent_locset cs] returns the mapping of values for locations
  of the caller function. *)

Definition parent_locset (stack: list stackframe) : locset :=
  match stack with
  | nil => Locmap.init Vundef
  | Stackframe f sp ls bb :: stack' => ls
  end.

Inductive step: state -> trace -> state -> Prop :=
  | exec_start_block: forall s f sp pc rs m bb,
      (fn_code f)!pc = Some bb ->
      step (State s f sp pc rs m)
        E0 (Block s f sp bb rs m)
  | exec_Lop: forall s f sp op args res bb rs m v rs',
      eval_operation ge sp op (reglist rs args) m = Some v ->
      rs' = Locmap.set (R res) v (undef_regs (destroyed_by_op op) rs) ->
      step (Block s f sp (Lop op args res :: bb) rs m)
        E0 (Block s f sp bb rs' m)
  | exec_Lload: forall s f sp chunk addr args dst bb rs m a v rs',
      eval_addressing ge sp addr (reglist rs args) = Some a ->
      Mem.loadv chunk m a = Some v ->
      rs' = Locmap.set (R dst) v (undef_regs (destroyed_by_load chunk addr) rs) ->
      step (Block s f sp (Lload chunk addr args dst :: bb) rs m)
           (Event_leak (LeakMemAddress chunk a) :: nil)
           (Block s f sp bb rs' m)
  | exec_Lgetstack: forall s f sp sl ofs ty dst bb rs m rs',
      rs' = Locmap.set (R dst) (rs (S sl ofs ty)) (undef_regs (destroyed_by_getstack sl) rs) ->
      step (Block s f sp (Lgetstack sl ofs ty dst :: bb) rs m)
        E0 (Block s f sp bb rs' m)
  | exec_Lsetstack: forall s f sp src sl ofs ty bb rs m rs',
      rs' = Locmap.set (S sl ofs ty) (rs (R src)) (undef_regs (destroyed_by_setstack ty) rs) ->
      step (Block s f sp (Lsetstack src sl ofs ty :: bb) rs m)
        E0 (Block s f sp bb rs' m)
  | exec_Lstore: forall s f sp chunk addr args src bb rs m a rs' m',
      eval_addressing ge sp addr (reglist rs args) = Some a ->
      Mem.storev chunk m a (rs (R src)) = Some m' ->
      rs' = undef_regs (destroyed_by_store chunk addr) rs ->
      step (Block s f sp (Lstore chunk addr args src :: bb) rs m)
           (Event_leak (LeakMemAddress chunk a) :: nil)
           (Block s f sp bb rs' m')
  | exec_Lcall: forall s f sp sig ros bb rs m fd t,
      find_function ros rs = Some fd ->
      funsig fd = sig ->
      t = Event_leak (LeakCall match ros with
          | inl r => pointer_block_of_val (rs (R r))
          | inr id => block_of_symbol ge id
          end) :: nil ->
      step (Block s f sp (Lcall sig ros :: bb) rs m)
         t (Callstate (Stackframe f sp rs bb :: s) fd rs m)
  | exec_Ltailcall: forall s f sp sig ros bb rs m fd rs' m' t,
      rs' = return_regs (parent_locset s) rs ->
      find_function ros rs' = Some fd ->
      funsig fd = sig ->
      Mem.free m sp 0 f.(fn_stacksize) = Some m' ->
      t = Event_leak (LeakCall match ros with
          | inl r => pointer_block_of_val (rs' (R r))
          | inr id => block_of_symbol ge id
          end) :: nil ->
      step (Block s f (Vptr sp Ptrofs.zero) (Ltailcall sig ros :: bb) rs m)
         t (Callstate s fd rs' m')
  | exec_Lbuiltin: forall s f sp ef args res bb rs m vargs t vres rs' m',
      eval_builtin_args ge rs sp m args vargs ->
      external_call ef ge vargs m t vres m' ->
      rs' = Locmap.setres res vres (undef_regs (destroyed_by_builtin ef) rs) ->
      step (Block s f sp (Lbuiltin ef args res :: bb) rs m)
         t (Block s f sp bb rs' m')
  | exec_Lbranch: forall s f sp pc bb rs m,
      step (Block s f sp (Lbranch pc :: bb) rs m)
        E0 (State s f sp pc rs m)
  | exec_Lcond: forall s f sp cond args pc1 pc2 bb rs b pc rs' m,
      eval_condition cond (reglist rs args) m = Some b ->
      pc = (if b then pc1 else pc2) ->
      rs' = undef_regs (destroyed_by_cond cond) rs ->
      step (Block s f sp (Lcond cond args pc1 pc2 :: bb) rs m)
           (Event_leak (LeakBranching b) :: nil)
           (State s f sp pc rs' m)
  | exec_Ljumptable: forall s f sp arg tbl bb rs m n pc rs',
      rs (R arg) = Vint n ->
      list_nth_z tbl (Int.unsigned n) = Some pc ->
      rs' = undef_regs (destroyed_by_jumptable) rs ->
      step (Block s f sp (Ljumptable arg tbl :: bb) rs m)
           (Event_leak (LeakSwitch (Z.to_nat (Int.unsigned n))) :: nil)
           (State s f sp pc rs' m)
  | exec_Lreturn: forall s f sp bb rs m m',
      Mem.free m sp 0 f.(fn_stacksize) = Some m' ->
      step (Block s f (Vptr sp Ptrofs.zero) (Lreturn :: bb) rs m)
        E0 (Returnstate s (return_regs (parent_locset s) rs) m')
  | exec_function_internal: forall s f rs m m' sp rs',
      Mem.alloc m 0 f.(fn_stacksize) = (m', sp) ->
      rs' = undef_regs destroyed_at_function_entry (call_regs rs) ->
      step (Callstate s (Internal f) rs m)
        E0 (State s f (Vptr sp Ptrofs.zero) f.(fn_entrypoint) rs' m')
  | exec_function_external: forall s ef t args res rs m rs' m',
      args = map (fun p => Locmap.getpair p rs) (loc_arguments (ef_sig ef)) ->
      external_call ef ge args m t res m' ->
      rs' = Locmap.setpair (loc_result (ef_sig ef)) res (undef_caller_save_regs rs) ->
      step (Callstate s (External ef) rs m)
         t (Returnstate s rs' m')
  | exec_return: forall f sp rs1 bb s rs m,
      step (Returnstate (Stackframe f sp rs1 bb :: s) rs m)
        E0 (Block s f sp bb rs m).

End RELSEM.

(** Execution of a whole program boils down to invoking its main
  function.  The result of the program is the return value of the
  main function, to be found in the machine register dictated
  by the calling conventions. *)

Inductive initial_state (p: program): state -> Prop :=
  | initial_state_intro: forall b f m0,
      let ge := Genv.globalenv p in
      Genv.init_mem p = Some m0 ->
      Genv.find_symbol ge p.(prog_main) = Some b ->
      Genv.find_funct_ptr ge b = Some f ->
      funsig f = signature_main ->
      initial_state p (Callstate nil f (Locmap.init Vundef) m0).

Inductive final_state: state -> int -> Prop :=
  | final_state_intro: forall rs m retcode,
      Locmap.getpair (map_rpair R (loc_result signature_main)) rs = Vint retcode ->
      final_state (Returnstate nil rs m) retcode.

Definition semantics (p: program) :=
  Semantics step (initial_state p) final_state (Genv.globalenv p).

Theorem semantics_determinate:
  forall p, determinate (semantics p).
Proof.
  intros; econstructor.
  - intros. inv H; inv H0; split; auto; try (econstructor; fail); try congruence.
    + assert (a0=a) by congruence. subst; econstructor.
    + assert (a0=a) by congruence. subst; econstructor.
    + replace vargs0 with vargs in H14 by (eapply eval_builtin_args_determ; eauto).
      eapply external_call_determ; eauto.
    + intro X; subst t2.
      replace vargs0 with vargs in H14 by (eapply eval_builtin_args_determ; eauto).
      assert (vres0 = vres /\ m'0 = m') by (eapply external_call_determ; eauto).
      destruct H; congruence.
    + replace b0 with b by congruence.
      econstructor.
    + intro X; inv X; auto.
    + rewrite H12 in H1; inv H1. econstructor.
    + eapply external_call_determ; eauto.
    + exploit (external_call_determ ef (globalenv (semantics p)) (map (fun p : rpair loc => Locmap.getpair p rs) (loc_arguments (ef_sig ef))) m t1); eauto.
      intros [X Y]. intro Z; eapply Y in Z.
      destruct Z as [Z1 Z2]. subst res0; subst m'0. auto.
  - red; intros. inv H; simpl; try omega.
    + eapply external_call_trace_length; eauto.
    + eapply external_call_trace_length; eauto.
  - intros. inv H; inv H0; subst ge; subst ge0; try congruence.
  - intros; red; intros; red; intros.
    inv H; inv H0.
  - intros; inv H; inv H0; congruence.
Qed.

(** * Operations over LTL *)

(** Computation of the possible successors of a block.
  This is used in particular for dataflow analyses. *)

Fixpoint successors_block (b: bblock) : list node :=
  match b with
  | nil => nil                          (**r should never happen *)
  | Ltailcall _ _ :: _ => nil
  | Lbranch s :: _ => s :: nil
  | Lcond _ _ s1 s2 :: _ => s1 :: s2 :: nil
  | Ljumptable _ tbl :: _ => tbl
  | Lreturn :: _ => nil
  | instr :: b' => successors_block b'
  end.

Require Import ConstantTime.
Require Import Behaviors.

Section SEMANTICS_LEAKAGE_COMPATIBLE.

  Variable p: program.

  Definition ge := Genv.globalenv p.

  Inductive ltl_same_point_stackframe : stackframe -> stackframe -> Prop :=
  | ltl_same_point_stackframe_def : forall f sp sp2 ls1 ls2 bb,
      ltl_same_point_stackframe (Stackframe f sp ls1 bb) (Stackframe f sp2 ls2 bb).

  Inductive ltl_same_point : state -> state -> Prop :=
  | ltl_same_point_State : forall s1 s2 f sp sp2 pc ls1 ls2 m1 m2,
      Forall2 ltl_same_point_stackframe s1 s2 ->
      ltl_same_point (State s1 f sp pc ls1 m1) (State s2 f sp2 pc ls2 m2)
  | ltl_same_point_Block : forall s1 s2 f sp sp2 bb ls1 m1 ls2 m2,
      Forall2 ltl_same_point_stackframe s1 s2 ->
      ltl_same_point (Block s1 f sp bb ls1 m1) (Block s2 f sp2 bb ls2 m2)
  | ltl_same_point_Callstate : forall s1 s2 f ls1 m1 ls2 m2,
      Forall2 ltl_same_point_stackframe s1 s2 ->
      ltl_same_point (Callstate s1 f ls1 m1) (Callstate s2 f ls2 m2)
  | ltl_same_point_Returnstate : forall s1 s2 ls1 m1 ls2 m2,
      Forall2 ltl_same_point_stackframe s1 s2 ->
      ltl_same_point (Returnstate s1 ls1 m1) (Returnstate s2 ls2 m2).

  Lemma ltl_same_point_stackframe_sym: forall s1 s2,
      ltl_same_point_stackframe s1 s2 -> ltl_same_point_stackframe s2 s1.
  Proof.
    destruct 1; econstructor.
  Qed.

  Lemma Forall2_sym : forall A (R: A -> A -> Prop),
      (forall a b, R a b -> R b a) ->
      forall x y, Forall2 R x y -> Forall2 R y x.
  Proof.
    induction 2; constructor; auto.
  Qed.

  Lemma ltl_same_point_sym: forall s1 s2,
      ltl_same_point s1 s2 -> ltl_same_point s2 s1.
  Proof.
    destruct 1; econstructor;
      auto using Forall2_sym, ltl_same_point_stackframe_sym.
  Qed.

  Lemma ltl_same_leak_same_target:
    forall a a' b b' t,
      leak_only_step step ge a t b ->
      leak_only_step step ge a' t b' ->
      ltl_same_point a a' ->
      ltl_same_point b b'.
  Proof.
    intros.
    inv H. rename H2 into H.
    inv H0. rename H3 into H0. 
    inv H; inv H1; inv H0; try congruence; try (econstructor; eauto; fail).
    - rewrite H11 in H3; inv H3. econstructor; eauto.
    - destruct ros.
      + simpl in *. inv H2.
        destruct (genv_find_functI _ _ _ H3) as [Hptr Hfd]; clear H3.
        destruct (genv_find_functI _ _ _ H13) as [Hptr' Hfd']; clear H13.
        assert (fd0 = fd) by congruence; subst fd0.
        constructor. constructor; auto. constructor.
      + simpl in *. destruct (Genv.find_symbol ge i); try congruence.
        rewrite H13 in H3; inv H3. econstructor; eauto.
        econstructor; eauto. econstructor; eauto.
    - destruct ros.
      + simpl in *. inv H2.
        destruct (genv_find_functI _ _ _ H4) as [Hptr Hfd]; clear H4.
        destruct (genv_find_functI _ _ _ H15) as [Hptr' Hfd']; clear H15.
        assert (fd0 = fd) by congruence; subst fd0.
        constructor; auto.
      + simpl in *. destruct (Genv.find_symbol ge i); try congruence.
        rewrite H15 in H4; inv H4. econstructor; eauto.
    - simpl in *.
      inv H2; econstructor; auto.
    - inv H2. apply Z_to_nat_unsignedI in H0; rewrite H0 in H15.
      rewrite H15 in H4; inv H4. econstructor; eauto.
    - inv H6. inv H3. econstructor; eauto.
  Qed.

  Lemma ltl_same_point_same_leak_length:
    forall a a' b b' t t',
      leak_only_step step ge a t b ->
      leak_only_step step ge a' t' b' ->
      ltl_same_point a a' ->
      length t = length t'.
  Proof.
    intros.
    inv H; inv H0.
    inv H; inv H2; inv H1; try congruence; simpl; auto.
    - rewrite (ec_trace_leak_only (external_call_spec ef)) with (1:=H3).
      rewrite (ec_trace_leak_only (external_call_spec ef)) with (1:=H4).
      reflexivity.
    - rewrite (ec_trace_leak_only (external_call_spec ef)) with (1:=H3).
      rewrite (ec_trace_leak_only (external_call_spec ef)) with (1:=H0).
      reflexivity.
  Qed.

  Lemma ltl_same_point_final_nostep:
    forall s s' r,
      ltl_same_point s s' ->
      final_state s r -> Nostep (leak_only_semantics (semantics p)) s'.
  Proof.
    intros s s' r Hsp Hfs t s'' Hs.
    inv Hfs; inv Hsp; inv Hs.
    inv H0; inv H4.
  Qed.

  Inductive initial_state_from_world (w:world): state -> Prop :=
  | initial_state_fw_intro: forall b f m0,
      let ge := Genv.globalenv p in
      init_mem_with_world p w = Some m0 ->
      Genv.find_symbol ge p.(prog_main) = Some b ->
      Genv.find_funct_ptr ge b = Some f ->
      funsig f = signature_main ->
      initial_state_from_world w (Callstate nil f (Locmap.init Vundef) m0).

  Lemma ltl_initial_state_from_world_is_functional:
      forall w s s', initial_state_from_world w s -> initial_state_from_world w s' -> s = s'.
  Proof.
    intros w s s' Hi Hi'.
    inv Hi; inv Hi'.
    unfold ge0, ge1 in *.
    congruence.
  Qed.

  Definition LTL_semantics_from_world:
    semantics_from_world (leak_only_semantics (semantics p)).
  Proof.
    econstructor.
    - instantiate (1 := initial_state_from_world).
      intros w s s' H H0.
      eapply ltl_initial_state_from_world_is_functional; eauto.
    - simpl; intros s; split; intros []; econstructor; eassumption.
  Defined.

  Definition ltl_semantics_leakage_compatible:
    semantics_leakage_compatible (leak_only_semantics (semantics p)).
  Proof.
    set (same_point := ltl_same_point).
    econstructor.
    - instantiate (1 := same_point).
      intros; eapply ltl_same_point_sym; eauto.
    - intros; eapply ltl_same_leak_same_target; eauto.
    - intros; eapply ltl_same_point_same_leak_length; eauto.
    - instantiate (1 := LTL_semantics_from_world).
      simpl. intros w w' s s' ok_s ok_s' Hi Hi'.
      inv Hi; inv Hi'.
      unfold ge0, ge1 in *.
      assert (f=f0) by congruence.
      subst; repeat constructor.
    - intros; eapply ltl_same_point_final_nostep; eauto.
  Defined.

End SEMANTICS_LEAKAGE_COMPATIBLE.
