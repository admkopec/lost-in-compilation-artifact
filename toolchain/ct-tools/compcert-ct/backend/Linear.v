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

(** The Linear intermediate language: abstract syntax and semantcs *)

(** The Linear language is a variant of LTL where control-flow is not
    expressed as a graph of basic blocks, but as a linear list of
    instructions with explicit labels and ``goto'' instructions. *)

Require Import Coqlib.
Require Import AST Integers Values Memory Events Globalenvs Smallstep.
Require Import Op Locations LTL Conventions.
Import Fu.

(** * Abstract syntax *)

Definition label := positive.

Inductive instruction: Type :=
  | Lgetstack: slot -> Z -> typ -> mreg -> instruction
  | Lsetstack: mreg -> slot -> Z -> typ -> instruction
  | Lop: operation -> list mreg -> mreg -> instruction
  | Lload: memory_chunk -> addressing -> list mreg -> mreg -> instruction
  | Lstore: memory_chunk -> addressing -> list mreg -> mreg -> instruction
  | Lcall: signature -> mreg + ident -> instruction
  | Ltailcall: signature -> mreg + ident -> instruction
  | Lbuiltin: external_function -> list (builtin_arg loc) -> builtin_res mreg -> instruction
  | Llabel: label -> instruction
  | Lgoto: label -> instruction
  | Lcond: condition -> list mreg -> label -> instruction
  | Ljumptable: mreg -> list label -> instruction
  | Lreturn: instruction.

Definition code: Type := list instruction.

Record function: Type := mkfunction {
  fn_sig: signature;
  fn_stacksize: Z;
  fn_code: code
}.

Definition fundef := AST.fundef function.

Definition program := AST.program fundef unit.

Definition funsig (fd: fundef) :=
  match fd with
  | Internal f => fn_sig f
  | External ef => ef_sig ef
  end.

Definition genv := Genv.t fundef unit.
Definition locset := Locmap.t.

(** * Operational semantics *)

(** Looking up labels in the instruction list.  *)

Definition is_label (lbl: label) (instr: instruction) : bool :=
  match instr with
  | Llabel lbl' => if peq lbl lbl' then true else false
  | _ => false
  end.

Lemma is_label_correct:
  forall lbl instr,
  if is_label lbl instr then instr = Llabel lbl else instr <> Llabel lbl.
Proof.
  intros.  destruct instr; simpl; try discriminate.
  case (peq lbl l); intro; congruence.
Qed.

(** [find_label lbl c] returns a list of instruction, suffix of the
  code [c], that immediately follows the [Llabel lbl] pseudo-instruction.
  If the label [lbl] is multiply-defined, the first occurrence is
  retained.  If the label [lbl] is not defined, [None] is returned. *)

Fixpoint find_label (lbl: label) (c: code) {struct c} : option code :=
  match c with
  | nil => None
  | i1 :: il => if is_label lbl i1 then Some il else find_label lbl il
  end.

Section RELSEM.

Variable ge: genv.

Definition find_function (ros: mreg + ident) (rs: locset) : option fundef :=
  match ros with
  | inl r => Genv.find_funct ge (rs (R r))
  | inr symb =>
      match Genv.find_symbol ge symb with
      | None => None
      | Some b => Genv.find_funct_ptr ge b
      end
  end.

(** Linear execution states. *)

Inductive stackframe: Type :=
  | Stackframe:
      forall (f: function)         (**r calling function *)
             (sp: val)             (**r stack pointer in calling function *)
             (rs: locset)          (**r location state in calling function *)
             (c: code),            (**r program point in calling function *)
      stackframe.

Inductive state: Type :=
  | State:
      forall (stack: list stackframe) (**r call stack *)
             (f: function)            (**r function currently executing *)
             (sp: val)                (**r stack pointer *)
             (c: code)                (**r current program point *)
             (rs: locset)             (**r location state *)
             (m: mem),                (**r memory state *)
      state
  | Callstate:
      forall (stack: list stackframe) (**r call stack *)
             (f: fundef)              (**r function to call *)
             (rs: locset)             (**r location state at point of call *)
             (m: mem),                (**r memory state *)
      state
  | Returnstate:
      forall (stack: list stackframe) (**r call stack *)
             (rs: locset)             (**r location state at point of return *)
             (m: mem),                (**r memory state *)
      state.

