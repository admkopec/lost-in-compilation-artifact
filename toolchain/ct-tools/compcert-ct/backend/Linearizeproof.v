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

(** Correctness proof for code linearization *)

Require Import FSets.
Require Import Coqlib Maps Ordered Errors Lattice Kildall Integers.
Require Import AST Linking.
Require Import Values Memory Events Globalenvs Smallstep.
Require Import Op Locations LTL Linear.
Require Import Linearize.
Require Import ConstantTime.

Module NodesetFacts := FSetFacts.Facts(Nodeset).

Definition match_prog (p: LTL.program) (tp: Linear.program) :=
  match_program (fun ctx f tf => transf_fundef f = OK tf) eq p tp.

Lemma transf_program_match:
  forall p tp, transf_program p = OK tp -> match_prog p tp.
Proof.
  intros. eapply match_transform_partial_program; eauto.
Qed.

Section LINEARIZATION.

Variable prog: LTL.program.
Variable tprog: Linear.program.

Hypothesis TRANSF: match_prog prog tprog.

Let ge := Genv.globalenv prog.
Let tge := Genv.globalenv tprog.

Lemma functions_translated:
  forall v f,
  Genv.find_funct ge v = Some f ->
  exists tf,
  Genv.find_funct tge v = Some tf /\ transf_fundef f = OK tf.
Proof (Genv.find_funct_transf_partial TRANSF).

Lemma function_ptr_translated:
  forall v f,
  Genv.find_funct_ptr ge v = Some f ->
  exists tf,
  Genv.find_funct_ptr tge v = Some tf /\ transf_fundef f = OK tf.
Proof (Genv.find_funct_ptr_transf_partial TRANSF).

Lemma symbols_preserved:
  forall id,
  Genv.find_symbol tge id = Genv.find_symbol ge id.
Proof (Genv.find_symbol_transf_partial TRANSF).

Lemma senv_preserved:
  Senv.equiv ge tge.
Proof (Genv.senv_transf_partial TRANSF).

Lemma sig_preserved:
  forall f tf,
  transf_fundef f = OK tf ->
  Linear.funsig tf = LTL.funsig f.
Proof.
  unfold transf_fundef, transf_partial_fundef; intros.
  destruct f. monadInv H. monadInv EQ. reflexivity.
  inv H. reflexivity.
Qed.

Lemma stacksize_preserved:
  forall f tf,
  transf_function f = OK tf ->
  Linear.fn_stacksize tf = LTL.fn_stacksize f.
Proof.
  intros. monadInv H. auto.
Qed.

Lemma find_function_translated:
  forall ros ls f,
  LTL.find_function ge ros ls = Some f ->
  exists tf,
  find_function tge ros ls = Some tf /\ transf_fundef f = OK tf.
Proof.
  unfold LTL.find_function; intros; destruct ros; simpl.
  apply functions_translated; auto.
  rewrite symbols_preserved. destruct (Genv.find_symbol ge i).
  apply function_ptr_translated; auto.
  congruence.
Qed.

(** * Correctness of reachability analysis *)

(** The entry point of the function is reachable. *)

Lemma reachable_entrypoint:
  forall f, (reachable f)!!(f.(fn_entrypoint)) = true.
Proof.
  intros. unfold reachable.
  caseEq (reachable_aux f).
  unfold reachable_aux; intros reach A.
  assert (LBoolean.ge reach!!(f.(fn_entrypoint)) true).
  eapply DS.fixpoint_entry. eexact A. auto.
  unfold LBoolean.ge in H. tauto.
  intros. apply PMap.gi.
Qed.

(** The successors of a reachable instruction are reachable. *)

Lemma reachable_successors:
  forall f pc pc' b,
  f.(LTL.fn_code)!pc = Some b -> In pc' (successors_block b) ->
  (reachable f)!!pc = true ->
  (reachable f)!!pc' = true.
