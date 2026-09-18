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

(** Abstract syntax and semantics for the Csharpminor language. *)

Require Import Coqlib.
Require Import Maps.
Require Import AST.
Require Import Integers.
Require Import Floats.
Require Import Values.
Require Import Memory.
Require Import Events.
Require Import Globalenvs.
Require Import Switch.
Require Cminor.
Require Import Smallstep.
Require Import Fu.

(** Abstract syntax *)

(** Csharpminor is a low-level imperative language structured in expressions,
  statements, functions and programs.  Expressions include
  reading temporary variables, taking the address of a variable,
  constants, arithmetic operations, and dereferencing addresses. *)

Inductive constant : Type :=
  | Ointconst: int -> constant          (**r integer constant *)
  | Ofloatconst: float -> constant      (**r double-precision floating-point constant *)
  | Osingleconst: float32 -> constant   (**r single-precision floating-point constant *)
  | Olongconst: int64 -> constant.      (**r long integer constant *)

Definition unary_operation : Type := Cminor.unary_operation.
Definition binary_operation : Type := Cminor.binary_operation.

Inductive expr : Type :=
  | Evar : ident -> expr                (**r reading a temporary variable  *)
  | Eaddrof : ident -> expr             (**r taking the address of a variable *)
  | Econst : constant -> expr           (**r constants *)
  | Eunop : unary_operation -> expr -> expr  (**r unary operation *)
  | Ebinop : binary_operation -> expr -> expr -> expr (**r binary operation *)
  | Eload : memory_chunk -> expr -> expr. (**r memory read *)

(** Statements include expression evaluation, temporary variable assignment,
  memory stores, function calls, an if/then/else conditional,
  infinite loops, blocks and early block exits, and early function returns.
  [Sexit n] terminates prematurely the execution of the [n+1] enclosing
  [Sblock] statements. *)

Definition label := ident.

Inductive stmt : Type :=
  | Sskip: stmt
  | Sset : ident -> expr -> stmt
  | Sstore : memory_chunk -> expr -> expr -> stmt
  | Scall : option ident -> signature -> expr -> list expr -> stmt
  | Sbuiltin : option ident -> external_function -> list expr -> stmt
  | Sseq: stmt -> stmt -> stmt
  | Sifthenelse: expr -> stmt -> stmt -> stmt
  | Sloop: stmt -> stmt
  | Sblock: stmt -> stmt
  | Sexit: nat -> stmt
  | Sswitch: bool -> expr -> lbl_stmt -> stmt
  | Sreturn: option expr -> stmt
  | Slabel: label -> stmt -> stmt
  | Sgoto: label -> stmt

with lbl_stmt : Type :=
  | LSnil: lbl_stmt
  | LScons: option Z -> stmt -> lbl_stmt -> lbl_stmt.

(** Functions are composed of a return type, a list of parameter names,
  a list of local variables with their sizes, a list of temporary variables,
  and a statement representing the function body.  *)

Record function : Type := mkfunction {
  fn_sig: signature;
  fn_params: list ident;
  fn_vars: list (ident * Z);
  fn_temps: list ident;
  fn_body: stmt
}.

Definition fundef := AST.fundef function.

Definition program : Type := AST.program fundef unit.

Definition funsig (fd: fundef) :=
  match fd with
  | Internal f => fn_sig f
  | External ef => ef_sig ef
  end.

(** * Operational semantics *)

(** Three evaluation environments are involved:
- [genv]: global environments, map symbols and functions to memory blocks,
    and maps symbols to variable informations (type [var_kind])
- [env]: local environments, map local variables
    to pairs (memory block, size)
- [temp_env]: local environments, map temporary variables to
    their current values.
*)

Definition genv := Genv.t fundef unit.
Definition env := PTree.t (block * Z).
Definition temp_env := PTree.t val.

Definition empty_env : env := PTree.empty (block * Z).
Definition empty_temp_env : temp_env := PTree.empty val.

(** Initialization of temporary variables *)

Fixpoint create_undef_temps (temps: list ident) : temp_env :=
  match temps with
  | nil => PTree.empty val
  | id :: temps' => PTree.set id Vundef (create_undef_temps temps')
 end.

(** Initialization of temporaries that are parameters. *)

Fixpoint bind_parameters (formals: list ident) (args: list val)
                         (le: temp_env) : option temp_env :=
 match formals, args with
 | nil, nil => Some le
 | id :: xl, v :: vl => bind_parameters xl vl (PTree.set id v le)
 | _, _ => None
 end.

(** Continuations *)

Inductive cont: Type :=
  | Kstop: cont                         (**r stop program execution *)
  | Kseq: stmt -> cont -> cont          (**r execute stmt, then cont *)
  | Kblock: cont -> cont                (**r exit a block, then do cont *)
  | Kcall: option ident -> function -> env -> temp_env -> cont -> cont.
                                        (**r return to caller *)

(** States *)

