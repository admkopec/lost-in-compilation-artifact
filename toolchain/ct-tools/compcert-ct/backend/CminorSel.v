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

(** The Cminor language after instruction selection. *)

Require Import Coqlib.
Require Import Maps.
Require Import AST.
Require Import Integers.
Require Import Events.
Require Import Values.
Require Import Memory.
Require Import Cminor.
Require Import Op.
Require Import Globalenvs.
Require Import Smallstep.
Require Import Fu.

(** * Abstract syntax *)

(** CminorSel programs share the general structure of Cminor programs:
  functions, statements and expressions.  However, CminorSel uses
  machine-dependent operations, addressing modes and conditions,
  as defined in module [Op] and used in lower-level intermediate
  languages ([RTL] and below).  Moreover, to express sharing of
  sub-computations, a "let" binding is provided (constructions
  [Elet] and [Eletvar]), using de Bruijn indices to refer to "let"-bound
  variables. *)

Inductive expr : Type :=
  | Evar : ident -> expr
  | Eop : operation -> exprlist -> expr
  | Eload : memory_chunk -> addressing -> exprlist -> expr 
  | Elet : expr -> expr -> expr
  | Eletvar : nat -> expr
  | Ebuiltin : external_function -> exprlist -> expr
  | Eexternal : ident -> signature -> exprlist -> expr

with exprlist : Type :=
  | Enil: exprlist
  | Econs: expr -> exprlist -> exprlist

with condexpr : Type :=
  | CEcond : condition -> exprlist -> condexpr
  | CEcondition : condexpr -> condexpr -> condexpr -> condexpr
  | CElet: expr -> condexpr -> condexpr.

Infix ":::" := Econs (at level 60, right associativity) : cminorsel_scope.

(** Conditional expressions [condexpr] are expressions that are evaluated
  not for their exact value, but for their [true]/[false] Boolean value.
  Likewise, exit expressions [exitexpr] are expressions that evaluate
  to an exit number.  They are used to compile the [Sswitch] statement
  of Cminor. *)

Inductive exitexpr : Type :=
  | XEexit: nat -> exitexpr
  | XEjumptable: expr -> list nat -> exitexpr
  | XEcondition: condexpr -> exitexpr -> exitexpr -> exitexpr
  | XElet: expr -> exitexpr -> exitexpr.

(** Statements are as in Cminor, except that the [Sifthenelse]
  construct uses a conditional expression, and the [Sstore] construct
  uses a machine-dependent addressing mode. *)

Inductive stmt : Type :=
  | Sskip: stmt
  | Sassign : ident -> expr -> stmt
  | Sstore : memory_chunk -> addressing -> exprlist -> expr -> stmt
  | Scall : option ident -> signature -> expr + ident -> exprlist -> stmt
  | Stailcall: signature -> expr + ident -> exprlist -> stmt
  | Sbuiltin : builtin_res ident -> external_function -> list (builtin_arg expr) -> stmt
  | Sseq: stmt -> stmt -> stmt
  | Sifthenelse: condexpr -> stmt -> stmt -> stmt
  | Sloop: stmt -> stmt
  | Sblock: stmt -> stmt
  | Sexit: nat -> stmt
  | Sswitch: exitexpr -> stmt
  | Sreturn: option expr -> stmt
  | Slabel: label -> stmt -> stmt
  | Sgoto: label -> stmt.

Record function : Type := mkfunction {
  fn_sig: signature;
  fn_params: list ident;
  fn_vars: list ident;
  fn_stackspace: Z;
  fn_body: stmt
}.

Definition fundef := AST.fundef function.
Definition program := AST.program fundef unit.

Definition funsig (fd: fundef) :=
  match fd with
  | Internal f => fn_sig f
  | External ef => ef_sig ef
  end.

(** * Operational semantics *)

(** Three kinds of evaluation environments are involved:
- [genv]: global environments, define symbols and functions;
- [env]: local environments, map local variables to values;
- [lenv]: let environments, map de Bruijn indices to values.
*)

Definition genv := Genv.t fundef unit.
Definition letenv := list val.

(** Continuations *)

Inductive cont: Type :=
  | Kstop: cont                         (**r stop program execution *)
  | Kseq: stmt -> cont -> cont          (**r execute stmt, then cont *)
  | Kblock: cont -> cont                (**r exit a block, then do cont *)
  | Kcall: option ident -> function -> val -> env -> cont -> cont.
                                        (**r return to caller *)

(** States *)

Inductive state: Type :=
  | State:                              (**r execution within a function *)
      forall (f: function)              (**r currently executing function  *)
             (s: stmt)                  (**r statement under consideration *)
             (k: cont)                  (**r its continuation -- what to do next *)
             (sp: val)                  (**r current stack pointer *)
             (e: env)                   (**r current local environment *)
             (m: mem),                  (**r current memory state *)
      state
  | Callstate:                          (**r invocation of a fundef  *)
      forall (f: fundef)                (**r fundef to invoke *)
             (args: list val)           (**r arguments provided by caller *)
             (k: cont)                  (**r what to do next  *)
             (m: mem),                  (**r memory state *)
      state
  | Returnstate:
      forall (v: val)                   (**r return value *)
             (k: cont)                  (**r what to do next *)
             (m: mem),                  (**r memory state *)
      state.