Proof.
  intro f. unfold reachable.
  caseEq (reachable_aux f).
  unfold reachable_aux. intro reach; intros.
  assert (LBoolean.ge reach!!pc' reach!!pc).
  change (reach!!pc) with ((fun pc r => r) pc (reach!!pc)).
  eapply DS.fixpoint_solution; eauto. intros; apply DS.L.eq_refl.
  elim H3; intro. congruence. auto.
  intros. apply PMap.gi.
Qed.

(** * Properties of node enumeration *)

(** An enumeration of CFG nodes is correct if the following conditions hold:
- All nodes for reachable basic blocks must be in the list.
- The list is without repetition (so that no code duplication occurs).

We prove that the result of the [enumerate] function satisfies both
conditions. *)

Lemma nodeset_of_list_correct:
  forall l s s',
  nodeset_of_list l s = OK s' ->
  list_norepet l
  /\ (forall pc, Nodeset.In pc s' <-> Nodeset.In pc s \/ In pc l)
  /\ (forall pc, In pc l -> ~Nodeset.In pc s).
Proof.
  induction l; simpl; intros.
  inv H. split. constructor. split. intro; tauto. intros; tauto.
  generalize H; clear H; caseEq (Nodeset.mem a s); intros.
  inv H0.
  exploit IHl; eauto. intros [A [B C]].
  split. constructor; auto. red; intro. elim (C a H1). apply Nodeset.add_1. hnf. auto.
  split. intros. rewrite B. rewrite NodesetFacts.add_iff.
  unfold Nodeset.E.eq. unfold OrderedPositive.eq. tauto.
  intros. destruct H1. subst pc. rewrite NodesetFacts.not_mem_iff. auto.
  generalize (C pc H1). rewrite NodesetFacts.add_iff. tauto.
Qed.

Lemma check_reachable_correct:
  forall f reach s pc i,
  check_reachable f reach s = true ->
  f.(LTL.fn_code)!pc = Some i ->
  reach!!pc = true ->
  Nodeset.In pc s.
Proof.
  intros f reach s.
  assert (forall l ok,
    List.fold_left (fun a p => check_reachable_aux reach s a (fst p) (snd p)) l ok = true ->
    ok = true /\
    (forall pc i,
     In (pc, i) l ->
     reach!!pc = true ->
     Nodeset.In pc s)).
  induction l; simpl; intros.
  split. auto. intros. destruct H0.
  destruct a as [pc1 i1]. simpl in H.
  exploit IHl; eauto. intros [A B].
  unfold check_reachable_aux in A.
  split. destruct (reach!!pc1). elim (andb_prop _ _ A). auto. auto.
  intros. destruct H0. inv H0. rewrite H1 in A. destruct (andb_prop _ _ A).
  apply Nodeset.mem_2; auto.
  eauto.

  intros pc i. unfold check_reachable. rewrite PTree.fold_spec. intros.
  exploit H; eauto. intros [A B]. eapply B; eauto.
  apply PTree.elements_correct. eauto.
Qed.

Lemma enumerate_complete:
  forall f enum pc i,
  enumerate f = OK enum ->
  f.(LTL.fn_code)!pc = Some i ->
  (reachable f)!!pc = true ->
  In pc enum.
Proof.
  intros until i. unfold enumerate.
  set (reach := reachable f).
  intros. monadInv H.
  generalize EQ0; clear EQ0. caseEq (check_reachable f reach x); intros; inv EQ0.
  exploit check_reachable_correct; eauto. intro.
  exploit nodeset_of_list_correct; eauto. intros [A [B C]].
  rewrite B in H2. destruct H2. elim (Nodeset.empty_1 H2). auto.
Qed.

Lemma enumerate_norepet:
  forall f enum,
  enumerate f = OK enum ->
  list_norepet enum.
Proof.
  intros until enum. unfold enumerate.
  set (reach := reachable f).
  intros. monadInv H.
  generalize EQ0; clear EQ0. caseEq (check_reachable f reach x); intros; inv EQ0.
  exploit nodeset_of_list_correct; eauto. intros [A [B C]]. auto.
Qed.

(** * Properties related to labels *)

(** If labels are globally unique and the Linear code [c] contains
  a subsequence [Llabel lbl :: c1], then [find_label lbl c] returns [c1].
*)

Fixpoint unique_labels (c: code) : Prop :=
  match c with
  | nil => True
  | Llabel lbl :: c => ~(In (Llabel lbl) c) /\ unique_labels c
  | i :: c => unique_labels c
  end.

Lemma find_label_unique:
  forall lbl c1 c2 c3,
  is_tail (Llabel lbl :: c1) c2 ->
  unique_labels c2 ->
  find_label lbl c2 = Some c3 ->
  c1 = c3.
Proof.
  induction c2.
  simpl; intros; discriminate.
  intros c3 TAIL UNIQ. simpl.
  generalize (is_label_correct lbl a). case (is_label lbl a); intro ISLBL.
  subst a. intro. inversion TAIL. congruence.
  elim UNIQ; intros. elim H4. apply is_tail_in with c1; auto.
  inversion TAIL. congruence. apply IHc2. auto.
  destruct a; simpl in UNIQ; tauto.
Qed.

(** Correctness of the [starts_with] test. *)

Lemma starts_with_correct:
  forall lbl c1 c2 c3 s f sp ls m,
  is_tail c1 c2 ->
  unique_labels c2 ->
  starts_with lbl c1 = true ->
  find_label lbl c2 = Some c3 ->
  plus step tge (State s f sp c1 ls m)
             E0 (State s f sp c3 ls m).
Proof.
  induction c1.
  simpl; intros; discriminate.
  simpl starts_with. destruct a; try (intros; discriminate).
  intros.
  apply plus_left with E0 (State s f sp c1 ls m) E0.
  simpl. constructor.
  destruct (peq lbl l).
  subst l. replace c3 with c1. constructor.
  apply find_label_unique with lbl c2; auto.
  apply plus_star.
  apply IHc1 with c2; auto. eapply is_tail_cons_left; eauto.
  traceEq.
Qed.

Fixpoint starts_with_count (lbl: label) (k: code) {struct k} : nat :=
  match k with
  | Llabel lbl' :: k' => if peq lbl lbl'
                         then 0
                         else 1 + starts_with_count lbl k'
  | _ => 0 (* impossible *)
  end.

Lemma starts_with_count_correct:
  forall lbl c1 c2 c3 s f sp ls m,
  is_tail c1 c2 ->
  unique_labels c2 ->
  starts_with lbl c1 = true ->
  find_label lbl c2 = Some c3 ->
  starN step tge (1 + starts_with_count lbl c1)
        (State s f sp c1 ls m) E0 (State s f sp c3 ls m).
Proof.
  induction c1.
  simpl; intros; discriminate.
  simpl starts_with. destruct a; try (intros; discriminate).
  intros.
  constructor 2 with E0 (State s f sp c1 ls m) E0; auto.
  - constructor.
  - simpl.
    destruct (peq lbl l).
    + subst l. replace c3 with c1.
      * constructor.
      * apply find_label_unique with lbl c2; auto.
    + apply IHc1 with c2; auto. eapply is_tail_cons_left; eauto.
Qed.

(** Connection between [find_label] and linearization. *)

Lemma find_label_add_branch:
  forall lbl k s,
  find_label lbl (add_branch s k) = find_label lbl k.
Proof.
  intros. unfold add_branch. destruct (starts_with s k); auto.
Qed.

Lemma find_label_lin_block:
  forall lbl k b,
  find_label lbl (linearize_block b k) = find_label lbl k.
Proof.
  intros lbl k. generalize (find_label_add_branch lbl k); intro.
  induction b; simpl; auto. destruct a; simpl; auto.
  case (starts_with s1 k); simpl; auto.
Qed.

Remark linearize_body_cons:
  forall f pc enum,
  linearize_body f (pc :: enum) =
  match f.(LTL.fn_code)!pc with
  | None => linearize_body f enum
  | Some b => Llabel pc :: linearize_block b (linearize_body f enum)
  end.
Proof.
  intros. unfold linearize_body. rewrite list_fold_right_eq.
  unfold linearize_node. destruct (LTL.fn_code f)!pc; auto.
Qed.

Lemma find_label_lin_rec:
  forall f enum pc b,
  In pc enum ->
  f.(LTL.fn_code)!pc = Some b ->
  exists k, find_label pc (linearize_body f enum) = Some (linearize_block b k).
Proof.
  induction enum; intros.
  elim H.
  rewrite linearize_body_cons.
  destruct (peq a pc).
  subst a. exists (linearize_body f enum).
  rewrite H0. simpl. rewrite peq_true. auto.
  assert (In pc enum). simpl in H. tauto.
  destruct (IHenum pc b H1 H0) as [k FIND].
  exists k. destruct (LTL.fn_code f)!a.
  simpl. rewrite peq_false. rewrite find_label_lin_block. auto. auto.
  auto.
Qed.

Lemma check_body_ok:
  forall k k', check_body k = OK k' ->
          k = k'.
Proof.
  unfold check_body; intros.
  destruct (forallb (fun i : instruction => match i with
                                          | Ljumptable _ tbl => list_norepet_dec peq tbl
                                          | _ => true
                                          end) k); congruence.
Qed.

Lemma find_label_lin:
  forall f tf pc b,
  transf_function f = OK tf ->
  f.(LTL.fn_code)!pc = Some b ->
  (reachable f)!!pc = true ->
  exists k,
  find_label pc (fn_code tf) = Some (linearize_block b k).
Proof.
  intros. monadInv H. eapply check_body_ok in EQ1. subst x0. simpl.
  rewrite find_label_add_branch. apply find_label_lin_rec.
  eapply enumerate_complete; eauto. auto.
Qed.

Lemma find_label_lin_inv:
  forall f tf pc b k,
  transf_function f = OK tf ->
  f.(LTL.fn_code)!pc = Some b ->
  (reachable f)!!pc = true ->
  find_label pc (fn_code tf) = Some k ->
  exists k', k = linearize_block b k'.
Proof.
  intros. exploit find_label_lin; eauto. intros [k' FIND].
  exists k'. congruence.
Qed.

(** Unique label property for linearized code. *)

Lemma label_in_add_branch:
  forall lbl s k,
  In (Llabel lbl) (add_branch s k) -> In (Llabel lbl) k.
Proof.
  intros until k; unfold add_branch.
  destruct (starts_with s k); simpl; intuition congruence.
Qed.

Lemma label_in_lin_block:
  forall lbl k b,
  In (Llabel lbl) (linearize_block b k) -> In (Llabel lbl) k.
Proof.
  induction b; simpl; intros. auto.
  destruct a; simpl in H; try (intuition congruence).
  apply label_in_add_branch with s; intuition congruence.
  destruct (starts_with s1 k); simpl in H.
  apply label_in_add_branch with s1; intuition congruence.
  apply label_in_add_branch with s2; intuition congruence.
Qed.

Lemma label_in_lin_rec:
  forall f lbl enum,
  In (Llabel lbl) (linearize_body f enum) -> In lbl enum.
Proof.
  induction enum.
  simpl; auto.
  rewrite linearize_body_cons. destruct (LTL.fn_code f)!a.
  simpl. intros [A|B]. left; congruence.
  right. apply IHenum. eapply label_in_lin_block; eauto.
  intro; right; auto.
Qed.

Lemma unique_labels_add_branch:
  forall lbl k,
  unique_labels k -> unique_labels (add_branch lbl k).
Proof.
  intros; unfold add_branch.
  destruct (starts_with lbl k); simpl; intuition.
Qed.

Lemma unique_labels_lin_block:
  forall k b,
  unique_labels k -> unique_labels (linearize_block b k).
Proof.
  induction b; intros; simpl. auto.
  destruct a; auto; try (apply unique_labels_add_branch; auto).
  case (starts_with s1 k); simpl; apply unique_labels_add_branch; auto.
Qed.

Lemma unique_labels_lin_rec:
  forall f enum,
  list_norepet enum ->
  unique_labels (linearize_body f enum).
Proof.
  induction enum.
  simpl; auto.
  rewrite linearize_body_cons.
  intro. destruct (LTL.fn_code f)!a.
  simpl. split. red. intro. inversion H. elim H3.
  apply label_in_lin_rec with f.
  apply label_in_lin_block with b. auto.
  apply unique_labels_lin_block. apply IHenum. inversion H; auto.
  apply IHenum. inversion H; auto.
Qed.

Lemma unique_labels_transf_function:
  forall f tf,
  transf_function f = OK tf ->
  unique_labels (fn_code tf).
Proof.
  intros. monadInv H. eapply check_body_ok in EQ1; subst x0. simpl.
  apply unique_labels_add_branch.
  apply unique_labels_lin_rec. eapply enumerate_norepet; eauto.
Qed.

(** Correctness of [add_branch]. *)

Lemma is_tail_find_label:
  forall lbl c2 c1,
  find_label lbl c1 = Some c2 -> is_tail c2 c1.
Proof.
  induction c1; simpl.
  intros; discriminate.
  case (is_label lbl a). intro. injection H; intro. subst c2.
  constructor. constructor.
  intro. constructor. auto.
Qed.

Lemma is_tail_add_branch:
  forall lbl c1 c2, is_tail (add_branch lbl c1) c2 -> is_tail c1 c2.
Proof.
  intros until c2. unfold add_branch. destruct (starts_with lbl c1).
  auto. eauto with coqlib.
Qed.

Lemma is_tail_lin_block:
  forall b c1 c2,
  is_tail (linearize_block b c1) c2 -> is_tail c1 c2.
Proof.
  induction b; simpl; intros.
  auto.
  destruct a; eauto with coqlib.
  eapply is_tail_add_branch; eauto.
  destruct (starts_with s1 c1); eapply is_tail_add_branch; eauto with coqlib.
Qed.

Lemma add_branch_correct:
  forall lbl c k s f tf sp ls m,
  transf_function f = OK tf ->
  is_tail k tf.(fn_code) ->
  find_label lbl tf.(fn_code) = Some c ->
  plus step tge (State s tf sp (add_branch lbl k) ls m)
             E0 (State s tf sp c ls m).
Proof.
  intros. unfold add_branch.
  caseEq (starts_with lbl k); intro SW.
  eapply starts_with_correct; eauto.
  eapply unique_labels_transf_function; eauto.
  apply plus_one. apply exec_Lgoto. auto.
Qed.

Definition add_branch_count (s: label) (k: code) : nat :=
  if starts_with s k then starts_with_count s k else 0.

Lemma add_branch_count_correct:
  forall lbl c k s f tf sp ls m,
  transf_function f = OK tf ->
  is_tail k tf.(fn_code) ->
  find_label lbl tf.(fn_code) = Some c ->
  starN step tge (1 + add_branch_count lbl k)
        (State s tf sp (add_branch lbl k) ls m) E0 (State s tf sp c ls m).
Proof.
  intros. unfold add_branch, add_branch_count.
  caseEq (starts_with lbl k); intro SW.
  - eapply starts_with_count_correct; eauto.
    eapply unique_labels_transf_function; eauto.
  - apply starN_one. apply exec_Lgoto. auto.
Qed.

(** * Correctness of linearization *)

(** The proof of semantic preservation is a simulation argument of the "star" kind:
<<
           st1 --------------- st2
            |                   |
           t|                  t| + or ( 0 \/ |st1'| < |st1| )
            |                   |
            v                   v
           st1'--------------- st2'
>>
  The invariant (horizontal lines above) is the [match_states]
  predicate defined below.  It captures the fact that the flow
  of data is the same in the source and linearized codes.
  Moreover, whenever the source state is at node [pc] in its
  control-flow graph, the transformed state is at a code
  sequence [c] that starts with the label [pc]. *)

Inductive match_stackframes: LTL.stackframe -> Linear.stackframe -> Prop :=
  | match_stackframe_intro:
      forall f sp bb ls tf c,
      transf_function f = OK tf ->
      (forall pc, In pc (successors_block bb) -> (reachable f)!!pc = true) ->
      is_tail (linearize_block bb c) tf.(fn_code) ->
      match_stackframes
        (LTL.Stackframe f sp ls bb)
        (Linear.Stackframe tf sp ls (linearize_block bb c)).

Definition block_count (b: bblock) rs m c : nat :=
  match b with
  | LTL.Lbranch s :: _ => 0
  | LTL.Lcond cond args pc _ :: _ =>
    match eval_condition cond (reglist rs args) m with
    | Some true => if starts_with pc c then 1 else 0
    | Some false => if starts_with pc c then 0 else 1
    | None => 1
    end
  | LTL.Ljumptable _ tbl :: _ => 0
  | _ => 1
  end.

Definition add_branch_inv (s: label) (k: code) : code :=
  if starts_with s k then k
  else match k with
       | nil => k
       | _ :: k => k
       end.

Lemma add_branch_inv_correct: forall s k,
    add_branch_inv s (add_branch s k) = k.
Proof.
  unfold add_branch, add_branch_inv; intros.
  destruct (starts_with s k) eqn:E; simpl; auto.
  rewrite E. reflexivity.
Qed.

Fixpoint linearize_block_inv (res:code) (b: LTL.bblock) : code :=
  match res, b with
  | nil, _ => nil
  | Lop op args res :: res', _ :: b' =>
      linearize_block_inv res' b' 
  | Lload chunk addr args dst :: res', _ :: b' =>
      linearize_block_inv res' b' 
  | Lgetstack sl ofs ty dst :: res', _ :: b' =>
      linearize_block_inv res' b' 
  | Lsetstack src sl ofs ty :: res', _ :: b' =>
      linearize_block_inv res' b' 
  | Lstore chunk addr args src :: res', _ :: b' =>
      linearize_block_inv res' b' 
  | Lcall sig ros :: res', _ :: b' =>
      linearize_block_inv res' b' 
  | Ltailcall sig ros :: res', _ :: b' =>
      res' 
  | Lbuiltin ef args res :: res', _ :: b' =>
      linearize_block_inv res' b' 
  | Llabel _ :: res', _ :: b' => res
  | Lgoto _ :: res', _ :: b' => res'
  | Lcond cond args _ :: res', _ :: b' =>
    match res' with
    | Lgoto _ :: res'' => res''
    | _ => res'
    end
  | Ljumptable arg tbl :: res', _ :: b' =>
    res'
  | Lreturn :: res', _ :: b' =>
    res'
  | _, _ => res
  end.

Lemma linearize_block_inv_correct: forall b k,
    linearize_block_inv (linearize_block b k) b = k.
Proof.
  induction b; intros k; simpl.
  - destruct k; simpl; auto. destruct i; auto.
  - destruct a eqn:E; simpl; auto.
    + unfold add_branch.
      destruct (starts_with s k) eqn:Es; simpl; auto.
      destruct k; simpl in *; inv Es.
      destruct i; inv H0; auto.
    + destruct starts_with; simpl.
      * unfold add_branch. destruct starts_with eqn:E2; auto.
        destruct k; auto.
        destruct i; inv E2; auto.
      * unfold add_branch. destruct starts_with eqn:E2; auto.
        destruct k; auto.
        destruct i; inv E2; auto.
Qed.

Definition numstep (s1:LTL.state) (s2:Linear.state) : nat :=
  match s1 with
  | LTL.State s f sp pc ls m =>
    match s2 with
    | Linear.State ts tf sp c ls m =>
      match c with
      | Lcond cond args pc :: _ => 1
      | Ljumptable arg tbl :: _ => 1
      | _ => 1 + add_branch_count pc (add_branch_inv pc c)
      end
    | _ => 0 (* non reachable *)
    end
  | LTL.Block s f sp bb ls m =>
    match s2 with
    | Linear.State ts tf sp c ls m =>
      block_count bb ls m (linearize_block_inv c bb)
    | _ => 0 (* non reachable *)
    end
  | LTL.Callstate s f ls m => 1
  | LTL.Returnstate s ls m => 1
  end.

Inductive match_states: LTL.state -> Linear.state -> Prop :=
  | match_states_add_branch:
      forall s f sp pc ls m tf ts c
        (STACKS: list_forall2 match_stackframes s ts)
        (TRF: transf_function f = OK tf)
        (REACH: (reachable f)!!pc = true)
        (TAIL: is_tail c tf.(fn_code)),
      match_states (LTL.State s f sp pc ls m)
                   (Linear.State ts tf sp (add_branch pc c) ls m)
  | match_states_cond_taken:
      forall s f sp pc ls m tf ts cond args c
        (STACKS: list_forall2 match_stackframes s ts)
        (TRF: transf_function f = OK tf)
        (REACH: (reachable f)!!pc = true)
        (JUMP: eval_condition cond (reglist ls args) m = Some true),
      match_states (LTL.State s f sp pc (undef_regs (destroyed_by_cond cond) ls) m)
                   (Linear.State ts tf sp (Lcond cond args pc :: c) ls m) 
  | match_states_jumptable:
      forall s f sp pc ls m tf ts arg tbl c n
        (STACKS: list_forall2 match_stackframes s ts)
        (TRF: transf_function f = OK tf)
        (REACH: (reachable f)!!pc = true)
        (ARG: ls (R arg) = Vint n)
        (TAIL: is_tail (Ljumptable arg tbl :: c) tf.(fn_code))
        (JUMP: list_nth_z tbl (Int.unsigned n) = Some pc),
      match_states (LTL.State s f sp pc (undef_regs destroyed_by_jumptable ls) m)
                   (Linear.State ts tf sp (Ljumptable arg tbl :: c) ls m) 
  | match_states_block:
      forall s f sp bb ls m tf ts c
        (STACKS: list_forall2 match_stackframes s ts)
        (TRF: transf_function f = OK tf)
        (REACH: forall pc, In pc (successors_block bb) -> (reachable f)!!pc = true)
        (TAIL: is_tail (linearize_block bb c) tf.(fn_code)),
      match_states (LTL.Block s f sp bb ls m)
                   (Linear.State ts tf sp (linearize_block bb c) ls m)
  | match_states_call:
      forall s f ls m tf ts,
      list_forall2 match_stackframes s ts ->
      transf_fundef f = OK tf ->
      match_states (LTL.Callstate s f ls m)
                   (Linear.Callstate ts tf ls m) 
  | match_states_return:
      forall s ls m ts,
      list_forall2 match_stackframes s ts ->
      match_states (LTL.Returnstate s ls m)
                   (Linear.Returnstate ts ls m).

Definition measure (S: LTL.state) : nat :=
  match S with
  | LTL.State s f sp pc ls m => 0%nat
  | LTL.Block s f sp bb ls m => 1%nat
  | _ => 0%nat
  end.

Remark match_parent_locset:
  forall s ts, list_forall2 match_stackframes s ts -> parent_locset ts = LTL.parent_locset s.
Proof.
  induction 1; simpl. auto. inv H; auto.
Qed.


Definition cube a t α τ : Prop :=
  forall a' α' b' β' τ',
    match_states a' α' ->
    ltl_same_point a a' ->
    linear_same_point α α' ->
    LTL.step ge a' t b' ->
    starN (leak_only_step step) tge (numstep a' α') α' τ' β' ->
    τ = τ' /\ numstep a α = numstep a' α'.

Lemma starts_with_head: forall s k,
    starts_with s k = true ->
    match k with
    | Llabel s :: _ => True
    | _ => False
    end.
Proof.
  induction k; simpl; try congruence.
  destruct a; try congruence.
  auto.
Qed.

Lemma add_branch_head: forall s k,
    match add_branch s k with
    | Llabel s :: _ => True
    | Lgoto s :: _ => True
    | _ => False
    end.
Proof.
  intros s k.
  unfold add_branch.
  destruct (starts_with s k) eqn:E; auto.
  apply starts_with_head in E.
  destruct k; auto.
  destruct i; auto.
Qed.


Ltac flatten :=
  match goal with
  | [ |- context[match ?x with | _ => _ end ] ] =>
    let E := fresh "E" in destruct x eqn:E
  end.


Lemma add_branch_eq_same_count: forall pc c1 c2,
    add_branch pc c1 = add_branch pc c2 ->
    add_branch_count pc c1 = add_branch_count pc c2.
Proof.
  intros pc c1 c2.
  unfold add_branch, add_branch_count.
  destruct (starts_with pc c1) eqn:E1;
  destruct (starts_with pc c2) eqn:E2; intros; subst; simpl in *; congruence.
Qed.
Hint Resolve add_branch_eq_same_count.

Lemma negate_condition_eq_False: forall cond,
    negate_condition cond <> cond.
Proof.
  destruct cond; simpl; try congruence;
    destruct c; simpl; try congruence.
Qed.

Lemma Linear_deterministic : forall p,
  Determinism.sem_deterministic (leak_only_semantics (Linear.semantics p)).
Proof.
  intros p.
  apply Determinism.leak_only_sem_deterministic.
  eapply Linear.semantics_determinate.
Qed.

Lemma Linear_starN_deterministic: forall {k s1 t s2},
    starN (leak_only_step Linear.step) tge k s1 t s2 ->
    forall {t' s2'},
      starN (leak_only_step Linear.step) tge k s1 t' s2' -> t = t' /\ s2 = s2'.
Proof.
  intros.
  eapply starN_deterministic_starN with (1:=(Linear_deterministic tprog));
    simpl; eauto.
Qed.

Lemma numstep_state_state: forall s f sp pc rs m ts tf c,
    match_states (LTL.State s f sp pc rs m)
                 (State ts tf sp (add_branch pc c) rs m) ->
    numstep (LTL.State s f sp pc rs m) (State ts tf sp (add_branch pc c) rs m) =
    (1 + add_branch_count pc c)%nat.
Proof.
  intros; simpl.
  inv H; simpl.
  - rewrite add_branch_inv_correct.
    unfold add_branch.
    destruct starts_with; auto.
    destruct c0; auto.
    destruct i; auto.
    + unfold add_branch_count.
      unfold add_branch in H9.
      simpl in *.
      destruct (starts_with pc c); inv H9; reflexivity.
    + unfold add_branch_count.
      unfold add_branch in H9.
      simpl in *.
      destruct (starts_with pc c); inv H9; reflexivity.
  - unfold add_branch in *.
    destruct (starts_with pc c); inv H9.
    unfold add_branch_count; simpl.
    reflexivity.
  - unfold add_branch in *.
    destruct (starts_with pc c); inv H9.
    unfold add_branch_count; simpl.
    reflexivity.
Qed.

Lemma numstep_block_state: forall sp bb ls m s f ts tf c,
    match_states
      (LTL.Block s f sp bb ls m)
      (Linear.State ts tf sp (linearize_block bb c) ls m) ->
    numstep
      (LTL.Block s f sp bb ls m)
      (Linear.State ts tf sp (linearize_block bb c) ls m) =
    block_count bb ls m c.
Proof.
  intros.
  inv H; simpl.
  rewrite linearize_block_inv_correct.
  destruct bb; simpl; auto.
  destruct i; simpl; auto.
  destruct eval_condition; auto.
  simpl in H9.
  do 2 destruct starts_with; auto;
    try (inv H9; eelim negate_condition_eq_False; eauto).
Qed.

Lemma helper : forall (A B:Prop),
    B -> (B -> A) -> A /\ B.
Proof.
  intuition.
Qed.

Lemma transf_function_check_body_ok:
  forall f tf,
    transf_function f = OK tf ->
    forallb (fun i => match i with Ljumptable _ tbl => list_norepet_dec peq tbl | _ => true end) (fn_code tf) = true.
Proof.
  intros. monadInv H. simpl.
  unfold check_body in EQ1.
  case_eq (forallb (fun i : instruction => match i with
                                        | Ljumptable _ tbl => list_norepet_dec peq tbl
                                        | _ => true
                                        end) (linearize_body f x)); intros; rewrite H in EQ1; try congruence.
  inv EQ1. unfold add_branch.
  destruct (starts_with (fn_entrypoint f) (linearize_body f x)); auto.
Qed.

Lemma is_tail_in:
  forall A (l1 l2: list A),
    is_tail l1 l2 ->
    forall x, In x l1 -> In x l2.
Proof.
  induction 1; intros; auto.
  constructor 2. auto.
Qed.

Lemma list_nth_z_norepet:
  forall A (l: list A) n1 n2 a,
    list_norepet l ->
    list_nth_z l n1 = Some a ->
    list_nth_z l n2 = Some a ->
    n1 = n2.
Proof.
  induction l; intros.
  - simpl in H0; inv H0.
  - simpl in H0; simpl in H1.
    inv H.
    destruct (zeq n1 0); destruct (zeq n2 0); try congruence; eauto.
    + inv H0. elim H4. eapply list_nth_z_in; eauto.
    + inv H1. elim H4. eapply list_nth_z_in; eauto.
    + exploit (IHl (Z.pred n1) (Z.pred n2)); eauto. omega.
Qed.

Theorem transf_step_correct:
  forall s1 t s2, LTL.step ge s1 t s2 ->
  forall s1' (MS: match_states s1 s1'),
    ((exists s2', starN Linear.step tge (numstep s1 s1') s1' t s2'
                  /\ (numstep s1 s1' > 0)%nat
                  /\ match_states s2 s2'
                  /\ (leak_only t = t -> cube s1 t s1' t))
     \/ (measure s2 < measure s1 /\ leak_erase t = E0 /\ numstep s1 s1' = 0
         /\ match_states s2 s1'
         /\ cube s1 t s1' E0)%nat)

  \/ exists s2' t', Linear.step tge s1' t' s2' /\ match_states s2 s2'  /\
                    leak_erase t = leak_erase t' /\
                    numstep s1 s1' = 1%nat /\
                    cube s1 t s1' t'. 
Proof.
  induction 1; intros; try (inv MS).

  - (* start of block, at an [add_branch] *) left.
    exploit find_label_lin; eauto. intros [k F].
    left; econstructor.
    rewrite numstep_state_state; [idtac|econstructor;eauto].
    split.
    eapply add_branch_count_correct; eauto.
    split; try omega.
    split.
    * econstructor; eauto.
      intros; eapply reachable_successors; eauto.
      eapply is_tail_find_label; eauto.
    * intros _ a' α' b' β' t' Hm Hsm1 Hsm2 Hstep Hstar.
      inv Hsm1; inv Hsm2.
      rewrite numstep_state_state; [idtac|econstructor;eauto].
      apply helper.
      { generalize (add_branch_head pc c).
        inv Hm; intuition.
        rewrite numstep_state_state; [idtac|econstructor;eauto].
        f_equal; auto.
      }
      intros Hk'.
      assert (Hstar2:starN (leak_only_step step) tge (1 + add_branch_count pc c)
                           (State s0 tf sp1 (add_branch pc c) rs2 m0) E0
                           (State s0 tf sp1 (linearize_block bb k) rs2 m0)).
      { replace E0 with (leak_only E0).
        apply leak_only_starN; auto.
        eapply add_branch_count_correct; eauto.
        reflexivity. }
      rewrite Hk' in *.
      destruct (Linear_starN_deterministic Hstar Hstar2); auto.

  - (* start of block, target of an [Lcond] *) right.
  exploit find_label_lin; eauto. intros [k F].
  do 2 econstructor; split; [|split;[|split;[|split]]].
  + eapply exec_Lcond_true; eauto.
  + econstructor 4; eauto.
    * intros; eapply reachable_successors; eauto.
    * eapply is_tail_find_label; eauto.
  + auto.
  + reflexivity.
  + (* CUBE *)
    intros a' α' β' τ' m' Hm Hsm1 Hsm2 Hstep1 Hstep2.
    inv Hsm2.
    inv Hsm1.
    inv Hm.
    * generalize (add_branch_head pc c0); rewrite H12; destruct 1.
    * inv Hstep2; inv H1; inv H2; inv H0; simpl; auto; congruence.
    
  - (* start of block, target of an [Ljumptable] *) right.
    exploit find_label_lin; eauto. intros [k F].
    do 2 econstructor; split; [|split;[|split;[|split]]].
    + eapply exec_Ljumptable; eauto.
    + econstructor 4; eauto.
      * intros; eapply reachable_successors; eauto.
      * eapply is_tail_find_label; eauto.
    + reflexivity.
    + reflexivity.
    + (* CUBE *)
      intros a' α' β' τ' m' Hm Hsm1 Hsm2 Hstep1 Hstep2.
      inv Hsm2.
      inv Hsm1.
      inv Hm.
      * generalize (add_branch_head pc c0); rewrite H12; destruct 1.
      * inv Hstep1; inv Hstep2; inv H1; inv H2; inv H0; simpl; auto; try congruence.
        split; auto. traceEq. rewrite H14 in ARG0; inv ARG0.
        replace (Int.unsigned n0) with (Int.unsigned n); auto.
        exploit transf_function_check_body_ok; eauto.
        intros X. generalize (proj1 (forallb_forall _ _) X). intros Y.
        eapply is_tail_in in TAIL0; try constructor; eauto.
        eapply Y in TAIL0. eapply list_nth_z_norepet; eauto.
        destruct (list_norepet_dec peq tbl); auto; discriminate.
          
  - (* Lop *) left.
    left; econstructor; split. simpl.
    apply starN_one. econstructor; eauto.
    instantiate (1 := v); rewrite <- H; apply eval_operation_preserved.
    exact symbols_preserved.
    split; simpl; try omega.
    split.
    * econstructor; eauto. simpl in TAIL. eapply is_tail_cons_left; eauto.
    * intros _ a' α' b' β' t' Hm Hsm1 Hsm2 Hstep Hstar.
      inv Hsm1; inv Hsm2.
      simpl in *; split; auto.
      inv Hm; inv Hstep. 
      assert (Hstar':
                starN (leak_only_step step) tge
                      (block_count (LTL.Lop op args res :: bb) rs m c)
                      (State s0 tf sp1
                             (Lop op args res :: linearize_block bb c) rs2 m0) E0
                      (State s0 tf sp1 (linearize_block bb c)
                             (Locmap.set (R res) v0
                                         (undef_regs (destroyed_by_op op) rs2)) m0)).
      { replace E0 with (leak_only E0) by auto.
        apply leak_only_starN; auto.
        apply starN_one. 
        econstructor; eauto.
        rewrite <- H13; apply eval_operation_preserved.
        exact symbols_preserved. }
      destruct (Linear_starN_deterministic Hstar Hstar'); auto.    
      
  - (* Lload *) left.
    left; econstructor; split. simpl.
    apply starN_one. econstructor.
    rewrite <- H; apply eval_addressing_preserved.
    exact symbols_preserved. eauto. eauto.
    split; simpl; try omega.
    split.
    * econstructor; eauto. simpl in TAIL. eapply is_tail_cons_left; eauto.
    * intros _ a' α' b' β' t' Hm Hsm1 Hsm2 Hstep Hstar.
      inv Hsm1; inv Hsm2.
      simpl in *; split; auto.
      inv Hstep.
      assert (Hstar':
                starN (leak_only_step step) tge 1
                      (State s0 tf sp2
                             (Lload chunk addr args dst :: linearize_block bb c)
                             ls2 m2) (Event_leak (LeakMemAddress chunk a) :: nil)
                      (State s0 tf sp2 (linearize_block bb c)
                             (Locmap.set (R dst) v0
                                         (undef_regs (destroyed_by_load chunk addr) ls2)) m2)).
      { replace (Event_leak (LeakMemAddress chunk a) :: nil)
          with (leak_only (Event_leak (LeakMemAddress chunk a) :: nil)) by auto.
        apply leak_only_starN; auto.
        apply starN_one.
        econstructor.
        rewrite <- H15; apply eval_addressing_preserved.
        exact symbols_preserved. eauto. eauto. }
      inv Hm.
      destruct (Linear_starN_deterministic Hstar Hstar'); auto.    

  - (* Lgetstack *) left.
    left; econstructor; split. simpl.
    apply starN_one. econstructor; eauto.
    split; simpl; try omega.
    split.
    * econstructor; eauto. simpl in TAIL. eapply is_tail_cons_left; eauto.
    * intros _ a' α' b' β' t' Hm Hsm1 Hsm2 Hstep Hstar.
      inv Hsm1; inv Hsm2.
      simpl in *; split; auto.
      assert (Hstar':
        starN (leak_only_step step) tge 1
              (State s0 tf sp1
                     (Lgetstack sl ofs ty dst :: linearize_block bb c)
                     rs2 m0) E0
              (State s0 tf sp1 (linearize_block bb c)
                     (Locmap.set (R dst) (rs2 (S sl ofs ty))
                                 (undef_regs (destroyed_by_getstack sl) rs2)) m0)).
      { replace E0 with (leak_only E0) by auto.
        apply leak_only_starN; auto.
        apply starN_one.
        econstructor; auto. }
      destruct (Linear_starN_deterministic Hstar Hstar'); auto.    

  - (* Lsetstack *) left.
    left; econstructor; split. simpl.
    apply starN_one. econstructor; eauto.
    split; simpl; try omega.
    split.
    * econstructor; eauto. simpl in TAIL. eapply is_tail_cons_left; eauto.
    * intros _ a' α' b' β' t' Hm Hsm1 Hsm2 Hstep Hstar.
      inv Hsm1; inv Hsm2.
      simpl in *; split; auto.
      assert (Hstar':
      starN (leak_only_step step) tge 1
            (State s0 tf sp1
                   (Lsetstack src sl ofs ty :: linearize_block bb c) rs2 m0)
            E0
            (State s0 tf sp1 (linearize_block bb c)
                    (Locmap.set (S sl ofs ty) (rs2 (R src))
                                (undef_regs (destroyed_by_setstack ty) rs2)) m0)).
      { replace E0 with (leak_only E0) by auto.
        apply leak_only_starN; auto.
        apply starN_one. econstructor; eauto. }
      destruct (Linear_starN_deterministic Hstar Hstar'); auto.    
      
  - (* Lstore *) left.
    left; econstructor; split. simpl.
    apply starN_one. econstructor.
    rewrite <- H; apply eval_addressing_preserved.
    exact symbols_preserved. eauto. eauto.
    split; simpl; try omega.
    split.
    * econstructor; eauto. simpl in TAIL. eapply is_tail_cons_left; eauto.
    * intros _ a' α' b' β' t' Hm Hsm1 Hsm2 Hstep Hstar.
      inv Hsm1; inv Hsm2.
      simpl in *; split; auto.
      inv Hstep; inv Hm.
      assert (Hstar':
         starN (leak_only_step step) tge 1
               (State s0 tf sp1 (Lstore chunk addr args src :: linearize_block bb c)
                      rs2 m0) (Event_leak (LeakMemAddress chunk a) :: nil)
               (State s0 tf sp1 (linearize_block bb c)
                      (undef_regs (destroyed_by_store chunk addr) rs2) m'0)).
      { replace (Event_leak (LeakMemAddress chunk a) :: nil)
          with (leak_only (Event_leak (LeakMemAddress chunk a) :: nil)) by auto.
        apply leak_only_starN; auto.
        apply starN_one. econstructor; eauto.
        rewrite <- H15; apply eval_addressing_preserved.
        exact symbols_preserved. }
      destruct (Linear_starN_deterministic Hstar Hstar'); auto.    
            
  - (* Lcall *) left.
    exploit find_function_translated; eauto. intros [tfd [A B]].
    left; econstructor; split. simpl.
    apply starN_one. econstructor; eauto.
    symmetry; eapply sig_preserved; eauto.
    destruct ros; auto.
    unfold Fu.block_of_symbol; rewrite symbols_preserved; reflexivity.
    split; simpl; try omega.
    split.
    * econstructor; eauto. constructor; auto. econstructor; eauto. simpl in TAIL. eapply is_tail_cons_left; eauto.
    * intros _ a' α' b' β' t' Hm Hsm1 Hsm2 Hstep Hstar.
      inv Hsm1; inv Hsm2.
      simpl in *; split; auto.
      inv Hm; inv Hstep.
      exploit find_function_translated; eauto. intros [tfd' [A' B']].
      assert (Hstar': exists X,
   starN (leak_only_step step) tge 1                      
         (State s0 tf sp1 (Lcall (LTL.funsig fd) ros :: linearize_block bb c) rs2 m0)
         (Event_leak
            (LeakCall
               match ros with
               | inl r => Fu.pointer_block_of_val (rs2 (R r))
               | inr id => Fu.block_of_symbol tge id
               end) :: nil) X).
      { inv Hstar. inv H2. inv H1. inv H0.
        econstructor.
        eapply leak_only_starN2; auto.
        apply starN_one. econstructor; eauto. }
      destruct Hstar' as (X & Hstar').
      destruct (Linear_starN_deterministic Hstar Hstar'); auto.
      subst.
      rewrite H15.
      destruct ros; auto.
      unfold Fu.block_of_symbol; rewrite symbols_preserved; reflexivity.

  - (* Ltailcall *) left.
    assert (forall i, Fu.block_of_symbol ge i = Fu.block_of_symbol tge i) as block_preserved.
    { intros i; unfold Fu.block_of_symbol; rewrite symbols_preserved; reflexivity. }
    exploit find_function_translated; eauto. intros [tfd [A B]].
    left; econstructor; split. simpl.
    apply starN_one. econstructor; eauto.
    rewrite (match_parent_locset _ _ STACKS). eauto.
    symmetry; eapply sig_preserved; eauto.
    rewrite (stacksize_preserved _ _ TRF); eauto.
    rewrite (match_parent_locset _ _ STACKS).
    destruct ros; auto.
    rewrite block_preserved; reflexivity.
    rewrite (match_parent_locset _ _ STACKS).
    split; simpl; try omega.
    split.
    * econstructor; eauto.
    * intros _ a' α' b' β' t' Hm Hsm1 Hsm2 Hstep Hstar.
      inv Hsm1; inv Hsm2.
      simpl in *; split; auto.
      inv Hm.
      inv Hstep.
      assert (Hstar': exists X,
                 starN (leak_only_step step) tge 1
                       (State s0 tf (Vptr sp0 Ptrofs.zero) (Ltailcall (LTL.funsig fd) ros :: c) rs2 m0)
                       (Event_leak
                          (LeakCall
                             match ros with
                             | inl r => Fu.pointer_block_of_val (return_regs (parent_locset s0) rs2 (R r))
                             | inr id => Fu.block_of_symbol tge id
                             end) :: nil) X).
      { inv Hstar. inv H2. inv H1. inv H0. inv H. 
        econstructor.
        eapply leak_only_starN2; auto.
        apply starN_one. econstructor; eauto. }
      destruct Hstar' as (X & Hstar').
      destruct (Linear_starN_deterministic Hstar Hstar'); auto.    
      subst.
      destruct ros; auto.
      rewrite H17.
      rewrite (match_parent_locset _ _ STACKS0).
      reflexivity.
      rewrite block_preserved; reflexivity.

  - (* Lbuiltin *) left.
    left; econstructor; split. simpl.
    apply starN_one. eapply exec_Lbuiltin; eauto.
    eapply eval_builtin_args_preserved with (ge1 := ge); eauto. exact symbols_preserved.
    eapply external_call_symbols_preserved; eauto. apply senv_preserved.
    split; simpl; try omega.
    split.
    * econstructor; eauto. simpl in TAIL. eapply is_tail_cons_left; eauto.
    * intros Ht a' α' b' β' t' Hm Hsm1 Hsm2 Hstep Hstar.
      inv Hsm1; inv Hsm2.
      simpl in *; split; auto.
      inv Hstep. inv Hm.
      assert (Hstar': exists X,
      starN (leak_only_step step) tge
            1
            (State s0 tf sp1 (Lbuiltin ef args res :: linearize_block bb c) rs2 m0)
            t X).
      { econstructor.
        eapply leak_only_starN2; auto.
        apply starN_one. econstructor; eauto.
        eapply eval_builtin_args_preserved with (ge1 := ge); eauto.
        exact symbols_preserved.
        eapply external_call_symbols_preserved; eauto. apply senv_preserved. }
      destruct Hstar' as (X & Hstar').
      destruct (Linear_starN_deterministic Hstar Hstar'); auto.    

  - (* Lbranch *) left.
    assert ((reachable f)!!pc = true). apply REACH; simpl; auto.
    right; split; [|split;[|split;[|split]]].
    * simpl; omega.
    * reflexivity.
    * simpl.
      generalize (add_branch_head pc c).
      destruct (add_branch pc c); try (destruct 1; fail).
      destruct i; intuition.
    * simpl. econstructor; eauto. simpl in TAIL. eapply is_tail_add_branch; eauto.
    * intros a' α' b' β' t' Hm Hsm1 Hsm2 Hstep Hstar.
      inv Hsm1; inv Hsm2.
      inv Hm; simpl in *; split; auto.
      assert (Hstar': exists X,
                starN (leak_only_step step) tge 0
                      (State s0 tf sp1 (add_branch pc c) rs2 m0) E0 X).
      { econstructor.
        eapply leak_only_starN2; auto.
        simpl.
        constructor. }
      destruct Hstar' as (X & Hstar').
      destruct (Linear_starN_deterministic Hstar Hstar'); auto.    
      
  - (* Lcond *) 
  assert (REACH1: (reachable f)!!pc1 = true) by (apply REACH; simpl; auto).
  assert (REACH2: (reachable f)!!pc2 = true) by (apply REACH; simpl; auto).
  destruct (starts_with pc1 c) eqn:E.
  + (* branch if cond is false *)
    assert (DC: destroyed_by_cond (negate_condition cond) = destroyed_by_cond cond).
    destruct cond; reflexivity.
    destruct b.
    * (* cond is true: no branch *)
      { right; do 2 econstructor; split; [|split;[|split;[|split]]].
        - simpl. rewrite E.
          eapply exec_Lcond_false.
          + rewrite eval_negate_condition. rewrite H. auto.
          + eauto.
        - rewrite DC. econstructor; eauto. eapply is_tail_lin_block; eauto.
        - reflexivity.
        - rewrite numstep_block_state; [idtac|econstructor; eauto].          
          simpl. rewrite H.
          rewrite E; auto.
        - (* CUBE *)
          intros a' α' b' τ' m' Hm Hsm1 Hsm2 Hstep1 Hstep2.
          rewrite numstep_block_state; [idtac|econstructor; eauto].
          simpl; rewrite H, E.
          inv Hsm1.
          Opaque linearize_block.
          inv Hsm2.
          inv Hm.
          inv Hstep1.
          rewrite numstep_block_state; [idtac|econstructor; eauto].
          rewrite numstep_block_state in Hstep2; [idtac|econstructor; eauto].
          simpl in *. rewrite H15 in *.
          assert (Hs:starts_with pc1 c0=true).
          { Transparent linearize_block.
            simpl in *; rewrite E in *.
            destruct (starts_with pc1 c0); auto.
            inv H12.
            eelim negate_condition_eq_False; eauto.
          }
          rewrite E, Hs in *.
          split; auto.
          inv Hstep2. inv H1. inv H2.
          simpl in *. rewrite Hs, E in *.
          inv H0; simpl; auto.
          * rewrite eval_negate_condition in H16.
            rewrite H15 in H16.
            inv H16.
      }
    * (* cond is false: branch is taken *)
      { left.
        - right; split; [|split;[|split;[|split]]].
          + simpl; omega.
          + reflexivity.
          + rewrite numstep_block_state; [idtac|econstructor; eauto].
            simpl. rewrite H, E. reflexivity.
          + simpl linearize_block.
            rewrite E.
            rewrite <- DC. econstructor; eauto.
            rewrite eval_negate_condition. rewrite H. auto.
          + intros a' α' b' β' t' Hm Hsm1 Hsm2 Hstep Hstar.
            Opaque linearize_block.
            inv Hsm1; inv Hsm2.
            rewrite numstep_block_state in *; [idtac|econstructor; eauto].
            inv Hm.
            rewrite numstep_block_state in Hstar; [idtac|econstructor; eauto].
            simpl block_count in *; rewrite H, E.
            inv Hstep.
            rewrite H15, E in Hstar.
            inv Hstar.
            rewrite numstep_block_state; [idtac|econstructor; eauto].
            simpl.
            rewrite H15.
            split; auto.
            Transparent linearize_block.
            simpl in H12.
            rewrite E in *.
            destruct (starts_with pc1 c0); auto.
            inv H12; eelim negate_condition_eq_False; eauto. }

  + (* branch if cond is true *)
    destruct b.
    * (* cond is true: branch is taken *)
      { left.
        right; split; [|split; [|split; [|split]]].
        - simpl; omega.
        - reflexivity.
        - rewrite numstep_block_state; [idtac|econstructor;eauto].
          simpl. rewrite H, E. reflexivity.
        - simpl.
          rewrite E.
          econstructor; eauto.
        - intros a' α' b' β' t' Hm Hsm1 Hsm2 Hstep Hstar.
          Opaque linearize_block.
          inv Hsm1; inv Hsm2. inv Hm. inv Hstep.
          rewrite numstep_block_state; [idtac|econstructor;eauto].
          rewrite numstep_block_state; [idtac|econstructor;eauto].
          simpl. rewrite H, H15.
          split; auto.
          rewrite numstep_block_state in Hstar; [idtac|econstructor;eauto].
          simpl in *.
          rewrite H15, E in Hstar.
          inv Hstar; auto.
          Transparent linearize_block. }

    * (* cond is false: no branch *)
      { right; do 2 econstructor; split; [|split; [|split; [|split]]].
        - simpl. rewrite E. eapply exec_Lcond_false; eauto.
        - econstructor; eauto. eapply is_tail_lin_block; eauto.
        - reflexivity.
        - rewrite numstep_block_state; [idtac|econstructor;eauto].
          simpl. rewrite H, E. reflexivity.
        - (* CUBE *)
          intros a' α' b' τ' m' Hm Hsm1 Hsm2 Hstep1 Hstep2.
          rewrite numstep_block_state; [idtac|econstructor;eauto].
          simpl. rewrite H, E.
          Opaque linearize_block.
          inv Hsm2.
          inv Hsm1.
          inv Hm.
          inv Hstep1.
          rewrite numstep_block_state; [idtac|econstructor;eauto].
          rewrite numstep_block_state in Hstep2; [idtac|econstructor;eauto].
          Transparent linearize_block.
          assert (Hs:starts_with pc1 c0=false).
          { simpl in H12.
            rewrite E in H12.
            destruct (starts_with pc1 c0); auto.
            inv H12; eelim negate_condition_eq_False; eauto. }
          assert (Hb:block_count (LTL.Lcond cond args pc1 pc2 :: bb) rs2 m2 c=1%nat).
          { simpl.
            rewrite H15.
            rewrite E; auto. }
          rewrite Hb in Hstep2.
          inv Hstep2. inv H2. inv H1.
          simpl in H0. rewrite E in H0.
          simpl. rewrite H15. rewrite Hs.
          inv H0; simpl; auto.
          congruence. }
  - (* Ljumptable *) left.
    assert (REACH': (reachable f)!!pc = true).
    { apply REACH. simpl. eapply list_nth_z_in; eauto. }
    right; split; [|split; [|split; [|split]]].
    * simpl; omega.
    * reflexivity.
    * reflexivity.
    * econstructor; eauto.
    * intros a' α' b' β' t' Hm Hsm1 Hsm2 Hstep Hstar.
      inv Hsm1; inv Hsm2. 
      rewrite numstep_block_state; [idtac|econstructor; eauto].
      apply helper.
      + inv Hm; auto.
      + intros Hb.
      assert (Hstar': exists X,
                 starN (leak_only_step step) tge
                       O
                       (State s0 tf sp1 (Ljumptable arg tbl :: c) rs2 m0) E0 X).
          { econstructor.
            eapply leak_only_starN2; auto.
            constructor. }            
          destruct Hstar' as (X & Hstar').
          simpl in Hstar.
          destruct (Linear_starN_deterministic Hstar Hstar'); auto. 
      
  - (* Lreturn *) left.
    left; econstructor; split.
    simpl. apply starN_one. econstructor; eauto.
    rewrite (stacksize_preserved _ _ TRF). eauto.
    rewrite (match_parent_locset _ _ STACKS).
    split; simpl; try omega.
    split.
    + econstructor; eauto.
    + intros _ a' α' b' β' t' Hm Hsm1 Hsm2 Hstep Hstar.
      inv Hsm1; inv Hsm2.
      simpl in *.
      inv Hstar. inv H1. inv H2. inv H0.
      auto.

  - (* internal functions *) left.
    assert (REACH: (reachable f)!!(LTL.fn_entrypoint f) = true).
    apply reachable_entrypoint.
    monadInv H7.
    generalize EQ; intro EQ'; monadInv EQ'. simpl.
    left; econstructor; split.
    apply starN_one. eapply exec_function_internal; eauto.
    split; simpl; try omega.
    split.
    + econstructor; eauto. simpl. eapply is_tail_add_branch. constructor.
    + intros _ a' α' b' β' t' Hm Hsm1 Hsm2 Hstep Hstar.
      simpl in *.
      inv Hsm1; inv Hsm2.
      simpl in *.
      inv Hstar. inv H1.  inv H0. inv H2.
      auto.

  - (* external function *) left.
     monadInv H8. left; econstructor; split.
     apply starN_one. eapply exec_function_external; eauto.
     eapply external_call_symbols_preserved; eauto. apply senv_preserved.
     split; simpl; try omega.
     split; auto.
     + econstructor; eauto.
     + intros Ht a' α' b' β' t' Hm Hsm1 Hsm2 Hstep Hstar.
       inv Hsm1; inv Hsm2.
       inv Hm; inv Hstep.
       simpl in *.
       assert (Hstar': exists X,
                 starN (leak_only_step step) tge
                       1 (Callstate s0 (External ef) rs2 m0) t X).
      { econstructor.        
        eapply leak_only_starN2; auto.
        apply starN_one. eapply exec_function_external; eauto. 
        eapply external_call_symbols_preserved; eauto. apply senv_preserved. }
      destruct Hstar' as (X & Hstar').
      destruct (Linear_starN_deterministic Hstar Hstar'); auto. 
       
  - (* return *) left.
    inv H3. inv H1.
    left; econstructor; split.
    apply starN_one. econstructor.
    split; simpl; try omega.
    split; auto.
    + econstructor; eauto.
    + intros _ a' α' b' β' t' Hm Hsm1 Hsm2 Hstep Hstar.
      inv Hsm1; inv Hsm2.
      inv Hm; inv Hstep.
      simpl in *.
      inv H5. inv H2. inv H3. inv H0.
      assert (Hstar': exists X,
                 starN (leak_only_step step) tge
                       1 (Returnstate (Stackframe tf sp2 rs4 (linearize_block bb c) :: l') rs2
               m0) E0 X).
      { econstructor.        
        eapply leak_only_starN2; auto.
        apply starN_one. econstructor. }
      destruct Hstar' as (X & Hstar').
      destruct (Linear_starN_deterministic Hstar Hstar'); auto. 
Qed.


Theorem transf_step_correct_for_cube:
  forall s1 t s2, LTL.step ge s1 t s2 ->
  forall s1' (MS: match_states s1 s1'),
    exists s2' t',
        starN Linear.step tge (numstep s1 s1') s1' t' s2' /\ match_states s2 s2' /\
        (leak_only t' = t' -> cube s1 t s1' t'). 
Proof.
  intros s1 t s2 H s1' MS.
  exploit transf_step_correct; eauto.
  destruct 1 as [ [(s2' & Hp & Hk & Hm & Hc)|(Hm & He & Hk & Hm' & Hc)]|(s2' & t' & Hs & Hm & He & Hk & Hc)].
  - econstructor; exists t; split; [|split]; eauto.
  - exists s1'; exists E0; split; [|split]; eauto.
    + rewrite Hk; constructor.
  - subst. do 2 econstructor.
    rewrite Hk.
    split; [apply starN_one; eauto|eauto].
Qed.
  
Lemma starN_plus: forall genv state,
    forall (step:genv -> state -> trace -> state -> Prop) ge s1 t s2 k,
      starN step ge k s1 t s2 ->
      (k>0)%nat ->
      plus step ge s1 t s2.
Proof.
  intros.
  destruct k; try omega.
  inv H; eapply plus_left; eauto.
  eapply starN_star; eauto.
Qed.

Theorem transf_erased_step_correct_bis:
  forall s1 t s2, LTL.step ge s1 t s2 ->
  forall s1' (MS: match_states s1 s1'),
    ((exists s2' t', plus Linear.step tge s1' t' s2' /\
                     match_states s2 s2' /\
                     leak_erase t = leak_erase t')
   \/ (measure s2 < measure s1 /\ leak_erase t = E0 /\ match_states s2 s1')%nat).
Proof.
  intros.
  exploit transf_step_correct; eauto.
  destruct 1 as [ [(s2' & Hp & Hk & Hm & _)|(Hm & He & Hk & Hm' & _)]|(s2' & t' & Hs & HH)]; auto.
  - left; exists s2'; exists t; split; [|split]; auto.
    eapply starN_plus; eauto.
  - left; exists s2'; exists t'; intuition.
    apply plus_one; auto.
Qed.

Theorem transf_erased_step_correct:
  forall s1 t s2, leak_erased_step LTL.step ge s1 t s2  ->
  forall s1' (MS: match_states s1 s1'),
    ((exists s2', plus (leak_erased_step Linear.step) tge s1' t s2' /\
                     match_states s2 s2')
   \/ (measure s2 < measure s1 /\ t = E0 /\ match_states s2 s1')%nat).
Proof.
  intros.
  inv H.
  exploit transf_erased_step_correct_bis; eauto.
  destruct 1; auto.
  destruct H as (s2' & t' & Hp & Hm & Hl).
  left; exists s2'; split; auto.
  rewrite Hl.
  apply leak_erased_plus; auto.
Qed.

Lemma transf_initial_states_from_world:
  forall w st1, LTL.initial_state_from_world prog w st1 ->
           exists st2, Linear.initial_state_from_world tprog w st2 /\ match_states st1 st2.
Proof.
  intros. inversion H.
  exploit function_ptr_translated; eauto. intros [tf [A B]].
  exists (Callstate nil tf (Locmap.init Vundef) m0); split.
  econstructor; eauto. eapply ConstantTime.init_mem_match_from_world with (1 := TRANSF); eauto.
  intros. inv H5; constructor; auto.
  rewrite (match_program_main TRANSF).
  rewrite symbols_preserved. eauto.
  rewrite <- H3. apply sig_preserved. auto.
  econstructor.
  constructor. auto.
Qed.

Corollary transf_initial_states:
  forall st1, LTL.initial_state prog st1 ->
  exists st2, Linear.initial_state tprog st2 /\ match_states st1 st2.
Proof.
  pattern (LTL.initial_state prog), (Linear.initial_state tprog).
  apply (ConstantTime.initial_stateW (LTL_semantics_from_world prog) (linear_semantics_from_world tprog)).
    now simpl; intros a b C d e F; setoid_rewrite C; setoid_rewrite F.
  exact transf_initial_states_from_world.
Qed.

Lemma transf_initial_states_from_world_inv:
  forall w st1 st2, LTL.initial_state_from_world prog w st1 ->
               Linear.initial_state_from_world tprog w st2 ->
               exists st1', LTL.initial_state_from_world prog w st1' /\ match_states st1 st2.
Proof.
  intros. exploit transf_initial_states_from_world; eauto.
  intros [R' [A B]].
  exists st1; split; eauto.
  assert (R' = st2) by (eapply linear_initial_state_from_world_is_functional; eauto).
  subst R'; auto.
Qed.

Lemma transf_final_states:
  forall st1 st2 r,
  match_states st1 st2 -> LTL.final_state st1 r -> Linear.final_state st2 r.
Proof.
  intros. 
  inv H0. inv H. inv H5. econstructor; eauto.
Qed.

Theorem transf_program_correct:
  forward_simulation (leak_erased_semantics (LTL.semantics prog))
                     (leak_erased_semantics (Linear.semantics tprog)).
Proof.
  eapply forward_simulation_star.
  apply senv_preserved.
  eexact transf_initial_states.
  eexact transf_final_states.
  eexact transf_erased_step_correct.
Qed.

End LINEARIZATION.

Require Import Determinism.

Section CONSTANT_TIME_PRESERVATION.

  Variable prog: LTL.program.
  Variable tprog: Linear.program.
  
  Let ge := Genv.globalenv prog.
  Let tge := Genv.globalenv tprog.

  Hypothesis TRANSF: transf_program prog = OK tprog.

  Lemma MATCH:
    match_prog prog tprog.
  Proof.
    eapply transf_program_match; eauto.
  Qed.

  Lemma LTL_compatible:
    semantics_leakage_compatible (leak_only_semantics (LTL.semantics prog)).
  Proof.
    eapply ltl_semantics_leakage_compatible; eauto.
  Defined.

  Lemma Linear_compatible:
    semantics_leakage_compatible (leak_only_semantics (Linear.semantics tprog)).
  Proof.
    eapply linear_semantics_leakage_compatible.
  Defined.

  Definition match_st i s1 s2 nstep :=
    match_states s1 s2 /\ numstep s1 s2 = nstep /\ i = measure s1.
  
  Lemma counting_fsim:
    counting_fsim_properties
      (leak_only_semantics (LTL.semantics prog))
      (leak_only_semantics (Linear.semantics tprog))
      nat
      lt
      match_st
      1%nat
      LTL_compatible Linear_compatible.
  Proof.
    econstructor; unfold match_st.
    - eapply lt_wf.
    - simpl. intros. 
      exploit (transf_initial_states_from_world _ _ MATCH); eauto.
      intros [S2' [E F]].
      do 2 econstructor; intuition eauto.
      inv E; inv H; reflexivity.
    - intros. destruct H.
      eapply transf_final_states; eauto.
    - intros. destruct H0. destruct H1 as (Hnum,H1). inv H.
      exploit transf_step_correct; eauto.
      + eapply MATCH.
      + exact H2.
      + intros [[[s2' [A [B [C _]]]] | [A [B [C [ D _]]]]] | [s2' [t' [A [B [C [D E]]]]]]].
        * exists (measure s1'). Lia.lia. exists (s2'), (leak_only t0).
          { eapply leak_only_starN; eauto. }
          exists (numstep s1' s2').
          repeat split; eauto.
        * exists (measure s1'). easy. exists s2. exists E0.
          rewrite C. eapply starN_refl.
          exists (numstep s1' s2); auto.
        * exists (measure s1'). Lia.lia. exists (s2'). exists (leak_only t').
          { rewrite D. eapply starN_one.
            econstructor; eauto.
            rewrite <- Hleak_only in C.
            rewrite leak_erase_leak_only in C.
            apply leak_eraseE; exact C. }
          exists (numstep s1' s2'); auto.
    - apply senv_preserved. exact MATCH.
  Qed.

  Lemma cube_diagram :
    constant_time_strong_cube_diagram
      (leak_only_semantics (LTL.semantics prog))
      (leak_only_semantics (semantics tprog))
      nat lt match_st 1%nat LTL_compatible Linear_compatible.
  Proof.
    intros Fsim i i' a a' α α' b b' β β' k k' t τ τ' 
           [Hm T] [Hm' T'] Hsm1 Hsm2 Hstep Hstep' Hstar Hstar'.
    inv Hstep.
    simpl in H.
    exploit transf_step_correct_for_cube; eauto.
    - eapply transf_program_match; eauto.
    - intros (s2' & t' & Hs & Hmm & Hc).
      simpl in *.
      revert Hstar. intros Hstar.
      exploit starN_leak_only_leak_only; eauto. intros.
      exploit leak_only_starN_inv; eauto.
      clear Hstar; intros Hstar.
      destruct T; destruct T'; subst.
      assert (Heq:s2'=β/\t'=τ).
      { eapply leak_only_det_starN with (L:=(Linear.semantics tprog)); eauto.
        apply Linear.semantics_determinate. }
      destruct Heq; subst.
      apply Hc with b' β'; auto.
      inv Hstep'.
      congruence.
  Qed.
  
  Theorem ct_preservation: ConstantTimePreserved LTL_compatible Linear_compatible.
  Proof.
    intro; eapply strong_cube_ct_preservation with (3:=counting_fsim); eauto.
    - apply leak_only_sem_deterministic.
      eapply LTL.semantics_determinate.
    - apply leak_only_sem_deterministic.
      eapply Linear.semantics_determinate.
    - apply cube_diagram.
  Qed.

End CONSTANT_TIME_PRESERVATION.