Inductive state: Type :=
  | State:                      (**r Execution within a function *)
      forall (f: function)              (**r currently executing function  *)
             (s: stmt)                  (**r statement under consideration *)
             (k: cont)                  (**r its continuation -- what to do next *)
             (e: env)                   (**r current local environment *)
             (le: temp_env)             (**r current temporary environment *)
             (m: mem),                  (**r current memory state *)
      state
  | Callstate:                  (**r Invocation of a function *)
      forall (f: fundef)                (**r function to invoke *)
             (args: list val)           (**r arguments provided by caller *)
             (k: cont)                  (**r what to do next  *)
             (m: mem),                  (**r memory state *)
      state
  | Returnstate:                (**r Return from a function *)
      forall (v: val)                   (**r Return value *)
             (k: cont)                  (**r what to do next *)
             (m: mem),                  (**r memory state *)
      state.

(** Pop continuation until a call or stop *)

Fixpoint call_cont (k: cont) : cont :=
  match k with
  | Kseq s k => call_cont k
  | Kblock k => call_cont k
  | _ => k
  end.

Definition is_call_cont (k: cont) : Prop :=
  match k with
  | Kstop => True
  | Kcall _ _ _ _ _ => True
  | _ => False
  end.

(** Resolve [switch] statements. *)

Fixpoint select_switch_default (sl: lbl_stmt): lbl_stmt :=
  match sl with
  | LSnil => sl
  | LScons None s sl' => sl
  | LScons (Some i) s sl' => select_switch_default sl'
  end.

Fixpoint select_switch_case (n: Z) (sl: lbl_stmt): option lbl_stmt :=
  match sl with
  | LSnil => None
  | LScons None s sl' => select_switch_case n sl'
  | LScons (Some c) s sl' => if zeq c n then Some sl else select_switch_case n sl'
  end.

Definition select_switch (n: Z) (sl: lbl_stmt): lbl_stmt :=
  match select_switch_case n sl with
  | Some sl' => sl'
  | None => select_switch_default sl
  end.

Fixpoint switch_table (ls: lbl_stmt) (k: nat) {struct ls} : list (Z * nat) * nat :=
  match ls with
  | LSnil =>
      (nil, k)
  | LScons None _ rem =>
      let (tbl, dfl) := switch_table rem (S k) in (tbl, k)
  | LScons (Some ni) _ rem =>
      let (tbl, dfl) := switch_table rem (S k) in ((ni, k) :: tbl, dfl)
  end.

Fixpoint seq_of_lbl_stmt (sl: lbl_stmt) : stmt :=
  match sl with
  | LSnil => Sskip
  | LScons c s sl' => Sseq s (seq_of_lbl_stmt sl')
  end.

(** Find the statement and manufacture the continuation
  corresponding to a label *)

Fixpoint find_label (lbl: label) (s: stmt) (k: cont)
                    {struct s}: option (stmt * cont) :=
  match s with
  | Sseq s1 s2 =>
      match find_label lbl s1 (Kseq s2 k) with
      | Some sk => Some sk
      | None => find_label lbl s2 k
      end
  | Sifthenelse a s1 s2 =>
      match find_label lbl s1 k with
      | Some sk => Some sk
      | None => find_label lbl s2 k
      end
  | Sloop s1 =>
      find_label lbl s1 (Kseq (Sloop s1) k)
  | Sblock s1 =>
      find_label lbl s1 (Kblock k)
  | Sswitch long a sl =>
      find_label_ls lbl sl k
  | Slabel lbl' s' =>
      if ident_eq lbl lbl' then Some(s', k) else find_label lbl s' k
  | _ => None
  end