Section RELSEM.

Variable ge: genv.

(** The evaluation predicates have the same general shape as those
    of Cminor.  Refer to the description of Cminor semantics for
    the meaning of the parameters of the predicates. *)

Section EVAL_EXPR.

Variable sp: val.
Variable e: env.
Variable m: mem.

Inductive eval_expr: letenv -> expr -> val -> Prop :=
  | eval_Evar: forall le id v,
      PTree.get id e = Some v ->
      eval_expr le (Evar id) v
  | eval_Eop: forall le op al vl v,
      eval_exprlist le al vl ->
      eval_operation ge sp op vl m = Some v ->
      eval_expr le (Eop op al) v
(*  | eval_Eload: forall le chunk addr al vl vaddr v,
      eval_exprlist le al vl ->
      eval_addressing ge sp addr vl = Some vaddr ->
      Mem.loadv chunk m vaddr = Some v ->
      eval_expr le (Eload chunk addr al) v *)
  | eval_Elet: forall le a b v1 v2,
      eval_expr le a v1 ->
      eval_expr (v1 :: le) b v2 ->
      eval_expr le (Elet a b) v2
  | eval_Eletvar: forall le n v,
      nth_error le n = Some v ->
      eval_expr le (Eletvar n) v
  | eval_Ebuiltin: forall le ef al vl v,
      eval_exprlist le al vl ->
      external_call ef ge vl m E0 v m ->
      eval_expr le (Ebuiltin ef al) v
  | eval_Eexternal: forall le id sg al b ef vl v,
      Genv.find_symbol ge id = Some b ->
      Genv.find_funct_ptr ge b = Some (External ef) ->
      ef_sig ef = sg ->
      eval_exprlist le al vl ->
      external_call ef ge vl m E0 v m ->
      eval_expr le (Eexternal id sg al) v

with eval_exprlist: letenv -> exprlist -> list val -> Prop :=
  | eval_Enil: forall le,
      eval_exprlist le Enil nil
  | eval_Econs: forall le a1 al v1 vl,
      eval_expr le a1 v1 -> eval_exprlist le al vl ->
      eval_exprlist le (Econs a1 al) (v1 :: vl)

with eval_condexpr: letenv -> condexpr -> bool -> Prop :=
  | eval_CEcond: forall le cond al vl vb,
      eval_exprlist le al vl ->
      eval_condition cond vl m = Some vb ->
      eval_condexpr le (CEcond cond al) vb
  | eval_CEcondition: forall le a b c va v,
      eval_condexpr le a va ->
      eval_condexpr le (if va then b else c) v ->
      eval_condexpr le (CEcondition a b c) v
  | eval_CElet: forall le a b v1 v2,
      eval_expr le a v1 ->
      eval_condexpr (v1 :: le) b v2 ->
      eval_condexpr le (CElet a b) v2.

Scheme eval_expr_ind3 := Minimality for eval_expr Sort Prop
  with eval_exprlist_ind3 := Minimality for eval_exprlist Sort Prop
  with eval_condexpr_ind3 := Minimality for eval_condexpr Sort Prop.

Inductive eval_exitexpr: letenv -> exitexpr -> nat -> Prop :=
  | eval_XEexit: forall le x,
      eval_exitexpr le (XEexit x) x
  | eval_XEjumptable: forall le a tbl n x,
      eval_expr le a (Vint n) ->
      list_nth_z tbl (Int.unsigned n) = Some x ->
      eval_exitexpr le (XEjumptable a tbl) x
  | eval_XEcondition: forall le a b c va x,
      eval_condexpr le a va ->
      eval_exitexpr le (if va then b else c) x ->
      eval_exitexpr le (XEcondition a b c) x
  | eval_XElet: forall le a b v x,
      eval_expr le a v ->
      eval_exitexpr (v :: le) b x ->
      eval_exitexpr le (XElet a b) x.

Inductive eval_expr_or_symbol: letenv -> expr + ident -> val -> Prop :=
  | eval_eos_e: forall le e v,
      eval_expr le e v ->
      eval_expr_or_symbol le (inl _ e) v
  | eval_eos_s: forall le id b,
      Genv.find_symbol ge id = Some b ->
      eval_expr_or_symbol le (inr _ id) (Vptr b Ptrofs.zero).

