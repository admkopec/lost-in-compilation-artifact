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

(** The whole compiler and its proof of semantic preservation *)

(** Libraries. *)
Require Import String.
Require Import Coqlib Errors.
Require Import AST Linking Smallstep.
(** Languages (syntax and semantics). *)
Require Ctypes Csyntax Csem Cstrategy Cexec.
Require ClightO.
Require Clight.
Require Csharpminor.
Require Cminor.
Require CminorSel.
Require RTL.
Require LTL.
Require Linear.
Require Mach.
Require Asm.
(** Translation passes. *)
Require Initializers.
Require SimplExpr.
Require Clightnorm.
Require SimplLocals.
Require Cshmgen.
Require Cminorgen.
Require Selection.
Require RTLgen.
Require Tailcall.
Require Inlining.
Require Renumber.
Require Constprop.
Require CSE.
Require Deadcode.
Require Unusedglob.
Require Allocation.
Require Tunneling.
Require Linearize.
Require CleanupLabels.
Require Debugvar.
Require Stacking.
Require Asmgen.
(** Proofs of semantic preservation. *)
Require SimplExprproof.
Require Clightnormproof.
Require SimplLocalsproof.
Require Cshmgenproof.
Require Cminorgenproof.
Require Selectionproof.
Require RTLgenproof.
Require Tailcallproof.
Require Inliningproof.
Require Renumberproof.
Require Constpropproof.
Require CSEproof.
Require Deadcodeproof.
Require Unusedglobproof.
Require Allocproof.
Require Tunnelingproof.
Require Linearizeproof.
Require CleanupLabelsproof.
Require Debugvarproof.
Require Stackingproof.
Require Asmgenproof.
Require AsmCTP.
(** Command-line flags. *)
Require Import Compopts.

(** Pretty-printers (defined in Caml). *)
Parameter print_Clight: Clight.program -> unit.
Parameter print_Cminor: Cminor.program -> unit.
Parameter print_RTL: Z -> RTL.program -> unit.
Parameter print_LTL: LTL.program -> unit.
Parameter print_Mach: Mach.program -> unit.

Local Open Scope string_scope.

(** * Composing the translation passes *)

(** We first define useful monadic composition operators,
    along with funny (but convenient) notations. *)

Definition apply_total (A B: Type) (x: res A) (f: A -> B) : res B :=
  match x with Error msg => Error msg | OK x1 => OK (f x1) end.

Definition apply_partial (A B: Type)
                         (x: res A) (f: A -> res B) : res B :=
  match x with Error msg => Error msg | OK x1 => f x1 end.

Notation "a @@@ b" :=
   (apply_partial _ _ a b) (at level 50, left associativity).
Notation "a @@ b" :=
   (apply_total _ _ a b) (at level 50, left associativity).

Definition print {A: Type} (printer: A -> unit) (prog: A) : A :=
  let unused := printer prog in prog.

Definition time {A B: Type} (name: string) (f: A -> B) : A -> B := f.

Definition total_if {A: Type}
          (flag: unit -> bool) (f: A -> A) (prog: A) : A :=
  if flag tt then f prog else prog.

Definition partial_if {A: Type}
          (flag: unit -> bool) (f: A -> res A) (prog: A) : res A :=
  if flag tt then f prog else OK prog.

(** We define three translation functions for whole programs: one
  starting with a C program, one with a Cminor program, one with an
  RTL program.  The three translations produce Asm programs ready for
  pretty-printing and assembling. *)

Definition transf_rtl_program (f: RTL.program) : res Asm.program :=
   OK f
   @@ print (print_RTL 0)
   @@ total_if Compopts.optim_tailcalls (time "Tail calls" Tailcall.transf_program)
   @@ print (print_RTL 1)
  @@@ time "Inlining" Inlining.transf_program
   @@ print (print_RTL 2)
   @@ time "Renumbering" Renumber.transf_program
   @@ print (print_RTL 3)
   @@ total_if Compopts.optim_constprop (time "Constant propagation" Constprop.transf_program)
   @@ print (print_RTL 4)
   @@ total_if Compopts.optim_constprop (time "Renumbering" Renumber.transf_program)
   @@ print (print_RTL 5)
  @@@ partial_if Compopts.optim_CSE (time "CSE" CSE.transf_program)
   @@ print (print_RTL 6)
  @@@ partial_if Compopts.optim_redundancy (time "Redundancy elimination" Deadcode.transf_program)
   @@ print (print_RTL 7)
  @@@ time "Unused globals" Unusedglob.transform_program
   @@ print (print_RTL 8)
  @@@ time "Register allocation" Allocation.transf_program
   @@ print print_LTL
   @@ time "Branch tunneling" Tunneling.tunnel_program
  @@@ time "CFG linearization" Linearize.transf_program
   @@ time "Label cleanup" CleanupLabels.transf_program
  @@@ partial_if Compopts.debug (time "Debugging info for local variables" Debugvar.transf_program)
  @@@ time "Mach generation" Stacking.transf_program
   @@ print print_Mach
  @@@ time "Asm generation" Asmgen.transf_program.

Definition transf_cminor_program (p: Cminor.program) : res Asm.program :=
   OK p
   @@ print print_Cminor
  @@@ time "Instruction selection" Selection.sel_program
  @@@ time "RTL generation" RTLgen.transl_program
  @@@ transf_rtl_program.

