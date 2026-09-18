(** Asm generation preserves constant-time.
*)
Require Asmgenproof AsmCT MoreConstantTime QuotientCube.
Import ssreflect ssrbool ssrfun.
Import Coqlib Errors Determinism Smallstep.
Import Globalenvs AST Memory Integers Events.
Import Mach Asm.
Import Asmgenproof0 Asmgenproof.
Import MoreSimulation.
Import AsmGhost AsmCT.
Import ConstantTime MoreConstantTime InstrumentedSemantics InstrumentedConstantTime.

Set Implicit Arguments.

Lemma return_address_offset_functional :
  forall (f : Mach.function) (c : Mach.code) (ofs1 ofs2 : Integers.Ptrofs.int),
  return_address_offset f c ofs1 -> return_address_offset f c ofs2 -> ofs1 = ofs2.
Proof.
  move => f c ofs1 ofs2 [h1 h1'] [h2 h2'].
  case: (Asmgen.transf_function _) h1 h1' h2 h2' => [ tf | err ];
    last by move => _ /(_ _ (or_introl _ erefl)) -> _ /(_ _ (or_introl _ erefl)).
  case: (Asmgen.transl_code _ _ _) => [ tc | err ];
    last by move => _ /(_ _ (or_intror _ erefl)) -> _ /(_ _ (or_intror _ erefl)).
  move => /(_ _ _ erefl erefl) h1 _ /(_ _ _ erefl erefl) h2 _.
  have := code_tail_unique _ _ _ _ h1 h2.
  clear.
  case: ofs1 ofs2 => i hi [] j hj /= ?; subst j; f_equal.
  apply: Axioms.proof_irr.
Qed.

Lemma instrumented_step_leak_only sem ghost ge a t b :
  instrumented_step sem ghost ge a t b ->
  leak_only t = t ->
  instrumented_step (leak_only_semantics sem) ghost ge a t b.
Proof.
  case => ??? ok_t; econstructor; eauto.
  by rewrite -ok_t; constructor.
Qed.

Lemma starN_instrumented_leak_only sem ghost ge n a tr z :
  starN (instrumented_step sem ghost) ge n a tr z ->
  leak_only tr = tr ->
  starN (instrumented_step (leak_only_semantics sem) ghost) ge n a tr z.
Proof.
  elim: n a tr.
  - by move => a tr /starNI[ -> -> ]; constructor.
  - move => n ih a _ /starNI [b] [t] [tr] [ab bz ->] /leak_only_app [] ok_t ok_tr.
    move: ih (eq_refl (t ** tr)) => /(_ _ _ bz ok_tr).
    have := instrumented_step_leak_only ab ok_t.
    exact: starN_step.
Qed.

Section CT_PRESERVATION.

Context (prog: Mach.program) (tprog: Asm.program)
        (TRANSF: Asmgen.transf_program prog = OK tprog).

Let MATCH := transf_program_match _ _ TRANSF.

Lemma init_mem_with_world_preserved :
  forall w m,
    init_mem_with_world prog w = Some m ->
    init_mem_with_world tprog w = Some m.
Proof.
  move => w m ok_m.
  apply: (init_mem_match_from_world _ _ _ _ _ MATCH _ _ _ ok_m).
  move => v1 v2 [] //.
Qed.

Let sem := leak_only_semantics (Mach.semantics return_address_offset prog).
Let semL : semantics_leakage_compatible sem := mach_semantics_leakage_compatible prog return_address_offset.
Let tsem := instrumented_semantics (leak_only_semantics (semantics tprog)) ghost.
Let tsemL : semantics_leakage_compatible tsem := asm_ct_compatible tprog.

Definition qsim : QuotientCube.data sem tsem Mach.control_flow_state AsmGhost.control_flow_state :=
  QuotientCube.Data sem tsem Asmgenproof.measure Mach.control_flow_of_state AsmGhost.control_flow_of_state (asm_leakage prog tprog) (match_states prog tprog).

Theorem ct_preservation_ghost : ConstantTimePreserved semL tsemL.
Proof.
  apply: (QuotientCube.constant_time_preservation (D := qsim)); split.
  - apply: leak_only_sem_deterministic; apply: Mach.semantics_determinate.
    exact: return_address_offset_functional.
  - apply: instrumented_deterministic; apply: leak_only_sem_deterministic; exact: Asm.semantics_determinate.
  - move => ? ?; split; exact: id.
  - move => ? ?; split; exact: id.
  - move => w p []/= fb m ok_m ok_fb.
    eexists (Istate _ _); split.
    + econstructor; first reflexivity.
      econstructor.
      exact: init_mem_with_world_preserved ok_m.
    + constructor => //.
      * constructor.
      * apply: Mem.extends_refl.
      * by gs; rewrite (Linking.match_program_main MATCH) /Genv.symbol_address (symbols_preserved _ _ MATCH) ok_fb.
    + by move => tr p' /leak_only_stepI[ ok_tr h]; inv h; rewrite H3.
  - by move => /= p q r; apply: transf_final_states.
  - move => p t p' /leak_only_stepI[] ok_t step q pq /=.
    have /= := step_simulation prog tprog MATCH p t p' step q pq.
    case: (asm_leakage _ _ _ _ _) => //= x y [xy] [q' steps p'q']; split => //; exists q' => //.
    move: xy. rewrite -ok_t leak_erase_leak_only => /leak_eraseE.
    exact: (starN_instrumented_leak_only (sem := semantics tprog)).
  - by have [_ [? _]] := senv_preserved _ _ MATCH.
Qed.

Let tsem' := asm_semantics_from_world tprog.

Corollary ct_preservation : ConstantTimePreserved semL tsem'.
Proof.
  eapply ConstantTimePreserved_trans.
    exact: ct_preservation_ghost.
  apply: (lockstep_forward_preserves_constant_time (instrumented_simulation _ _)).
  - apply: leak_only_sem_deterministic.
    exact: semantics_determinate.
  - by move => w [/= _ p] [/= <- i]; exists p.
Qed.

End CT_PRESERVATION.
