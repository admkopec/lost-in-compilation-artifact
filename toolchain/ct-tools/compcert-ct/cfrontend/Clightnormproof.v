Require Import Coqlib Errors Ordered Maps Integers Floats.
Require Import AST Linking.
Require Import Values Memory Globalenvs Events Smallstep.
Require Import Ctypes Cop Clight ClightO Clightnorm.

Open Scope string_scope.
Open Scope list_scope.

Definition match_prog (p tp: program) : Prop :=
    match_program (fun ctx f tf => tf = transf_fundef f) eq p tp
 /\ prog_types tp = prog_types p.

Lemma match_transf_program:
  forall p, match_prog p (transf_program p).
Proof.
  unfold transf_program; intros.
  split; auto. apply match_transform_program.
Qed.

Axiom transf_program_correct:
  forall prog tprog, match_prog prog tprog ->
  forward_simulation (leak_erased_semantics (ClightO.semantics2 prog))
                     (leak_erased_semantics (Clight.semantics2 tprog)).

Instance TransfSimplLocalsLink : TransfLink match_prog.
Proof.
  red; intros.
  assert (exists tp : program, link tp1 tp2 = Some tp /\  match_program (fun ctx f tf => tf = transf_fundef f) eq p tp /\ prog_types tp = prog_types p).
  eapply Ctypes.link_match_program; eauto.
- intros.
Local Transparent Linker_fundef.
  simpl in *; unfold link_fundef in *.
  destruct f1; inv H3; destruct f2; inv H2; try discriminate.
  destruct e; inv H4. eexists; split; auto. simpl; auto.
  destruct e; inv H4. eexists; split; auto. simpl; auto.
  econstructor; split; simpl; eauto.
  destruct (external_function_eq e e0 && typelist_eq t t1 &&
            type_eq t0 t2 && calling_convention_eq c c0); inv H4.
  simpl. reflexivity.
- destruct H0 as [A B]. auto.
Qed.