Definition transf_clight_program (p: Clight.program) : res Asm.program :=
  OK p
   @@ print print_Clight
  @@@ time "Simplification of locals" SimplLocals.transf_program
   @@ time "Normalization of Clight" Clightnorm.transf_program   
  @@@ time "C#minor generation" Cshmgen.transl_program
  @@@ time "Cminor generation" Cminorgen.transl_program
  @@@ transf_cminor_program.

Definition transf_c_program (p: Csyntax.program) : res Asm.program :=
  OK p
  @@@ time "Clight generation" SimplExpr.transl_program
  @@@ transf_clight_program.

(** Force [Initializers] and [Cexec] to be extracted as well. *)

Definition transl_init := Initializers.transl_init.
Definition cexec_do_step := Cexec.do_step.

(** The following lemmas help reason over compositions of passes. *)

Lemma print_identity:
  forall (A: Type) (printer: A -> unit) (prog: A),
  print printer prog = prog.
Proof.
  intros; unfold print. destruct (printer prog); auto.
Qed.

Lemma compose_print_identity:
  forall (A: Type) (x: res A) (f: A -> unit),
  x @@ print f = x.
Proof.
  intros. destruct x; simpl. rewrite print_identity. auto. auto.
Qed.

(** * Relational specification of compilation *)

Definition match_if {A: Type} (flag: unit -> bool) (R: A -> A -> Prop): A -> A -> Prop :=
  if flag tt then R else eq.

Lemma total_if_match:
  forall (A: Type) (flag: unit -> bool) (f: A -> A) (rel: A -> A -> Prop) (prog: A),
  (forall p, rel p (f p)) ->
  match_if flag rel prog (total_if flag f prog).
Proof.
  intros. unfold match_if, total_if. destruct (flag tt); auto.
Qed.

Lemma partial_if_match:
  forall (A: Type) (flag: unit -> bool) (f: A -> res A) (rel: A -> A -> Prop) (prog tprog: A),
  (forall p tp, f p = OK tp -> rel p tp) ->
  partial_if flag f prog = OK tprog ->
  match_if flag rel prog tprog.
Proof.
  intros. unfold match_if, partial_if in *. destruct (flag tt). auto. congruence.
Qed.

Instance TransfIfLink {A: Type} {LA: Linker A}
                      (flag: unit -> bool) (transf: A -> A -> Prop) (TL: TransfLink transf)
                      : TransfLink (match_if flag transf).
Proof.
  unfold match_if. destruct (flag tt).
- auto.
- red; intros. subst tp1 tp2. exists p; auto.
Qed.

(** This is the list of compilation passes of CompCert in relational style.
  Each pass is characterized by a [match_prog] relation between its
  input code and its output code.  The [mkpass] and [:::] combinators,
  defined in module [Linking], ensure that the passes are composable
  (the output language of a pass is the input language of the next pass)
  and that they commute with linking (property [TransfLink], inferred
  by the type class mechanism of Coq). *)

Local Open Scope linking_scope.

Definition CompCert's_passes :=
      mkpass SimplExprproof.match_prog
  ::: mkpass SimplLocalsproof.match_prog
  ::: mkpass Clightnormproof.match_prog
  ::: mkpass Cshmgenproof.match_prog
  ::: mkpass Cminorgenproof.match_prog
  ::: mkpass Selectionproof.match_prog
  ::: mkpass RTLgenproof.match_prog
  ::: mkpass (match_if Compopts.optim_tailcalls Tailcallproof.match_prog)
  ::: mkpass Inliningproof.match_prog
  ::: mkpass Renumberproof.match_prog
  ::: mkpass (match_if Compopts.optim_constprop Constpropproof.match_prog)
  ::: mkpass (match_if Compopts.optim_constprop Renumberproof.match_prog)
  ::: mkpass (match_if Compopts.optim_CSE CSEproof.match_prog)
  ::: mkpass (match_if Compopts.optim_redundancy Deadcodeproof.match_prog)
  ::: mkpass Unusedglobproof.match_prog
  ::: mkpass Allocproof.match_prog
  ::: mkpass Tunnelingproof.match_prog
  ::: mkpass Linearizeproof.match_prog
  ::: mkpass CleanupLabelsproof.match_prog
  ::: mkpass (match_if Compopts.debug Debugvarproof.match_prog)
  ::: mkpass Stackingproof.match_prog
  ::: mkpass Asmgenproof.match_prog
  ::: pass_nil _.

(** Composing the [match_prog] relations above, we obtain the relation
  between CompCert C sources and Asm code that characterize CompCert's
  compilation. *)