Inductive eval_builtin_arg: builtin_arg expr -> val -> Prop :=
  | eval_BA: forall a v,
      eval_expr nil a v ->
      eval_builtin_arg (BA a) v
  | eval_BA_int: forall n,
      eval_builtin_arg (BA_int n) (Vint n)
  | eval_BA_long: forall n,
      eval_builtin_arg (BA_long n) (Vlong n)
  | eval_BA_float: forall n,
      eval_builtin_arg (BA_float n) (Vfloat n)
  | eval_BA_single: forall n,
      eval_builtin_arg (BA_single n) (Vsingle n)
  | eval_BA_loadstack: forall chunk ofs v,
      Mem.loadv chunk m (Val.offset_ptr sp ofs) = Some v ->
      eval_builtin_arg (BA_loadstack chunk ofs) v
  | eval_BA_addrstack: forall ofs,
      eval_builtin_arg (BA_addrstack ofs) (Val.offset_ptr sp ofs)
  | eval_BA_loadglobal: forall chunk id ofs v,
      Mem.loadv chunk m (Genv.symbol_address ge id ofs) = Some v ->
      eval_builtin_arg (BA_loadglobal chunk id ofs) v
  | eval_BA_addrglobal: forall id ofs,
      eval_builtin_arg (BA_addrglobal id ofs) (Genv.symbol_address ge id ofs)
  | eval_BA_splitlong: forall a1 a2 v1 v2,
      eval_expr nil a1 v1 -> eval_expr nil a2 v2 ->
      eval_builtin_arg (BA_splitlong (BA a1) (BA a2)) (Val.longofwords v1 v2)
  | eval_BA_addptr: forall a1 v1 a2 v2,
      eval_builtin_arg a1 v1 -> eval_builtin_arg a2 v2 ->
      eval_builtin_arg (BA_addptr a1 a2)
                       (if Archi.ptr64 then Val.addl v1 v2 else Val.add v1 v2).

End EVAL_EXPR.

(** Update local environment with the result of a builtin. *)

Definition set_builtin_res (res: builtin_res ident) (v: val) (e: env) : env :=
  match res with
  | BR id => PTree.set id v e
  | _ => e
  end.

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
  | Sifthenelse c s1 s2 =>
      match find_label lbl s1 k with
      | Some sk => Some sk
      | None => find_label lbl s2 k
      end
  | Sloop s1 =>
      find_label lbl s1 (Kseq (Sloop s1) k)
  | Sblock s1 =>
      find_label lbl s1 (Kblock k)
  | Slabel lbl' s' =>
      if ident_eq lbl lbl' then Some(s', k) else find_label lbl s' k
  | _ => None
  end.

(** One step of execution *)