with find_label_ls (lbl: label) (sl: lbl_stmt) (k: cont)
                   {struct sl}: option (stmt * cont) :=
  match sl with
  | LSnil => None
  | LScons _ s sl' =>
      match find_label lbl s (Kseq (seq_of_lbl_stmt sl') k) with
      | Some sk => Some sk
      | None => find_label_ls lbl sl' k
      end
  end.

(** Evaluation of operator applications. *)

Definition eval_constant (cst: constant) : option val :=
  match cst with
  | Ointconst n => Some (Vint n)
  | Ofloatconst n => Some (Vfloat n)
  | Osingleconst n => Some (Vsingle n)
  | Olongconst n => Some (Vlong n)
  end.

Definition eval_unop := Cminor.eval_unop.

Definition eval_binop := Cminor.eval_binop.

(** Allocation of local variables at function entry.  Each variable is
  bound to the reference to a fresh block of the appropriate size. *)

Inductive alloc_variables: env -> mem ->
                           list (ident * Z) ->
                           env -> mem -> Prop :=
  | alloc_variables_nil:
      forall e m,
      alloc_variables e m nil e m
  | alloc_variables_cons:
      forall e m id sz vars m1 b1 m2 e2,
      Mem.alloc m 0 sz = (m1, b1) ->
      alloc_variables (PTree.set id (b1, sz) e) m1 vars e2 m2 ->
      alloc_variables e m ((id, sz) :: vars) e2 m2.

(** List of blocks mentioned in an environment, with low and high bounds *)

Definition block_of_binding (id_b_sz: ident * (block * Z)) :=
  match id_b_sz with (id, (b, sz)) => (b, 0, sz) end.

Definition blocks_of_env (e: env) : list (block * Z * Z) :=
  List.map block_of_binding (PTree.elements e).

Section RELSEM.

Variable ge: genv.

(* Evaluation of the address of a variable:
   [eval_var_addr prg ge e id b] states that variable [id]
   in environment [e] evaluates to block [b]. *)

Inductive eval_var_addr: env -> ident -> block -> Prop :=
  | eval_var_addr_local:
      forall e id b sz,
      PTree.get id e = Some (b, sz) ->
      eval_var_addr e id b
  | eval_var_addr_global:
      forall e id b,
      PTree.get id e = None ->
      Genv.find_symbol ge id = Some b ->
      eval_var_addr e id b.

(** Evaluation of an expression: [eval_expr prg e m a v] states
  that expression [a], in initial memory state [m] and local
  environment [e], evaluates to value [v]. *)

Section EVAL_EXPR.

Variable e: env.
Variable le: temp_env.
Variable m: mem.

Inductive eval_expr: expr -> val -> Prop :=
  | eval_Evar: forall id v,
      le!id = Some v ->
      eval_expr (Evar id) v
  | eval_Eaddrof: forall id b,
      eval_var_addr e id b ->
      eval_expr (Eaddrof id) (Vptr b Ptrofs.zero)
  | eval_Econst: forall cst v,
      eval_constant cst = Some v ->
      eval_expr (Econst cst) v
  | eval_Eunop: forall op a1 v1 v,
      eval_expr a1 v1 ->
      eval_unop op v1 = Some v ->
      eval_expr (Eunop op a1) v
  | eval_Ebinop: forall op a1 a2 v1 v2 v,
      eval_expr a1 v1 ->
      eval_expr a2 v2 ->
      eval_binop op v1 v2 m = Some v ->
      eval_expr (Ebinop op a1 a2) v.

(** Evaluation of a list of expressions:
  [eval_exprlist prg e m al vl] states that the list [al] of
  expressions evaluate to the list [vl] of values.  The other
  parameters are as in [eval_expr]. *)

Inductive eval_exprlist: list expr -> list val -> Prop :=
  | eval_Enil:
      eval_exprlist nil nil
  | eval_Econs: forall a1 al v1 vl,
      eval_expr a1 v1 -> eval_exprlist al vl ->
      eval_exprlist (a1 :: al) (v1 :: vl).

End EVAL_EXPR.


(** One step of execution *)

Inductive step: state -> trace -> state -> Prop :=

  | step_skip_seq: forall f s k e le m,
      step (State f Sskip (Kseq s k) e le m)
        E0 (State f s k e le m)
  | step_skip_block: forall f k e le m,
      step (State f Sskip (Kblock k) e le m)
        E0 (State f Sskip k e le m)
  | step_skip_call: forall f k e le m m',
      is_call_cont k ->
      Mem.free_list m (blocks_of_env e) = Some m' ->
      step (State f Sskip k e le m)
        E0 (Returnstate Vundef k m')

  | step_set: forall f id a k e le m v,
      eval_expr e le m a v ->
      step (State f (Sset id a) k e le m)
        E0 (State f Sskip k e (PTree.set id v le) m)

  | step_load: forall f id a k e le m v chunk vaddr,
      eval_expr e le m a vaddr ->
      Mem.loadv chunk m vaddr = Some v ->
      step (State f (Sset id (Eload chunk a)) k e le m)
           (Event_leak (LeakMemAddress chunk vaddr) :: nil)
           (State f Sskip k e (PTree.set id v le) m)

| step_store: forall f chunk addr a k e le m vaddr v m',
      eval_expr e le m addr vaddr ->
      eval_expr e le m a v ->
      Mem.storev chunk m vaddr v = Some m' ->
      step (State f (Sstore chunk addr a) k e le m)
           (Event_leak (LeakMemAddress chunk vaddr) :: nil)
           (State f Sskip k e le m')

  | step_call: forall f optid sig a bl k e le m vf vargs fd t,
      eval_expr e le m a vf ->
      eval_exprlist e le m bl vargs ->
      Genv.find_funct ge vf = Some fd ->
      funsig fd = sig ->
      t = Event_leak (LeakCall (pointer_block_of_val vf)) :: nil ->
      step (State f (Scall optid sig a bl) k e le m)
         t (Callstate fd vargs (Kcall optid f e le k) m)

  | step_builtin: forall f optid ef bl k e le m vargs t vres m',
      eval_exprlist e le m bl vargs ->
      external_call ef ge vargs m t vres m' ->
      step (State f (Sbuiltin optid ef bl) k e le m)
         t (State f Sskip k e (Cminor.set_optvar optid vres le) m')

  | step_seq: forall f s1 s2 k e le m,
      step (State f (Sseq s1 s2) k e le m)
        E0 (State f s1 (Kseq s2 k) e le m)

  | step_ifthenelse: forall f a s1 s2 k e le m v b,
      eval_expr e le m a v ->
      Val.bool_of_val v b ->
      step (State f (Sifthenelse a s1 s2) k e le m)
           (Event_leak (LeakBranching b) :: nil)
           (State f (if b then s1 else s2) k e le m)

  | step_loop: forall f s k e le m,
      step (State f (Sloop s) k e le m)
        E0 (State f s (Kseq (Sloop s) k) e le m)

  | step_block: forall f s k e le m,
      step (State f (Sblock s) k e le m)
        E0 (State f s (Kblock k) e le m)

  | step_exit_seq: forall f n s k e le m,
      step (State f (Sexit n) (Kseq s k) e le m)
        E0 (State f (Sexit n) k e le m)
  | step_exit_block_0: forall f k e le m,
      step (State f (Sexit O) (Kblock k) e le m)
        E0 (State f Sskip k e le m)
  | step_exit_block_S: forall f n k e le m,
      step (State f (Sexit (S n)) (Kblock k) e le m)
        E0 (State f (Sexit n) k e le m)

  | step_switch: forall f islong a cases k e le m v n,
      eval_expr e le m a v ->
      switch_argument islong v n ->
      step (State f (Sswitch islong a cases) k e le m)
           (Event_leak (LeakSwitch (switch_target n (snd (switch_table cases O)) (fst (switch_table cases O)))) :: nil)
           (State f (seq_of_lbl_stmt (select_switch n cases)) k e le m)

  | step_return_0: forall f k e le m m',
      Mem.free_list m (blocks_of_env e) = Some m' ->
      step (State f (Sreturn None) k e le m)
        E0 (Returnstate Vundef (call_cont k) m')
  | step_return_1: forall f a k e le m v m',
      eval_expr e le m a v ->
      Mem.free_list m (blocks_of_env e) = Some m' ->
      step (State f (Sreturn (Some a)) k e le m)
        E0 (Returnstate v (call_cont k) m')
  | step_label: forall f lbl s k e le m,
      step (State f (Slabel lbl s) k e le m)
        E0 (State f s k e le m)

  | step_goto: forall f lbl k e le m s' k',
      find_label lbl f.(fn_body) (call_cont k) = Some(s', k') ->
      step (State f (Sgoto lbl) k e le m)
        E0 (State f s' k' e le m)

  | step_internal_function: forall f vargs k m m1 e le,
      list_norepet (map fst f.(fn_vars)) ->
      list_norepet f.(fn_params) ->
      list_disjoint f.(fn_params) f.(fn_temps) ->
      alloc_variables empty_env m (fn_vars f) e m1 ->
      bind_parameters f.(fn_params) vargs (create_undef_temps f.(fn_temps)) = Some le ->
      step (Callstate (Internal f) vargs k m)
        E0 (State f f.(fn_body) k e le m1)

  | step_external_function: forall ef vargs k m t vres m',
      external_call ef ge vargs m t vres m' ->
      step (Callstate (External ef) vargs k m)
         t (Returnstate vres k m')

  | step_return: forall v optid f e le k m,
      step (Returnstate v (Kcall optid f e le k) m)
        E0 (State f Sskip k e (Cminor.set_optvar optid v le) m).

End RELSEM.

(** Execution of whole programs are described as sequences of transitions
  from an initial state to a final state.  An initial state is a [Callstate]
  corresponding to the invocation of the ``main'' function of the program
  without arguments and with an empty continuation. *)

Inductive initial_state (p: program): state -> Prop :=
  | initial_state_intro: forall b f m0,
      let ge := Genv.globalenv p in
      Genv.init_mem p = Some m0 ->
      Genv.find_symbol ge p.(prog_main) = Some b ->
      Genv.find_funct_ptr ge b = Some f ->
      funsig f = signature_main ->
      initial_state p (Callstate f nil Kstop m0).

(** A final state is a [Returnstate] with an empty continuation. *)

Inductive final_state: state -> int -> Prop :=
  | final_state_intro: forall r m,
      final_state (Returnstate (Vint r) Kstop m) r.

(** Wrapping up these definitions in a small-step semantics. *)

Definition semantics (p: program) :=
  Semantics step (initial_state p) final_state (Genv.globalenv p).

Lemma eval_var_addr_determ:
  forall ge e id b1 b2,
    eval_var_addr ge e id b1 ->
    eval_var_addr ge e id b2 ->
    b1 = b2.
Proof.
  induction 1; intros.
  - inv H0; congruence.
  - inv H1; congruence.
Qed.

Lemma eval_expr_determ:
  forall ge e le m a v1,
    eval_expr ge e le m a v1 ->
    forall v2, eval_expr ge e le m a v2 ->
          v1 = v2.
Proof.
  induction 1; intros.
  - inv H0; congruence.
  - inv H0. generalize (eval_var_addr_determ _ _ _ _ _ H H2).
    intros; subst b0. auto.
  - inv H0; congruence.
  - inv H1. eapply IHeval_expr in H4; subst v0.
    congruence.
  - inv H2. eapply IHeval_expr1 in H6; subst v3.
    eapply IHeval_expr2 in H8; subst v4.
    congruence.
Qed.

Lemma eval_exprlist_determ:
  forall ge e le m l vl1 vl2,
    eval_exprlist ge e le m l vl1 ->
    eval_exprlist ge e le m l vl2 ->
    vl1 = vl2.
Proof.
  induction l; intros; inv H; inv H0; auto.
  f_equal; auto.
  eapply eval_expr_determ; eauto.
Qed.

Lemma alloc_variables_determ:
  forall l e m e1 m1 e2 m2,
    alloc_variables e m l e1 m1 ->
    alloc_variables e m l e2 m2 ->
    e1 = e2 /\ m1 = m2.
Proof.
  induction l; intros; inv H; inv H0; auto.
  rewrite H9 in H5; inv H5.
  eapply IHl; eauto.
Qed.

Lemma alloc_variables_determ':
  forall l e m m' e1 m1 e2 m2,
    alloc_variables e m l e1 m1 ->
    alloc_variables e m' l e2 m2 ->
    Mem.nextblock m = Mem.nextblock m' ->
    e1 = e2 /\ Mem.nextblock m1 = Mem.nextblock m2.
Proof.
  induction l; intros.
  - inv H; inv H0; auto.
  - inv H; inv H0; auto.
    generalize (snd_mem_allocE m 0 sz).
    rewrite H6; simpl; intro X; inv X.
    generalize (snd_mem_allocE m' 0 sz).
    rewrite H10; simpl; intro X; inv X.
    rewrite H1 in H9.
    eapply (IHl _ _ _ _ _ _ _ H9 H11).
    eapply Mem.nextblock_alloc in H6.
    eapply Mem.nextblock_alloc in H10.
    congruence.
Qed.

Theorem semantics_determinate:
  forall (p: program), determinate (semantics p).
Proof.
  intros; econstructor.
  - intros. inv H; inv H0; try (split; auto; econstructor; fail).
    + inv H7.
    + inv H7.
    + inv H1.
    + inv H1.
    + rewrite H2 in H10; inv H10.
      split; auto; econstructor.
    + generalize (eval_expr_determ _ _ _ _ _ _ H1 _ H10); intros; subst v0.
      split; auto; econstructor.
    + inv H1.
    + inv H11.
    + assert (vaddr = vaddr0) by (eapply eval_expr_determ; eauto). subst.
      assert (v = v0) by congruence. subst.
      split; auto; econstructor.
    + assert (v = v0) by (eapply eval_expr_determ; eauto). subst v0.
      assert (vaddr = vaddr0) by (eapply eval_expr_determ; eauto). subst vaddr0.
      assert (m' = m'0) by congruence; subst m'0.
      split; auto; econstructor.
    + assert (vf0 = vf) by (eapply eval_expr_determ; eauto); subst vf0.
      assert (vargs0 = vargs) by (eapply eval_exprlist_determ; eauto); subst vargs0.
      assert (fd0 = fd) by congruence; subst fd0.
      split; auto. constructor.
    + assert (vargs0 = vargs) by (eapply eval_exprlist_determ; eauto); subst vargs0.
      exploit external_call_determ. eapply H2. eapply H13. intros [A B].
      split; auto. intros C; eapply B in C. destruct C as [C D]; subst.
      reflexivity.
    + assert (v0 = v) by (eapply eval_expr_determ; eauto). subst v0.
      inv H2; inv H13. split; auto; econstructor.
    + assert (v0 = v) by (eapply eval_expr_determ; eauto). subst v0.
      inv H2; inv H13; split; auto; econstructor.
    + rewrite H1 in H8; inv H8.
      split; auto; econstructor.
    + assert (v0 = v) by (eapply eval_expr_determ; eauto); subst v0.
      assert (m'0 = m') by congruence; subst m'0.
      split; auto; econstructor.
    + rewrite H1 in H9; inv H9.
      split; auto; econstructor.
    + rewrite H5 in H15. inv H15.
      exploit alloc_variables_determ. eapply H4. eapply H14. intros [A B]; subst e0; subst m2.
      split; auto; econstructor.
    + exploit external_call_determ. exact H1. exact H7. intros [A B].
      split; auto. intros; destruct B; auto. subst vres0; subst m'0. auto.
  - red; intros. inv H; simpl; try omega.
    + eapply external_call_trace_length; eauto.
    + eapply external_call_trace_length; eauto.
  - intros; inv H; inv H0; f_equal; try congruence.
    assert (ge = ge0) by reflexivity. subst ge0.
    congruence.
  - intros. inv H.
    red; intros. red; intros.
    inv H.
  - intros. inv H; inv H0; auto.
Qed.

Inductive lbl_stmt_tail: lbl_stmt -> nat -> lbl_stmt -> Prop :=
  | lstail_O: forall sl,
      lbl_stmt_tail sl O sl
  | lstail_S: forall c s sl n sl',
      lbl_stmt_tail sl n sl' ->
      lbl_stmt_tail (LScons c s sl) (S n) sl'.

Lemma lbl_stmt_tail_determ:
  forall n ls ls1 ls2,
    lbl_stmt_tail ls n ls1 ->
    lbl_stmt_tail ls n ls2 ->
    ls1 = ls2.
Proof.
  induction n; intros.
  - inv H; inv H0; auto.
  - inv H; inv H0. eapply IHn; eauto.
Qed.

Lemma switch_table_default:
  forall sl base,
  exists n,
     lbl_stmt_tail sl n (select_switch_default sl)
  /\ snd (switch_table sl base) = (n + base)%nat.
Proof.
  induction sl; simpl; intros.
- exists O; split. constructor. omega.
- destruct o.
  + destruct (IHsl (S base)) as (n & P & Q). exists (S n); split.
    constructor; auto.
    destruct (switch_table sl (S base)) as [tbl dfl]; simpl in *. omega.
  + exists O; split. constructor.
    destruct (switch_table sl (S base)) as [tbl dfl]; simpl in *. auto.
Qed.

Lemma switch_table_case:
  forall i sl base dfl,
  match select_switch_case i sl with
  | None =>
      switch_target i dfl (fst (switch_table sl base)) = dfl
  | Some sl' =>
      exists n,
         lbl_stmt_tail sl n sl'
      /\ switch_target i dfl (fst (switch_table sl base)) = (n + base)%nat
  end.
Proof.
  induction sl; simpl; intros.
- auto.
- destruct (switch_table sl (S base)) as [tbl1 dfl1] eqn:ST.
  destruct o; simpl.
  rewrite dec_eq_sym. destruct (zeq i z).
  exists O; split; auto. constructor.
  specialize (IHsl (S base) dfl). rewrite ST in IHsl. simpl in *.
  destruct (select_switch_case i sl).
  destruct IHsl as (x & P & Q). exists (S x); split. constructor; auto. omega.
  auto.
  specialize (IHsl (S base) dfl). rewrite ST in IHsl. simpl in *.
  destruct (select_switch_case i sl).
  destruct IHsl as (x & P & Q). exists (S x); split. constructor; auto. omega.
  auto.
Qed.

Lemma switch_table_select:
  forall i sl,
  lbl_stmt_tail sl
                (switch_target i (snd (switch_table sl O)) (fst (switch_table sl O)))
                (select_switch i sl).
Proof.
  unfold select_switch; intros.
  generalize (switch_table_case i sl O (snd (switch_table sl O))).
  destruct (select_switch_case i sl) as [sl'|].
  intros (n & P & Q). replace (n + O)%nat with n in Q by omega. congruence.
  intros E; rewrite E.
  destruct (switch_table_default sl O) as (n & P & Q).
  replace (n + O)%nat with n in Q by omega. congruence.
Qed.

Require Import ConstantTime.
Require Import Behaviors.

Section SEMANTICS_LEAKAGE_COMPATIBLE.

  Variable p: program.

  Definition ge := Genv.globalenv p.

  Inductive cshm_same_point_cont: cont -> cont -> Prop :=
  | cshm_same_point_cont_Kstop:
      cshm_same_point_cont Kstop Kstop
  | cshm_same_point_cont_Keq:
      forall s k k',
        cshm_same_point_cont k k' ->
        cshm_same_point_cont (Kseq s k) (Kseq s k')
  | cshm_same_point_cont_Kblock:
      forall k k',
        cshm_same_point_cont k k' ->
        cshm_same_point_cont (Kblock k) (Kblock k')
  | cshm_same_point_cont_Kcall:
      forall optid f e e' te te' k k' (He: e = e'),
        cshm_same_point_cont k k' ->
        cshm_same_point_cont (Kcall optid f e te k) (Kcall optid f e' te' k').

  Inductive cshm_same_point: state -> state -> Prop :=
  | cshm_same_point_state:
      forall f s k k' e e' te te' m m' (Hnb: Mem.nextblock m = Mem.nextblock m') (He: e = e'),
        cshm_same_point_cont k k' ->
        cshm_same_point (State f s k e te m) (State f s k' e' te' m')
  | cshm_same_point_callstate:
      forall fd args args' k k' m m' (Hnb: Mem.nextblock m = Mem.nextblock m'),
        cshm_same_point_cont k k' ->
        cshm_same_point (Callstate fd args k m) (Callstate fd args' k' m')
  | cshm_same_point_returnstate:
      forall v v' k k' m m' (Hnb: Mem.nextblock m = Mem.nextblock m'),
        cshm_same_point_cont k k' ->
        cshm_same_point (Returnstate v k m) (Returnstate v' k' m').

  Lemma cshm_same_point_call_cont:
    forall k k',
      cshm_same_point_cont k k' ->
      cshm_same_point_cont (call_cont k) (call_cont k').
  Proof.
    induction 1; eauto; simpl; econstructor; eauto.
  Qed.

  Lemma cshm_same_point_cont_commutative:
    forall s s',
      cshm_same_point_cont s s' -> cshm_same_point_cont s' s.
  Proof.
    induction 1; econstructor; eauto.
  Qed.

  Lemma cshm_same_point_commutative:
    forall s s',
      cshm_same_point s s' -> cshm_same_point s' s.
  Proof.
    intros; inv H; econstructor; eauto; eapply cshm_same_point_cont_commutative; eauto.
  Qed.

  Lemma find_label_none:
    forall lbl s k,
      find_label lbl s k = None ->
      forall k', find_label lbl s k' = None
  with find_label_ls_none:
         forall lbl ls k,
           find_label_ls lbl ls k = None ->
           forall k', find_label_ls lbl ls k' = None.
  Proof.
    { clear find_label_none.
      induction s; intros; simpl in H; simpl; auto.
      - case_eq (find_label lbl s1 (Kseq s2 k)); intros.
        + rewrite H0 in H. inv H.
        + exploit IHs1; eauto.
          intro HA. rewrite HA.
          rewrite H0 in H. eapply IHs2; eauto.
      - case_eq (find_label lbl s1 k); intros.
        + rewrite H0 in H. inv H.
        + exploit IHs1; eauto.
          intro HA. rewrite HA.
          rewrite H0 in H. eapply IHs2; eauto.
      - eapply IHs; eauto.
      - eapply IHs; eauto.
      - eapply find_label_ls_none; eauto.
      - destruct (ident_eq lbl l); try congruence.
        eapply IHs; eauto. }
    { clear find_label_ls_none.
      induction ls; intros; simpl in H; simpl; auto.
      case_eq (find_label lbl s (Kseq (seq_of_lbl_stmt ls) k)); intros.
      - rewrite H0 in H. inv H.
      - rewrite H0 in H.
        exploit find_label_none; eauto.
        intro HA; rewrite HA.
        eapply IHls; eauto. }
  Qed.

  Lemma find_label_same_point':
    forall lbl s k k' s1 k1,
      find_label lbl s k = Some (s1, k1) ->
      cshm_same_point_cont k k' ->
      exists k2, find_label lbl s k' = Some (s1, k2) /\ cshm_same_point_cont k1 k2
  with find_label_ls_same_point':
         forall lbl ls k k' s1 k1,
           find_label_ls lbl ls k = Some (s1, k1) ->
           cshm_same_point_cont k k' ->
           exists k2, find_label_ls lbl ls k' = Some (s1, k2) /\ cshm_same_point_cont k1 k2.
  Proof.
    { clear find_label_same_point'.
      induction s; intros; simpl in H; try congruence.
      - simpl. case_eq (find_label lbl s1 (Kseq s2 k)); intros.
        + rewrite H1 in H. inv H.
          exploit IHs1; eauto.
          * econstructor; eauto.
          * intros [k2 [HA HB]]. rewrite HA. eauto.
        + rewrite H1 in H.
          exploit IHs2; eauto.
          intros [k2 [HA HB]]. rewrite HA; eauto.
          exploit find_label_none; eauto. intro HC; rewrite HC.
          eauto.
      - simpl. case_eq (find_label lbl s1 k); intros.
        + rewrite H1 in H. inv H.
          exploit IHs1; eauto.
          intros [k2 [HA HB]]. rewrite HA. eauto.
        + rewrite H1 in H.
          exploit IHs2; eauto.
          intros [k2 [HA HB]]. rewrite HA; eauto.
          exploit find_label_none; eauto. intro HC; rewrite HC.
          eauto.
      - simpl. eapply IHs; eauto.
        econstructor; eauto.
      - simpl; eapply IHs; eauto.
        econstructor; eauto.
      - simpl. eapply find_label_ls_same_point'; eauto.
      - simpl. destruct (ident_eq lbl l); eauto.
        inv H. eauto. }
    { clear find_label_ls_same_point'.
      induction ls; intros; simpl; simpl in H; try congruence.
      case_eq (find_label lbl s (Kseq (seq_of_lbl_stmt ls) k)); intros.
      - rewrite H1 in H. inv H.
        exploit find_label_same_point'; eauto.
        + econstructor; eauto.
        + intros [k2 [HA HB]]. rewrite HA. eauto.
      - rewrite H1 in H. exploit IHls; eauto.
        intros [k2 [HA HB]]. rewrite HA; eauto.
        exploit find_label_none; eauto.
        intro HC; rewrite HC; eauto. }
  Qed.

  Ltac sb :=
    repeat match goal with
           | H : exists _, _ |- _ => destruct H
           | H : exists2 _, _ & _ |- _ => destruct H
           | h : Mem.storev _ _ _ _ = _ |- _ => apply mem_storevI in h
           | h : Mem.free _ _ _ _ = Some ?m |- context [ Mem.nextblock ?m ] =>
             rewrite (Mem.nextblock_free _ _ _ _ _ h)
           | h : Mem.free_list _ _ = Some ?m |- context [ Mem.nextblock ?m ] =>
             rewrite <- (Mem.nextblock_free_list _ _ _ h)
           | h : Mem.store _ _ _ _ _ = Some ?m |- context [ Mem.nextblock ?m ] =>
             rewrite (Mem.nextblock_store _ _ _ _ _ _ h)
           | h : Mem.alloc _ _ _ = (?m, _) |- context [ Mem.nextblock ?m ] =>
             rewrite (Mem.nextblock_alloc _ _ _ _ _ h)
           end; auto; try congruence.

  Lemma cshm_same_leak_same_target:
    forall a a' b b' t,
      leak_only_step step ge a t b ->
      leak_only_step step ge a' t b' ->
      cshm_same_point a a' ->
      cshm_same_point b b'.
  Proof.
    intros. inv H; inv H0. inv H2; inv H1; inv H3; try congruence;
    match goal with
    | [ H: cshm_same_point_cont ?k1 ?k2 |- _ ] => match k1 with
                                                | Kstop => match k2 with
                                                          | Kstop => idtac
                                                          | _ => inv H
                                                          end
                                                | Kseq _ _ => match k2 with
                                                             | Kseq _ _ => idtac
                                                             | _ => inv H
                                                             end
                                                | Kblock _ => match k2 with
                                                             | Kblock _ => idtac
                                                             | _ => inv H
                                                             end
                                                | Kcall _ _ _ _ _ => match k2 with
                                                                    | Kcall _ _ _ _ _ => idtac
                                                                    | _ => inv H
                                                                    end
                                                end
    | _ => idtac
    end; try (econstructor; eauto; sb; fail).
    - inv H9; econstructor; eauto.
    - inv H8.
    - inv H9; econstructor; eauto.
    - inv H8.
    - inv H11; inv H0.
    - inv H11; inv H0.
    - simpl in *. inv H.
      destruct (genv_find_functI _ _ _ H5) as [Hptr Hfd]; clear H5.
      destruct (genv_find_functI _ _ _ H18) as [Hptr' Hfd']; clear H18.
      rewrite H2, Hfd in Hfd'; inv Hfd'.
      constructor; eauto. constructor; auto.
    - econstructor; eauto.
      replace t0 with t in H4 by congruence.
      rewrite (ec_determ_alloc (external_call_spec _) _ _ _ _ _ _ _ _ _ _ H4 H15 Hnb).
      reflexivity.
    - econstructor; eauto. econstructor; eauto.
    - inv H. econstructor; eauto.
    - econstructor; eauto. econstructor; eauto.
    - econstructor; eauto. econstructor; eauto.
    - inv H9; econstructor; eauto.
    - inv H9; econstructor; eauto.
    - inv H9; econstructor; eauto.
    - inv H. replace (select_switch n cases) with (select_switch n0 cases).
      + econstructor; eauto.
      + eapply lbl_stmt_tail_determ.
        * eapply switch_table_select.
        * rewrite H2. eapply switch_table_select.
    - econstructor; eauto.
      + rewrite <- (Mem.nextblock_free_list _ _ _ H0).
        rewrite <- (Mem.nextblock_free_list _ _ _ H9). auto.
      + eapply cshm_same_point_call_cont; eauto.
    - econstructor; eauto.
      + rewrite <- (Mem.nextblock_free_list _ _ _ H4).
        rewrite <- (Mem.nextblock_free_list _ _ _ H13). auto.
      + eapply cshm_same_point_call_cont; eauto.
    - exploit (find_label_same_point' lbl (fn_body f) (call_cont k) (call_cont k'0)); eauto.
      + eapply cshm_same_point_call_cont; eauto.
      + intros [k2 [HA HB]]. rewrite H11 in HA; inv HA.
        econstructor; eauto.
    - econstructor; eauto.
      + eapply alloc_variables_determ'; eauto.
      + eapply alloc_variables_determ'; eauto.
    - econstructor; eauto.
      replace t0 with t in H0 by congruence.
      rewrite (ec_determ_alloc (external_call_spec _) _ _ _ _ _ _ _ _ _ _ H0 H9 Hnb).
      reflexivity.
    - inv H6; econstructor; eauto.
  Qed.

  Lemma cshm_same_point_same_leak_length:
    forall a a' b b' t t',
      leak_only_step step ge a t b ->
      leak_only_step step ge a' t' b' ->
      cshm_same_point a a' ->
      length t = length t'.
  Proof.
    intros. inv H; inv H0. inv H2; inv H1; inv H; try congruence; auto.
    - inv H0.
    - inv H12.
    - rewrite (ec_trace_leak_only (external_call_spec ef)) with (1:=H3).
      rewrite (ec_trace_leak_only (external_call_spec ef)) with (1:=H14).
      reflexivity.
    - rewrite (ec_trace_leak_only (external_call_spec ef)) with (1:=H8).
      rewrite (ec_trace_leak_only (external_call_spec ef)) with (1:=H0).
      reflexivity.
  Qed.

  Lemma cshm_same_point_final_nostep:
    forall s s' r,
      cshm_same_point s s' ->
      final_state s r -> Nostep (leak_only_semantics (semantics p)) s'.
  Proof.
    intros s s' r Hsp Hfs t s'' Hs.
    inv Hfs; inv Hsp; inv Hs.
    inv H; inv H3.
  Qed.
  
  Inductive initial_state_from_world (w:world): state -> Prop :=
  | initial_state_fw_intro: forall b f m0,
      let ge := Genv.globalenv p in
      init_mem_with_world p w = Some m0 ->
      Genv.find_symbol ge p.(prog_main) = Some b ->
      Genv.find_funct_ptr ge b = Some f ->
      funsig f = signature_main ->
      initial_state_from_world w (Callstate f nil Kstop m0).

  Lemma cshm_initial_state_from_world_is_functional:
      forall w s s', initial_state_from_world w s -> initial_state_from_world w s' -> s = s'.
  Proof.
    intros w s s' Hi Hi'.
    inv Hi; inv Hi'.
    unfold ge0, ge1 in *.
    congruence.
  Qed.

  Definition cshm_semantics_from_world:
    semantics_from_world (leak_only_semantics (semantics p)).
  Proof.
    econstructor.
    - instantiate (1 := initial_state_from_world).
      intros w s s' H H0.
      eapply cshm_initial_state_from_world_is_functional; eauto.
    - simpl; intros s; split; intros []; econstructor; eassumption.
  Defined.

  Definition cshm_semantics_leakage_compatible:
    semantics_leakage_compatible (leak_only_semantics (semantics p)).
  Proof.
    set (same_point := cshm_same_point).
    econstructor.
    - instantiate (1 := same_point).
      intros; eapply cshm_same_point_commutative; eauto.
    - intros; eapply cshm_same_leak_same_target; eauto.
    - intros; eapply cshm_same_point_same_leak_length; eauto.
    - instantiate (1 := cshm_semantics_from_world).
      simpl. intros w w' s s' ok_s ok_s' Hi Hi'.
      inv Hi; inv Hi'.
      unfold ge0, ge1 in *.
      assert (f=f0) by congruence.
      subst; repeat constructor.
      rewrite <- (init_mem_genv_next _ _ _ _ _ H), <- (init_mem_genv_next _ _ _ _ _ H3).
      reflexivity.
    - intros; eapply cshm_same_point_final_nostep; eauto.
  Defined.
  
End SEMANTICS_LEAKAGE_COMPATIBLE.