Definition match_prog: Csyntax.program -> Asm.program -> Prop :=
  pass_match (compose_passes CompCert's_passes).

(** The [transf_c_program] function, when successful, produces
  assembly code that is in the [match_prog] relation with the source C program. *)

Theorem transf_c_program_match:
  forall p tp,
  transf_c_program p = OK tp ->
  match_prog p tp.
Proof.
  intros p tp T.
  unfold transf_c_program, time in T. simpl in T.
  destruct (SimplExpr.transl_program p) as [p1|e] eqn:P1; simpl in T; try discriminate.
  unfold transf_clight_program, time in T. rewrite ! compose_print_identity in T. simpl in T.
  destruct (SimplLocals.transf_program p1) as [p2|e] eqn:P2; simpl in T; try discriminate.
  destruct (Cshmgen.transl_program (Clightnorm.transf_program p2)) as [p3|e] eqn:P3; simpl in T; try discriminate.
  destruct (Cminorgen.transl_program p3) as [p4|e] eqn:P4; simpl in T; try discriminate.
  unfold transf_cminor_program, time in T. rewrite ! compose_print_identity in T. simpl in T.
  destruct (Selection.sel_program p4) as [p5|e] eqn:P5; simpl in T; try discriminate.
  destruct (RTLgen.transl_program p5) as [p6|e] eqn:P6; simpl in T; try discriminate.
  unfold transf_rtl_program, time in T. rewrite ! compose_print_identity in T. simpl in T.
  set (p7 := total_if optim_tailcalls Tailcall.transf_program p6) in *.
  destruct (Inlining.transf_program p7) as [p8|e] eqn:P8; simpl in T; try discriminate.
  set (p9 := Renumber.transf_program p8) in *.
  set (p10 := total_if optim_constprop Constprop.transf_program p9) in *.
  set (p11 := total_if optim_constprop Renumber.transf_program p10) in *.
  destruct (partial_if optim_CSE CSE.transf_program p11) as [p12|e] eqn:P12; simpl in T; try discriminate.
  destruct (partial_if optim_redundancy Deadcode.transf_program p12) as [p13|e] eqn:P13; simpl in T; try discriminate.
  destruct (Unusedglob.transform_program p13) as [p14|e] eqn:P14; simpl in T; try discriminate.
  destruct (Allocation.transf_program p14) as [p15|e] eqn:P15; simpl in T; try discriminate.
  set (p16 := Tunneling.tunnel_program p15) in *.
  destruct (Linearize.transf_program p16) as [p17|e] eqn:P17; simpl in T; try discriminate.
  set (p18 := CleanupLabels.transf_program p17) in *.
  destruct (partial_if debug Debugvar.transf_program p18) as [p19|e] eqn:P19; simpl in T; try discriminate.
  destruct (Stacking.transf_program p19) as [p20|e] eqn:P20; simpl in T; try discriminate.
  unfold match_prog; simpl.
  exists p1; split. apply SimplExprproof.transf_program_match; auto.
  exists p2; split. apply SimplLocalsproof.match_transf_program; auto.
  eexists; split. apply Clightnormproof.match_transf_program; auto.
  exists p3; split. apply Cshmgenproof.transf_program_match; auto.
  exists p4; split. apply Cminorgenproof.transf_program_match; auto.
  exists p5; split. apply Selectionproof.transf_program_match; auto.
  exists p6; split. apply RTLgenproof.transf_program_match; auto.
  exists p7; split. apply total_if_match. apply Tailcallproof.transf_program_match.
  exists p8; split. apply Inliningproof.transf_program_match; auto.
  exists p9; split. apply Renumberproof.transf_program_match; auto.
  exists p10; split. apply total_if_match. apply Constpropproof.transf_program_match.
  exists p11; split. apply total_if_match. apply Renumberproof.transf_program_match.
  exists p12; split. eapply partial_if_match; eauto. apply CSEproof.transf_program_match.
  exists p13; split. eapply partial_if_match; eauto. apply Deadcodeproof.transf_program_match.
  exists p14; split. apply Unusedglobproof.transf_program_match; auto.
  exists p15; split. apply Allocproof.transf_program_match; auto.
  exists p16; split. apply Tunnelingproof.transf_program_match.
  exists p17; split. apply Linearizeproof.transf_program_match; auto.
  exists p18; split. apply CleanupLabelsproof.transf_program_match; auto.
  exists p19; split. eapply partial_if_match; eauto. apply Debugvarproof.transf_program_match.
  exists p20; split. apply Stackingproof.transf_program_match; auto.
  exists tp; split. apply Asmgenproof.transf_program_match; auto.
  reflexivity.
Qed.

(** * Semantic preservation *)

(** We now prove that the whole CompCert compiler (as characterized by the
  [match_prog] relation) preserves semantics by constructing
  the following simulations:
- Forward simulations from [Cstrategy] to [Asm]
  (composition of the forward simulations for each pass).
- Backward simulations for the same languages
  (derived from the forward simulation, using receptiveness of the source
  language and determinacy of [Asm]).
- Backward simulation from [Csem] to [Asm]
  (composition of two backward simulations).
*)

Remark forward_simulation_identity:
  forall sem, forward_simulation sem sem.
Proof.
  intros. apply forward_simulation_step with (fun s1 s2 => s2 = s1); intros.
- auto.
- exists s1; auto.
- subst s2; auto.
- subst s2. exists s1'; auto.
Qed.

Lemma match_if_simulation:
  forall (A: Type) (sem: A -> semantics) (flag: unit -> bool) (transf: A -> A -> Prop) (prog tprog: A),
  match_if flag transf prog tprog ->
  (forall p tp, transf p tp -> forward_simulation (sem p) (sem tp)) ->
  forward_simulation (sem prog) (sem tprog).
Proof.
  intros. unfold match_if in *. destruct (flag tt). eauto. subst. apply forward_simulation_identity.
Qed.

Theorem cstrategy_semantic_preservation:
  forall p tp,
  match_prog p tp ->
  forward_simulation (leak_erased_semantics (Cstrategy.semantics p)) (leak_erased_semantics (Asm.semantics tp))
  /\ backward_simulation (atomic (leak_erased_semantics (Cstrategy.semantics p))) (leak_erased_semantics (Asm.semantics tp)).
Proof.
  intros p tp M. unfold match_prog, pass_match in M; simpl in M.
Ltac DestructM :=
  match goal with
    [ H: exists p, _ /\ _ |- _ ] =>
      let p := fresh "p" in let M := fresh "M" in let MM := fresh "MM" in
      destruct H as (p & M & MM); clear H
  end.
  repeat DestructM. subst tp.
  assert (F: forward_simulation (leak_erased_semantics (Cstrategy.semantics p)) (leak_erased_semantics (Asm.semantics p22))).
  {
  eapply compose_forward_simulations.
    eapply SimplExprproof.transl_program_correct; eassumption.
  eapply compose_forward_simulations.
    eapply SimplLocalsproof.transf_program_correct; eassumption.
  eapply compose_forward_simulations.
    eapply Clightnormproof.transf_program_correct; eassumption.
  eapply compose_forward_simulations.
    eapply Cshmgenproof.transl_program_correct; eassumption.
  eapply compose_forward_simulations.
    eapply Cminorgenproof.transl_program_correct; eassumption.
  eapply compose_forward_simulations.
    eapply Selectionproof.transf_program_correct; eassumption.
  eapply compose_forward_simulations.
    eapply RTLgenproof.transf_program_correct; eassumption.
  eapply compose_forward_simulations.
    eapply match_if_simulation with (sem := fun p => leak_erased_semantics (RTL.semantics p)). eapply M6. exact Tailcallproof.transf_program_correct.
  eapply compose_forward_simulations.
    eapply Inliningproof.transf_program_correct; eassumption.
  eapply compose_forward_simulations. eapply Renumberproof.transf_program_correct; eassumption.
  eapply compose_forward_simulations.
    eapply match_if_simulation with (sem := (fun p => leak_erased_semantics (RTL.semantics p))). eassumption. exact Constpropproof.transf_program_correct.
  eapply compose_forward_simulations.
    eapply match_if_simulation with (sem := (fun p => leak_erased_semantics (RTL.semantics p))). eassumption. exact Renumberproof.transf_program_correct.
  eapply compose_forward_simulations.
    eapply match_if_simulation with (sem := (fun p => leak_erased_semantics (RTL.semantics p))). eassumption. exact CSEproof.transf_program_correct.
  eapply compose_forward_simulations.
    eapply match_if_simulation with (sem := (fun p => leak_erased_semantics (RTL.semantics p))). eassumption. exact Deadcodeproof.transf_program_correct; eassumption.
  eapply compose_forward_simulations.
    eapply Unusedglobproof.transf_program_correct; eassumption.
  eapply compose_forward_simulations.
    eapply Allocproof.transf_program_correct; eassumption.
  eapply compose_forward_simulations.
    eapply Tunnelingproof.transf_program_correct; eassumption.
  eapply compose_forward_simulations.
    eapply Linearizeproof.transf_program_correct; eassumption.
  eapply compose_forward_simulations.
    eapply CleanupLabelsproof.transf_program_correct; eassumption.
  eapply compose_forward_simulations.
    eapply match_if_simulation with (sem := (fun p => leak_erased_semantics (Linear.semantics p))). eassumption. exact Debugvarproof.transf_program_correct.
  eapply compose_forward_simulations.
    eapply Stackingproof.transf_program_correct with (return_address_offset := Asmgenproof0.return_address_offset).
    exact Asmgenproof.return_address_exists.
    eassumption.
  eapply Asmgenproof.transf_program_correct; eassumption.
  }
  split. auto.
  apply forward_to_backward_simulation.
  apply factor_forward_simulation. auto. eapply sd_traces. eapply (leak_erased_determinate (Asm.semantics_determinate _)).
  apply atomic_receptive. apply Cstrategy.leak_erased_semantics_strongly_receptive.
  apply (leak_erased_determinate (Asm.semantics_determinate _)).
Qed.

Theorem c_semantic_preservation:
  forall p tp,
  match_prog p tp ->
  backward_simulation (leak_erased_semantics (Csem.semantics p)) (leak_erased_semantics (Asm.semantics tp)).
Proof.
  intros.
  apply compose_backward_simulation with (atomic (leak_erased_semantics (Cstrategy.semantics p))).
  eapply sd_traces; eapply (leak_erased_determinate (Asm.semantics_determinate _)).
  apply factor_backward_simulation.
  apply bsim_to_leak_erased_bsim.
  apply Cstrategy.strategy_simulation.
  apply single_events_leak_erased.
  apply Csem.semantics_single_events.
  apply leak_erased_semantics_well_behaved_traces.
  eapply ssr_well_behaved; eapply Cstrategy.semantics_strongly_receptive.
  exact (proj2 (cstrategy_semantic_preservation _ _ H)).
Qed.

(** * Correctness of the CompCert compiler *)

(** Combining the results above, we obtain semantic preservation for two
  usage scenarios of CompCert: compilation of a single monolithic program,
  and separate compilation of multiple source files followed by linking.

  In the monolithic case, we have a whole C program [p] that is
  compiled in one run of CompCert to a whole Asm program [tp].
  Then, [tp] preserves the semantics of [p], in the sense that there
  exists a backward simulation of the dynamic semantics of [p]
  by the dynamic semantics of [tp]. *)

Theorem transf_c_program_correct:
  forall p tp,
  transf_c_program p = OK tp ->
  backward_simulation (leak_erased_semantics (Csem.semantics p)) (leak_erased_semantics (Asm.semantics tp)).
Proof.
  intros. apply c_semantic_preservation. apply transf_c_program_match; auto.
Qed.

(** Here is the separate compilation case.  Consider a nonempty list [c_units]
  of C source files (compilation units), [C1 ,,, Cn].  Assume that every
  C compilation unit [Ci] is successfully compiled by CompCert, obtaining
  an Asm compilation unit [Ai].  Let [asm_unit] be the nonempty list
  [A1 ... An].  Further assume that the C units [C1 ... Cn] can be linked
  together to produce a whole C program [c_program].  Then, the generated
  Asm units can be linked together, producing a whole Asm program
  [asm_program].  Moreover, [asm_program] preserves the semantics of
  [c_program], in the sense that there exists a backward simulation of
  the dynamic semantics of [asm_program] by the dynamic semantics of [c_program].
*)

Theorem separate_transf_c_program_correct:
  forall c_units asm_units c_program,
  nlist_forall2 (fun cu tcu => transf_c_program cu = OK tcu) c_units asm_units ->
  link_list c_units = Some c_program ->
  exists asm_program,
      link_list asm_units = Some asm_program
   /\ backward_simulation (leak_erased_semantics (Csem.semantics c_program)) (leak_erased_semantics (Asm.semantics asm_program)).
Proof.
  intros.
  assert (nlist_forall2 match_prog c_units asm_units).
  { eapply nlist_forall2_imply. eauto. simpl; intros. apply transf_c_program_match; auto. }
  assert (exists asm_program, link_list asm_units = Some asm_program /\ match_prog c_program asm_program).
  { eapply link_list_compose_passes; eauto. }
  destruct H2 as (asm_program & P & Q).
  exists asm_program; split; auto. apply c_semantic_preservation; auto.
Qed.

Require Import ConstantTime Determinism.

Section CONSTANT_TIME_PRESERVATION.

  Definition transf_rtl_program' (f: RTL.program) : res Asm.program :=
    OK f
       @@ print (print_RTL 0)
       @@ total_if Compopts.optim_tailcalls (time "Tail calls" Tailcall.transf_program)
       @@ print (print_RTL 1)
       @@@ time "Inlining" Inlining.transf_program
       @@ print (print_RTL 2)
       @@ time "Renumbering" Renumber.transf_program
       @@ print (print_RTL 3)
       @@ total_if Compopts.optim_constprop (time "Constant propagation" Constprop.transf_program)
       @@ print (print_RTL 4)
       @@ total_if Compopts.optim_constprop (time "Renumbering" Renumber.transf_program)
       @@ print (print_RTL 5)
       @@@ partial_if Compopts.optim_CSE (time "CSE" CSE.transf_program)
       @@ print (print_RTL 6)
       @@@ partial_if Compopts.optim_redundancy (time "Redundancy elimination" Deadcode.transf_program)
       @@ print (print_RTL 8)
       @@@ time "Register allocation" Allocation.transf_program
       @@ print print_LTL
       @@ time "Branch tunneling" Tunneling.tunnel_program
       @@@ time "CFG linearization" Linearize.transf_program
       @@ time "Label cleanup" CleanupLabels.transf_program
       @@@ partial_if Compopts.debug (time "Debugging info for local variables" Debugvar.transf_program)
       @@@ time "Mach generation" Stacking.transf_program
       @@ print print_Mach
       @@@ time "Asm generation" Asmgen.transf_program.

  Definition transf_cminor_program' (p: Cminor.program) : res Asm.program :=
    OK p
       @@ print print_Cminor
       @@@ time "Instruction selection" Selection.sel_program
       @@@ time "RTL generation" RTLgen.transl_program
       @@@ transf_rtl_program'.

  Definition transf_clight_program' (p: Clight.program) : res Asm.program :=
    OK p
       @@ print print_Clight
       @@@ time "C#minor generation" Cshmgen.transl_program
       @@@ time "Cminor generation" Cminorgen.transl_program
       @@@ transf_cminor_program'.

  Definition transf_c_program' (p: Csyntax.program) : res Asm.program :=
    OK p
       @@@ time "Clight generation" SimplExpr.transl_program
       @@@ time "Simplification of locals" SimplLocals.transf_program
       @@@ transf_clight_program'.

  Definition passes_after_Clight :=
    mkpass Cshmgenproof.match_prog
    ::: mkpass Cminorgenproof.match_prog
    ::: mkpass Selectionproof.match_prog
    ::: mkpass RTLgenproof.match_prog
    ::: mkpass (match_if Compopts.optim_tailcalls Tailcallproof.match_prog)
    ::: mkpass Inliningproof.match_prog
    ::: mkpass Renumberproof.match_prog
    ::: mkpass (match_if Compopts.optim_constprop Constpropproof.match_prog)
    ::: mkpass (match_if Compopts.optim_constprop Renumberproof.match_prog)
    ::: mkpass (match_if Compopts.optim_CSE CSEproof.match_prog)
    ::: mkpass (match_if Compopts.optim_redundancy Deadcodeproof.match_prog)
    (* We remove unusedglob as it modifies the globals and is difficult to prove *)
    (* ::: mkpass Unusedglobproof.match_prog *)
    ::: mkpass Allocproof.match_prog
    ::: mkpass Tunnelingproof.match_prog
    ::: mkpass Linearizeproof.match_prog
    ::: mkpass CleanupLabelsproof.match_prog
    ::: mkpass (match_if Compopts.debug Debugvarproof.match_prog)
    ::: mkpass Stackingproof.match_prog
    ::: mkpass Asmgenproof.match_prog
    ::: pass_nil _.

  Definition match_prog2: Clight.program -> Asm.program -> Prop :=
    pass_match (compose_passes passes_after_Clight).

  Theorem transf_clight_program_match:
    forall p tp,
      transf_clight_program' p = OK tp ->
      match_prog2 p tp.
  Proof.
    intros p tp T.
    unfold transf_clight_program', time in T. simpl in T.
    replace (Cshmgen.transl_program (print print_Clight p) @@@ Cminorgen.transl_program @@@ transf_cminor_program') with (OK p @@ print print_Clight @@@ Cshmgen.transl_program @@@ Cminorgen.transl_program @@@ transf_cminor_program') in T by reflexivity.
    rewrite ! compose_print_identity in T. simpl in T.
    destruct (Cshmgen.transl_program p) as [p3|e] eqn:P3; simpl in T; try discriminate.
    destruct (Cminorgen.transl_program p3) as [p4|e] eqn:P4; simpl in T; try discriminate.
    unfold transf_cminor_program', time in T. rewrite ! compose_print_identity in T. simpl in T.
    destruct (Selection.sel_program p4) as [p5|e] eqn:P5; simpl in T; try discriminate.
    destruct (RTLgen.transl_program p5) as [p6|e] eqn:P6; simpl in T; try discriminate.
    unfold transf_rtl_program', time in T. rewrite ! compose_print_identity in T. simpl in T.
    set (p7 := total_if optim_tailcalls Tailcall.transf_program p6) in *.
    destruct (Inlining.transf_program p7) as [p8|e] eqn:P8; simpl in T; try discriminate.
    set (p9 := Renumber.transf_program p8) in *.
    set (p10 := total_if optim_constprop Constprop.transf_program p9) in *.
    set (p11 := total_if optim_constprop Renumber.transf_program p10) in *.
    destruct (partial_if optim_CSE CSE.transf_program p11) as [p12|e] eqn:P12; simpl in T; try discriminate.
    destruct (partial_if optim_redundancy Deadcode.transf_program p12) as [p13|e] eqn:P13; simpl in T; try discriminate.
    destruct (Allocation.transf_program p13) as [p14|e] eqn:P14; simpl in T; try discriminate.
    set (p15 := Tunneling.tunnel_program p14) in *.
    destruct (Linearize.transf_program p15) as [p16|e] eqn:P17; simpl in T; try discriminate.
    set (p17 := CleanupLabels.transf_program p16) in *.
    destruct (partial_if debug Debugvar.transf_program p17) as [p18|e] eqn:P18; simpl in T; try discriminate.
    destruct (Stacking.transf_program p18) as [p19|e] eqn:P19; simpl in T; try discriminate.
    unfold match_prog2; simpl.
    exists p3; split. apply Cshmgenproof.transf_program_match; auto.
    exists p4; split. apply Cminorgenproof.transf_program_match; auto.
    exists p5; split. apply Selectionproof.transf_program_match; auto.
    exists p6; split. apply RTLgenproof.transf_program_match; auto.
    exists p7; split. apply total_if_match. apply Tailcallproof.transf_program_match.
    exists p8; split. apply Inliningproof.transf_program_match; auto.
    exists p9; split. apply Renumberproof.transf_program_match; auto.
    exists p10; split. apply total_if_match. apply Constpropproof.transf_program_match.
    exists p11; split. apply total_if_match. apply Renumberproof.transf_program_match.
    exists p12; split. eapply partial_if_match; eauto. apply CSEproof.transf_program_match.
    exists p13; split. eapply partial_if_match; eauto. apply Deadcodeproof.transf_program_match.
    exists p14; split. apply Allocproof.transf_program_match; auto.
    exists p15; split. apply Tunnelingproof.transf_program_match.
    exists p16; split. apply Linearizeproof.transf_program_match; auto.
    exists p17; split. apply CleanupLabelsproof.transf_program_match; auto.
    exists p18; split. eapply partial_if_match; eauto. apply Debugvarproof.transf_program_match.
    exists p19; split. apply Stackingproof.transf_program_match; auto.
    exists tp; split. apply Asmgenproof.transf_program_match; auto.
    reflexivity.
  Qed.

  Theorem clight_semantic_preservation:
  forall p tp,
    match_prog2 p tp ->
    backward_simulation (leak_erased_semantics (Clight.semantics2 p)) (leak_erased_semantics (Asm.semantics tp)).
  Proof.
    intros p tp M.
    apply forward_to_backward_simulation.
    - unfold match_prog2, pass_match in M; simpl in M.
      Ltac DestructM :=
        match goal with
          [ H: exists p, _ /\ _ |- _ ] =>
          let p := fresh "p" in let M := fresh "M" in let MM := fresh "MM" in
                                                      destruct H as (p & M & MM); clear H
        end.
      repeat DestructM. subst tp.
      eapply compose_forward_simulations.
      eapply Cshmgenproof.transl_program_correct; eassumption.
      eapply compose_forward_simulations.
      eapply Cminorgenproof.transl_program_correct; eassumption.
      eapply compose_forward_simulations.
      eapply Selectionproof.transf_program_correct; eassumption.
      eapply compose_forward_simulations.
      eapply RTLgenproof.transf_program_correct; eassumption.
      eapply compose_forward_simulations.
      eapply match_if_simulation with (sem := fun p => leak_erased_semantics (RTL.semantics p)). eapply M3. exact Tailcallproof.transf_program_correct.
      eapply compose_forward_simulations.
      eapply Inliningproof.transf_program_correct; eassumption.
      eapply compose_forward_simulations. eapply Renumberproof.transf_program_correct; eassumption.
      eapply compose_forward_simulations.
      eapply match_if_simulation with (sem := (fun p => leak_erased_semantics (RTL.semantics p))). eassumption. exact Constpropproof.transf_program_correct.
      eapply compose_forward_simulations.
      eapply match_if_simulation with (sem := (fun p => leak_erased_semantics (RTL.semantics p))). eassumption. exact Renumberproof.transf_program_correct.
      eapply compose_forward_simulations.
      eapply match_if_simulation with (sem := (fun p => leak_erased_semantics (RTL.semantics p))). eassumption. exact CSEproof.transf_program_correct.
      eapply compose_forward_simulations.
      eapply match_if_simulation with (sem := (fun p => leak_erased_semantics (RTL.semantics p))). eassumption. exact Deadcodeproof.transf_program_correct; eassumption.
      eapply compose_forward_simulations.
      eapply Allocproof.transf_program_correct; eassumption.
      eapply compose_forward_simulations.
      eapply Tunnelingproof.transf_program_correct; eassumption.
      eapply compose_forward_simulations.
      eapply Linearizeproof.transf_program_correct; eassumption.
      eapply compose_forward_simulations.
      eapply CleanupLabelsproof.transf_program_correct; eassumption.
      eapply compose_forward_simulations.
      eapply match_if_simulation with (sem := (fun p => leak_erased_semantics (Linear.semantics p))). eassumption. exact Debugvarproof.transf_program_correct.
      eapply compose_forward_simulations.
      eapply Stackingproof.transf_program_correct with (return_address_offset := Asmgenproof0.return_address_offset).
      exact Asmgenproof.return_address_exists.
      eassumption.
      eapply Asmgenproof.transf_program_correct; eassumption.
    - eapply leak_erased_receptive. apply Clight.semantics2_receptive.
    - apply (leak_erased_determinate (Asm.semantics_determinate _)).
  Qed.

  Variable p: Clight.program.
  Variable tp: Asm.program.

  Hypothesis TRANSF: transf_clight_program' p = OK tp.

  Definition Clight_compatible: semantics_from_world (leak_only_semantics (Clight.semantics2 p)) :=
    Clight.clight_semantics_from_world2 p.

  Definition Asm_compatible : semantics_from_world (leak_only_semantics (Asm.semantics tp)) :=
    Asm.asm_semantics_from_world tp.

  Lemma total_if_ct_preservation {b f x y} :
    y = total_if b f x ->
    ConstantTimePreserved (RTL.RTL_semantics_from_world x) (RTL.RTL_semantics_from_world (f x)) ->
    ConstantTimePreserved (RTL.RTL_semantics_from_world x) (RTL.RTL_semantics_from_world y).
  Proof. intros ->. unfold total_if. destruct (b tt); auto using ConstantTimePreserved_refl. Qed.

  Lemma partial_if_ct_preservation {b f x y} :
    partial_if b f x = OK y ->
    (f x = OK y -> ConstantTimePreserved (RTL.RTL_semantics_from_world x) (RTL.RTL_semantics_from_world y)) ->
    ConstantTimePreserved (RTL.RTL_semantics_from_world x) (RTL.RTL_semantics_from_world y).
  Proof.
    unfold partial_if.
    destruct (b tt); auto.
    intros h _; inv h; auto using ConstantTimePreserved_refl.
  Qed.

  Lemma partial_if_linear_ct_preservation {b f x y} :
    partial_if b f x = OK y ->
    (f x = OK y -> ConstantTimePreserved (Linear.linear_semantics_from_world x) (Linear.linear_semantics_from_world y)) ->
    ConstantTimePreserved (Linear.linear_semantics_from_world x) (Linear.linear_semantics_from_world y).
  Proof.
    unfold partial_if.
    destruct (b tt); auto.
    intros h _; inv h; auto using ConstantTimePreserved_refl.
  Qed.

  Lemma return_address_offset_determ:
    forall f c ofs1 ofs2,
      Asmgenproof0.return_address_offset f c ofs1 -> Asmgenproof0.return_address_offset f c ofs2 -> ofs1 = ofs2.
  Proof.
    unfold Asmgenproof0.return_address_offset. intros.
    case_eq (Asmgen.transf_function f); intros.
    - rewrite H1 in *. case_eq (Asmgen.transl_code f c false); intros.
      + rewrite H2 in *. destruct H as [A1 A2]. destruct H0 as [B1 B2].
        specialize (A1 _ _ eq_refl eq_refl).
        specialize (B1 _ _ eq_refl eq_refl).
        generalize (Asmgenproof0.code_tail_unique _ _ _ _ A1 B1).
        intros. rewrite <- (Integers.Ptrofs.repr_unsigned ofs1).
        rewrite <- (Integers.Ptrofs.repr_unsigned ofs2). congruence.
      + rewrite H2 in *. destruct H as [A1 A2]. destruct H0 as [B1 B2].
        erewrite A2; eauto. erewrite B2; eauto.
    - rewrite H1 in *. destruct H as [A1 A2]. destruct H0 as [B1 B2].
      erewrite A2; eauto. erewrite B2; eauto.
  Qed.

  Theorem transf_clight_program_preserves_constant_time:
    ConstantTimePreserved Clight_compatible Asm_compatible.
  Proof.
    generalize TRANSF.
    unfold transf_clight_program'; unfold time.
    repeat rewrite compose_print_identity; simpl.
    case_eq (Cshmgen.transl_program p); simpl; try congruence; intros p1 EQ1.
    case_eq (Cminorgen.transl_program p1); simpl; try congruence; intros p2 EQ2.
    unfold transf_cminor_program'; unfold time; repeat rewrite compose_print_identity; simpl.
    case_eq (Selection.sel_program p2); simpl; try congruence; intros p3 EQ3.
    case_eq (RTLgen.transl_program p3); simpl; try congruence; intros p4 EQ4.
    unfold transf_rtl_program'; unfold time; repeat rewrite compose_print_identity; simpl.
    remember (total_if optim_tailcalls Tailcall.transf_program p4) as p5 eqn:Hp5.
    case_eq (Inlining.transf_program p5); simpl; try congruence; intros p6 EQ6.
    remember (Renumber.transf_program p6) as p7 eqn:Hp7.
    remember (total_if optim_constprop Constprop.transf_program p7) as p8 eqn:Hp8.
    remember (total_if optim_constprop Renumber.transf_program p8) as p9 eqn:Hp9.
    case_eq (partial_if optim_CSE CSE.transf_program p9); simpl; try congruence; intros p10 EQ10.
    case_eq (partial_if optim_redundancy Deadcode.transf_program p10); simpl; try congruence; intros p11 EQ11.
    case_eq (Allocation.transf_program p11); simpl; try congruence; intros p13 EQ13.
    remember (Tunneling.tunnel_program p13) as p14 eqn:Hp14.
    case_eq (Linearize.transf_program p14); simpl; try congruence; intros p15 EQ15.
    remember (CleanupLabels.transf_program p15) as p16 eqn:Hp16.
    case_eq (partial_if debug Debugvar.transf_program p16); simpl; try congruence; intros p17 EQ17.
    case_eq (Stacking.transf_program p17); simpl; try congruence; intros p18 EQ18.
    intros EQ19. intros.

    eapply (ConstantTimePreserved_trans).
      apply (Cshmgenproof.ct_preservation _ _ EQ1).
    eapply (ConstantTimePreserved_trans).
      apply (Cminorgenproof.ct_preservation _ _ EQ2).
    eapply (ConstantTimePreserved_trans).
      apply (Selectionproof.ct_preservation _ _ EQ3).
    eapply (ConstantTimePreserved_trans).
      apply (RTLgenproof.ct_preservation _ _ EQ4).
    eapply (ConstantTimePreserved_trans).
      apply (total_if_ct_preservation Hp5).
      apply (Tailcallproof.ct_preservation).
    eapply (ConstantTimePreserved_trans).
      apply (Inliningproof.ct_preservation _ _ EQ6).
    eapply (ConstantTimePreserved_trans).
      eapply (Renumberproof.ct_preservation).
    eapply (ConstantTimePreserved_trans).
      subst p7.
      apply (total_if_ct_preservation Hp8).
      apply (Constpropproof.ct_preservation).
    eapply (ConstantTimePreserved_trans).
      apply (total_if_ct_preservation Hp9).
      eapply (Renumberproof.ct_preservation).
    eapply (ConstantTimePreserved_trans).
      apply (partial_if_ct_preservation EQ10).
      intros h; apply (CSEproof.ct_preservation _ _ h).
    eapply (ConstantTimePreserved_trans).
      apply (partial_if_ct_preservation EQ11).
      intros h; apply (Deadcodeproof.ct_preservation _ _ h).
    eapply (ConstantTimePreserved_trans).
      apply (Allocproof.ct_preservation _ _ EQ13).
    eapply (ConstantTimePreserved_trans).
      apply (Tunnelingproof.ct_preservation).
    eapply (ConstantTimePreserved_trans).
      generalize (Linearizeproof.ct_preservation _ _ EQ15). simpl.
      unfold Tunnelingproof.tprog. subst p14. eauto.
    eapply (ConstantTimePreserved_trans).
      apply (CleanupLabelsproof.ct_preservation).
    eapply (ConstantTimePreserved_trans).
      simpl. subst p16.
      apply (partial_if_linear_ct_preservation EQ17).
      intros h.
      apply (Debugvarproof.ct_preservation _ _ h).
    eapply (ConstantTimePreserved_trans).
      apply (Stackingproof.ct_preservation _ _ Asmgenproof0.return_address_offset Asmgenproof.return_address_exists return_address_offset_determ EQ18).
    apply (AsmCTP.ct_preservation EQ19).
  Qed.
  
End CONSTANT_TIME_PRESERVATION.

Check transf_clight_program_preserves_constant_time.
Print Assumptions transf_clight_program_preserves_constant_time.
