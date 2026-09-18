(** Instrumented Asm semantics is “leakage compatible”.
*)

Require InstrumentedConstantTime AsmGhost.
Import Utf8 Relations ssreflect ssrbool.
Import Coqlib AST Memory Globalenvs Smallstep Integers Values Events.
Import Fu.
Import AsmGhost.
Import ConstantTime InstrumentedConstantTime.

Lemma set_res_PC res vres rs :
  all_builtin_res notPC res = true ->
  set_res res vres rs PC = rs PC.
Proof.
  elim: res vres rs => //= [ r v rs ok_r | a ha b hb vres rs ].
  - by apply: Pregmap.gso; case: r ok_r.
  - case: (all_builtin_res _ a) ha => // /(_ _ _ eq_refl) ha.
    by case: (all_builtin_res _ b) hb => // /(_ _ _ eq_refl) -> _.
Qed.

Lemma undef_regs_PC ms rs :
  undef_regs (map preg_of ms) rs PC = rs PC.
Proof.
  elim: ms rs => //= r ms ih rs; rewrite ih.
  by case: r.
Qed.

Lemma mem_storev_nextblock κ m a v m' :
  Mem.storev κ m a v = Some m' ->
  Mem.nextblock m' = Mem.nextblock m.
Proof.
  rewrite /Mem.storev; case: a => // b ofs; exact: Mem.nextblock_store.
Qed.

(** Some inversion lemmas about Asm semantics. *)
Lemma final_stateI s r :
  final_state s r ->
  let 'State rs m := s in
  rs PC = Vnullptr /\ rs RAX = Vint r.
Proof. now destruct 1. Qed.

Lemma outcomeI {x x': outcome} (e: x = x') :
  match x with
  | NextLeak tr rs m => match x' with NextLeak tr' rs' m' => tr = tr' /\ rs = rs' /\ m = m' | _ => False end
  | Stuck => match x' with Stuck => True | _ => False end
  end.
Proof.
  rewrite e; case x'; auto.
Qed.

Lemma exec_loadI ge κ m a rs rd o :
  exec_load ge κ m a rs rd = o ->
  match o with
  | NextLeak k' rs' m' =>
  exists v,
    let ptr := eval_addrmode ge a rs in
    k' = Some (LeakMemAddress κ ptr) /\
    Mem.loadv κ m ptr = Some v /\
    rs' = nextinstr_nf rs # rd <- v /\
    m' = m
  | Stuck => Mem.loadv κ m (eval_addrmode ge a rs) = None
  end.
Proof.
  unfold exec_load; intros <-.
  case Mem.loadv; [ intros v; eauto | easy ].
Qed.

Lemma exec_storeI ge κ m a rs r1 destroyed o :
  exec_store ge κ m a rs r1 destroyed = o ->
  match o with
  | NextLeak k' rs' m' =>
    let ptr := eval_addrmode ge a rs in
    k' = Some (LeakMemAddress κ ptr) /\
  rs' = nextinstr_nf (undef_regs destroyed rs) /\
  Mem.storev κ m ptr (rs r1) = Some m'
  | Stuck => Mem.storev κ m (eval_addrmode ge a rs) (rs r1) = None
  end.
Proof.
  unfold exec_store; intros <-.
  case Mem.storev; [ intros m''; eauto | easy ].
Qed.

Lemma jmp_rI m rs v o :
  jmp_r m rs v = o ->
  match o with
  | Stuck => match v with Vptr _ ofs => Ptrofs.eq ofs Ptrofs.zero = false | _ => True end
  | _ =>
    exists bf,
    v = Vptr bf Ptrofs.zero /\
    match o with
    | Stuck => False
    | NextLeak tr' rs' m' => rs' = rs # PC <- v /\ m' = m /\ tr' = Some (LeakCall bf)
    end
  end.
Proof.
  unfold jmp_r.
  destruct v as [ | i | i | f | f | bf ofs ].
  1-5: intros <-; auto.
  generalize (Ptrofs.eq_spec ofs Ptrofs.zero); case Ptrofs.eq.
  2: intros _ <-; auto.
  intros -> <-.
  eauto.
Qed.