Inductive step: state -> trace -> state -> Prop :=

  | step_skip_seq: forall f s k sp e m,
      step (State f Sskip (Kseq s k) sp e m)
        E0 (State f s k sp e m)
  | step_skip_block: forall f k sp e m,
      step (State f Sskip (Kblock k) sp e m)
        E0 (State f Sskip k sp e m)
  | step_skip_call: forall f k sp e m m',
      is_call_cont k ->
      Mem.free m sp 0 f.(fn_stackspace) = Some m' ->
      step (State f Sskip k (Vptr sp Ptrofs.zero) e m)
        E0 (Returnstate Vundef k m')

  | step_assign: forall f id a k sp e m v,
      eval_expr sp e m nil a v ->
      step (State f (Sassign id a) k sp e m)
        E0 (State f Sskip k sp (PTree.set id v e) m)

  | step_load: forall f id chunk addr al k sp e m v vl vaddr,
      eval_exprlist sp e m nil al vl ->
      eval_addressing ge sp addr vl = Some vaddr ->
      Mem.loadv chunk m vaddr = Some v ->
      step (State f (Sassign id (Eload chunk addr al)) k sp e m)
           (Event_leak (LeakMemAddress chunk vaddr) :: nil)
           (State f Sskip k sp (PTree.set id v e) m)
        
  | step_store: forall f chunk addr al b k sp e m vl v vaddr m',
      eval_exprlist sp e m nil al vl ->
      eval_expr sp e m nil b v ->
      eval_addressing ge sp addr vl = Some vaddr ->
      Mem.storev chunk m vaddr v = Some m' ->
      step (State f (Sstore chunk addr al b) k sp e m)
           (Event_leak (LeakMemAddress chunk vaddr) :: nil)
           (State f Sskip k sp e m')

  | step_call: forall f optid sig a bl k sp e m vf vargs fd t,
      eval_expr_or_symbol sp e m nil a vf ->
      eval_exprlist sp e m nil bl vargs ->
      Genv.find_funct ge vf = Some fd ->
      funsig fd = sig ->
      t = Event_leak (LeakCall (pointer_block_of_val vf)) :: nil ->
      step (State f (Scall optid sig a bl) k sp e m)
         t (Callstate fd vargs (Kcall optid f sp e k) m)

  | step_tailcall: forall f sig a bl k sp e m vf vargs fd m' t,
      eval_expr_or_symbol (Vptr sp Ptrofs.zero) e m nil a vf ->
      eval_exprlist (Vptr sp Ptrofs.zero) e m nil bl vargs ->
      Genv.find_funct ge vf = Some fd ->
      funsig fd = sig ->
      Mem.free m sp 0 f.(fn_stackspace) = Some m' ->
      t = Event_leak (LeakCall (pointer_block_of_val vf)) :: nil ->
      step (State f (Stailcall sig a bl) k (Vptr sp Ptrofs.zero) e m)
         t (Callstate fd vargs (call_cont k) m')

  | step_builtin: forall f res ef al k sp e m vl t v m',
      list_forall2 (eval_builtin_arg sp e m) al vl ->
      external_call ef ge vl m t v m' ->
      step (State f (Sbuiltin res ef al) k sp e m)
         t (State f Sskip k sp (set_builtin_res res v e) m')

  | step_seq: forall f s1 s2 k sp e m,
      step (State f (Sseq s1 s2) k sp e m)
        E0 (State f s1 (Kseq s2 k) sp e m)

  | step_ifthenelse: forall f c s1 s2 k sp e m b,
      eval_condexpr sp e m nil c b ->
      step (State f (Sifthenelse c s1 s2) k sp e m)
           (Event_leak (LeakBranching b) :: nil)
           (State f (if b then s1 else s2) k sp e m)

  | step_loop: forall f s k sp e m,
      step (State f (Sloop s) k sp e m)
        E0 (State f s (Kseq (Sloop s) k) sp e m)

  | step_block: forall f s k sp e m,
      step (State f (Sblock s) k sp e m)
        E0 (State f s (Kblock k) sp e m)

  | step_exit_seq: forall f n s k sp e m,
      step (State f (Sexit n) (Kseq s k) sp e m)
        E0 (State f (Sexit n) k sp e m)
  | step_exit_block_0: forall f k sp e m,
      step (State f (Sexit O) (Kblock k) sp e m)
        E0 (State f Sskip k sp e m)
  | step_exit_block_S: forall f n k sp e m,
      step (State f (Sexit (S n)) (Kblock k) sp e m)
        E0 (State f (Sexit n) k sp e m)

  | step_switch: forall f a k sp e m n,
      eval_exitexpr sp e m nil a n ->
      step (State f (Sswitch a) k sp e m)
           (Event_leak (LeakSwitch n) :: nil)
           (State f (Sexit n) k sp e m)

  | step_return_0: forall f k sp e m m',
      Mem.free m sp 0 f.(fn_stackspace) = Some m' ->
      step (State f (Sreturn None) k (Vptr sp Ptrofs.zero) e m)
        E0 (Returnstate Vundef (call_cont k) m')
  | step_return_1: forall f a k sp e m v m',
      eval_expr (Vptr sp Ptrofs.zero) e m nil a v ->
      Mem.free m sp 0 f.(fn_stackspace) = Some m' ->
      step (State f (Sreturn (Some a)) k (Vptr sp Ptrofs.zero) e m)
        E0 (Returnstate v (call_cont k) m')

  | step_label: forall f lbl s k sp e m,
      step (State f (Slabel lbl s) k sp e m)
        E0 (State f s k sp e m)

  | step_goto: forall f lbl k sp e m s' k',
      find_label lbl f.(fn_body) (call_cont k) = Some(s', k') ->
      step (State f (Sgoto lbl) k sp e m)
        E0 (State f s' k' sp e m)

  | step_internal_function: forall f vargs k m m' sp e,
      Mem.alloc m 0 f.(fn_stackspace) = (m', sp) ->
      set_locals f.(fn_vars) (set_params vargs f.(fn_params)) = e ->
      step (Callstate (Internal f) vargs k m)
        E0 (State f f.(fn_body) k (Vptr sp Ptrofs.zero) e m')
  | step_external_function: forall ef vargs k m t vres m',
      external_call ef ge vargs m t vres m' ->
      step (Callstate (External ef) vargs k m)
         t (Returnstate vres k m')

  | step_return: forall v optid f sp e k m,
      step (Returnstate v (Kcall optid f sp e k) m)
        E0 (State f Sskip k sp (set_optvar optid v e) m).

End RELSEM.

Inductive initial_state (p: program): state -> Prop :=
  | initial_state_intro: forall b f m0,
      let ge := Genv.globalenv p in
      Genv.init_mem p = Some m0 ->
      Genv.find_symbol ge p.(prog_main) = Some b ->
      Genv.find_funct_ptr ge b = Some f ->
      funsig f = signature_main ->
      initial_state p (Callstate f nil Kstop m0).

Inductive final_state: state -> int -> Prop :=
  | final_state_intro: forall r m,
      final_state (Returnstate (Vint r) Kstop m) r.

Definition semantics (p: program) :=
  Semantics step (initial_state p) final_state (Genv.globalenv p).

Fixpoint eval_expr_determ ge sp e m le a {struct a} :
  forall v1 v2,
    eval_expr ge sp e m le a v1 ->
    eval_expr ge sp e m le a v2 ->
    v1 = v2
with eval_exprlist_determ ge sp e m le al {struct al} :
       forall vl1 vl2,
         eval_exprlist ge sp e m le al vl1 ->
         eval_exprlist ge sp e m le al vl2 ->
         vl1 = vl2
with eval_condexpr_determ ge sp e m le c {struct c} :
       forall vb1 vb2,
         eval_condexpr ge sp e m le c vb1 ->
         eval_condexpr ge sp e m le c vb2 ->
         vb1 = vb2.
Proof.
  { destruct a; intros; inv H; inv H0; try congruence.
    - assert (vl0 = vl) by (eapply eval_exprlist_determ; eauto).
      rewrite H in H7. rewrite H7 in H6.
      congruence.
    - assert (v3 = v0) by eauto.
      subst v3. eauto.
    - assert (vl0 = vl) by eauto.
      subst vl0. eapply external_call_determ; eauto.
    - rewrite H3 in H4; inv H4.
      rewrite H6 in H5; inv H5.
      assert (vl0 = vl) by eauto.
      subst vl0. eapply external_call_determ; eauto. }
  { destruct al; intros; inv H; inv H0; try congruence.
    f_equal; eauto. }
  { destruct c; intros; inv H; inv H0; try congruence.
    - assert (vl0 = vl) by eauto.
      subst vl0. congruence.
    - assert (va0 = va) by eauto.
      subst va0. eauto.
    - assert (v0 = v1) by eauto.
      subst v0. eauto. }
Qed.

Lemma list_forall2_inj:
  forall A B (p: A -> B -> Prop),
    (forall a b1 b2, p a b1 -> p a b2 -> b1 = b2) ->
    forall l l1 l2,
      list_forall2 p l l1 ->
      list_forall2 p l l2 ->
      l1 = l2.
Proof.
  induction l; intros.
  - inv H0; inv H1; auto.
  - inv H0; inv H1. f_equal.
    + eapply H; eauto.
    + eapply IHl; eauto.
Qed.

Lemma eval_builtin_arg_determ:
  forall ge sp e m a b1 b2,
    eval_builtin_arg ge sp e m a b1 ->
    eval_builtin_arg ge sp e m a b2 ->
    b1 = b2.
Proof.
  induction a; intros; inv H; inv H0; try congruence.
  - eapply eval_expr_determ; eauto.
  - f_equal; eapply eval_expr_determ; eauto.
  - destruct Archi.ptr64; f_equal; eauto.
Qed.

Lemma eval_exitexpr_determ:
  forall ge sp e m xe le n1 n2,
    eval_exitexpr ge sp e m le xe n1 ->
    eval_exitexpr ge sp e m le xe n2 ->
    n1 = n2.
Proof.
  induction xe; intros; inv H; inv H0; try congruence; auto.
  - assert (Vint n0 = Vint n) by (eapply eval_expr_determ; eauto).
    inv H; try congruence.
  - replace va0 with va in H8 by (eapply eval_condexpr_determ; eauto).
    destruct va; eauto.
  - replace v0 with v in H7 by (eapply eval_expr_determ; eauto).
    eapply IHxe; eauto.
Qed.

Lemma eval_expr_or_symbol_determ ge sp e m le es v v' :
  eval_expr_or_symbol ge sp e m le es v ->
  eval_expr_or_symbol ge sp e m le es v' ->
  v = v'.
Proof.
  intros []; inversion 1; [ | congruence ].
  subst. eauto using eval_expr_determ.
Qed.

Ltac determ :=
  repeat match goal with
  (* absurd cases *)
  | H : is_call_cont (Kseq _ _) |- _ => destruct H; fail
  | H : is_call_cont (Kblock _) |- _ => destruct H; fail
  | H : eval_expr _ _ _ _ _ (Eload _ _ _) _ |- _ => inversion H; fail
  (* congruence *)
  | H : ?a = ?b |- _ => subst a || subst b
  | H : ?a = Some _, K : ?a = Some _ |- _ => rewrite K in H; inversion H; clear H
  | H : ?a = (_, _), K : ?a = (_, _) |- _ => rewrite K in H; inversion H; clear H
  (* evaluation is deterministic *)
  | H : eval_expr ?ge ?sp ?e ?m ?le ?a _
  , K : eval_expr ?ge ?sp ?e ?m ?le ?a _
  |- _ => apply (eval_expr_determ ge sp e m le a _ _ H) in K
  | H : eval_exprlist ?ge ?sp ?e ?m ?le ?a _
  , K : eval_exprlist ?ge ?sp ?e ?m ?le ?a _
  |- _ => apply (eval_exprlist_determ ge sp e m le a _ _ H) in K
  | H : eval_expr_or_symbol ?ge ?sp ?e ?m ?le ?a _
  , K : eval_expr_or_symbol ?ge ?sp ?e ?m ?le ?a _
  |- _ => apply (eval_expr_or_symbol_determ ge sp e m le a _ _ H) in K
  | H : list_forall2 (eval_builtin_arg ?ge ?sp ?e ?m) ?ba _
  , K : list_forall2 (eval_builtin_arg ?ge ?sp ?e ?m) ?ba _
  |- _ => apply (list_forall2_inj _ _ _ (eval_builtin_arg_determ ge sp e m) _ _ _ H) in K
  | H : external_call ?ef ?ge ?va ?m _ _ _
  , K : external_call ?ef ?ge ?va ?m _ _ _
  |- _ => apply (external_call_determ ef ge va m _ _ _ _ _ _ H) in K; destruct K
  | H : eval_condexpr ?ge ?sp ?e ?m ?le ?a _
  , K : eval_condexpr ?ge ?sp ?e ?m ?le ?a _
  |- _ => apply (eval_condexpr_determ ge sp e m le a _ _ H) in K
  | H : eval_exitexpr ?ge ?sp ?e ?m ?le ?a _
  , K : eval_exitexpr ?ge ?sp ?e ?m ?le ?a _
  |- _ => apply (eval_exitexpr_determ ge sp e m a le _ _ H) in K
  end.

Theorem semantics_determinate:
  forall p, determinate (semantics p).
Proof.
  intros; constructor; intros.
  - inv H; inv H0; split; determ; auto; try constructor; intuition congruence.
  - red; intros. inv H; simpl; try omega.
    + eapply external_call_trace_length; eauto.
    + eapply external_call_trace_length; eauto.
  - inv H; inv H0. subst ge; subst ge0; congruence.
  - red; intros. red; intros.
    inv H; inv H0.
  - inv H; inv H0; auto.
Qed.

Hint Constructors eval_expr eval_exprlist eval_condexpr: evalexpr.

(** * Lifting of let-bound variables *)

(** Instruction selection sometimes generate [Elet] constructs to
  share the evaluation of a subexpression.  Owing to the use of de
  Bruijn indices for let-bound variables, we need to shift de Bruijn
  indices when an expression [b] is put in a [Elet a b] context. *)

Fixpoint lift_expr (p: nat) (a: expr) {struct a}: expr :=
  match a with
  | Evar id => Evar id
  | Eop op bl => Eop op (lift_exprlist p bl)
  | Eload chunk addr bl => Eload chunk addr (lift_exprlist p bl)
  | Elet b c => Elet (lift_expr p b) (lift_expr (S p) c)
  | Eletvar n =>
      if le_gt_dec p n then Eletvar (S n) else Eletvar n
  | Ebuiltin ef bl => Ebuiltin ef (lift_exprlist p bl)
  | Eexternal id sg bl => Eexternal id sg (lift_exprlist p bl)
  end

with lift_exprlist (p: nat) (a: exprlist) {struct a}: exprlist :=
  match a with
  | Enil => Enil
  | Econs b cl => Econs (lift_expr p b) (lift_exprlist p cl)
  end.

Fixpoint lift_condexpr (p: nat) (a: condexpr) {struct a}: condexpr :=
  match a with
  | CEcond c al => CEcond c (lift_exprlist p al)
  | CEcondition a b c => CEcondition (lift_condexpr p a) (lift_condexpr p b) (lift_condexpr p c)
  | CElet a b => CElet (lift_expr p a) (lift_condexpr (S p) b)
  end.

Definition lift (a: expr): expr := lift_expr O a.

(** We now relate the evaluation of a lifted expression with that
    of the original expression. *)

Inductive insert_lenv: letenv -> nat -> val -> letenv -> Prop :=
  | insert_lenv_0:
      forall le v,
      insert_lenv le O v (v :: le)
  | insert_lenv_S:
      forall le p w le' v,
      insert_lenv le p w le' ->
      insert_lenv (v :: le) (S p) w (v :: le').

Lemma insert_lenv_lookup1:
  forall le p w le',
  insert_lenv le p w le' ->
  forall n v,
  nth_error le n = Some v -> (p > n)%nat ->
  nth_error le' n = Some v.
Proof.
  induction 1; intros.
  omegaContradiction.
  destruct n; simpl; simpl in H0. auto.
  apply IHinsert_lenv. auto. omega.
Qed.

Lemma insert_lenv_lookup2:
  forall le p w le',
  insert_lenv le p w le' ->
  forall n v,
  nth_error le n = Some v -> (p <= n)%nat ->
  nth_error le' (S n) = Some v.
Proof.
  induction 1; intros.
  simpl. assumption.
  simpl. destruct n. omegaContradiction.
  apply IHinsert_lenv. exact H0. omega.
Qed.

Lemma eval_lift_expr:
  forall ge sp e m w le a v,
  eval_expr ge sp e m le a v ->
  forall p le', insert_lenv le p w le' ->
  eval_expr ge sp e m le' (lift_expr p a) v.
Proof.
  intros until w.
  apply (eval_expr_ind3 ge sp e m
    (fun le a v =>
      forall p le', insert_lenv le p w le' ->
      eval_expr ge sp e m le' (lift_expr p a) v)
    (fun le al vl =>
      forall p le', insert_lenv le p w le' ->
      eval_exprlist ge sp e m le' (lift_exprlist p al) vl)
    (fun le a b =>
      forall p le', insert_lenv le p w le' ->
      eval_condexpr ge sp e m le' (lift_condexpr p a) b));
  simpl; intros; eauto with evalexpr.
  
  eapply eval_Elet. eauto. apply H2. apply insert_lenv_S; auto.

  case (le_gt_dec p n); intro.
  apply eval_Eletvar. eapply insert_lenv_lookup2; eauto.
  apply eval_Eletvar. eapply insert_lenv_lookup1; eauto.

  eapply eval_CEcondition; eauto. destruct va; eauto.
  eapply eval_CElet; eauto. apply H2. constructor; auto.
Qed.

Lemma eval_lift:
  forall ge sp e m le a v w,
  eval_expr ge sp e m le a v ->
  eval_expr ge sp e m (w::le) (lift a) v.
Proof.
  intros. unfold lift. eapply eval_lift_expr.
  eexact H. apply insert_lenv_0.
Qed.

Hint Resolve eval_lift: evalexpr.

Require Import ConstantTime.
Require Import Behaviors.

Section SEMANTICS_LEAKAGE_COMPATIBLE.

  Variable p: program.

  Definition ge := Genv.globalenv p.

  Inductive cminorsel_same_point_cont: cont -> cont -> Prop :=
  | cminorsel_same_point_cont_Kstop:
      cminorsel_same_point_cont Kstop Kstop
  | cminorsel_same_point_cont_Keq:
      forall s k k',
        cminorsel_same_point_cont k k' ->
        cminorsel_same_point_cont (Kseq s k) (Kseq s k')
  | cminorsel_same_point_cont_Kblock:
      forall k k',
        cminorsel_same_point_cont k k' ->
        cminorsel_same_point_cont (Kblock k) (Kblock k')
  | cminorsel_same_point_cont_Kcall:
      forall optid f e e' te te' k k',
        cminorsel_same_point_cont k k' ->
        cminorsel_same_point_cont (Kcall optid f e te k) (Kcall optid f e' te' k').

  Inductive cminorsel_same_point: state -> state -> Prop :=
  | cminorsel_same_point_state:
      forall f s k k' e e' te te' m m',
        cminorsel_same_point_cont k k' ->
        cminorsel_same_point (State f s k e te m) (State f s k' e' te' m')
  | cminorsel_same_point_callstate:
      forall fd args args' k k' m m',
        cminorsel_same_point_cont k k' ->
        cminorsel_same_point (Callstate fd args k m) (Callstate fd args' k' m')
  | cminorsel_same_point_returnstate:
      forall v v' k k' m m',
        cminorsel_same_point_cont k k' ->
        cminorsel_same_point (Returnstate v k m) (Returnstate v' k' m').

  Lemma cminorsel_same_point_call_cont:
    forall k k',
      cminorsel_same_point_cont k k' ->
      cminorsel_same_point_cont (call_cont k) (call_cont k').
  Proof.
    induction 1; eauto; simpl; econstructor; eauto.
  Qed.

  Lemma cminorsel_same_point_cont_commutative:
    forall s s',
      cminorsel_same_point_cont s s' -> cminorsel_same_point_cont s' s.
  Proof.
    induction 1; econstructor; eauto.
  Qed.

  Lemma cminorsel_same_point_commutative:
    forall s s',
      cminorsel_same_point s s' -> cminorsel_same_point s' s.
  Proof.
    intros; inv H; econstructor; eauto; eapply cminorsel_same_point_cont_commutative; eauto.
  Qed.

  Lemma find_label_none:
    forall lbl s k,
      find_label lbl s k = None ->
      forall k', find_label lbl s k' = None.
  Proof.
    induction s; simpl; intros; auto.
    - case_eq (find_label lbl s1 (Kseq s2 k)); intros; rewrite H0 in H; try discriminate.
      eapply IHs1 in H0. erewrite H0.
      eapply IHs2; eauto.
    - case_eq (find_label lbl s1 k); intros; rewrite H0 in H; try discriminate.
      eapply IHs1 in H0. erewrite H0.
      eapply IHs2; eauto.
    - eapply IHs; eauto.
    - eapply IHs; eauto.
    - destruct (ident_eq lbl l); try discriminate.
      eapply IHs; eauto.
  Qed.

  Lemma find_label_same_point:
    forall lbl s k k' s1 k1,
      find_label lbl s k = Some (s1, k1) ->
      cminorsel_same_point_cont k k' ->
      exists k2, find_label lbl s k' = Some (s1, k2) /\ cminorsel_same_point_cont k1 k2.
  Proof.
    induction s; simpl; intros; try discriminate; auto.
    - case_eq (find_label lbl s1 (Kseq s2 k)); intros; rewrite H1 in H.
      + inv H. eapply IHs1 in H1.
        destruct H1 as [k2 [HA HB]].
        rewrite HA. eexists; split; eauto.
        econstructor; eauto.
      + eapply IHs2 in H; eauto.
        destruct H as [k2 [HA HB]].
        rewrite HA. eexists; split; eauto.
        eapply find_label_none in H1.
        erewrite H1. eauto.
    - case_eq (find_label lbl s1 k); intros; rewrite H1 in H.
      + inv H. eapply IHs1 in H1.
        destruct H1 as [k2 [HA HB]].
        rewrite HA. eexists; split; eauto.
        eauto.
      + eapply IHs2 in H; eauto.
        destruct H as [k2 [HA HB]].
        rewrite HA. eexists; split; eauto.
        eapply find_label_none in H1.
        erewrite H1. eauto.
    - eapply IHs; eauto.
      econstructor; eauto.
    - eapply IHs; eauto.
      econstructor; eauto.
    - destruct (ident_eq lbl l); eauto.
      inv H; eauto.
  Qed.

  Lemma cminorsel_same_leak_same_target:
    forall a a' b b' t,
      leak_only_step step ge a t b ->
      leak_only_step step ge a' t b' ->
      cminorsel_same_point a a' ->
      cminorsel_same_point b b'.
  Proof.
    intros. inv H; inv H0.
    inv H2; inv H1; inv H3; try congruence;
    match goal with
    | [ H: cminorsel_same_point_cont ?k1 ?k2 |- _ ] => match k1 with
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
    end; try (econstructor; eauto; fail).
    - inv H9; econstructor; eauto.
    - inv H8.
    - inv H9; econstructor; eauto.
    - inv H8.
    - inv H11; inv H0.
    - inv H11; inv H0.
    - generalize (Genv.find_funct_inv _ _ H5); intros [b HA].
      generalize (Genv.find_funct_inv _ _ H18); intros [b' HA'].
      subst. simpl in H. inv H.
      rewrite H18 in H5; inv H5; econstructor; eauto.
      econstructor; eauto.
    - generalize (Genv.find_funct_inv _ _ H5); intros [b HA].
      generalize (Genv.find_funct_inv _ _ H18); intros [b' HA'].
      subst. simpl in H. inv H.
      rewrite H18 in H5; inv H5; econstructor; eauto.
      eapply cminorsel_same_point_call_cont; eauto.
    - econstructor; eauto. econstructor; eauto.
    - inv H; econstructor; eauto.
    - econstructor; econstructor; eauto.
    - econstructor; eauto. econstructor; eauto.
    - inv H9; econstructor; eauto.
    - inv H9; econstructor; eauto.
    - inv H9; econstructor; eauto.
    - inv H; econstructor; eauto.
    - econstructor; eauto.
      eapply cminorsel_same_point_call_cont; eauto.
    - econstructor; eauto.
      eapply cminorsel_same_point_call_cont; eauto.
    - generalize (find_label_same_point lbl (fn_body f) (call_cont k) (call_cont k'0) _ _ H0 ltac:(eapply cminorsel_same_point_call_cont; eauto)).
      intros [k2 [HA HB]]; rewrite H11 in HA; inv HA.
      econstructor; eauto.
    - inv H6; econstructor; eauto.
  Qed.

  Lemma cminorsel_same_point_same_leak_length:
    forall a a' b b' t t',
      leak_only_step step ge a t b ->
      leak_only_step step ge a' t' b' ->
      cminorsel_same_point a a' ->
      length t = length t'.
  Proof.
    intros. inv H; inv H0. inv H2; inv H1; inv H; try congruence; auto.
    - inv H0.
    - inv H13.
    - rewrite (ec_trace_leak_only (external_call_spec ef)) with (1:=H3).
      rewrite (ec_trace_leak_only (external_call_spec ef)) with (1:=H14).
      reflexivity.
    - rewrite (ec_trace_leak_only (external_call_spec ef)) with (1:=H8).
      rewrite (ec_trace_leak_only (external_call_spec ef)) with (1:=H0).
      reflexivity.
  Qed.
  
  Lemma cminorsel_same_point_final_nostep:
    forall s s' r,
      cminorsel_same_point s s' ->
      final_state s r ->
      Nostep (leak_only_semantics (semantics p)) s'.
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

  Lemma cminorsel_initial_state_from_world_is_functional:
      forall w s s', initial_state_from_world w s -> initial_state_from_world w s' -> s = s'.
  Proof.
    intros w s s' Hi Hi'.
    inv Hi; inv Hi'.
    unfold ge0, ge1 in *.
    congruence.
  Qed.

  Definition cminorsel_semantics_from_world:
    semantics_from_world (leak_only_semantics (semantics p)).
  Proof.
    econstructor.
    - instantiate (1 := initial_state_from_world).
      intros w s s' H H0.
      eapply cminorsel_initial_state_from_world_is_functional; eauto.
    - simpl; intros s; split; intros []; econstructor; eassumption.
  Defined.

  Definition cminorsel_semantics_leakage_compatible:
    semantics_leakage_compatible (leak_only_semantics (semantics p)).
  Proof.
    set (same_point := cminorsel_same_point).
    econstructor.
    - instantiate (1 := same_point).
      intros; eapply cminorsel_same_point_commutative; eauto.
    - intros; eapply cminorsel_same_leak_same_target; eauto.
    - intros; eapply cminorsel_same_point_same_leak_length; eauto.
    - instantiate (1 := cminorsel_semantics_from_world).
      simpl. intros w w' s s' ok_s ok_s' Hi Hi'.
      inv Hi; inv Hi'.
      unfold ge0, ge1 in *.
      assert (f=f0) by congruence.
      subst; repeat constructor.
    - intros; eapply cminorsel_same_point_final_nostep; eauto.
  Defined.

End SEMANTICS_LEAKAGE_COMPATIBLE.