(** [parent_locset cs] returns the mapping of values for locations
  of the caller function. *)
Definition parent_locset (stack: list stackframe) : locset :=
  match stack with
  | nil => Locmap.init Vundef
  | Stackframe f sp ls c :: stack' => ls
  end.

Inductive step: state -> trace -> state -> Prop :=
  | exec_Lgetstack:
      forall s f sp sl ofs ty dst b rs m rs',
      rs' = Locmap.set (R dst) (rs (S sl ofs ty)) (undef_regs (destroyed_by_getstack sl) rs) ->
      step (State s f sp (Lgetstack sl ofs ty dst :: b) rs m)
        E0 (State s f sp b rs' m)
  | exec_Lsetstack:
      forall s f sp src sl ofs ty b rs m rs',
      rs' = Locmap.set (S sl ofs ty) (rs (R src)) (undef_regs (destroyed_by_setstack ty) rs) ->
      step (State s f sp (Lsetstack src sl ofs ty :: b) rs m)
        E0 (State s f sp b rs' m)
  | exec_Lop:
      forall s f sp op args res b rs m v rs',
      eval_operation ge sp op (reglist rs args) m = Some v ->
      rs' = Locmap.set (R res) v (undef_regs (destroyed_by_op op) rs) ->
      step (State s f sp (Lop op args res :: b) rs m)
        E0 (State s f sp b rs' m)
  | exec_Lload:
      forall s f sp chunk addr args dst b rs m a v rs',
      eval_addressing ge sp addr (reglist rs args) = Some a ->
      Mem.loadv chunk m a = Some v ->
      rs' = Locmap.set (R dst) v (undef_regs (destroyed_by_load chunk addr) rs) ->
      step (State s f sp (Lload chunk addr args dst :: b) rs m)
           (Event_leak (LeakMemAddress chunk a) :: nil)
           (State s f sp b rs' m)
  | exec_Lstore:
      forall s f sp chunk addr args src b rs m m' a rs',
      eval_addressing ge sp addr (reglist rs args) = Some a ->
      Mem.storev chunk m a (rs (R src)) = Some m' ->
      rs' = undef_regs (destroyed_by_store chunk addr) rs ->
      step (State s f sp (Lstore chunk addr args src :: b) rs m)
           (Event_leak (LeakMemAddress chunk a) :: nil)
           (State s f sp b rs' m')
  | exec_Lcall:
      forall s f sp sig ros b rs m f' t,
      find_function ros rs = Some f' ->
      sig = funsig f' ->
      t = Event_leak (LeakCall match ros with
          | inl r => pointer_block_of_val (rs (R r))
          | inr id => block_of_symbol ge id
          end) :: nil ->
      step (State s f sp (Lcall sig ros :: b) rs m)
         t (Callstate (Stackframe f sp rs b:: s) f' rs m)
  | exec_Ltailcall:
      forall s f stk sig ros b rs m rs' f' m' t,
      rs' = return_regs (parent_locset s) rs ->
      find_function ros rs' = Some f' ->
      sig = funsig f' ->
      Mem.free m stk 0 f.(fn_stacksize) = Some m' ->
      t = Event_leak (LeakCall match ros with
          | inl r => pointer_block_of_val (rs' (R r))
          | inr id => block_of_symbol ge id
          end) :: nil ->
      step (State s f (Vptr stk Ptrofs.zero) (Ltailcall sig ros :: b) rs m)
         t (Callstate s f' rs' m')
  | exec_Lbuiltin:
      forall s f sp rs m ef args res b vargs t vres rs' m',
      eval_builtin_args ge rs sp m args vargs ->
      external_call ef ge vargs m t vres m' ->
      rs' = Locmap.setres res vres (undef_regs (destroyed_by_builtin ef) rs) ->
      step (State s f sp (Lbuiltin ef args res :: b) rs m)
         t (State s f sp b rs' m')
  | exec_Llabel:
      forall s f sp lbl b rs m,
      step (State s f sp (Llabel lbl :: b) rs m)
        E0 (State s f sp b rs m)
  | exec_Lgoto:
      forall s f sp lbl b rs m b',
      find_label lbl f.(fn_code) = Some b' ->
      step (State s f sp (Lgoto lbl :: b) rs m)
        E0 (State s f sp b' rs m)
  | exec_Lcond_true:
      forall s f sp cond args lbl b rs m rs' b',
      eval_condition cond (reglist rs args) m = Some true ->
      rs' = undef_regs (destroyed_by_cond cond) rs ->
      find_label lbl f.(fn_code) = Some b' ->
      step (State s f sp (Lcond cond args lbl :: b) rs m)
           (Event_leak (LeakBranching true) :: nil)
           (State s f sp b' rs' m)
  | exec_Lcond_false:
      forall s f sp cond args lbl b rs m rs',
      eval_condition cond (reglist rs args) m = Some false ->
      rs' = undef_regs (destroyed_by_cond cond) rs ->
      step (State s f sp (Lcond cond args lbl :: b) rs m)
           (Event_leak (LeakBranching false) :: nil)
           (State s f sp b rs' m)
  | exec_Ljumptable:
      forall s f sp arg tbl b rs m n lbl b' rs',
      rs (R arg) = Vint n ->
      list_nth_z tbl (Int.unsigned n) = Some lbl ->
      find_label lbl f.(fn_code) = Some b' ->
      rs' = undef_regs (destroyed_by_jumptable) rs ->
      step (State s f sp (Ljumptable arg tbl :: b) rs m)
           (Event_leak (LeakSwitch (Z.to_nat (Int.unsigned n))) :: nil)
           (State s f sp b' rs' m)
  | exec_Lreturn:
      forall s f stk b rs m m',
      Mem.free m stk 0 f.(fn_stacksize) = Some m' ->
      step (State s f (Vptr stk Ptrofs.zero) (Lreturn :: b) rs m)
        E0 (Returnstate s (return_regs (parent_locset s) rs) m')
  | exec_function_internal:
      forall s f rs m rs' m' stk,
      Mem.alloc m 0 f.(fn_stacksize) = (m', stk) ->
      rs' = undef_regs destroyed_at_function_entry (call_regs rs) ->
      step (Callstate s (Internal f) rs m)
        E0 (State s f (Vptr stk Ptrofs.zero) f.(fn_code) rs' m')
  | exec_function_external:
      forall s ef args res rs1 rs2 m t m',
      args = map (fun p => Locmap.getpair p rs1) (loc_arguments (ef_sig ef)) ->
      external_call ef ge args m t res m' ->
      rs2 = Locmap.setpair (loc_result (ef_sig ef)) res (undef_caller_save_regs rs1) ->
      step (Callstate s (External ef) rs1 m)
         t (Returnstate s rs2 m')
  | exec_return:
      forall s f sp rs0 c rs m,
      step (Returnstate (Stackframe f sp rs0 c :: s) rs m)
        E0 (State s f sp c rs m).

End RELSEM.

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
  - intros. inv H; inv H0; split; auto; try (econstructor; eauto; fail); try congruence.
    + assert (a0=a) by congruence; subst; constructor.
    + assert (a0=a) by congruence; subst; constructor.
    + generalize (eval_builtin_args_determ H1 H13).
      intros; subst vargs0.
      eapply external_call_determ; eauto.
    + generalize (eval_builtin_args_determ H1 H13).
      intros; subst vargs0; subst t2.
      f_equal; auto.
      * f_equal; auto.
        eapply external_call_determ; eauto.
      * eapply external_call_determ; eauto.
    + rewrite H13 in H1; inv H1; econstructor; eauto.
    + eapply external_call_determ; eauto.
    + intros; subst t2. f_equal; auto.
      * f_equal; auto.
        eapply external_call_determ; eauto.
      * eapply external_call_determ; eauto.
  - red; intros. inv H; simpl; try omega.
    + eapply external_call_trace_length; eauto.
    + eapply external_call_trace_length; eauto.
  - intros. inv H; inv H0; subst ge; subst ge0; try congruence.
  - intros; red; intros; red; intros.
    inv H; inv H0.
  - intros; inv H; inv H0; congruence.
Qed.

Require Import ConstantTime.
Require Import Behaviors.

Section SEMANTICS_LEAKAGE_COMPATIBLE.

  Variable p: program.

  Definition ge := Genv.globalenv p.

  Inductive linear_same_point_stackframe : stackframe -> stackframe -> Prop :=
  | linear_same_point_stackframe_def : forall f sp sp2 rs1 rs2 c,
      linear_same_point_stackframe (Stackframe f sp rs1 c) (Stackframe f sp2 rs2 c).

  Inductive linear_same_point : state -> state -> Prop :=
  | linear_same_point_State : forall s1 s2 f sp sp2 pc rs1 rs2 m1 m2 (Hnb: Mem.nextblock m1 = Mem.nextblock m2),
      Forall2 linear_same_point_stackframe s1 s2 ->
      linear_same_point (State s1 f sp pc rs1 m1) (State s2 f sp2 pc rs2 m2)
  | linear_same_point_Callstate : forall s1 s2 f rs1 m1 rs2 m2 (Hnb: Mem.nextblock m1 = Mem.nextblock m2),
      Forall2 linear_same_point_stackframe s1 s2 ->
      linear_same_point (Callstate s1 f rs1 m1) (Callstate s2 f rs2 m2)
  | linear_same_point_Returnstate : forall s1 s2 rs1 m1 rs2 m2 (Hnb: Mem.nextblock m1 = Mem.nextblock m2),
      Forall2 linear_same_point_stackframe s1 s2 ->
      linear_same_point (Returnstate s1 rs1 m1) (Returnstate s2 rs2 m2).

  Lemma linear_same_point_stackframe_sym: forall s1 s2,
      linear_same_point_stackframe s1 s2 -> linear_same_point_stackframe s2 s1.
  Proof.
    destruct 1; econstructor.
  Qed.

  Lemma linear_same_point_sym: forall s1 s2,
      linear_same_point s1 s2 -> linear_same_point s2 s1.
  Proof.
    destruct 1; econstructor;
      auto using Forall2_sym, linear_same_point_stackframe_sym.
  Qed.

  Lemma linear_same_leak_same_target:
    forall a a' b b' t,
      leak_only_step step ge a t b ->
      leak_only_step step ge a' t b' ->
      linear_same_point a a' ->
      linear_same_point b b'.
  Proof.
    intros.
    inv H; inv H0.
    inv H1; inv H3; inv H2; try congruence; try (econstructor; eauto; fail).
    - econstructor; eauto. apply mem_storevI in H12. apply mem_storevI in H17.
      destruct H12 as [b [ofs A B]].
      destruct H17 as [b' [ofs' A' B']].
      erewrite (Mem.nextblock_store _ _ _ _ _ _ B).
      erewrite (Mem.nextblock_store _ _ _ _ _ _ B'). auto.
    - destruct ros.
      + simpl in *. inv H.
        destruct (genv_find_functI _ _ _ H11) as [Hptr Hfd]; clear H11.
        destruct (genv_find_functI _ _ _ H13) as [Hptr' Hfd']; clear H13.
        rewrite H2, Hfd' in Hfd; inv Hfd.
        constructor. auto.
        constructor; auto. constructor.
      + simpl in *. destruct (Genv.find_symbol ge i); try congruence.
        assert (f'=f'0) by congruence; subst.
        econstructor; eauto.
        econstructor; eauto. econstructor; eauto.
    - destruct ros.
      + simpl in *. inv H.
        destruct (genv_find_functI _ _ _ H12) as [Hptr Hfd]; clear H12.
        destruct (genv_find_functI _ _ _ H15) as [Hptr' Hfd']; clear H15.
        rewrite H2, Hfd' in Hfd; inv Hfd.
        constructor; auto.
        rewrite (Mem.nextblock_free _ _ _ _ _ H14).
        rewrite (Mem.nextblock_free _ _ _ _ _ H17). auto.
      + simpl in *. destruct (Genv.find_symbol ge i); try congruence.
        assert (f'=f'0) by congruence; subst.
        econstructor; eauto.
        rewrite (Mem.nextblock_free _ _ _ _ _ H14).
        rewrite (Mem.nextblock_free _ _ _ _ _ H17). auto.
    - econstructor; eauto. eapply ec_determ_alloc; eauto.
      eapply (external_call_spec _).
      replace t0 with t by congruence. eapply H12.
    - assert (b'=b'0) by congruence; subst. econstructor; eauto.
    - assert (b'=b'0) by congruence; subst. econstructor; eauto.
    - inv H. apply Z_to_nat_unsignedI in H2.
      rewrite H2, H16 in H12; inv H12. rewrite H17 in H13; inv H13. econstructor; eauto.
    - econstructor; eauto.
      rewrite (Mem.nextblock_free _ _ _ _ _ H11).
      rewrite (Mem.nextblock_free _ _ _ _ _ H10). auto.
    - econstructor; eauto.
      rewrite (Mem.nextblock_alloc _ _ _ _ _ H8).
      rewrite (Mem.nextblock_alloc _ _ _ _ _ H9). congruence.
    - econstructor; eauto. eapply ec_determ_alloc; eauto.
      eapply external_call_spec; eauto.
      replace t0 with t by congruence. exact H10.
    - inv H0. inv H4. econstructor; eauto.
  Qed.

  Lemma linear_same_point_same_leak_length:
    forall a a' b b' t t',
      leak_only_step step ge a t b ->
      leak_only_step step ge a' t' b' ->
      linear_same_point a a' ->
      length t = length t'.
  Proof.
    intros.
    inv H; inv H0.
    inv H; inv H1; inv H2; try congruence; simpl; auto.
    - rewrite (ec_trace_leak_only (external_call_spec ef)) with (1:=H3).
      rewrite (ec_trace_leak_only (external_call_spec ef)) with (1:=H15).
      reflexivity.
    - rewrite (ec_trace_leak_only (external_call_spec ef)) with (1:=H3).
      rewrite (ec_trace_leak_only (external_call_spec ef)) with (1:=H9).
      reflexivity.
  Qed.
  
  Lemma linear_same_point_final_nostep:
    forall s s' r,
      linear_same_point s s' ->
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

  Lemma linear_initial_state_from_world_is_functional:
      forall w s s', initial_state_from_world w s -> initial_state_from_world w s' -> s = s'.
  Proof.
    intros w s s' Hi Hi'.
    inv Hi; inv Hi'.
    unfold ge0, ge1 in *.
    congruence.
  Qed.

  Definition linear_semantics_from_world:
    semantics_from_world (leak_only_semantics (semantics p)).
  Proof.
    econstructor.
    - instantiate (1 := initial_state_from_world).
      intros w s s' H H0.
      eapply linear_initial_state_from_world_is_functional; eauto.
    - simpl; intros s; split; intros []; econstructor; eassumption.
  Defined.

  Definition linear_semantics_leakage_compatible:
    semantics_leakage_compatible (leak_only_semantics (semantics p)).
  Proof.
    set (same_point := linear_same_point).
    econstructor.
    - instantiate (1 := same_point).
      intros; eapply linear_same_point_sym; eauto.
    - intros; eapply linear_same_leak_same_target; eauto.
    - intros; eapply linear_same_point_same_leak_length; eauto.
    - instantiate (1 := linear_semantics_from_world).
      simpl. intros w w' s s' ok_s ok_s' Hi Hi'.
      inv Hi; inv Hi'.
      unfold ge0, ge1 in *.
      assert (f=f0) by congruence.
      subst; repeat constructor.
      rewrite <- (init_mem_genv_next _ _ _ _ _ H), <- (init_mem_genv_next _ _ _ _ _ H3).
      reflexivity.
    - intros; eapply linear_same_point_final_nostep; eauto.
  Defined.

End SEMANTICS_LEAKAGE_COMPATIBLE.