Lemma exec_allocframeI rs m sz ofs_ra ofs_link o :
  exec_allocframe rs m sz ofs_ra ofs_link = o ->
  match o with
  | Stuck =>
    let (m1, stk) := Mem.alloc m 0 sz in
    let sp := Vptr stk Ptrofs.zero in
    Mem.storev Mptr m1 (Val.offset_ptr sp ofs_link) (rs RSP) = None \/
    exists m2,
    Mem.storev Mptr m1 (Val.offset_ptr sp ofs_link) (rs RSP) = Some m2 /\
    Mem.storev Mptr m2 (Val.offset_ptr sp ofs_ra) (rs RA) = None
  | NextLeak k' rs' m' =>
    let (m1, stk) := Mem.alloc m 0 sz in
    let sp := Vptr stk Ptrofs.zero in
    let ptra := Val.offset_ptr sp ofs_link in
    let ptrb := Val.offset_ptr sp ofs_ra in
    k' = Some (LeakMemAccess (map (MemLeak (size_chunk_nat Mptr)) (ptra :: ptrb :: nil))) /\
    exists m2,
    Mem.storev Mptr m1 (Val.offset_ptr sp ofs_link) (rs RSP) = Some m2 /\
    Mem.storev Mptr m2 (Val.offset_ptr sp ofs_ra) (rs RA) = Some m' /\
    rs' = nextinstr (rs # RAX <- (rs RSP)) # RSP <- sp
  end.
Proof.
  unfold exec_allocframe; intros <-.
  destruct Mem.alloc as [ m1 stk ].
  destruct (Mem.storev _ m1 _ _) as [ m2 | ]. 2: left; reflexivity.
  destruct (Mem.storev _ m2 _ _) as [ m3 | ] eqn: Hm3; eauto.
Qed.

Lemma exec_freeframeI rs m sz ofs_ra ofs_link o :
  exec_freeframe rs m sz ofs_ra ofs_link = o ->
  match o with
  | Stuck =>
    Mem.loadv Mptr m (Val.offset_ptr rs#RSP ofs_ra) = None \/
    exists2 ra, Mem.loadv Mptr m (Val.offset_ptr rs#RSP ofs_ra) = Some ra &
                (Mem.loadv Mptr m (Val.offset_ptr rs#RSP ofs_link) = None \/
                 exists2 sp, Mem.loadv Mptr m (Val.offset_ptr rs#RSP ofs_link) = Some sp &
                             if rs # RSP is Vptr stk _
                             then Mem.free m stk 0 sz = None
                             else True
                )
  | NextLeak k' rs' m' =>
    let ptra := Val.offset_ptr rs#RSP ofs_ra in
    let ptrb := Val.offset_ptr rs#RSP ofs_link in
    k' = Some (LeakMemAccess (map (MemLeak (size_chunk_nat Mptr)) (ptra :: ptrb :: nil))) /\
    exists2 ra, Mem.loadv Mptr m ptra = Some ra &
    exists2 sp, Mem.loadv Mptr m ptrb = Some sp &
    exists stk, exists2 ofs, rs # RSP = Vptr stk ofs & Mem.free m stk 0 sz = Some m' /\ rs' = nextinstr (rs # RSP <- sp # RA <- ra)
  end.
Proof.
  rewrite /exec_freeframe => <-.
  case: Mem.loadv => [ ra | ]; last by auto.
  case: Mem.loadv => [ sp | ]; last by eauto.
  (case: rs # RSP; try eauto) => stk ofs.
  case hm': Mem.free => [ m' | ]; eauto 7.
Qed.

Definition asm_ct_same_point : relation (instrumented_state ghost) :=
  λ x y, control_flow_of_state x = control_flow_of_state y.

Lemma asm_ct_same_pointE x y :
  asm_ct_same_point x y <->
  [/\ x = y :> ghost_state ghost, pc x = pc y & nb x = nb y ].
Proof.
  rewrite /asm_ct_same_point /control_flow_of_state.
  by split; [ case/pairI => /pairI[] /= | case ] => -> -> ->.
Qed.

Lemma leak_only_stepI {genv state step ge x t y} :
  @leak_only_step genv state step ge x t y ->
  leak_only t = t /\ step ge x t y.
Proof. by case => {t y} t y h; rewrite !h. Qed.

Lemma compare_floats_pc x y rs :
  compare_floats x y rs PC = rs PC.
Proof.
  destruct x; simpl; gs; auto.
  destruct y; simpl; gs; auto.
Qed.

Lemma compare_floats32_pc x y rs :
  compare_floats32 x y rs PC = rs PC.
Proof.
  destruct x; simpl; gs; auto.
  destruct y; simpl; gs; auto.
Qed.

Section PROGRAM.

Context (p: Asm.program).

Let ge := Genv.globalenv p.
Let base_sem := leak_only_semantics (Asm.semantics p).

Lemma asm_ct_same_leakage_same_point (a a' b b' : instrumented_state ghost) (t : trace) :
  instrumented_step base_sem ghost ge a t b →
  instrumented_step base_sem ghost ge a' t b' →
  asm_ct_same_point a a' → asm_ct_same_point b b'.
Proof.
  rewrite !asm_ct_same_pointE.
  case: a a' b b' => [stk a] [stk' a'] [ostk b] [ostk' b'].
  case => ok_a /leak_only_stepI[ok_t step] gh [] ok_a' /leak_only_stepI[_ step'] gh' [hstk hpc hnb].
  unfold state_of, ghost_of in *.
  simpl in *.
  subst stk' ostk ostk'.
  inv step; inv step';
  repeat match goal with
  | h : ?rs PC = Vptr _ _, k : ?rs0 PC = Vptr _ _ |- _ => rewrite -hpc h in k; inversion k; clear k; subst; rewrite h in hpc; symmetry in hpc
  | h : ?a = Vptr _ _, k : match ?a with _ => _ end = _ |- _ => rewrite h in k
  | h : ?a = Some _, k : match ?a with _ => _ end = _ |- _ => rewrite h in k
  | h : ?a = Vptr _ _ |- context[ match ?a with _ => _ end] => rewrite h
  | h : ?a = Some _ |- context[ match ?a with _ => _ end] => rewrite h
  | H : ?rs PC = _, H' : ?rs' PC = _ |- _ =>
    rewrite <- hpc in H'; rewrite H' in H; inv H
  | H : ?a = Some _, H' : ?a = Some _ |- _ =>
    rewrite H' in H; inv H
  | H : exec_instr _ _ _ _ _ = _ |- _ => inversion H; fail
  end.

  Ltac clarify :=
    repeat match goal with
     | H : True |- _ => clear H
     | H : False |- _ => destruct H
     | H : _ /\ _ |- _ => destruct H
     | H : exists a, _ |- _ => let x := fresh a in destruct H as [ x H ]
     | H : exists2 _, _ & _ |- _ => let x := fresh (* a *) in destruct H as [ x H ? ]
     | H : ?a = Some _, H' : ?a = Some _ |- _ => rewrite H' in H; inv H
     | H : ?a = Some _, H' : ?a = None |- _ => rewrite H' in H; discriminate
     | H : ?a = Vptr _ _, H' : ?a = Vptr _ _ |- _ => rewrite H' in H; inv H
     | H : ?a = Vptr _ _, H' : ?a = _ |- _ => rewrite H' in H; discriminate
     | H : @eq outcome _ _ |- _ => apply outcomeI in H; destruct H
     | H : exec_load _ _ _ _ _ _ = _ |- _ => apply exec_loadI in H; simpl in H
     | H : exec_store _ _ _ _ _ _ _ = _ |- _ => apply exec_storeI in H; simpl in H
     | H : jmp_r _ _ _ = _ |- _ => apply jmp_rI in H; simpl in H
     | H : exec_allocframe _ _ _ _ _ = _ |- _ => apply exec_allocframeI in H; simpl in H
     | H : exec_freeframe _ _ _ _ _ = _ |- _ => apply exec_freeframeI in H; simpl in H
     | H : goto_label _ _ _ _ _ = _ |- _ => apply goto_labelI in H; simpl in H
     | H : match ?a with _ => _ end = NextLeak _ _ _ |- _ => destruct a eqn:?
     | H : let (_, _) := Mem.alloc ?m ?x ?y in _ |- _ => destruct (Mem.alloc m x y) eqn:?
     | |- [/\ ?a = ?a, _ & _] => refine (And3 eq_refl _ _)
     | hnb : Mem.nextblock _ = Mem.nextblock _
     |- Mem.nextblock _ = Mem.nextblock _ =>
       refine (eq_trans _ (eq_trans hnb (eq_sym _)));
       eauto using mem_storev_nextblock, Mem.nextblock_free;
       fail
     end.

  all: unfold asm_ct_same_point; simpl.

  match goal with i : instruction |- _ =>
                  assert ( HI := eq_refl i);
                  destruct i end; simpl in *; clarify; subst.
  all: unfold nextinstr_nf, nextinstr, compare_ints, compare_longs; simpl; gs.
  all: try congruence.
  - rewrite !compare_floats_pc; congruence.
  - rewrite !compare_floats32_pc; congruence.
  - inv H7. apply Z_to_nat_unsignedI in H6.
    f_equal; [ | congruence ].
    assert (Vptr b1 ofs1 = Vptr b0 ofs).
    { rewrite <- H1, <- H9. gs. congruence. }
    congruence.
  - split; auto. destruct stk; simpl; congruence.
  - split; auto. destruct stk; simpl; congruence. congruence.
  - move: ok_a ok_a'.
    rewrite hpc H H4 H5 /=.
    by rewrite -!(reflect_iff _ _ (val_eqP _ _)) => <-.
  - split; [| congruence |].
      destruct stk; simpl; congruence.
    repeat match goal with
    | h : Mem.store _ _ _ _ _ = Some ?m |- context [ Mem.nextblock ?m ] =>
      rewrite (Mem.nextblock_store _ _ _ _ _ _ h)
    | h : Mem.alloc _ _ _ = _ |- _ => rewrite (Mem.nextblock_alloc _ _ _ _ _ h); clear h
    end.
    congruence.
  - clarify. apply: f_equal2; auto.
    move: ok_a ok_a'.
    rewrite /= hpc H H5 H6 /= andb_true_r => /set_res_PC -> /set_res_PC ->.
    rewrite !undef_regs_PC.
    congruence.
    eauto using ec_determ_alloc, external_call_spec.
  - clarify.
    move: ok_a ok_a'.
    rewrite /= hpc H H4.
    by rewrite -!(reflect_iff _ _ (val_eqP _ _)) => <-.
    eauto using ec_determ_alloc, external_call_spec.
Qed.

Lemma asm_ct_same_point_same_length (a a' b b' : instrumented_state ghost) (t t' : trace) :
  instrumented_step base_sem ghost ge a t b →
  instrumented_step base_sem ghost ge a' t' b' →
  asm_ct_same_point a a' →
  Datatypes.length t = Datatypes.length t'.
Proof.
  case: a a' b b' => [stk a] [stk' a'] [ostk b] [ostk' b'].
  case => ok_a /leak_only_stepI[ok_t step] gh [] ok_a' /leak_only_stepI[ok_t' step'] gh' [hstk hpc hnb].
  unfold state_of, ghost_of in *.
  simpl in *.
  subst stk' ostk ostk'.
  inv step; inv step';
  repeat match goal with
  | h : ?rs PC = Vptr _ _, k : ?rs0 PC = Vptr _ _ |- _ => rewrite -hpc h in k; inversion k; clear k; subst; rewrite h in hpc; symmetry in hpc
  | h : ?a = Vptr _ _, k : match ?a with _ => _ end = _ |- _ => rewrite h in k
  | h : ?a = Some _, k : match ?a with _ => _ end = _ |- _ => rewrite h in k
  | h : ?a = Vptr _ _ |- context[ match ?a with _ => _ end] => rewrite h
  | h : ?a = Some _ |- context[ match ?a with _ => _ end] => rewrite h
  | H : ?rs PC = _, H' : ?rs' PC = _ |- _ =>
    rewrite <- hpc in H'; rewrite H' in H; inv H
  | H : ?a = Some _, H' : ?a = Some _ |- _ =>
    rewrite H' in H; inv H
  | H : exec_instr _ _ _ _ _ = _ |- _ => inversion H; fail
  end.
  all: auto.
  3: by rewrite -ok_t -ok_t' (ec_trace_leak_only (external_call_spec ef) _ _ _ _ _ _ H2) (ec_trace_leak_only (external_call_spec ef) _ _ _ _ _ _ H6).
  2: by rewrite -ok_t -ok_t' (ec_trace_leak_only (external_call_spec ef) _ _ _ _ _ _ H3) (ec_trace_leak_only (external_call_spec ef) _ _ _ _ _ _ H8).

  match goal with i : instruction |- _ =>
                  assert ( HI := eq_refl i);
                  destruct i end; simpl in *; clarify; subst; auto.
Qed.

Lemma prodA (X Y Z: Type) (x x': X) (y y': Y) (z z': Z) :
  (x, (y, z)) = (x', (y', z')) -> (x, y, z) = (x', y', z').
Proof. by case/pairI => /= -> /pairI[] /= -> ->. Qed.

Definition asm_ct_compatible :
  semantics_leakage_compatible (instrumented_semantics base_sem ghost).
  refine {|
      pw := instrumented_semantics_from_world _ (asm_semantics_from_world p) _;
      same_point := asm_ct_same_point;
    |}.
  Proof.
    - abstract by [].
    - exact: asm_ct_same_leakage_same_point.
    - exact: asm_ct_same_point_same_length.
    - move => w w' [stk s] [stk' s'] _ _ h h'.
      inv h; inv h'; simpl in *; subst.
      apply: prodA; apply: (f_equal (pair _)) => /=.
      inv H0; inv H2; subst rs0 rs1; gs.
      do 2 erewrite <- init_mem_genv_next by eassumption.
      reflexivity.
    - move => [stk s] [stk' s'] r [_ eq _] h; inv h.
      simpl in *; subst => {stk} /=. rewrite eq in H => {eq}.
      move => tr [stk s] [/= ok_stk'] /leak_only_stepI[ok_tr k _].
      inv k; clarify.
  Defined.

End PROGRAM.
