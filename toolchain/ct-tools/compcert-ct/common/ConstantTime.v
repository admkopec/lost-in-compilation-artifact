Require Import Relations.
Require Import Wellfounded.
Require Import Coqlib.
Require Import Events.
Require Import Globalenvs.
Require Import Memory.
Require Import Integers.
Require Import Smallstep.
Require Import AST.
Require Import Behaviors.
Require Import Classical.
Require Import Utf8.
Require Import Linking.
Require Determinism.

Require Import MoreSimulation.

Import Morphisms.

Notation " 'StarN' L " := (starN (step L) (globalenv L)) (at level 1) : smallstep_scope.

Section input_world.

  Definition world : Type := list (ident * list init_data).
  Definition empty_world : world := nil.

  Definition tamper_globvar {V:Type} (l0:list init_data) (gv: globvar V): globvar V :=
    mkglobvar gv.(gvar_info) l0 gv.(gvar_readonly) gv.(gvar_volatile).

  Definition tamper_globdef {F V:Type} (l0:list init_data) (gd: globdef F V): globdef F V :=
    match gd with
    | Gfun f => Gfun f
    | Gvar v => Gvar (tamper_globvar l0 v)
    end.

  Fixpoint tamper_one_ident {F V:Type} (id0:ident) (l0:list init_data)
           (defs: list (ident * globdef F V)) : list (ident * globdef F V) :=
    match defs with
    | nil => nil
    | (id,gd) :: defs' => if ident_eq id0 id
                          then (id,tamper_globdef l0 gd) :: tamper_one_ident id0 l0 defs'
                          else (id, gd) :: tamper_one_ident id0 l0 defs'
    end.
                                                                              
  Fixpoint tamper_defs {F V:Type} (w:world) (defs: list (ident * globdef F V)) :
    list (ident * globdef F V) :=
    match w with
    | nil => defs
    | (id,l) :: q => tamper_one_ident id l (tamper_defs q defs)
    end.

  Fixpoint tamper_one_ident' {F V:Type} (w: world) (id0: ident) (gd0: globdef F V) :=
    match w with
    | nil => (id0, gd0)
    | (id, l0) :: w' => if ident_eq id0 id
                          then (id0, tamper_globdef l0 (snd (tamper_one_ident' w' id0 gd0)))
                          else tamper_one_ident' w' id0 gd0
    end.

  Fixpoint tamper_defs' {F V:Type} (w:world) (defs: list (ident * globdef F V)) :
    list (ident * globdef F V) :=
    match defs with
    | nil => nil
    | (id,gd) :: q => (tamper_one_ident' w id gd)::tamper_defs' w q
    end.

  Lemma tamper_defs_defs'_nil_world:
    forall F V (defs: list (ident * globdef F V)),
      tamper_defs nil defs = tamper_defs' nil defs.
  Proof.
    induction defs; simpl; auto.
    destruct a; simpl; auto.
    rewrite <- IHdefs. simpl; auto.
  Qed.

  Lemma tamper_defs_defs'_nil_defs:
    forall F V w,
      tamper_defs w (nil: list (ident * globdef F V)) = tamper_defs' w (nil: list (ident * globdef F V)).
  Proof.
    induction w; simpl; auto.
    destruct a; simpl; auto.
    rewrite IHw. simpl; auto.
  Qed.

  Lemma tamper_one_ident'_same_ident:
    forall F V w id (g: globdef F V) id' g',
      tamper_one_ident' w id g = (id', g') ->
      id = id'.
  Proof.
    induction w; simpl; intros; auto.
    + inv H; auto.
    + destruct a. destruct (ident_eq id i).
      * subst i. inv H; eauto.
      * eapply IHw; eauto.
  Qed.    

  Lemma tamper_defs_defs'':
    forall F V (p: world * list (ident * globdef F V)),
      tamper_defs (fst p) (snd p) = tamper_defs' (fst p) (snd p).
  Proof.
    intros F V. induction p using (well_founded_induction
                                       (wf_inverse_image _ nat _
                                                        (fun '(a,b) => (length a + length b)%nat)
                                                        lt_wf)).
    destruct p as (w, defs); simpl in *.
    destruct w; destruct defs.
    - apply tamper_defs_defs'_nil_world.
    - apply tamper_defs_defs'_nil_world.
    - apply tamper_defs_defs'_nil_defs.
    - simpl. destruct p; destruct p0; simpl.
      simpl in H. generalize (H (w, (i0, g) :: defs) ltac:(simpl; omega)).
      simpl; intro X; rewrite X.
      generalize (H ((i, l) :: w, defs) ltac:(simpl; omega)).
      simpl; intro Y; rewrite <- Y.
      generalize (H (w, defs) ltac:(simpl; omega)).
      simpl; intro Z; rewrite Z.
      case_eq (tamper_one_ident' w i0 g); intros.
      exploit tamper_one_ident'_same_ident; eauto.
      intro; subst i0. destruct (ident_eq i i1).
      + subst i. rewrite peq_true. simpl.
        auto.
      + destruct (ident_eq i1 i); try congruence.
  Qed.

  Lemma tamper_defs_defs':
    forall F V w (defs: list (ident * globdef F V)),
      tamper_defs w defs = tamper_defs' w defs.
  Proof.
    intros; generalize (tamper_defs_defs'' _ _ (w, defs)); simpl; auto.
  Qed.

  Lemma tamper_one_ident_length:
    forall F V id l (defs: list (ident * globdef F V)),
      length (tamper_one_ident id l defs) = length defs.
  Proof.
    induction defs; intros; simpl; auto.
    destruct a. destruct (ident_eq id i); simpl; auto.
  Qed.

  Lemma tamper_defs_length:
    forall F V w (l: list (ident * globdef F V)),
      length (tamper_defs w l) = length l.
  Proof.
    induction w; intros; simpl; auto.
    destruct a; simpl.
    rewrite tamper_one_ident_length. auto.
  Qed.

  Definition tamper_program {F V: Type} (p: program F V) (w: world) : program F V :=
    mkprogram (tamper_defs w p.(prog_defs)) p.(prog_public) p.(prog_main).
  
Section MATCH_PROGRAMS.
  
  Context {C F1 V1 F2 V2: Type} {LF: Linker F1} {LV: Linker V1} {LC: Linker C}.
  Variable match_fundef: C -> F1 -> F2 -> Prop.
  Variable match_varinfo: V1 -> V2 -> Prop.
  Variable ctx: C.
  Variable p: program F1 V1.
  Variable tp: program F2 V2.
  Hypothesis progmatch: match_program_gen match_fundef match_varinfo ctx p tp.

  Definition init_mem_with_world {F V:Type} (p: program F V) (w:world) : option mem :=
    Genv.alloc_globals (Genv.globalenv p) Mem.empty (tamper_defs w p.(prog_defs)).

  Hypothesis match_varinfo_tamper_compatible:
    forall v1 v2,
      match_globvar match_varinfo v1 v2 ->
      forall l, match_globvar match_varinfo (tamper_globvar l v1) (tamper_globvar l v2).

  Lemma match_ident_globdef_tamper_one_ident':
    forall w i1 i2 g1 g2,
      match_ident_globdef match_fundef match_varinfo ctx (i1, g1) (i2, g2) ->
      match_ident_globdef match_fundef match_varinfo ctx (tamper_one_ident' w i1 g1) (tamper_one_ident' w i2 g2).
  Proof.
    induction w; intros.
    - simpl; auto.
    - simpl. destruct a.
      destruct H as [HA HB]. simpl in HA, HB.
      subst i2.
      destruct (ident_eq i1 i).
      + subst i1. case_eq (tamper_one_ident' w i g1); intros i1 g1' X1.
        case_eq (tamper_one_ident' w i g2); intros i2 g2' X2.
        simpl. generalize (tamper_one_ident'_same_ident _ _ _ _ _ _ _ X1); intros Y1; subst i.
        generalize (tamper_one_ident'_same_ident _ _ _ _ _ _ _ X2); intros Y1; subst i2.
        exploit (IHw i1 i1); eauto.
        { econstructor; eauto. }
        intro Y. rewrite X1 in Y. rewrite X2 in Y.
        econstructor; simpl; eauto.
        inv Y. simpl in H0; inv H0; simpl; econstructor; eauto.
      + eapply IHw; eauto. econstructor; eauto.
  Qed.

  Lemma match_ident_globdef_tamper_defs':
    forall w l1 l2,
      list_forall2 (match_ident_globdef match_fundef match_varinfo ctx)
                   l1 l2 ->
      list_forall2 (match_ident_globdef match_fundef match_varinfo ctx)
                   (tamper_defs' w l1) (tamper_defs' w l2).
  Proof.
    induction 1; intros.
    - simpl; constructor.
    - simpl. destruct a1; destruct b1.
      econstructor; eauto.
      eapply match_ident_globdef_tamper_one_ident'; eauto.
  Qed.

  Theorem init_mem_match_from_world:
    forall w m, init_mem_with_world p w = Some m -> init_mem_with_world tp w = Some m.
  Proof.
    unfold init_mem_with_world; intros.
    eapply Genv.alloc_globals_match; eauto.
    repeat (rewrite tamper_defs_defs').
    eapply match_ident_globdef_tamper_defs'; eauto.
    eapply progmatch.
  Qed.

  Lemma tamper_one_ident'_function:
    forall F V w id (f: F),
      tamper_one_ident' w id (Gfun f: globdef F V) = (id, Gfun f).
  Proof.
    induction w; simpl; intros; auto.
    destruct a. destruct (ident_eq id i).
    - rewrite IHw. simpl. auto.
    - auto.
  Qed.

  Lemma tamper_one_ident'_var:
    forall F V w id (v: globvar V),
      exists v', tamper_one_ident' w id (Gvar v: globdef F V) = (id, Gvar v').
  Proof.
    induction w; simpl; intros; eauto.
    destruct a. destruct (ident_eq id i).
    - destruct (IHw id v). rewrite H.
      simpl. eauto.
    - eapply IHw.
  Qed.

End MATCH_PROGRAMS.
  
  Lemma init_mem_with_world_empty: forall F V (p: program F V),
      init_mem_with_world p empty_world = Genv.init_mem p.
  Proof.
    reflexivity.
  Qed.

  Lemma advance_next_same_length:
    forall F V (l1 l2: list (ident * globdef F V)) x,
      length l1 = length l2 ->
      Genv.advance_next l1 x = Genv.advance_next l2 x.
  Proof.
    induction l1; intros.
    - destruct l2; simpl in H; try omega.
      reflexivity.
    - destruct l2; simpl in H; try omega.
      inv H. simpl. eapply IHl1; eauto.
  Qed.

  Lemma init_mem_genv_next: forall F V (p: program F V) w m,
      init_mem_with_world p w = Some m ->
      Genv.genv_next (Genv.globalenv p) = Mem.nextblock m.
  Proof.
    unfold init_mem_with_world; intros.
    exploit Genv.alloc_globals_nextblock; eauto. rewrite Mem.nextblock_empty. intro.
    generalize (Genv.genv_next_add_globals (prog_defs p) (Genv.empty_genv _ _ (prog_public p))).
    fold (Genv.globalenv p). simpl Genv.genv_next. intros.
    rewrite H0; rewrite H1.
    eapply advance_next_same_length. rewrite tamper_defs_length. auto.
  Qed.

  Theorem find_symbol_not_fresh:
    forall F V w (p: program F V) id b m,
      init_mem_with_world p w = Some m ->
      Genv.find_symbol (Genv.globalenv p) id = Some b -> Mem.valid_block m b.
  Proof.
    intros. red. erewrite <- init_mem_genv_next; eauto.
    eapply Genv.genv_symb_range; eauto.
  Qed.

  Theorem find_def_not_fresh:
    forall F V w (p: program F V) b g m,
      init_mem_with_world p w = Some m ->
      Genv.find_def (Genv.globalenv p) b = Some g -> Mem.valid_block m b.
  Proof.
    intros. red. erewrite <- init_mem_genv_next; eauto.
    eapply Genv.genv_defs_range; eauto.
  Qed.

  Theorem find_funct_ptr_not_fresh:
    forall F V w (p: program F V) b f m,
      init_mem_with_world p w = Some m ->
      Genv.find_funct_ptr (Genv.globalenv p) b = Some f -> Mem.valid_block m b.
  Proof.
    intros. rewrite Genv.find_funct_ptr_iff in H0. eapply find_def_not_fresh; eauto.
  Qed.

  Theorem find_var_info_not_fresh:
    forall F V w (p: program F V) b gv m,
      init_mem_with_world p w = Some m ->
      Genv.find_var_info (Genv.globalenv p) b = Some gv -> Mem.valid_block m b.
  Proof.
    intros. rewrite Genv.find_var_info_iff in H0. eapply find_def_not_fresh; eauto.
  Qed.
  
End input_world.

Definition not_stuck (p:semantics) (s:state p) : Prop := 
  (exists r, final_state p s r) \/ (exists t, exists s', Step p s t s').

Definition never_stuck (p:semantics) (s:state p) : Prop :=
  forall t s', Star p s t s' -> not_stuck p s'.

Lemma never_stuck_star: forall p s1 t s2,
    Star p s1 t s2 -> never_stuck p s1 -> never_stuck p s2.
Proof.
  intros p s1 t s2 Hs1 Hn t' s3 Hs2.
  apply Hn with (t**t').
  eapply star_trans; eauto.
Qed.

Lemma never_stuck_step: forall p s1 t s2,
    Step p s1 t s2 -> never_stuck p s1 -> never_stuck p s2.
Proof.
  intros; eapply never_stuck_star; eauto.
  apply star_one; eauto.
Qed.

Lemma never_stuck_not_stuck: forall p s,
    never_stuck p s -> not_stuck p s.
Proof.
  intros p s H.
  apply (H E0 s). apply star_refl.
Qed.
Hint Resolve never_stuck_not_stuck.

Lemma never_stuck_is_not_wrong:
  forall L s,
    never_stuck L s <-> (forall beh, state_behaves L s beh -> not_wrong beh).
Proof.
  intros; split; intros.
  - inv H0; try constructor.
    + generalize (H _ _ H1); intros [[r A] | [t' [s'' A]]].
      * eelim H3; eauto.
      * eelim H2; eauto.
  - red; intros.
    red. destruct (classic (∃ r : int, final_state L s' r)).
    + left; auto.
    + destruct (classic (∃ (t0 : trace) (s'0 : state L), Step L s' t0 s'0)).
      * right; auto.
      * assert (state_behaves L s (Goes_wrong t)).
        { econstructor; eauto.
          red; intros. red; intros.
          eapply H2; eauto. }
        eapply H in H3. inv H3.
Qed.

CoInductive forever' {genv state : Type} (step : genv → state → trace → state → Prop) (ge : genv) : state → Prop :=
  forever_intro' : ∀ (s1 : state) (t : trace) (s2 : state), 
    plus step ge s1 t s2 → forever' step ge s2 → forever' step ge s1.

Lemma star_forever':
  forall genv state (step : genv → state → trace → state → Prop) (ge : genv) s1 t s2,
    star step ge s1 t s2 ->
    forever' step ge s2 ->
    forever' step ge s1.
Proof.
  induction 1; intros; auto.
  econstructor; eauto. econstructor; eauto.
Qed.

Lemma forever_diverges_or_reacts':
  forall (L: semantics) (HD: Determinism.sem_deterministic L) s,
    forever' (step L) (globalenv L) s ->
    (exists t, state_behaves L s (Diverges t)) \/ (exists T, state_behaves L s (Reacts T)).
Proof.
  intros L HD s X. assert (forall s1 t1, Star L s t1 s1 -> exists s2, exists t2, Step L s1 t2 s2).
  { intros. eapply star_starN in H. destruct H as [n H].
    induction H.
    - inv X. inv H; eauto.
    - eapply IHstarN.
      inv X. inv H2.
      assert (s0 = s') by (eapply Determinism.det_step; eauto).
      subst s0; auto. eapply star_forever'; eauto. }
(* 1 Divergence (silent or reactive) *)
  destruct (classic (exists s1, exists t1, Star L s t1 s1 /\
                       (forall s2 t2, Star L s1 t2 s2 ->
                        exists s3, Step L s2 E0 s3))).
(* 1.1 Silent divergence *)
  destruct H0 as [s1 [t1 [A B]]].
  left. exists t1. econstructor; eauto.
  apply diverges_forever_silent; auto.
(* 1.2 Reactive divergence *)
  destruct (@reacts_forever_reactive L s) as [T FR].
  intros.
  generalize (not_ex_all_not _ _ H0 s1). intro A; clear H0.
  generalize (not_ex_all_not _ _ A t1). intro B; clear A.
  destruct (not_and_or _ _ B). contradiction.
  destruct (not_all_ex_not _ _ H0) as [s2 C]; clear H0.
  destruct (not_all_ex_not _ _ C) as [t2 D]; clear C.
  destruct (imply_to_and _ _ D) as [E F]; clear D.
  destruct (H s2 (t1 ** t2)) as [s3 [t3 G]]. eapply star_trans; eauto.
  exists s3; exists (t2 ** t3); split.
  eapply star_right; eauto.
  red; intros. destruct (app_eq_nil t2 t3 H0). subst. elim F. exists s3; auto.
  right. exists T; econstructor; eauto.
Qed.

Section SIMULATION_PRESERVES_NEVER_STUCK.

  Variable L1 L2: semantics.
  Variable index: Type.
  Variable order: index -> index -> Prop.
  Variable match_states: index -> state L1 -> state L2 -> Prop.

  Hypothesis order_wf: well_founded order.

  Hypothesis L2_deterministic: Determinism.sem_deterministic L2.
  
  Hypothesis simulation:
    forall s1 t s1', Step L1 s1 t s1' ->
                forall i s2, match_states i s1 s2 ->
                        exists i' t' s2', (Plus L2 s2 t' s2' ∨ Star L2 s2 t' s2' ∧ order i' i)
                                     ∧ match_states i' s1' s2'.

  Hypothesis match_final_states:
    forall i s1 s2 r,
      match_states i s1 s2 →
      final_state L1 s1 r →
      final_state L2 s2 r.

  Lemma simulation_forever_silent_not_stuck:
    forall i s1 s2,
      Forever_silent L1 s1 -> match_states i s1 s2 ->
      (exists i' s1' t' s2', Plus L2 s2 t' s2' /\ match_states i' s1' s2' /\ Forever_silent L1 s1').
  Proof.
    induction i using (well_founded_induction order_wf); intros.
    inv H0. exploit simulation; eauto.
    intros [i' [t' [s2' [[A | [A1 A2]] B]]]].
    - exists i'. exists s3. exists t'. exists s2'. repeat split; auto.
    - exploit H; eauto. intros [i'' [s1'' [t'' [s2'' [C [D E]]]]]].
      exists i''. exists s1''. exists (t' ** t''). exists s2''. repeat split; auto.
      eapply star_plus_trans; eauto.
  Qed.

  Lemma simulation_forever_reactive_not_stuck:
    forall i s1 s2 T,
      Forever_reactive L1 s1 T -> match_states i s1 s2 ->
      (exists i' s1' t' s2' T', Plus L2 s2 t' s2' /\ match_states i' s1' s2' /\ Forever_reactive L1 s1' T').
  Proof.
    induction i using (well_founded_induction order_wf); intros.
    inv H0. inv H2; try congruence.
    exploit simulation; eauto.
    intros [i' [t' [s2' [[A | [A1 A2]] B]]]].
    - exists i'. exists s4. exists t'. exists s2'. exists (t2 *** T0). repeat split; auto.
      eapply star_forever_reactive; eauto.
    - assert (Forever_reactive L1 s4 (t2 *** T0)) by (eapply star_forever_reactive; eauto).
      exploit H; eauto. intros [i'' [s1'' [t'' [s2'' [C [D [E F]]]]]]].
      exists i''. exists s1''. exists (t' ** t''). exists s2''. exists C. repeat split; auto.
      eapply star_plus_trans; eauto.
  Qed.

  Lemma simulation_forever_silent_forever':
    forall i s1 s2,
      Forever_silent L1 s1 -> match_states i s1 s2 ->
      forever' (step L2) (globalenv L2) s2.
  Proof.
    cofix COINDHYP; intros.
    generalize (simulation_forever_silent_not_stuck _ _ _ H H0).
    intros [i' [s1' [t' [s2' [A [B C]]]]]].
    econstructor; eauto.
  Qed.
    
  Lemma simulation_forever_silent:
    forall i s1 s2,
      Forever_silent L1 s1 -> match_states i s1 s2 ->
      (exists t, state_behaves L2 s2 (Diverges t)) \/ (exists T, state_behaves L2 s2 (Reacts T)).
  Proof.
    intros. eapply forever_diverges_or_reacts'; eauto.
    eapply simulation_forever_silent_forever'; eauto.
  Qed.

  Lemma simulation_forever_reactive_forever':
    forall i s1 s2 T,
      Forever_reactive L1 s1 T -> match_states i s1 s2 ->
      forever' (step L2) (globalenv L2) s2.
  Proof.
    cofix COINDHYP; intros.
    generalize (simulation_forever_reactive_not_stuck _ _ _ _ H H0).
    intros [i' [s1' [t' [s2' [T' [A [B C]]]]]]].
    econstructor; eauto.
  Qed.

  Lemma simulation_forever_reactive:
    forall i s1 s2 T,
      Forever_reactive L1 s1 T -> match_states i s1 s2 ->
      (exists t, state_behaves L2 s2 (Diverges t)) \/ (exists T, state_behaves L2 s2 (Reacts T)).
  Proof.
    intros. eapply forever_diverges_or_reacts'; eauto.
    eapply simulation_forever_reactive_forever'; eauto.
  Qed.

  Lemma star_simulation:
    ∀ s1 t s1',
      Star L1 s1 t s1' ->
      ∀ (i : index) (s2 : state L2), 
        match_states i s1 s2 ->
        ∃ (i' : index) t' (s2' : state L2),
          Star L2 s2 t' s2' /\
          match_states i' s1' s2'.
  Proof.
    induction 1; intros.
    - exists i. exists E0. exists s2. split; auto.
      econstructor.
    - exploit simulation; eauto.
      intros [i' [t' [s2' [[A | [A1 A2]] B]]]].
      + exploit IHstar; eauto.
        intros [i'' [t'' [s2'' [C D]]]].
        exists i''. exists (t' ** t''). exists s2''.
        split; auto.
        eapply star_trans; eauto.
        eapply plus_star; eauto.
      + exploit IHstar; eauto.
        intros [i'' [t'' [s2'' [C D]]]].
        exists i''. exists (t' ** t''). exists s2''.
        split; auto.
        eapply star_trans; eauto.
  Qed.
  
  Theorem simulation_preserves_never_stuck:
    forall i s1 s2, match_states i s1 s2 ->
               never_stuck L1 s1 ->
               never_stuck L2 s2.
  Proof.
    intros. rewrite never_stuck_is_not_wrong in H0.
    rewrite never_stuck_is_not_wrong.
    generalize (state_behaves_exists L1 s1). intros [beh1 A].
    generalize (H0 _ A). intros A'.
    inv A.
    - exploit star_simulation; eauto.
      intros [i' [t' [s2' [A B]]]].
      exploit match_final_states; eauto. intros C.
      assert (D: state_behaves L2 s2 (Terminates t' r)).
      { econstructor; eauto. }
      intros. generalize (Determinism.state_behaves_deterministic _ L2_deterministic _ _ _ D H3). intros E.
      destruct beh; simpl in E; try constructor. elim E.
    - exploit star_simulation; eauto.
      intros [i' [t' [s2' [A B]]]].
      exploit simulation_forever_silent; eauto.
      intros [[t1 C] | [T C]].
      + assert (D: state_behaves L2 s2 (Diverges (t' ** t1))).
        { inv C. econstructor; eauto. eapply star_trans; eauto. }
        intros. generalize (Determinism.state_behaves_deterministic _ L2_deterministic _ _ _ D H3). intros E.
        destruct beh; simpl in E; try constructor. elim E.
      + assert (D: state_behaves L2 s2 (Reacts (t' *** T))).
        { inv C. econstructor; eauto.
          eapply star_forever_reactive; eauto. }
        intros. generalize (Determinism.state_behaves_deterministic _ L2_deterministic _ _ _ D H3). intros E.
        destruct beh; simpl in E; try constructor. elim E.
    - exploit simulation_forever_reactive; eauto.
      intros [[t' C] | [T' C]].
      + intros. generalize (Determinism.state_behaves_deterministic _ L2_deterministic _ _ _ C H2). intros E.
        destruct beh; simpl in E; try constructor. elim E.
      + intros. generalize (Determinism.state_behaves_deterministic _ L2_deterministic _ _ _ C H2). intros E.
        destruct beh; simpl in E; try constructor. elim E.
    - inv A'.
  Qed.

End SIMULATION_PRESERVES_NEVER_STUCK.

Corollary fsim_preserves_never_stuck:
  ∀ (L1 L2 : semantics) (index : Type) (order : index → index → Prop) (match_states : index → state L1 → state L2 → Prop),
    fsim_properties L1 L2 index order match_states ->
    Determinism.sem_deterministic L2 ->
    ∀ (i : index) (s1 : state L1) (s2 : state L2),
      match_states i s1 s2 ->
      never_stuck L1 s1 ->
      never_stuck L2 s2.
Proof.
  intros. inv H. eapply simulation_preserves_never_stuck; eauto.
  intros. exploit fsim_simulation; eauto.
  intros [i' [s2' [A B]]].
  exists i'. exists t. exists s2'. eauto.
Qed.

Corollary weak_fsim_preserves_never_stuck:
  ∀ (L1 L2 : semantics) (index : Type) (order : index → index → Prop) (match_states : index → state L1 → state L2 → nat -> Prop) n0,
    weak_fsim_properties L1 L2 index order match_states n0 ->
    Determinism.sem_deterministic L2 ->
    ∀ (i : index) (s1 : state L1) (s2 : state L2) nstep,
      match_states i s1 s2 nstep ->
      never_stuck L1 s1 ->
      never_stuck L2 s2.
Proof.
  intros. inv H. eapply simulation_preserves_never_stuck; eauto.
  - intros. instantiate (1 := fun i s1 s2 => exists nstep, match_states i s1 s2 nstep).
    simpl in H3; destruct H3.
    exploit weak_fsim_simulation; eauto.
    intros [i' [s2' [t' [nstep' [[A1 A2] [B1 B2]]]]]].
    exists i'. exists t'. exists s2'. split; eauto.
    destruct x.
    + right; split; eauto.
      inv A1. eapply star_refl.
    + left. inv A1; econstructor; eauto.
      eapply starN_star; eauto.
  - simpl. intros. destruct H.
    eapply weak_fsim_match_final_states; eauto.
  - simpl. eauto.
Qed.

Record semantics_from_world (p: semantics) : Type :=
  {
    initial_state_from_world: world -> state p -> Prop;
    initial_state_from_world_is_functional:
      forall w s s', initial_state_from_world w s -> initial_state_from_world w s' -> s = s';
    initial_stateE :
      forall s,  initial_state_from_world nil s <-> p.(initial_state) s;
  }.

Arguments initial_state_from_world {p} _ _.
Arguments initial_stateE {p} _ _.

Lemma initial_stateW {p p'}
      (L: semantics_from_world p)
      (L': semantics_from_world p') :
  forall P : _ -> _ -> Prop,
    (Proper ((fun X Y => forall z, Y z <-> X z) ==> (fun X Y => forall z, Y z <-> X z) ==> iff) P) ->
    (forall w, P (L.(initial_state_from_world) w) (L'.(initial_state_from_world) w)) ->
    P p.(initial_state) p'.(initial_state).
Proof.
  intros P ok_P h; generalize (h nil); clear h.
  apply ok_P; apply initial_stateE.
Qed.

Record semantics_leakage_compatible (p: semantics) : Type :=
  {
    pw :> semantics_from_world p;
    same_point: state p -> state p -> Prop;
    same_point_commutative: forall s s',
      same_point s s' -> same_point s' s;
    same_leak_same_target: forall a a' b b' t,
      Step p a t b ->  
      Step p a' t b' ->
      same_point a a' ->
      same_point b b';
    same_point_same_leak_length: forall a a' b b' t t',
      Step p a t b ->
      Step p a' t' b' ->
      same_point a a' ->
      length t = length t';
    initial_same_point: forall w w' s s',
        never_stuck p s ->
        never_stuck p s' ->
        initial_state_from_world pw w s ->
        initial_state_from_world pw w' s' ->
        same_point s s';
    same_point_final_no_step: forall s s' r,
        same_point s s' -> final_state p s r -> Nostep p s';
  }.
Arguments same_point {p} _ _.

Lemma same_point_final_equiv: forall p (pL:semantics_leakage_compatible p) s s' r,
    never_stuck p s' ->
    same_point pL s s' -> final_state p s r -> exists r', final_state p s' r'.
Proof.
  intros p pL s s' r Hns Hs Hf.
  assert (H: not_stuck p s') by auto.
  destruct H; auto.
  destruct H as (t & s'' & Hstep).
  eelim same_point_final_no_step; eauto.
Qed.

Lemma empty_leak_all_leak_empty: forall p (pL:semantics_leakage_compatible p),
    forall a a' b b' t, 
      Step p a t b ->  
      Step p a' E0 b' ->
      same_point pL a a' ->
      t = E0.
Proof.
  intros p pL a a' b b' t Hs Hs' Hsp.
  generalize (same_point_same_leak_length _ pL _ _ _ _ _ _ Hs Hs' Hsp).
  simpl.
  destruct t; simpl; intros; [reflexivity|congruence].
Qed.

Definition safe_world { p } (pL: semantics_from_world p ) w : Prop :=
  exists2 s, initial_state_from_world pL w s & never_stuck p s.

Record counting_fsim_properties (L1 L2: semantics) (index: Type)
       (order: index -> index -> Prop)
       (match_states: index -> state L1 -> state L2 -> nat -> Prop)
       (numstep_init : nat)
       (LL1: semantics_leakage_compatible L1)
       (LL2: semantics_leakage_compatible L2) : Prop :=
  {
    counting_fsim_order_wf: well_founded order;
    counting_fsim_match_initial_states_from_world:
      forall w s1,
        initial_state_from_world LL1 w s1 ->
          exists i, exists s2, initial_state_from_world LL2 w s2 /\ match_states i s1 s2 numstep_init;
    counting_fsim_match_final_states:
      forall i s1 s2 r nstep,
        match_states i s1 s2 nstep -> final_state L1 s1 r -> final_state L2 s2 r;
    counting_fsim_simulation:
      forall s1 t s1', Step L1 s1 t s1' ->
                  forall i s2 nstep, match_states i s1 s2 nstep ->
                            exists2 i', nstep = 0%nat -> order i' i &
                            exists s2', exists2 t', (* leak is not necesserly preserved *)
                                  StarN L2 nstep s2 t' s2' &
                                  exists nstep', match_states i' s1' s2' nstep';
    counting_fsim_public_preserved:
      forall id, Senv.public_symbol (symbolenv L2) id = Senv.public_symbol (symbolenv L1) id
  }.

Record counting_fsim_properties_with_historic (L1 L2: semantics) (index: Type)
       (order: index -> index -> Prop)
       (historic: Type)
       (match_states: historic -> index -> state L1 -> state L2 -> nat -> Prop)
       (htransf : state L1 -> state L2 -> historic -> historic)
       (h_init : world -> historic)
       (numstep_init : nat)
       (LL1: semantics_leakage_compatible L1)
       (LL2: semantics_leakage_compatible L2) : Prop :=
  {
    hcounting_fsim_order_wf: well_founded order;
    hcounting_fsim_match_initial_states_from_world:
      forall w s1,
        initial_state_from_world LL1 w s1 ->
        exists i, exists s2, initial_state_from_world LL2 w s2
                             /\ match_states (h_init w) i s1 s2 numstep_init;
    hcounting_fsim_match_final_states:
      forall h i s1 s2 r nstep,
        match_states h i s1 s2 nstep -> final_state L1 s1 r -> final_state L2 s2 r;
    hcounting_fsim_simulation:
      forall s1 t s1', Step L1 s1 t s1' ->
                  forall h i s2 nstep, match_states h i s1 s2 nstep ->
                            exists2 i', nstep = 0%nat -> order i' i &
                            exists s2', exists2 t', (* leak is not necesserly preserved *)
                                  StarN L2 nstep s2 t' s2' &
                                  exists nstep', match_states (htransf s1 s2 h) i' s1' s2' nstep';
    hcounting_historic_is_functional:
      forall i s1 s2 nstep i' s1' s2' nstep' h,
        match_states h i s1 s2 nstep ->
        match_states h i' s1' s2' nstep' ->
        same_point LL1 s1 s1' ->
        same_point LL2 s2 s2' -> htransf s1 s2 h = htransf s1' s2' h;
    hcounting_fsim_public_preserved:
      forall id, Senv.public_symbol (symbolenv L2) id = Senv.public_symbol (symbolenv L1) id
  }.

Record strong_counting_fsim_properties (L1 L2: semantics) (index: Type)
       (order: index -> index -> Prop)
       (match_states: index -> state L1 -> state L2 -> nat -> Prop)
       (numstep_init : nat)
       (LL1: semantics_leakage_compatible L1)
       (LL2: semantics_leakage_compatible L2) : Prop :=
  {
    counting_fsim_incl: counting_fsim_properties L1 L2 index order match_states numstep_init LL1 LL2;
    match_states_step_is_functional:
      forall i s1 s2 nstep i' s1' s2' nstep',
        match_states i s1 s2 nstep -> match_states i' s1' s2' nstep' -> same_point LL1 s1 s1' -> same_point LL2 s2 s2' -> nstep = nstep';
  }.
Hint Resolve counting_fsim_incl.

Arguments counting_fsim_properties: clear implicits.

Corollary counting_fsim_preserves_never_stuck:
  ∀ (L1 L2 : semantics) LL1 LL2 (index : Type) (order : index → index → Prop) (match_states : index → state L1 → state L2 → nat -> Prop) n0,
    counting_fsim_properties L1 L2 index order match_states n0 LL1 LL2 ->
    Determinism.sem_deterministic L2 ->
    ∀ (i : index) (s1 : state L1) (s2 : state L2) nstep,
      match_states i s1 s2 nstep ->
      never_stuck L1 s1 ->
      never_stuck L2 s2.
Proof.
  intros. inv H. eapply simulation_preserves_never_stuck; eauto.
  - intros. instantiate (1 := fun i s1 s2 => exists nstep, match_states i s1 s2 nstep).
    simpl in H3; destruct H3.
    exploit counting_fsim_simulation0; eauto.
    intros [i' A3 [s2' [t' A1 [nstep' A2]]]].
    exists i'. exists t'. exists s2'. split; eauto.
    destruct x.
    + right; split; eauto.
      inv A1. eapply star_refl.
    + left. inv A1; econstructor; eauto.
      eapply starN_star; eauto.
  - simpl. intros. destruct H.
    eapply counting_fsim_match_final_states0; eauto.
  - simpl. eauto.
Qed.

Corollary counting_fsim_with_historic_preserves_never_stuck:
  ∀ (L1 L2 : semantics) LL1 LL2 (index : Type) (order : index → index → Prop) historic (match_states : historic -> index → state L1 → state L2 → nat -> Prop) htransf h0 n0,
    counting_fsim_properties_with_historic L1 L2 index order _ match_states htransf h0 n0 LL1 LL2 ->
    Determinism.sem_deterministic L2 ->
    ∀ h (i : index) (s1 : state L1) (s2 : state L2) nstep,
      match_states h i s1 s2 nstep ->
      never_stuck L1 s1 ->
      never_stuck L2 s2.
Proof.
  intros. inv H. eapply simulation_preserves_never_stuck; eauto.
  - intros. instantiate (1 := fun i s1 s2 => exists h nstep, match_states h i s1 s2 nstep).
    simpl in H3; destruct H3 as (h1 & x & H3).
    exploit hcounting_fsim_simulation0; eauto.
    intros [i' A3 [s2' [t' A1 [nstep' A2]]]].
    exists i'. exists t'. exists s2'. split; eauto.
    destruct x.
    + right; split; eauto.
      inv A1. eapply star_refl.
    + left. inv A1; econstructor; eauto.
      eapply starN_star; eauto.
  - simpl. intros. destruct H as (h1 & n & H).
    eapply hcounting_fsim_match_final_states0; eauto.
  - simpl. eauto.
Qed.

Lemma counting_fsim_match_initial_states_from_world_inv:
  forall (L1 L2 : semantics) LL1 LL2 (index : Type)
         (order : index → index → Prop)
         (match_states : index → state L1 → state L2 → nat -> Prop) n0,
    counting_fsim_properties L1 L2 index order match_states n0 LL1 LL2 ->    
  forall w s2,
    safe_world LL1 w ->
    initial_state_from_world LL2 w s2 ->
    exists i, exists s1,
        initial_state_from_world LL1 w s1 /\ match_states i s1 s2 n0.
Proof.
  intros L1 L2 LL1 LL2 index order match_states n0 H w s2 Hs Hi.
  destruct Hs as [s1 Hs Hs'].
  exploit counting_fsim_match_initial_states_from_world; eauto.
  intros (i & s2' & Hi2 & Hm).
  exists i; econstructor; split; eauto.
  assert (s2' = s2) by (eapply initial_state_from_world_is_functional; eauto).
  subst; auto.
Qed.

Lemma counting_fsim_with_historic__match_initial_states_from_world_inv:
  forall (L1 L2 : semantics) LL1 LL2 (index : Type)
         (order : index → index → Prop) historic
         (match_states : historic -> index → state L1 → state L2 → nat -> Prop) htransf h0 n0,
    counting_fsim_properties_with_historic L1 L2 index order _ match_states htransf h0 n0 LL1 LL2 ->    
  forall w s2,
    safe_world LL1 w ->
    initial_state_from_world LL2 w s2 ->
    exists i, exists s1,
        initial_state_from_world LL1 w s1 /\ match_states (h0 w) i s1 s2 n0.
Proof.
  intros L1 L2 LL1 LL2 index order historic match_states htransf h0 n0 H w s2 Hs Hi.
  destruct Hs as [s1 Hs Hs'].
  exploit hcounting_fsim_match_initial_states_from_world; eauto.
  intros (i & s2' & Hi2 & Hm).
  exists i; econstructor; split; eauto.
  assert (s2' = s2) by (eapply initial_state_from_world_is_functional; eauto).
  subst; auto.
Qed.

Inductive reachable_from_world {p: semantics} (pL: semantics_from_world p) (w:world) (n:nat) (s:state p) :=
  reachable_from_world_def : forall s0 t,
    initial_state_from_world pL w s0 ->
    StarN p n s0 t s ->
    reachable_from_world pL w n s.

Variant from_eq_world (eq_world: relation world) {p:semantics} (pL: semantics_from_world p) (w w':world) (s s':state p) : Prop :=
| from_eq_world_def: forall n,
    eq_world w w' ->
    reachable_from_world pL w n s ->
    reachable_from_world pL w' n s' ->
    from_eq_world eq_world pL w w' s s'.

Definition constant_time (eq_world: relation world) {p:semantics} (pL: semantics_from_world p) :=
  forall w w' s1 s1', eq_world w w' ->
                 initial_state_from_world pL w s1 ->
                 initial_state_from_world pL w' s1' ->
                 forall n l l' s2 s2', StarN p n s1 l s2 ->
                                  StarN p n s1' l' s2' ->
                                  l = l'.

Definition semantics_from_world_world_sem (p: semantics) (X: semantics_from_world p) (ioworld: Determinism.world): semantics_from_world (Determinism.world_sem p ioworld).
Proof.
  econstructor.
  - instantiate (1 := fun w s => initial_state_from_world X w (fst s) /\ (snd s) = ioworld).
    intros. destruct s; destruct s'. intuition.
    simpl in *; subst.
    f_equal; auto. eapply initial_state_from_world_is_functional; eauto.
  - now intros [s w]; simpl; rewrite (X.(initial_stateE) s).
Defined.

Lemma trace_app_eq_right : forall t1 t2 t3 t4:trace,
    length t1 = length t2 ->
    t1 ** t3 = t2 ** t4 ->
    t3=t4.
Proof.
  induction t1; destruct t2; intros t3 t4 Heq_l Heq; inv Heq_l; auto.
  eapply IHt1 with t2; auto.
  inv Heq; auto.
Qed.

Lemma trace_app_eq_left : forall t1 t2 t:trace,
    t1 ** t = t2 ** t ->
    t1=t2.
Proof.
  intros; eapply app_inv_tail; eauto.
Qed.

Lemma trace_app_eq_left' : forall t1 t2 t3 t4:trace,
    length t1 = length t2 ->
    t1 ** t3 = t2 ** t4 ->
    t1 = t2.
Proof.
  induction t1; destruct t2; intros t3 t4 Heq_l Heq; inv Heq_l; auto.
  inv Heq; auto.
  rewrite (IHt1 t2 t3 t4); auto.
Qed.

Lemma same_leak_star_same_target: forall p (pL:semantics_leakage_compatible p),
    forall n a a' b b' t,
      StarN p n a t b ->  
      StarN p n a' t b' ->
      same_point pL a a' ->
      same_point pL b b'.
Proof.
  induction n; intros a a' b b' t Hs Hs' Hsame.
  - inv Hs; inv Hs'; auto.
  - inv Hs; inv Hs'.
    assert (t2=t3).
    { apply trace_app_eq_right with t1 t0; auto.
      eapply same_point_same_leak_length; eauto. }
    subst t3.
    assert (t1=t0) by (eapply trace_app_eq_left; eauto). subst t0.
    apply IHn with s' s'0 t2; auto.
    eapply same_leak_same_target; eauto.
Qed.

Definition constant_time_cube_diagram (p1 p2: semantics)
           (index: Type)
           (order: index -> index -> Prop)
           (match_states: index -> state p1 -> state p2 -> nat -> Prop)
           (numstep_init: nat)
           (pL1:semantics_leakage_compatible p1)
           (pL2:semantics_leakage_compatible p2) : Prop :=
  counting_fsim_properties p1 p2 index order match_states numstep_init pL1 pL2 ->
  forall i i' a a' α α' b b' β β' k t τ τ',
    match_states i a α k ->
    match_states i' a' α' k ->
    same_point pL1 a a' ->
    same_point pL2 α α' ->
    Step p1 a t b ->  
    Step p1 a' t b' ->
    StarN p2 k α τ β -> 
    StarN p2 k α' τ' β' ->
    τ = τ'.

Definition constant_time_strong_cube_diagram (p1 p2: semantics)
           (index: Type)
           (order: index -> index -> Prop)
           (match_states: index -> state p1 -> state p2 -> nat -> Prop)
           (numstep_init: nat)
           (pL1:semantics_leakage_compatible p1)
           (pL2:semantics_leakage_compatible p2) : Prop :=
  counting_fsim_properties p1 p2 index order match_states numstep_init pL1 pL2 ->
  forall i i' a a' α α' b b' β β' k k' t τ τ',
    match_states i a α k ->
    match_states i' a' α' k' ->
    same_point pL1 a a' ->
    same_point pL2 α α' ->
    Step p1 a t b ->
    Step p1 a' t b' ->
    StarN p2 k α τ β ->
    StarN p2 k' α' τ' β' ->
    τ = τ' /\ k = k'.

Definition constant_time_strong_cube_diagram_with_historic (p1 p2: semantics)
           (index: Type)
           (order: index -> index -> Prop)
           (historic: Type)
           (match_states: historic -> index -> state p1 -> state p2 -> nat -> Prop)
           (htransf : state p1 -> state p2 -> historic -> historic)
           (h_init : world -> historic)
           (numstep_init: nat)
           (pL1:semantics_leakage_compatible p1)
           (pL2:semantics_leakage_compatible p2) : Prop :=
  counting_fsim_properties_with_historic p1 p2 index order _ match_states htransf h_init numstep_init pL1 pL2 ->
  forall i i' h a a' α α' b b' β β' k k' t τ τ',
    match_states h i a α k ->
    match_states h i' a' α' k' ->
    same_point pL1 a a' ->
    same_point pL2 α α' ->
    Step p1 a t b ->
    Step p1 a' t b' ->
    StarN p2 k α τ β ->
    StarN p2 k' α' τ' β' ->
    τ = τ' /\ k = k'.

Lemma starN_decomposition:
  forall L n s1 s2 s3 T,
    Determinism.sem_deterministic L ->
    StarN L n s1 T s3 ->
    forall k t, (k <= n) % nat ->
           StarN L k s1 t s2 ->
           exists Tmt, StarN L (n - k)%nat s2 Tmt s3 /\ T = t ** Tmt.
Proof.
  intros until 1. induction 1; intros.
  - assert (k = O) by omega. subst k.
    inv H1. eexists; split; econstructor.
  - destruct k.
    + inv H4. eexists; split; [econstructor; eauto | idtac]. traceEq.
    + inv H4.
      
      generalize (Determinism.det_step _ H _ _ _ _ _ H0 H6). intros [HA HB].
      subst s'0; subst t4.
      exploit (IHstarN k); eauto; try omega.
      intros [Tmt [HA HB]]. eexists; split; eauto.
      traceEq.
Qed.

Lemma non_cancelling_is_useless: forall p (pL:semantics_leakage_compatible p),
    Determinism.sem_deterministic p -> 
    forall k n α T β γ α' T' β' γ' t,
      (k>n)%nat -> 
      same_point pL α α' -> 
      StarN p n α T β ->
      StarN p n α' T' β' ->
      StarN p k α' t γ' ->
      StarN p k α t γ ->
      T=T'.
Proof.
  intros p pL Hd.
  induction k; intros n α T β γ α' T' β' γ' t Hk Hsame Hstarβ Hstarβ' Hstarγ Hstarγ'.
  - omega.
  - destruct n as [|n].
    + inv Hstarβ; inv Hstarβ'; reflexivity.
    + inv Hstarβ; inv Hstarβ'; inv Hstarγ; inv Hstarγ'.
      destruct (Determinism.det_step _ Hd) with (1:=H0) (2:=H6); subst.
      destruct (Determinism.det_step _ Hd) with (1:=H2) (2:=H4); subst.
      assert (t6=t7).
      { eapply trace_app_eq_right with t5 t0; auto.
        eapply same_point_same_leak_length; eauto.
        eapply same_point_commutative; eauto. }
      subst.
      assert (t5=t0).
      { eapply trace_app_eq_left; eauto. }
      subst.
      exploit (IHk n s'2 t2 β γ s'1 t4 β' γ' t7); eauto.
      * omega.
      * eapply same_leak_same_target; eauto.
      * congruence.
Qed.

Lemma starN_step':
  forall (genv state: Type) (step: genv -> state -> trace -> state -> Prop) ge n s1 s2 s3 t1 t2,
    starN step ge n s1 t1 s2 ->
    step ge s2 t2 s3 ->
    starN step ge (S n) s1 (t1 ** t2) s3.
Proof.
  induction 1; intros.
  - econstructor 2; eauto.
    + econstructor.
    + traceEq.
  - subst t. rewrite Eapp_assoc.
    econstructor; eauto.
Qed.

Lemma Eapp_inv:
  forall t t1 t2,
    t ** t1 = t ** t2 ->
    t1 = t2.
Proof.
  induction t; intros; auto.
  unfold Eapp in H.
  repeat rewrite <- app_comm_cons in H.
  assert (t ++ t1 = t ++ t2) by congruence.
  apply IHt; eauto.
Qed.

Lemma reachable_from_world_step_closed: forall p pL w n a t b,
  Step p a t b ->
  reachable_from_world pL w n a ->
  reachable_from_world pL w (S n) b.
Proof.
  intros p pL w n a t b Hs Hr.
  inv Hr.
  constructor 1 with s0 (t0 ** t); auto.
  eapply starN_step_right; eauto.
Qed.

Lemma from_eq_world_step_closed: forall eq_world p pL w w' a a' t b b',
 from_eq_world eq_world pL w w' a a' ->
 Step p a t b ->
 Step p a' t b' ->
 from_eq_world eq_world pL w w' b b'.
Proof.
  intros eq_world p L w w' a a' t b b' Hf Hs Hs'.
  inv Hf.
  constructor 1 with (S n); auto; eapply reachable_from_world_step_closed; eauto.
Qed.

Lemma reachable_from_safe_world_never_stuck { p } (pL: semantics_from_world p) w n s :
  safe_world pL w ->
  reachable_from_world pL w n s ->
  never_stuck p s.
Proof.
  intros [i hi ok_i] [i' tr hi' htr].
  rewrite (initial_state_from_world_is_functional _ _ _ _ _ hi' hi) in htr; clear hi'.
  eauto using never_stuck_star, starN_star.
Qed.

Corollary initial_safe_world_never_stuck { p } (pL: semantics_from_world p) w s :
  initial_state_from_world pL w s ->
  safe_world pL w ->
  never_stuck p s.
Proof.
  intros H ok. eapply (reachable_from_safe_world_never_stuck pL w 0 s ok).
  econstructor; eauto using starN_refl.
Qed.

Inductive program_from_world_behaves {L : semantics} (LL : semantics_from_world L) (w: world) : program_behavior → Prop :=
  program_from_world_runs : ∀ (s : state L) (beh : program_behavior), initial_state_from_world LL w s → state_behaves L s beh → program_from_world_behaves LL w beh.

Lemma program_from_world_behaves_not_bad: forall L (LL:semantics_leakage_compatible L) w beh,
    safe_world LL w ->
    program_from_world_behaves LL w beh -> not_wrong beh.
Proof.
  intros L LL w beh ok_w H.
  inv H.
  eapply (proj1 (never_stuck_is_not_wrong _ _));
  eauto using initial_safe_world_never_stuck.
Qed.

Section wf.
Variable index: Type.
Variable order: index -> index -> Prop.
Variable wf_order : well_founded order.

Definition pair_order : nat*index -> nat*index -> Prop :=
  fun p1 p2 => (fst p1 < fst p2)%nat \/ (fst p1 = fst p2 /\ order (snd p1) (snd p2)).

Lemma pair_ind : forall (P:nat->index->Prop),
    (forall n i, (forall m j, pair_order (m,j) (n,i) -> P m j) -> P n i) ->
    forall n i, P n i.
Proof.
  intros.
  set (f:=fun p:{_:nat & index} => match p with existT x y => x end).
  set (s:=fun p:{_:nat & index} => match p with existT x y => y end).
  set (Q:=fun p:{_:nat & index} => P (f p) (s p)).
  change (Q (existT _ n i)).
  eapply well_founded_ind with (lexprod nat (fun _:nat => index) lt (fun _:nat => order)).
  - apply wf_lexprod.
    + apply lt_wf.
    + intros; apply wf_order.
  - clear n i.
    destruct x as (n & i); unfold Q, f, s; simpl.
    intros Hi.
    apply H.
    intros m j H1.
    apply (Hi (existT _ m j)).
    destruct H1 as [H1 | (H1 & H2)].
    + left; auto.
    + simpl in *; subst.
      constructor 2; auto.
Qed.
End wf.

Record SafeEqWorld { p } (pL: semantics_from_world p ) :=
  mkSafeEqWorld {
    eq_world :> world -> world -> Prop;
    _ : forall w w', eq_world w w' -> safe_world pL w /\ safe_world pL w';
  }.
Arguments mkSafeEqWorld { p } pL _ _.
Arguments eq_world { p pL _ } _ _.

Lemma eq_world_safe_world {p pL} (e: @SafeEqWorld p pL) w w' :
  e w w' -> safe_world pL w /\ safe_world pL w'.
Proof. now case e; auto. Qed.

Corollary eq_world_safe_worldL {p pL} (e: @SafeEqWorld p pL) w w' :
  e w w' -> safe_world pL w.
Proof. apply (eq_world_safe_world e w w'). Qed.

Corollary eq_world_safe_worldR {p pL} (e: @SafeEqWorld p pL) w w' :
  e w w' -> safe_world pL w'.
Proof. apply (eq_world_safe_world e w w'). Qed.

Lemma from_safe_eq_world_never_stuck p pL (eq_world: @SafeEqWorld p pL) w w' s s' :
  from_eq_world eq_world pL w w' s s' ->
  never_stuck p s /\ never_stuck p s'.
Proof.
  intros [n eq hs hs'].
  destruct (eq_world_safe_world eq_world w w' eq).
  eauto using reachable_from_safe_world_never_stuck.
Qed.

(** * Constant-time pair of states

A pair of states is a constant-time pair of states whenever starting from them executions produce the same traces.
*)
Definition constant_time_states (eq_world: relation world) {p:semantics} (pL: semantics_from_world p) : relation p.(state) :=
  λ s1 s1', forall n tr tr' s2 s2', StarN p n s1 tr s2 -> StarN p n s1' tr' s2' -> tr = tr'.

(** * Strongest same-point relation

  Two states are related only if they are reachable from equivalent worlds
  within the same number of steps and producing the same trace.
*)
Section STRONGEST_SAME_POINT.
  Import ssreflect.
  Context {P: semantics} (eq_world: relation world) (semP: semantics_from_world P).

  Variant strongest_same_point (s s': P.(state)) : Prop :=
  | SamePoint w w' i i' n tr :
      eq_world w w' ->
      initial_state_from_world semP w i ->
      initial_state_from_world semP w' i' ->
      StarN P n i tr s ->
      StarN P n i' tr s' ->
      strongest_same_point s s'.

  Lemma strongest_same_point_step a a' t b b' :
    Step P a t b ->
    Step P a' t b' ->
    strongest_same_point a a' ->
    strongest_same_point b b'.
  Proof.
    move => a_t_b a'_t_b' [w w' i i' n tr e_w_w' wi w'i' i_tr_a i'_tr_a'].
    have ib := starN_step_right _ _ i_tr_a a_t_b.
    have i'b' := starN_step_right _ _ i'_tr_a' a'_t_b'.
    econstructor; eauto.
  Qed.

End STRONGEST_SAME_POINT.

(** Consequences of strongest_same_point:
  - any leakage-compatible same-point;
  - constant-time-pair
  - never-stuck
*)
Section STRONGEST_SAME_POINT'.
  Import ssreflect.
  Context {P: semantics} (semP: semantics_leakage_compatible P) (eq_world: @SafeEqWorld P semP).

  Lemma strongest_same_pointW p p' :
    strongest_same_point eq_world semP p p' ->
    same_point semP p p'.
  Proof.
    case => w w' i i' n tr eq_w_w' wi w'i' steps steps'.
    case: {eq_w_w'} (eq_world_safe_world _ _ _ eq_w_w') => [ [j wj ok_i] [j' w'j' ok_i'] ].
    have eq_i_i' := initial_same_point _ semP _ _ _ _ _ _ wi w'i'.
    have {w wi wj} ? := initial_state_from_world_is_functional _ semP _ _ _ wi wj; subst j.
    have {w' w'i' w'j'} ? := initial_state_from_world_is_functional _ semP _ _ _ w'i' w'j'; subst j'.
    elim: n tr i steps i' steps' ok_i ok_i' {eq_i_i'} (eq_i_i' ok_i ok_i').
    - by move => tr i /starNI [-> _] i' /starNI [-> _].
    - move => n ih _ a /starNI [b] [t] [tr] [a_t_b b_tr_p ->] a' /starNI [b'] [t'] [tr'] [a'_t'_b' b'_tr'_p' eq_tr].
      move => /(never_stuck_step _ _ _ _ a_t_b) ok_b.
      move => /(never_stuck_step _ _ _ _ a'_t'_b') ok_b' eq_a_a'.
      have eq_t_t' := same_point_same_leak_length _ semP _ _ _ _ _ _ a_t_b a'_t'_b' eq_a_a'.
      have ? := trace_app_eq_right _ _ _ _ eq_t_t' eq_tr; subst tr'.
      have ? := trace_app_eq_left _ _ _ eq_tr; subst t'.
      have := same_leak_same_target _ _ _ _ _ _ _ a_t_b a'_t'_b' eq_a_a'.
      exact: (ih _ _ b_tr_p _ b'_tr'_p' ok_b ok_b').
  Qed.

  Lemma strongest_same_point_never_stuck p p' :
    strongest_same_point eq_world semP p p' ->
    never_stuck P p /\ never_stuck P p'.
  Proof.
    case => w w' i i' n tr eq_w_w' wi w'i' steps steps'.
    apply: from_safe_eq_world_never_stuck.
    econstructor; first eassumption.
    all: econstructor; eassumption.
  Qed.

  Lemma strongest_same_point_constant_time p p' :
    constant_time eq_world semP ->
    strongest_same_point eq_world semP p p' ->
    constant_time_states eq_world semP p p'.
  Proof.
    move => CT [w w' i i' n tr eq_w_w' wi w'i' steps steps'] m t t' q q' p_t_q p'_t'_q'.
    apply (trace_app_eq_right tr _ _ _ eq_refl).
    have iq := starN_trans steps p_t_q.
    have i'q' := starN_trans steps' p'_t'_q'.
    exact: (CT _ _ _ _ eq_w_w' wi w'i' _ _ _ _ _ iq i'q').
  Qed.

End STRONGEST_SAME_POINT'.

Section Cube_soundness_historic.
  
Variable (p1 p2: semantics)
         (index: Type)
         (order: index -> index -> Prop)
         (historic: Type)
         (match_states: historic -> index -> state p1 -> state p2 -> nat -> Prop)
         (htransf : state p1 -> state p2 -> historic -> historic)
         (h_init : world->historic)
         (numstep_init:nat)
         (pL1:semantics_leakage_compatible p1)
         (pL2:semantics_leakage_compatible p2)
         (eq_world: SafeEqWorld pL1).

Hypothesis Deterministic1 : Determinism.sem_deterministic p1.
Hypothesis Deterministic2 : Determinism.sem_deterministic p2.
Hypothesis FSim: counting_fsim_properties_with_historic p1 p2 index order
                                                        _ match_states 
                                                        htransf h_init
                                                        numstep_init pL1 pL2.
Hypothesis CUBE: constant_time_strong_cube_diagram_with_historic p1 p2 index order _ match_states htransf h_init numstep_init pL1 pL2.
Hypothesis CT1: constant_time eq_world pL1.
Hypothesis h_init_eq_world:
  forall w w', eq_world w w' -> h_init w = h_init w'.

Lemma match_states_never_stuck_with_historic h i a α n :
  match_states h i a α n ->
  never_stuck p1 a ->
  never_stuck p2 α.
Proof.
  eapply counting_fsim_with_historic_preserves_never_stuck; eauto.
Qed.

Theorem cube_soundness_historic : constant_time eq_world pL2.
Proof.
  unfold constant_time.
  assert (forall n i,
             forall w w' i' h a a' α α' β β' k k' T T',
                 from_eq_world eq_world pL1 w w' a a' ->
                 match_states h i a α k ->
                 match_states h i' a' α' k' ->
                 same_point pL1 a a' ->
                 same_point pL2 α α' ->
                 StarN p2 n α T β ->
                 StarN p2 n α' T' β' ->
                 T = T' /\ ((∃ r : int, final_state p1 a' r) \/ k = k')).
  {
    intros n i. pattern n,i. apply pair_ind with order; [eapply hcounting_fsim_order_wf;eauto|idtac].
    clear n i.
    intros n i Hind.
    intros w w' i' h a a' α α' β β' k k' T T' Hfrom1 Hm Hm' Hsm1 Hsm2 Hstep Hstep'.
    assert (Hsafe:(exists r, final_state p1 a r) \/ (exists t, exists b, Step p1 a t b)).
    { eapply (proj1 (from_safe_eq_world_never_stuck _ _ _ _ _ _ _ Hfrom1)); apply star_refl. }
    assert (Hsafe':(exists r, final_state p1 a' r) \/ (exists t', exists b', Step p1 a' t' b')).
    { eapply (proj2 (from_safe_eq_world_never_stuck _ _ _ _ _ _ _ Hfrom1)); apply star_refl. }
    destruct Hsafe as [Hsafe|(t & b & Hstep_a)].
    - destruct Hsafe as [r Hfinal].
      inv Hfrom1.
      exploit (same_point_final_equiv _ pL1); eauto.
      { eapply reachable_from_safe_world_never_stuck; eauto.
        eauto using eq_world_safe_worldR. }
      intros [r' Hfinal'].
      exploit (hcounting_fsim_match_final_states); eauto. intros HfinalT'.
      revert Hm'; exploit (hcounting_fsim_match_final_states); eauto. intros HfinalT Hm'.
      inv Hstep; inv Hstep'; eauto.
      eelim (Determinism.det_final_nostep); eauto. 
    - assert (Hf:forall r', ~ final_state p1 a' r').
      { red; intros.
        destruct (same_point_final_equiv _ pL1 a' a r') as [r Hfinal]; [inv Hfrom1; eauto|apply same_point_commutative;auto|auto|idtac].
        eapply reachable_from_safe_world_never_stuck; eauto.
        eauto using eq_world_safe_worldL.
        eapply (Determinism.det_final_nostep p1); eauto. }
      destruct Hsafe' as [(r' & Hff)|(t' & b' & Hstep_a')]; [eelim Hf; eauto|idtac].
      assert (t=t').
      { inv Hfrom1.
        inv X; inv X0.
        assert (t0=t1) by (eapply CT1; eauto). subst t1.
        assert (StarN p1 (S n0) s0 (t0**t) b).
        { eapply starN_step'; eauto. }
        assert (StarN p1 (S n0) s1 (t0**t') b').
        { eapply starN_step'; eauto. }
        assert (t0**t=t0**t') by (eapply CT1; eauto).
        { eapply Eapp_inv; eauto. } }
      subst t'.
      exploit hcounting_fsim_simulation; eauto.
      intros [j' Hmes' [γ' [τ' Hstar' [m' Hms']]]].
      revert Hstep_a'.
      exploit hcounting_fsim_simulation; eauto.
      intros [j Hmes [γ [τ Hstar [m Hms]]]] Hstep_a'.
      assert (Hsm:same_point pL1 b b').
      { eapply same_leak_same_target; eauto. }
      assert (Hc:τ=τ' /\ k=k').
      { apply CUBE with i i' h a a' α α' b b' γ γ' t; auto. }
      destruct Hc; subst τ'; subst k'.
      split; auto.
      assert (Hsm':same_point pL2 γ γ').
      { eapply same_leak_star_same_target; eauto. }
      assert (Hk:(k=0 \/ (0<k<=n) \/ k>n)%nat) by omega.
      destruct Hk as [Hk|[Hk | Hk]].
      + subst k.
        inv Hstar; inv Hstar'.
        eapply (Hind n j) with (a:=b) (a':=b') (α:=γ) (α':=γ'); eauto.
        * right. simpl. auto.
        * eapply from_eq_world_step_closed; eauto.
        * replace (htransf a γ h) with (htransf a' γ' h); eauto.
          eapply hcounting_historic_is_functional; eauto.
          apply same_point_commutative; auto.
          apply same_point_commutative; auto.
      + (* utilisons Hind sur (n-k) ! *)
        assert (Hn:pair_order index order (n-k,j)%nat (n,i)).
        { left; simpl; omega. }
        assert (HTmt:exists Tmt, StarN p2 (n-k)%nat γ Tmt β /\ T = τ++Tmt).
        { eapply starN_decomposition; eauto; try omega. }
        assert (HTmt':exists Tmt', StarN p2 (n-k)%nat γ' Tmt' β' /\ T' = τ++Tmt').
        { eapply starN_decomposition; eauto; try omega. }
        destruct HTmt as (Tmt & HTmt & HTeq).
        destruct HTmt' as (Tmt' & HTmt'& HTeq').
        assert (Ht:Tmt=Tmt' /\ ((∃ r : int, final_state p1 b' r) \/ m = m')).
        { eapply (Hind (n-k)%nat j Hn w w' j' (htransf a α h) b b' γ γ' β β' m); auto.
          eapply from_eq_world_step_closed; eauto.
          replace (htransf a α h) with (htransf a' α' h); eauto.
          eapply hcounting_historic_is_functional; eauto.
          apply same_point_commutative; auto. 
          apply same_point_commutative; auto. }
        destruct Ht as [Ht _].
        subst Tmt'.
        congruence.
      + clear Hsm Hsm'.        
        eapply non_cancelling_is_useless ; eauto.
  }
  intros w w' α α' Heq Hi1 Hi2 n l l' β β' Hs1 Hs2.
  exploit counting_fsim_with_historic__match_initial_states_from_world_inv; eauto using eq_world_safe_worldR.
  intros (i' & a' & I1 & I2).
  revert Hi2.
  exploit counting_fsim_with_historic__match_initial_states_from_world_inv; eauto using eq_world_safe_worldL.
  intros (i & a & I3 & I4) Hi2.
  assert (He2:from_eq_world eq_world pL1 w w' a a').
  { econstructor; eauto; econstructor; eauto using starN_refl. }
  assert (ok: never_stuck p1 a /\ never_stuck p1 a') by eauto using from_safe_eq_world_never_stuck.
  destruct ok as [ok_a ok_a'].
  assert (SM1:same_point pL1 a a') by (eapply initial_same_point; eauto).
  assert (ok: never_stuck p2 α /\ never_stuck p2 α').
  { split; eapply match_states_never_stuck_with_historic; eauto. }
  destruct ok as [ok_α ok_α'].
  assert (SM2:same_point pL2 α α') by (eapply initial_same_point; eauto).
  eapply H; eauto.
  exploit h_init_eq_world; eauto.
  intros T; rewrite T; eauto.
Qed.

  Lemma hcounting_fsim_properties_preserves_safe_world w w' :
    eq_world w w' → safe_world pL2 w ∧ safe_world pL2 w'.
  Proof.
    pose proof (counting_fsim_with_historic_preserves_never_stuck _ _ _ _ _ _ _ _ _ _ _ FSim Deterministic2) as NS.
    intros hew; destruct (eq_world_safe_world _ _ _ hew) as [ok_w ok_w'].
    split.
    - destruct ok_w as [i hi ok_i].
      exploit hcounting_fsim_match_initial_states_from_world; eauto.
      intros (idx & s2 & Hi & Hm).
      econstructor; eauto.
    - destruct ok_w' as [i hi ok_i].
      exploit hcounting_fsim_match_initial_states_from_world; eauto.
      intros (idx & s2 & Hi & Hm).
      econstructor; eauto.
  Qed.

  Corollary cube_with_historic_ct_preservation :
    exists safe_eq_world2,
      let eq_world2 : SafeEqWorld pL2 := mkSafeEqWorld pL2 eq_world safe_eq_world2 in
      constant_time eq_world2 pL2.
  Proof.
    exists hcounting_fsim_properties_preserves_safe_world.
    exact cube_soundness_historic.
  Qed.

End Cube_soundness_historic.

Section Cube_soundness_v2.
  
Variable (p1 p2: semantics)
         (index: Type)
         (order: index -> index -> Prop)
         (match_states: index -> state p1 -> state p2 -> nat -> Prop)
         (numstep_init:nat)
         (pL1:semantics_leakage_compatible p1)
         (pL2:semantics_leakage_compatible p2)
         (eq_world: SafeEqWorld pL1).

Hypothesis Deterministic1 : Determinism.sem_deterministic p1.
Hypothesis Deterministic2 : Determinism.sem_deterministic p2.
Hypothesis FSim: counting_fsim_properties p1 p2 index order match_states numstep_init pL1 pL2.
Hypothesis CUBE: constant_time_strong_cube_diagram p1 p2 index order match_states numstep_init pL1 pL2.
Hypothesis CT1: constant_time eq_world pL1.

Lemma match_states_never_stuck i a α n :
  match_states i a α n ->
  never_stuck p1 a ->
  never_stuck p2 α.
Proof.
  eapply counting_fsim_preserves_never_stuck; eauto.
Qed.


Theorem cube_soundness_v2 : constant_time eq_world pL2.
Proof.
  unfold constant_time.
  assert (forall n i,
             forall w w' i' a a' α α' β β' k k' T T',
                 from_eq_world eq_world pL1 w w' a a' ->
                 match_states i a α k ->
                 match_states i' a' α' k' ->
                 same_point pL1 a a' ->
                 same_point pL2 α α' ->
                 StarN p2 n α T β ->
                 StarN p2 n α' T' β' ->
                 T = T' /\ ((∃ r : int, final_state p1 a' r) \/ k = k')).
  {
    intros n i. pattern n,i. apply pair_ind with order; [eapply counting_fsim_order_wf;eauto|idtac].
    clear n i.
    intros n i Hind.
    intros w w' i' a a' α α' β β' k k' T T' Hfrom1 Hm Hm' Hsm1 Hsm2 Hstep Hstep'.
    assert (Hsafe:(exists r, final_state p1 a r) \/ (exists t, exists b, Step p1 a t b)).
    { eapply (proj1 (from_safe_eq_world_never_stuck _ _ _ _ _ _ _ Hfrom1)); apply star_refl. }
    assert (Hsafe':(exists r, final_state p1 a' r) \/ (exists t', exists b', Step p1 a' t' b')).
    { eapply (proj2 (from_safe_eq_world_never_stuck _ _ _ _ _ _ _ Hfrom1)); apply star_refl. }
    destruct Hsafe as [Hsafe|(t & b & Hstep_a)].
    - destruct Hsafe as [r Hfinal].
      inv Hfrom1.
      exploit (same_point_final_equiv _ pL1); eauto.
      { eapply reachable_from_safe_world_never_stuck; eauto.
        eauto using eq_world_safe_worldR. }
      intros [r' Hfinal'].
      exploit (counting_fsim_match_final_states); eauto. intros HfinalT'.
      revert Hm'; exploit (counting_fsim_match_final_states); eauto. intros HfinalT Hm'.
      inv Hstep; inv Hstep'; eauto.
      eelim (Determinism.det_final_nostep); eauto. 
    - assert (Hf:forall r', ~ final_state p1 a' r').
      { red; intros.
        destruct (same_point_final_equiv _ pL1 a' a r') as [r Hfinal]; [inv Hfrom1; eauto|apply same_point_commutative;auto|auto|idtac].
        eapply reachable_from_safe_world_never_stuck; eauto.
        eauto using eq_world_safe_worldL.
        eapply (Determinism.det_final_nostep p1); eauto. }
      destruct Hsafe' as [(r' & Hff)|(t' & b' & Hstep_a')]; [eelim Hf; eauto|idtac].
      assert (t=t').
      { inv Hfrom1.
        inv X; inv X0.
        assert (t0=t1) by (eapply CT1; eauto). subst t1.
        assert (StarN p1 (S n0) s0 (t0**t) b).
        { eapply starN_step'; eauto. }
        assert (StarN p1 (S n0) s1 (t0**t') b').
        { eapply starN_step'; eauto. }
        assert (t0**t=t0**t') by (eapply CT1; eauto).
        { eapply Eapp_inv; eauto. } }
      subst t'.
      exploit counting_fsim_simulation; eauto.
      intros [j' Hmes' [γ' [τ' Hstar' [m' Hms']]]].
      revert Hstep_a'.
      exploit counting_fsim_simulation; eauto.
      intros [j Hmes [γ [τ Hstar [m Hms]]]] Hstep_a'.
      assert (Hsm:same_point pL1 b b').
      { eapply same_leak_same_target; eauto. }
      assert (Hc:τ=τ' /\ k=k').
      { apply CUBE with i i' a a' α α' b b' γ γ' t; auto. }
      destruct Hc; subst τ'; subst k'.
      split; auto.
      assert (Hsm':same_point pL2 γ γ').
      { eapply same_leak_star_same_target; eauto. }
      assert (Hk:(k=0 \/ (0<k<=n) \/ k>n)%nat) by omega.
      destruct Hk as [Hk|[Hk | Hk]].
      + subst k.
        inv Hstar; inv Hstar'.
        eapply (Hind n j) with (a:=b) (a':=b') (α:=γ) (α':=γ'); eauto.
        * right. simpl. auto.
        * eapply from_eq_world_step_closed; eauto.
      + (* utilisons Hind sur (n-k) ! *)
        assert (Hn:pair_order index order (n-k,j)%nat (n,i)).
        { left; simpl; omega. }
        assert (HTmt:exists Tmt, StarN p2 (n-k)%nat γ Tmt β /\ T = τ++Tmt).
        { eapply starN_decomposition; eauto; try omega. }
        assert (HTmt':exists Tmt', StarN p2 (n-k)%nat γ' Tmt' β' /\ T' = τ++Tmt').
        { eapply starN_decomposition; eauto; try omega. }
        destruct HTmt as (Tmt & HTmt & HTeq).
        destruct HTmt' as (Tmt' & HTmt'& HTeq').
        assert (Ht:Tmt=Tmt' /\ ((∃ r : int, final_state p1 b' r) \/ m = m')).
        { eapply (Hind (n-k)%nat j Hn w w' j' b b' γ γ' β β' m); auto.
          eapply from_eq_world_step_closed; eauto. }
        destruct Ht as [Ht _].
        subst Tmt'.
        congruence.
      + clear Hsm Hsm'.        
        eapply non_cancelling_is_useless ; eauto.
  }
  intros w w' α α' Heq Hi1 Hi2 n l l' β β' Hs1 Hs2.
  exploit counting_fsim_match_initial_states_from_world_inv; eauto using eq_world_safe_worldR.
  intros (i' & a' & I1 & I2).
  revert Hi2.
  exploit counting_fsim_match_initial_states_from_world_inv; eauto using eq_world_safe_worldL.
  intros (i & a & I3 & I4) Hi2.
  assert (He2:from_eq_world eq_world pL1 w w' a a').
  { econstructor; eauto; econstructor; eauto using starN_refl. }
  assert (ok: never_stuck p1 a /\ never_stuck p1 a') by eauto using from_safe_eq_world_never_stuck.
  destruct ok as [ok_a ok_a'].
  assert (SM1:same_point pL1 a a') by (eapply initial_same_point; eauto).
  assert (ok: never_stuck p2 α /\ never_stuck p2 α').
  { split; eapply match_states_never_stuck; eauto. }
  destruct ok as [ok_α ok_α'].
  assert (SM2:same_point pL2 α α') by (eapply initial_same_point; eauto).
  eapply H; eauto.
Qed.

  Lemma counting_fsim_properties_preserves_safe_world w w' :
    eq_world w w' → safe_world pL2 w ∧ safe_world pL2 w'.
  Proof.
    pose proof (counting_fsim_preserves_never_stuck _ _ _ _ _ _ _ _ FSim Deterministic2) as NS.
    intros hew; destruct (eq_world_safe_world _ _ _ hew) as [ok_w ok_w'].
    split.
    - destruct ok_w as [i hi ok_i].
      exploit counting_fsim_match_initial_states_from_world; eauto.
      intros (idx & s2 & Hi & Hm).
      econstructor; eauto.
    - destruct ok_w' as [i hi ok_i].
      exploit counting_fsim_match_initial_states_from_world; eauto.
      intros (idx & s2 & Hi & Hm).
      econstructor; eauto.
  Qed.

  Corollary strong_cube_ct_preservation :
    exists safe_eq_world2,
      let eq_world2 : SafeEqWorld pL2 := mkSafeEqWorld pL2 eq_world safe_eq_world2 in
      constant_time eq_world2 pL2.
  Proof.
    exists counting_fsim_properties_preserves_safe_world.
    exact cube_soundness_v2.
  Qed.

End Cube_soundness_v2.

Section Cube_soundness_v1.
  
Variable (p1 p2: semantics)
         (index: Type)
         (order: index -> index -> Prop)
         (match_states: index -> state p1 -> state p2 -> nat -> Prop)
         (numstep_init: nat)
         (pL1:semantics_leakage_compatible p1)
         (pL2:semantics_leakage_compatible p2)
         (eq_world: SafeEqWorld pL1).

Hypothesis Deterministic1 : Determinism.sem_deterministic p1.
Hypothesis Deterministic2 : Determinism.sem_deterministic p2.
Hypothesis FSim: strong_counting_fsim_properties p1 p2 index order match_states numstep_init pL1 pL2.
Hypothesis CUBE: constant_time_cube_diagram p1 p2 index order match_states numstep_init pL1 pL2.
Hypothesis CT1: constant_time eq_world pL1.

Theorem cube_soundness : constant_time eq_world pL2.
Proof.
  eapply cube_soundness_v2; eauto.
  intros H i i' a a' α α' b b' β β' k k' t τ τ'
         Hm1 Hm2 Hsm1 Hsm2 Hstep Hstep' Hstar Hstar'.
  assert (k = k') by (eapply match_states_step_is_functional; eauto).
  subst k'; split; auto.
  assert (Hc:counting_fsim_properties p1 p2 index order match_states numstep_init pL1 pL2) by eauto.
  apply (CUBE Hc i i' a a' α α' b b' β β' k t τ τ'); auto.
Qed.

End Cube_soundness_v1.

Section LOCKSTEP_CUBE.

  Definition lockstep_constant_time_cube_diagram (p1 p2: semantics)
             (index: Type)
             (order: index -> index -> Prop)
             (match_states: index -> state p1 -> state p2 -> nat -> Prop)
             (numstep_init: nat)
             (pL1:semantics_leakage_compatible p1)
             (pL2:semantics_leakage_compatible p2) : Prop :=  
    counting_fsim_properties p1 p2 index order match_states numstep_init pL1 pL2 -> 
    forall i i' a a' α α' b b' β β' t τ τ',
      match_states i a α 1%nat ->
      match_states i' a' α' 1%nat ->
      same_point pL1 a a' ->
      same_point pL2 α α' ->
      Step p1 a t b ->  
      Step p1 a' t b' ->
      Step p2 α τ β -> 
      Step p2 α' τ' β' ->
      τ = τ'.

  Variable (p1 p2: semantics)
           (index: Type)
           (order: index -> index -> Prop)
           (match_states: index -> state p1 -> state p2 -> nat -> Prop)
           (numstep_init: nat)
           (pL1:semantics_leakage_compatible p1)
           (pL2:semantics_leakage_compatible p2)
           (eq_world: SafeEqWorld pL1).

  Hypothesis Deterministic1 : Determinism.sem_deterministic p1.
  Hypothesis Deterministic2 : Determinism.sem_deterministic p2.
  Hypothesis FSim: strong_counting_fsim_properties p1 p2 index order match_states numstep_init pL1 pL2.
  Hypothesis LockstepFsim: forall i s sigma k, match_states i s sigma k -> k = 1%nat.
  Hypothesis CUBE: lockstep_constant_time_cube_diagram p1 p2 index order match_states numstep_init pL1 pL2.
  Hypothesis CT1: constant_time eq_world pL1.

  Theorem lockstep_cube_soundness : constant_time eq_world pL2.
  Proof.
    eapply (cube_soundness _ _ _ _ _ _ _ _ _ Deterministic1 Deterministic2); eauto.
    red; intros. exploit LockstepFsim; eauto. intros; subst k.
    inv H7; inv H6. inv H10; inv H11. traceEq.
    eapply CUBE with (a := a) (a' := a'); eauto.
  Qed.

End LOCKSTEP_CUBE.

Lemma prefix_same_length_eq:
  forall t1 t1' t2 t2',
    t1 ** t1' = t2 ** t2' ->
    length t1 = length t2 ->
    t1 = t2 /\ t1' = t2'.
Proof.
  induction t1; intros.
  - destruct t2; simpl in H, H0; split; try congruence.
  - destruct t2; simpl in H0; try congruence.
    unfold Eapp in H.
    repeat rewrite <- app_comm_cons in H.
    assert (t1 ++ t1' = t2 ++ t2') by congruence.
    exploit IHt1; eauto.
    intros [XA XB]. subst t2; subst t2'.
    split; congruence.
Qed.

Lemma same_point_starN:
  forall p (pL: semantics_leakage_compatible p) n a a' (HCT: ∀ (l l' : trace) (s2 s2' : state p), Star p a l s2 → Star p a' l' s2' → Datatypes.length l = Datatypes.length l' → l = l') t t' b b',
    StarN p n a t b ->
    StarN p n a' t' b' ->
    same_point pL a a' ->
    length t = length t'.
Proof.
  induction n; intros.
  - inv H; inv H0; reflexivity.
  - inv H; inv H0.
    exploit (IHn s' s'0); eauto.
    + intros. exploit (HCT (t1 ** l) (t0 ** l')); eauto.
      * econstructor; eauto.
      * econstructor; eauto.
      * repeat rewrite app_length.
        rewrite H6. exploit (same_point_same_leak_length _ pL a a'); eauto.
      * exploit (same_point_same_leak_length _ pL a a'); eauto. intros.
        exploit prefix_same_length_eq; eauto.
        intros [HA HB]; auto.
    + exploit (same_point_same_leak_length _ pL a a'); eauto. intros.
      exploit (HCT t1 t0); eauto.
      * eapply star_one; eauto.
      * eapply star_one; eauto.
      * intros. subst t0.
        eapply same_leak_same_target with (a := a) (a' := a'); eauto.
    + intros. exploit (same_point_same_leak_length _ pL a a'); eauto. intros.
      repeat rewrite app_length. omega.
Qed.

  Lemma starN_cut:
    forall genv state step (ge: genv) n (s1: state) t s2,
      starN step ge n s1 t s2 ->
      forall k, (k <= n)%nat ->
           exists t1 t2 s3, starN step ge k s1 t1 s3 /\
                       starN step ge (n - k)%nat s3 t2 s2 /\
                       t = t1 ** t2.
  Proof.
    induction 1; intros.
    - assert (k = O) by omega; subst k; simpl.
      exists E0; exists E0; exists s; repeat split; econstructor.
    - destruct k.
      + exists E0; exists (t1 ** t2); exists s; repeat split; try econstructor; eauto.
      + assert (k <= n)%nat by omega.
        exploit IHstarN; eauto.
        intros [t3 [t4 [s3 [HA [HB HC]]]]].
        exists (t1 ** t3); exists t4; exists s3; repeat split; auto.
        * econstructor; eauto.
        * subst t2. unfold Eapp. rewrite <- app_assoc. auto.
  Qed.

  Lemma never_stuck_lem1 {p} (pL: semantics_from_world p) :
    forall w s t s',
      safe_world pL w ->
      initial_state_from_world pL w s ->
      Star p s t s' ->
      Nostep p s' ->
      (forall r, ~ final_state p s' r) ->
      False.
  Proof.
    intros w s t s' S H H0 H1 H2.
    elim (initial_safe_world_never_stuck _ _ _ H S t s'); auto.
    - intros (rr,Hf); elim H2 with rr; assumption.
    - intros (t1 & s'' & Hs); eelim H1; eauto.
  Qed.

Section ABOUT_CONSTANT_TIMENESS.

  Definition constant_time' (eq_world: world -> world -> Prop) {p:semantics} (pL:semantics_from_world p) :=
    forall w w' s1 s1', eq_world w w' ->
                        initial_state_from_world pL w s1 ->
                        initial_state_from_world pL w' s1' ->
                        forall l l' s2 s2', Star p s1 l s2 ->
                                            Star p s1' l' s2' ->
                                            length l = length l' ->
                                            l = l'.

  Definition constant_time_beh (eq_world: world -> world -> Prop) {p:semantics} (pL:semantics_from_world p) :=
    forall w w' beh beh', eq_world w w' ->
                     program_from_world_behaves pL w beh ->
                     program_from_world_behaves pL w' beh' ->
                     match beh, beh' with
                     | Terminates t r, Terminates t' r' => t = t'
                     | Diverges t, Diverges t' => t = t'
                     | Reacts T, Reacts T' => traceinf_sim T T'
                     | Goes_wrong t, Goes_wrong t' => t = t'
                     | _, _ => False
                     end.

  Variable (p: semantics)
           (pL:semantics_leakage_compatible p)
           (eq_world: SafeEqWorld pL).

  Theorem CT'_CT:
    constant_time' eq_world pL ->
    constant_time eq_world pL.
  Proof.
    unfold constant_time; unfold constant_time'.
    intros H w w' s1 s1' H0 H1 H2 n l l' s2 s2' H3 H4.
    eapply H; eauto.
    - eapply starN_star; eauto.
    - eapply starN_star; eauto.
    - destruct (eq_world_safe_world _ _ _ H0).
      eapply same_point_starN; eauto.
      eapply initial_same_point; eauto using initial_safe_world_never_stuck.
  Qed.

  Theorem CT_CT':
    constant_time eq_world pL ->
    constant_time' eq_world pL.
  Proof.
    unfold constant_time; unfold constant_time'; intros.
    generalize (star_starN H3). intros [n HstarN].
    generalize (star_starN H4). intros [n' HstarN'].
    assert (Hleq: (n <= n')%nat \/ (n' <= n)%nat) by omega.
    destruct Hleq as [Hleq | Hleq].
    - exploit starN_cut; eauto.
      intros [t1' [t2' [s3' [HstarN1' [HstarN2' Htrace']]]]].
      assert (l = t1') by (eapply H; eauto).
      subst t1'.
      assert (Hlength: (length l' = length (l ** t2'))%nat) by congruence.
      rewrite app_length in Hlength.
      rewrite H5 in Hlength.
      assert (length t2' = O) by omega.
      destruct t2'; simpl in H6; try congruence.
      traceEq.
    - revert HstarN; intro HstarN.
      exploit starN_cut; eauto.
      intros [t1 [t2 [s3 [HstarN1 [HstarN2 Htrace]]]]].
      assert (t1 = l') by (eapply H; eauto).
      subst t1.
      assert (Hlength: (length l = length (l' ** t2))%nat) by congruence.
      rewrite app_length in Hlength.
      rewrite H5 in Hlength.
      assert (length t2 = O) by omega.
      destruct t2; simpl in H6; try congruence.
      traceEq.
  Qed.

  Hypothesis FINAL_NOSTEP: ∀ (s : state p) (r : int), final_state p s r → Nostep p s.

  Lemma forever_silent_starN:
    forall genv state (step: genv -> state -> trace -> state -> Prop) ge n s,
      forever_silent step ge s ->
      exists s', starN step ge n s E0 s' /\ forever_silent step ge s'.
  Proof.
    induction n; intros.
    - exists s. split; auto. econstructor.
    - inv H. exploit IHn; eauto.
      intros [s' [HA HB]].
      exists s'; split; auto.
      econstructor; eauto.
  Qed.

  Lemma forever_reactive_starN:
    forall genv state (step: genv -> state -> trace -> state -> Prop) ge n s T,
      forever_reactive step ge s T ->
      exists t T' s', starN step ge n s t s' /\ forever_reactive step ge s' T' /\ T = t *** T'.
  Proof.
    induction n; intros.
    - exists E0; exists T; exists s. split; auto. econstructor.
    - inv H. inv H0; try congruence.
      assert (forever_reactive step ge s0 (t2 *** T0)).
      { destruct (classic (t2 = E0)).
        - subst t2. simpl. inv H2.
          econstructor; eauto.
          replace t with (E0 ** t) by traceEq.
          eapply star_trans; eauto.
        - econstructor; eauto. }
      exploit IHn; eauto.
      intros [t [T' [s' [HA [HB HC]]]]].
      exists (t1 ** t). exists T'; exists s'. repeat split; auto.
      + econstructor; eauto.
      + repeat rewrite Eappinf_assoc.
        rewrite HC. reflexivity.
  Qed.

  Lemma starN_trans:
    forall genv state (step: genv -> state -> trace -> state -> Prop) ge n1 s1 t1 s2 n2 t2 s3,
      starN step ge n1 s1 t1 s2 ->
      starN step ge n2 s2 t2 s3 ->
      starN step ge (n1 + n2)%nat s1 (t1 ** t2) s3.
  Proof.
    induction 1; intros.
    - simpl; auto.
    - econstructor; eauto.
      subst t. eapply Eapp_assoc.
  Qed.

  Lemma CT_traceinf_sim':
    forall p s T s' T',
      Forever_reactive p s T ->
      Forever_reactive p s' T' ->
      (forall n t s1 t' s1', StarN p n s t s1 ->
                        StarN p n s' t' s1' ->
                        t = t') ->
      traceinf_sim' T T'.
  Proof.
    cofix COINDHYP; intros.
    inv H; inv H0.
    generalize (star_starN H2). intros [n1 HstarN1].
    generalize (star_starN H). intros [n2 HstarN2].
    assert (Hlt: (n1 <= n2 \/ n2 <= n1)%nat) by omega.
    destruct Hlt as [Hlt | Hlt].
    - generalize (starN_cut _ _ _ _ _ _ _ _ HstarN2 _ Hlt). intros [t1 [t2 [s1' [HA [HB HC]]]]].
      subst t0. rewrite Eappinf_assoc.
      generalize (H1 n1 _ _ _ _ HstarN1 HA).
      intro; subst t1.
      econstructor; eauto.
      assert (Hreact2: Forever_reactive p0 s1' (t2 *** T)).
      { inv H6. rewrite <- Eappinf_assoc.
        econstructor; eauto.
        - eapply star_trans; eauto.
          eapply starN_star; eauto.
        - destruct t2; simpl; try congruence.
          intro. inv H6. }
      eapply COINDHYP; eauto.
      intros. exploit (H1 (n1 + n)%nat (t ** t0)).
      + eapply starN_trans; eauto.
      + eapply starN_trans; eauto.
      + eapply Eapp_inv.
    - revert HstarN1; intro HstarN1.
      generalize (starN_cut _ _ _ _ _ _ _ _ HstarN1 _ Hlt). intros [t1 [t2 [s1' [HA [HB HC]]]]].
      subst t. rewrite Eappinf_assoc.
      generalize (H1 n2 _ _ _ _ HA HstarN2).
      intro; subst t0.
      econstructor; eauto.
      assert (Hreact1: Forever_reactive p0 s1' (t2 *** T0)).
      { inv H4. rewrite <- Eappinf_assoc.
        econstructor; eauto.
        - eapply star_trans; eauto.
          eapply starN_star; eauto.
        - destruct t2; simpl; try congruence.
          intro. inv H4. }
      eapply COINDHYP; eauto.
      intros. exploit (H1 (n2 + n)%nat (t1 ** t)).
      + eapply starN_trans; eauto.
      + eapply starN_trans; eauto.
      + eapply Eapp_inv.
  Qed.

  Lemma CT_traceinf_sim:
    forall p s T s' T',
      Forever_reactive p s T ->
      Forever_reactive p s' T' ->
      (forall n t s1 t' s1', StarN p n s t s1 ->
                        StarN p n s' t' s1' ->
                        t = t') ->
      traceinf_sim T T'.
  Proof.
    intros. eapply traceinf_sim'_sim.
    eapply CT_traceinf_sim'; eauto.
  Qed.      

  Theorem CT_beh:
    constant_time eq_world pL ->
    constant_time_beh eq_world pL.
  Proof.
    red.
    intros H w w' beh beh' H0 H1 H2.
    destruct (eq_world_safe_world _ _ _ H0) as [ ok_w ok_w' ].
    inv H1; inv H2.
    - inv H4; inv H5.
      + (* Terminates/Terminates *)
        generalize (star_starN H2). intros [n1 HstarN1].
        generalize (star_starN H4). intros [n2 HstarN2].
        assert (Hleq: (n1 <= n2 \/ n2 <= n1)%nat) by omega.
        assert (ok: never_stuck p s /\ never_stuck p s0) by eauto using initial_safe_world_never_stuck.
        destruct ok as [ ok_s ok_s0 ].
        destruct Hleq as [Hleq | Hleq].
        * exploit starN_cut; eauto. intros [t1 [t2 [s1 [HstarN21 [HstarN22 Hteq]]]]].
          subst t0. 
          generalize (H _ _ _ _ H0 H3 H1 _ _ _ _ _ HstarN1 HstarN21).
          intro; subst t1.
          generalize (initial_same_point _ _ _ _ _ _ ok_s ok_s0 H3 H1). intro Hinitsp.
          generalize (same_leak_star_same_target _ _ _ _ _ _ _ _ HstarN1 HstarN21 Hinitsp). intros Hfinsp.
          assert (Hn_s1: never_stuck p s1).
          { eauto using never_stuck_star, starN_star. }
          exploit (same_point_final_equiv p pL s' s1); eauto.
          intros [r' Hfinal].
          inv HstarN22; try (traceEq; fail).
          elim (FINAL_NOSTEP _ _ Hfinal _ _ H8).
        * revert HstarN1; intro HstarN1.
          exploit starN_cut; eauto. intros [t1 [t2 [s1 [HstarN11 [HstarN12 Hteq]]]]].
          subst t. 
          generalize (H _ _ _ _ H0 H3 H1 _ _ _ _ _ HstarN11 HstarN2).
          intro; subst t1.
          generalize (initial_same_point _ _ _ _ _ _ ok_s ok_s0 H3 H1). intro Hinitsp.
          generalize (same_leak_star_same_target _ _ _ _ _ _ _ _ HstarN11 HstarN2 Hinitsp). intros Hfinsp.
          eapply same_point_commutative in Hfinsp.
          assert (Hn_s1: never_stuck p s1).
          { eauto using never_stuck_star, starN_star. }
          exploit same_point_final_equiv; eauto.
          intros [r' Hfinal].
          inv HstarN12; try (traceEq; fail).
          elim (FINAL_NOSTEP _ _ Hfinal _ _ H8).
      + (* Terminates/Forever_silent *)
        generalize (star_starN H2). intros [n1 HstarN1].
        generalize (star_starN H4). intros [n2 HstarN2].
        assert (Hleq: (n1 <= n2 \/ n2 <= n1)%nat) by omega.
        assert (ok: never_stuck p s /\ never_stuck p s0) by eauto using initial_safe_world_never_stuck.
        destruct ok as [ ok_s ok_s0 ].
        destruct Hleq as [Hleq | Hleq].
        * exploit starN_cut; eauto. intros [t1 [t2 [s1 [HstarN21 [HstarN22 Hteq]]]]].
          subst t0. 
          generalize (H _ _ _ _ H0 H3 H1 _ _ _ _ _ HstarN1 HstarN21).
          intro; subst t1.
          generalize (initial_same_point _ _ _ _ _ _ ok_s ok_s0 H3 H1). intro Hinitsp.
          generalize (same_leak_star_same_target _ _ _ _ _ _ _ _ HstarN1 HstarN21 Hinitsp). intros Hfinsp.
          assert (Hn_s1: never_stuck p s1).
          { eauto using never_stuck_star, starN_star. }
          exploit same_point_final_equiv; eauto.
          intros [r' Hfinal].
          inv HstarN22.
          { inv H7. elim (FINAL_NOSTEP _ _ Hfinal _ _ H5). }
          { elim (FINAL_NOSTEP _ _ Hfinal _ _ H8). }
        * generalize (forever_silent_starN _ _ _ _ (n1 - n2)%nat _ H7).
          intros [s'1 [HA HB]]. assert (HstarN2': StarN p n1 s0 t0 s'1).
          { replace n1 with (n2 + (n1 - n2))%nat by omega.
            replace t0 with (t0 ** E0) by traceEq.
            eapply starN_trans; eauto. }
          generalize (H _ _ _ _ H0 H3 H1 _ _ _ _ _ HstarN1 HstarN2').
          intro; subst t0.
          generalize (initial_same_point _ _ _ _ _ _ ok_s ok_s0 H3 H1). intro Hinitsp.
          generalize (same_leak_star_same_target _ _ _ _ _ _ _ _ HstarN1 HstarN2' Hinitsp). intros Hfinsp.
          assert (Hn_s1: never_stuck p s'1).
          { eauto using never_stuck_star, starN_star. }
          exploit same_point_final_equiv; eauto.
          intros [r' Hfinal].
          inv HB. elim (FINAL_NOSTEP _ _ Hfinal _ _ H5).
      + (* Terminates/Forever_reactive *)
        assert (ok: never_stuck p s /\ never_stuck p s0) by eauto using initial_safe_world_never_stuck.
        destruct ok as [ ok_s ok_s0 ].
        generalize (star_starN H2). intros [n HstarN1].
        generalize (forever_reactive_starN _ _ _ _ n _ _ H4).
        intros [t' [T' [s2 [HA [HB HC]]]]].
        generalize (H _ _ _ _ H0 H3 H1 _ _ _ _ _ HstarN1 HA).
        intro; subst t'.
        generalize (initial_same_point _ _ _ _ _ _ ok_s ok_s0 H3 H1). intro Hinitsp.
        generalize (same_leak_star_same_target _ _ _ _ _ _ _ _ HstarN1 HA Hinitsp). intros Hfinsp.
        assert (Hn_s2: never_stuck p s2).
        { eauto using never_stuck_star, starN_star. }
        exploit same_point_final_equiv; eauto.
        intros [r' Hfinal].
        inv HB. inv H5; try congruence.
        elim (FINAL_NOSTEP _ _ Hfinal _ _ H9).
      + (* Terminates/Goes_wrong *)
        eelim never_stuck_lem1; eauto using eq_world_safe_worldR.
      + (* Forever_silent/Terminates *)
        generalize (star_starN H2). intros [n1 HstarN1].
        generalize (star_starN H4). intros [n2 HstarN2].
        assert (Hleq: (n1 <= n2 \/ n2 <= n1)%nat) by omega.
        assert (ok: never_stuck p s /\ never_stuck p s0) by eauto using initial_safe_world_never_stuck.
        destruct ok as [ ok_s ok_s0 ].
        destruct Hleq as [Hleq | Hleq].
        * generalize (forever_silent_starN _ _ _ _ (n2 - n1)%nat _ H6).
          intros [s'1 [HA HB]]. assert (HstarN1': StarN p n2 s t s'1).
          { replace n2 with (n1 + (n2 - n1))%nat by omega.
            replace t with (t ** E0) by traceEq.
            eapply starN_trans; eauto. }
          generalize (H _ _ _ _ H0 H3 H1 _ _ _ _ _ HstarN1' HstarN2).
          intro; subst t0.
          generalize (initial_same_point _ _ _ _ _ _ ok_s ok_s0 H3 H1). intro Hinitsp.
          generalize (same_leak_star_same_target _ _ _ _ _ _ _ _ HstarN1' HstarN2 Hinitsp). intros Hfinsp.
          eapply same_point_commutative in Hfinsp.
          assert (Hn_s1: never_stuck p s'1).
          { eauto using never_stuck_star, starN_star. }
          exploit same_point_final_equiv; eauto.
          intros [r' Hfinal].
          inv HB. elim (FINAL_NOSTEP _ _ Hfinal _ _ H5).
        * revert HstarN1; intro HstarN1.
          exploit starN_cut; eauto. intros [t1 [t2 [s1 [HstarN11 [HstarN12 Hteq]]]]].
          subst t.
          generalize (H _ _ _ _ H0 H3 H1 _ _ _ _ _ HstarN11 HstarN2).
          intro; subst t0.
          generalize (initial_same_point _ _ _ _ _ _ ok_s ok_s0 H3 H1). intro Hinitsp.
          generalize (same_leak_star_same_target _ _ _ _ _ _ _ _ HstarN11 HstarN2 Hinitsp). intros Hfinsp.
          eapply same_point_commutative in Hfinsp.
          assert (Hn_s1: never_stuck p s1).
          { eauto using never_stuck_star, starN_star. }
          exploit same_point_final_equiv; eauto.
          intros [r' Hfinal].
          inv HstarN12.
          { inv H6. elim (FINAL_NOSTEP _ _ Hfinal _ _ H5). }
          { elim (FINAL_NOSTEP _ _ Hfinal _ _ H8). }
      + (* Forever_silent/Forever_silent *)
        generalize (star_starN H2). intros [n1 HstarN1].
        generalize (star_starN H4). intros [n2 HstarN2].
        assert (Hleq: (n1 <= n2 \/ n2 <= n1)%nat) by omega.
        destruct Hleq as [Hleq | Hleq].
        * generalize (forever_silent_starN _ _ _ _ (n2 - n1)%nat _ H6).
          intros [s'1 [HA HB]]. assert (HstarN1': StarN p n2 s t s'1).
          { replace n2 with (n1 + (n2 - n1))%nat by omega.
            replace t with (t ** E0) by traceEq.
            eapply starN_trans; eauto. }
          eapply H; eauto.
        * generalize (forever_silent_starN _ _ _ _ (n1 - n2)%nat _ H7).
          intros [s'1 [HA HB]]. assert (HstarN2': StarN p n1 s0 t0 s'1).
          { replace n1 with (n2 + (n1 - n2))%nat by omega.
            replace t0 with (t0 ** E0) by traceEq.
            eapply starN_trans; eauto. }
          eapply H; eauto.
      + (* Forever_silent/Forever_reactive *)
        generalize (star_starN H2). intros [n1 HstarN1].
        generalize (forever_reactive_starN _ _ _ _ n1 _ _ H4).
        intros [t' [T' [s1' [HA [HB HC]]]]].
        exploit H; eauto. intro; subst t'.
        inv HB. generalize (star_starN H5). intros [n2 HC].
        assert (HD: StarN p (n1 + n2)%nat s0 (t ** t0) s2) by (eapply starN_trans; eauto).
        generalize (forever_silent_starN _ _ _ _ n2 _ H6). intros [s2' [HE HF]].
        assert (HG: StarN p (n1 + n2)%nat s (t ** E0) s2') by (eapply starN_trans; eauto).
        exploit H; eauto.  intros.
        elim H7. exploit trace_app_eq_right; eauto.
      + (* Forever_reactive/Goes_wrong *)
        eelim never_stuck_lem1; eauto using eq_world_safe_worldR.
      + (* Forever_reactive/Terminates *)
        assert (ok: never_stuck p s /\ never_stuck p s0) by eauto using initial_safe_world_never_stuck.
        destruct ok as [ ok_s ok_s0 ].
        generalize (star_starN H4). intros [n HstarN2].
        generalize (forever_reactive_starN _ _ _ _ n _ _ H2).
        intros [t' [T' [s2 [HA [HB HC]]]]].
        generalize (H _ _ _ _ H0 H3 H1 _ _ _ _ _ HA HstarN2).
        intro; subst t'.
        generalize (initial_same_point _ _ _ _ _ _ ok_s ok_s0 H3 H1). intro Hinitsp.
        generalize (same_leak_star_same_target _ _ _ _ _ _ _ _ HA HstarN2 Hinitsp). intros Hfinsp.
        eapply same_point_commutative in Hfinsp.
        assert (Hn_s1: never_stuck p s2).
        { eauto using never_stuck_star, starN_star. }
        exploit same_point_final_equiv; eauto.
        intros [r' Hfinal].
        inv HB. inv H5; try congruence.
        elim (FINAL_NOSTEP _ _ Hfinal _ _ H9).
      + (* Forever_reactive/Forever_silent *)
        generalize (star_starN H4). intros [n1 HstarN2].
        generalize (forever_reactive_starN _ _ _ _ n1 _ _ H2).
        intros [t' [T' [s1' [HA [HB HC]]]]].
        exploit H; eauto. intro; subst t'.
        inv HB. generalize (star_starN H5). intros [n2 HC].
        assert (HD: StarN p (n1 + n2)%nat s (t ** t0) s2) by (eapply starN_trans; eauto).
        generalize (forever_silent_starN _ _ _ _ n2 _ H6). intros [s2' [HE HF]].
        assert (HG: StarN p (n1 + n2)%nat s0 (t ** E0) s2') by (eapply starN_trans; eauto).
        exploit H; eauto.  intros.
        elim H7. exploit trace_app_eq_right; eauto.
      + (* Forever_reactive/Forever_reactive *)
        eapply CT_traceinf_sim; eauto.
      + (* Forever_reactive/Goes_wrong *)
        eelim never_stuck_lem1; eauto using eq_world_safe_worldR.
      + (* Goes_wrong/Terminates *)
        elim never_stuck_lem1 with pL w s t s'; eauto using eq_world_safe_worldL.
      + (* Goes_wrong/Forever_silent *)
        elim never_stuck_lem1 with pL w s t s'; eauto using eq_world_safe_worldL.
      + (* Goes_wrong/Forever_reactive *)
        elim never_stuck_lem1 with pL w s t s'; eauto using eq_world_safe_worldL.
      + (* Goes_wrong/Goes_wrong *)
        elim never_stuck_lem1 with pL w s t s'; eauto using eq_world_safe_worldL.
  Qed.


  Lemma traceinf_sim_prefix_same_length: forall l1 l2 t1 t2,
      length l1 = length l2 ->
      traceinf_sim (l1 *** t1) (l2 *** t2) ->
      l1 = l2.
  Proof.
    induction l1; intros l2 t1 t2 Hl Ht; destruct l2; inv Hl; auto.
    inv Ht.
    rewrite (IHl1 l2 t1 t2); auto.
  Qed.
  
  Theorem CT'_from_beh:
    constant_time_beh eq_world pL ->
    constant_time' eq_world pL.
  Proof.
    intros CTbeh. intros w w' s1 s1' He Hi Hi' l l' s2 s2' Hs Hs' Hl.
    destruct (state_behaves_exists p s2) as [beh Hb].
    destruct (state_behaves_exists p s2') as [beh' Hb'].
    assert (Hp:program_from_world_behaves pL w (behavior_app l beh)).
    { econstructor; eauto.
      eapply state_behaves_app; eauto. }
    assert (Hp':program_from_world_behaves pL w' (behavior_app l' beh')).
    { econstructor; eauto.
      eapply state_behaves_app; eauto. }
    generalize (CTbeh _ _ _ _ He Hp Hp').
    destruct (behavior_app l beh) eqn:E;
    destruct (behavior_app l' beh') eqn:E';
    intros; subst; try (exfalso; assumption);
      destruct beh; inv E; destruct beh'; inv E'.
    - eapply trace_app_eq_left'; eauto.
    - eapply trace_app_eq_left'; eauto.
    - eapply traceinf_sim_prefix_same_length; eauto.
    - eapply trace_app_eq_left'; eauto.
  Qed.    
  
End ABOUT_CONSTANT_TIMENESS.

Theorem constant_time_beh_implies_constant_time:
  forall (p : semantics) (pL : semantics_leakage_compatible p) (eq_world : SafeEqWorld pL),
    determinate p ->
    constant_time eq_world pL ->
    constant_time_beh eq_world pL.
Proof.
  intros p pL eq_world H H0.
  apply CT_beh; auto.
  destruct H; auto.
Qed.  

Theorem constant_time_implies_constant_time_beh:
  forall (p : semantics) (pL : semantics_leakage_compatible p) (eq_world: SafeEqWorld pL),
    constant_time_beh eq_world pL ->
    constant_time eq_world pL.
Proof.
  intros p pL eq_world H H0.
  apply CT'_CT.
  apply CT'_from_beh; auto.
Qed.  

Section beh_preservation.
  
  Variable (p1 p2: semantics)
           (pL1:semantics_leakage_compatible p1)
           (pL2:semantics_leakage_compatible p2)
           (eq_world: SafeEqWorld pL1)
           (index: Type)
           (order: index -> index -> Prop)
           (match_states: index -> state p1 -> state p2 -> Prop).

  Hypothesis BSIM: bsim_properties p1 p2 index order match_states.
  Hypothesis CT1: constant_time_beh eq_world pL1.

  Hypothesis match_init:
      forall w s2, initial_state_from_world pL2 w s2 ->
          exists i, exists s1, initial_state_from_world pL1 w s1 /\ match_states i s1 s2.

  Lemma CT2: constant_time_beh eq_world pL2.
  Proof.
    intros w w' beh beh' He Hb Hb'.
    inv Hb; inv Hb'.
    destruct (match_init _ _ H) as (i1 & S1 & HH1 & HM1).
    destruct (match_init _ _ H1) as (i2 & S2 & HH2 & HM2).
    destruct (backward_simulation_state_behaves BSIM _ _ HM1 H0) as (BEH1 & HB1 & Hi1).
    destruct (backward_simulation_state_behaves BSIM _ _ HM2 H2) as (BEH2 & HB2 & Hi2).
    assert (program_from_world_behaves pL1 w BEH1).
    { econstructor; eauto. }
    exploit program_from_world_behaves_not_bad; eauto using eq_world_safe_worldL; intros NB1.
    assert (program_from_world_behaves pL1 w' BEH2).
    { econstructor; eauto. }
    exploit program_from_world_behaves_not_bad; eauto using eq_world_safe_worldR; intros NB2.
    eapply CT1; eauto.
    - destruct Hi1 as [ | (t0 & Ht0 & _)]; try congruence.
      subst; elim NB1.
    - destruct Hi2 as [ | (t0 & Ht0 & _)]; try congruence.
      subst; elim NB2.
  Qed.

End beh_preservation.

Section CTP_DEF.
  Context
    { p1 } (pL1: semantics_from_world p1)
    { p2 } (pL2: semantics_from_world p2)
  .

  Definition ConstantTimePreserved : Prop :=
    forall (eq_world1: SafeEqWorld pL1),
    constant_time eq_world1 pL1 ->
    exists safe_eq_world2,
      let eq_world2 := mkSafeEqWorld pL2 eq_world1 safe_eq_world2 in
      constant_time eq_world2 pL2.

End CTP_DEF.

Lemma ConstantTimePreserved_refl { p } (L: semantics_from_world p) :
  ConstantTimePreserved L L.
Proof. intros []. eauto. Qed.

Lemma ConstantTimePreserved_trans
      {p2} (L2: semantics_from_world p2)
      {p1} (L1: semantics_from_world p1)
      {p3} (L3: semantics_from_world p3) :
  ConstantTimePreserved L1 L2 ->
  ConstantTimePreserved L2 L3 ->
  ConstantTimePreserved L1 L3.
Proof.
  intros h12 h23 e1 h1.
  destruct (h12 e1 h1) as [e2 h2].
  exact (h23 (mkSafeEqWorld L2 e1 e2) h2).
Qed.

Section FSIM_PRESERVES_SAFE_WORLD.

  Context (p1 p2: semantics)
           (pL1: semantics_from_world p1)
           (pL2: semantics_from_world p2)
           (eq_world1: SafeEqWorld pL1)
           (index: Type)
           (order: index -> index -> Prop)
           (match_states: index -> state p1 -> state p2 -> Prop)
           (Deterministic2 : Determinism.sem_deterministic p2)
           (FSim: fsim_properties p1 p2 index order match_states)
  .

  Hypothesis match_init_from_world:
    forall w s1, initial_state_from_world pL1 w s1 ->
            exists i s2, initial_state_from_world pL2 w s2 /\ match_states i s1 s2.

  Lemma match_init':
    forall w s1 s2, initial_state_from_world pL1 w s1 ->
               initial_state_from_world pL2 w s2 ->
               exists i s1', initial_state_from_world pL1 w s1' /\ match_states i s1' s2.
  Proof.
    intros. exploit match_init_from_world; eauto.
    intros [i [s2' [A B]]].
    exists i. exists s1. split; auto.
    assert (s2' = s2) by (eapply initial_state_from_world_is_functional; eauto).
    subst s2'; auto.
  Qed.

  Lemma match_init:
    forall w s2,
      safe_world pL1 w ->
      initial_state_from_world pL2 w s2 ->
      exists i, exists s1, initial_state_from_world pL1 w s1 /\ match_states i s1 s2.
  Proof. intros w s2 []; eapply match_init'; eauto. Qed.

  Lemma fsim_preserves_safe_world w w' :
    eq_world1 w w' → safe_world pL2 w ∧ safe_world pL2 w'.
  Proof.
    pose proof (fsim_preserves_never_stuck _ _ _ _ _ FSim Deterministic2) as NS.
    intros hew; destruct (eq_world_safe_world _ _ _ hew) as [ok_w ok_w'].
    split.
      destruct ok_w as [i hi ok_i].
      destruct (match_init_from_world _ _ hi) as [idx [j [ok_j hij]]].
      econstructor; eauto.
    destruct ok_w' as [i hi ok_i].
    destruct (match_init_from_world _ _ hi) as [idx [j [ok_j hij]]].
    econstructor; eauto.
  Qed.

End FSIM_PRESERVES_SAFE_WORLD.

Arguments match_init {p1 p2 pL1 pL2 _ _} _ {w _} _ _.
Arguments fsim_preserves_safe_world {p1 p2} _ _ _ {_ _ _} _ _ _ _ _.

Section TRACE_PRESERVATION_IMPLIES_CT_PRESERVATION.

  Variable (p1 p2: semantics)
           (pL1:semantics_from_world p1)
           (pL2:semantics_leakage_compatible p2)
           (eq_world1: SafeEqWorld pL1)
           (index: Type)
           (order: index -> index -> Prop)
           (match_states: index -> state p1 -> state p2 -> Prop).

  Hypothesis Deterministic1 : Determinism.sem_deterministic p1.
  Hypothesis Deterministic2 : Determinism.sem_deterministic p2.
  Hypothesis FSim: fsim_properties p1 p2 index order match_states.
  Hypothesis CT1: constant_time eq_world1 pL1.

  Hypothesis match_init_from_world:
    forall w s1, initial_state_from_world pL1 w s1 ->
            exists i s2, initial_state_from_world pL2 w s2 /\ match_states i s1 s2.

  Lemma star_starN:
    forall genv state step (ge: genv) (s1: state) t s2,
      star step ge s1 t s2 ->
      exists n, starN step ge n s1 t s2.
  Proof.
    induction 1; intros.
    - exists O; econstructor.
    - destruct IHstar.
      exists (S x); econstructor; eauto.
  Qed.

  Lemma plus_starN:
    forall genv state step (ge: genv) (s1: state) t s2,
      plus step ge s1 t s2 ->
      exists n, starN step ge (S n) s1 t s2.
  Proof.
    intros; inv H.
    exploit star_starN; eauto.
    intros [n HA].
    exists n; econstructor; eauto.
  Qed.

  Lemma starN_deterministic_starN:
    forall L, Determinism.sem_deterministic L ->
         forall k s1 t s2,
           StarN L k s1 t s2 ->
           forall t' s2', StarN L k s1 t' s2' ->
                     t = t' /\ s2 = s2'.
  Proof.
    induction 2; intros.
    - inv H0; auto.
    - inv H3. exploit (Determinism.det_step _ H s t1 s'); eauto.
      intros [XA XB]. subst s'0; subst t3.
      exploit IHstarN; eauto.
      intros [XA XB]. subst t4; subst s2'.
      auto.
  Qed.

  Lemma star_fsim_simulation:
    forall a b t,
      Star p1 a t b ->
      forall i alpha, match_states i a alpha ->
      exists i' beta, Star p2 alpha t beta /\ match_states i' b beta.
  Proof.
    induction 1; intros.
    - exists i. exists alpha. split; [econstructor | auto].
    - subst t. exploit fsim_simulation; eauto.
      intros [i' [alpha2 [HA HB]]].
      exploit IHstar; eauto. intros [i'' [beta [Hstar Hmatch]]].
      exists i''; exists beta; split; [eapply star_trans; eauto| auto].
      destruct HA as [HA | [HA Horder]]; eauto.
      eapply plus_star; eauto.
  Qed.

  Lemma forever_reactive_star:
    forall n L a t,
      Forever_reactive L a t ->
      exists t' b, Star L a t' b /\ (length t' > n)%nat.
  Proof.
    induction n; intros.
    - inv H. exists t0; exists s2; split; auto.
      destruct t0; unfold E0 in H1; simpl; try congruence; omega.
    - inv H. exploit IHn; eauto.
      intros [t' [b [Hstar Hgt]]].
      exists (t0 ** t'); exists b; split.
      + eapply star_trans; eauto.
      + unfold Eapp; rewrite app_length.
        destruct t0; unfold E0 in H1; try congruence.
        simpl; omega.
  Qed.

  Lemma build_bigger_trace:
    forall w i a α τ β,
      safe_world pL1 w ->
      initial_state_from_world pL2 w α ->
      initial_state_from_world pL1 w a ->
      Star p2 α τ β ->
      match_states i a α ->
      exists t b, Star p1 a t b /\ exists tmτ, t = τ ** tmτ.
  Proof.
    intros w i a α τ β ok_w H H0 H1 H2.
    generalize (state_behaves_exists p1 a).
    intros [beh Hbeh].
    destruct beh.
    - inv Hbeh.
      exploit star_fsim_simulation; eauto.
      intros [i' [beta [Hstar Hmatch]]]. exists t; exists s'; split; auto.
      eapply star_starN in H1.
      eapply star_starN in Hstar.
      destruct H1 as [n1 Hstar1].
      destruct Hstar as [n2 Hstar2].
      assert (HX: (n1 <= n2 \/ n2 <= n1)%nat) by omega.
      destruct HX as [HX|HX].
      + exploit starN_decomposition; eauto.
        intros [tmτ [HA HB]]; eauto.
      + revert Hstar1; intro Hstar1.
        exploit starN_decomposition; eauto.
        intros [τmt [HA HB]]; eauto.
        exploit fsim_match_final_states; eauto.
        intros Hfinal.
        inv HA.
        * exists E0. traceEq.
        * eelim Determinism.det_final_nostep; eauto.
    - inv Hbeh. exploit star_fsim_simulation; eauto.
      intros [i' [beta [Hstar Hmatch]]].
      exploit Smallstep.simulation_forever_silent; eauto.
      intros Hforeversilent.
      eapply star_starN in H1.
      eapply star_starN in Hstar.
      destruct H1 as [n1 Hstar1].
      destruct Hstar as [n2 Hstar2].
      assert (HX: (n1 <= n2 \/ n2 <= n1)%nat) by omega.
      destruct HX as [HX|HX].
      + exploit starN_decomposition; eauto.
        intros [tmτ [HA HB]]; eauto.
      + revert Hstar1; intro Hstar1.
        exploit starN_decomposition; eauto.
        intros [τmt [HA HB]]; eauto.
        eapply starN_star in HA.
        exploit Determinism.star_forever_silent_inv; eauto.
        intros [HC HD]; subst τmt. subst τ.
        exists t; exists s'. split; auto.
        exists E0. traceEq.
    - inv Hbeh. exploit (forever_reactive_star (length τ)); eauto.
      intros [t' [b [Hstar Hgt]]].
      exists t'; exists b; split; auto.
      exploit star_fsim_simulation; eauto.
      intros [i' [beta [Hstar2 Hmatch]]].
      eapply star_starN in H1.
      eapply star_starN in Hstar2.
      destruct H1 as [n1 Hstar1].
      destruct Hstar2 as [n2 Hstar2].
      assert (HX: (n1 <= n2 \/ n2 <= n1)%nat) by omega.
      destruct HX as [HX|HX].
      + exploit starN_decomposition; eauto.
        intros [tmτ [HA HB]]; eauto.
      + revert Hstar1; intro Hstar1.
        exploit starN_decomposition; eauto.
        intros [τmt [HA HB]]; eauto.
        subst τ. exists E0.
        rewrite app_length in Hgt.
        assert (length τmt = O) by omega.
        destruct τmt; simpl in H1; try congruence.
        traceEq.
    - inv Hbeh.
      elim (never_stuck_lem1 pL1 w a t s'); auto.
  Qed.

  Lemma trace_cut:
    forall L, Determinism.sem_deterministic L ->
         single_events L ->
         forall nstep s1 t s2,
           StarN L nstep s1 t s2 ->
           forall k, (k <= length t)%nat ->
                exists nstep' t' s2', StarN L nstep' s1 t' s2' /\ length t' = k.
  Proof.
    induction nstep; intros.
    - inv H1. simpl in H2.
      exists O. exists E0. exists s2. split; simpl; try omega.
      econstructor.
    - inv H1. rewrite app_length in H2.
      destruct k.
      + exists O. exists E0. exists s1. split; simpl; auto.
        econstructor.
      + exploit H0; eauto; intros Hlt1.
        assert (Hlt1': (length t1 = O \/ length t1 = 1)%nat) by omega.
        clear Hlt1. destruct Hlt1' as [Hlt1|Hlt1].
        * destruct t1; simpl in Hlt1; try congruence.
          simpl in H2.
          exploit IHnstep; eauto.
          intros [nstep' [t' [s2' [Hstar Hleq]]]].
          exists (S nstep'). exists (E0 ** t'). exists s2'. split; auto.
          econstructor; eauto.
        * assert (Hltk: (k <= length t2)%nat) by omega.
          exploit IHnstep; eauto.
          intros [nstep' [t' [s2' [Hstar Hleq]]]].
          exists (S nstep'). exists (t1 ** t'). exists s2'. split.
          { econstructor; eauto. }
          { rewrite app_length; omega. }
  Qed.

(** NOTE: We could prove it using the lemma in beh_preservation
          by converting the forward simulation to a backward one
          but it was done after the current proof and we are too
          lazy to modify it **)
  Lemma ct_preservation':
    constant_time' eq_world1 pL2.
  Proof.
    red. intros w w' α α' Heqw Hinitα Hinitα'.
    destruct (eq_world_safe_world _ _ _ Heqw) as [ok_w ok_w'].
    destruct (match_init match_init_from_world ok_w Hinitα) as (i & a & Ha & Hinitms).
    destruct (match_init match_init_from_world ok_w' Hinitα') as (i' & a' & Ha' & Hinitms').
    intros τ τ' β β' Hstarα Hstarα' Hlengtheq.
    generalize (build_bigger_trace _ _ _ _ _ _ ok_w Hinitα Ha Hstarα Hinitms). intros [t [b [Hstara [tmτ Hprefixt]]]].
    generalize (build_bigger_trace _ _ _ _ _ _ ok_w' Hinitα' Ha' Hstarα' Hinitms'). intros [t' [b' [Hstara' [tmτ' Hprefixt']]]].
    generalize (star_starN _ _ _ _ _ _ _ Hstara). intros [n HstarNa].
    generalize (star_starN _ _ _ _ _ _ _ Hstara'). intros [n' HstarNa'].
    assert (Hn: (n <= n' \/ n' <= n)%nat) by omega.
    destruct Hn as [Hn|Hn].
    - exploit starN_cut; eauto.
      intros [t1' [t2' [c' [HA [HB HC]]]]].
      assert (t = t1') by (eapply CT1; eauto); subst t1'.
      subst t'; subst t.
      unfold Eapp in HC. rewrite <- app_assoc in HC.
      exploit prefix_same_length_eq; eauto.
      intros [XA XB]; auto.
    - revert HstarNa; intro HstarNa.
      exploit starN_cut; eauto.
      intros [t1 [t2 [c [HA [HB HC]]]]].
      assert (t1 = t') by (eapply CT1; eauto); subst t1.
      subst t'; subst t.
      unfold Eapp in HC. rewrite <- app_assoc in HC.
      exploit prefix_same_length_eq; eauto.
      intros [XA XB]; auto.
  Qed.

  Theorem ct_preservation :
    exists safe_eq_world2,
      let eq_world2 : SafeEqWorld pL2 := mkSafeEqWorld pL2 eq_world1 safe_eq_world2 in
      constant_time eq_world2 pL2.
  Proof.
    exists (fsim_preserves_safe_world pL1 pL2 eq_world1 Deterministic2 FSim match_init_from_world).
    set (eq_world2 := mkSafeEqWorld _ _ _).
    exact (CT'_CT _ _ eq_world2 ct_preservation').
  Qed.

End TRACE_PRESERVATION_IMPLIES_CT_PRESERVATION.

  Lemma same_point_empty_along_path:
    forall p (pL: semantics_leakage_compatible p) n k a b a' c' t,
      StarN p k a E0 b ->
      StarN p n a' t c' ->
      (k <= n)%nat ->
      same_point pL a a' ->
      exists b', StarN p k a' E0 b' /\ same_point pL b b'.
  Proof.
    induction n; intros.
    - assert (k = 0%nat) by omega. subst k.
      inv H; inv H0; eexists; split; eauto.
      econstructor.
    - destruct (Nat.eq_dec k (S n)).
      + subst k. inv H; inv H0.
        destruct t1; try inv H6.
        exploit (same_point_same_leak_length p pL a a'); eauto.
        intro X. destruct t3; try inv X.
        exploit (same_leak_same_target p pL a a'); eauto. intro Y.
        simpl in H. subst t2.
        exploit IHn; eauto. intros [b' [A B]].
        exists b'; split; auto.
        econstructor; eauto.
      + assert ((n <= S n)%nat) by omega.
        exploit starN_cut; eauto.
        replace (S n - n)%nat with 1%nat by omega.
        intros [t1 [t2 [b' [A [B C]]]]].
        eapply IHn; eauto. omega.
  Qed.

Require Import Values.

Section Cube_soundness_ltransf.

  Variable (p1 p2: semantics)
           (pL1:semantics_leakage_compatible p1)
           (pL2:semantics_leakage_compatible p2)
           (eq_world: SafeEqWorld pL1)
           (index: Type)
           (order: index -> index -> Prop)
           (leak_context: Type)
           (leak_context_transformer: state p1 -> state p2 -> leak_context -> trace -> (leak_context * trace))
           (match_states: index -> state p1 -> state p2 -> nat -> leak_context -> Prop)
           (leak_context_init: leak_context)
           (leak_context_init_world: world -> leak_context)
           (numstep_init: nat).

  Hypothesis Deterministic1 : Determinism.sem_deterministic p1.
  Hypothesis Deterministic2 : Determinism.sem_deterministic p2.
  Hypothesis FSim: leak_transform_fsim_properties
                     p1 p2 index order
                     leak_context leak_context_transformer
                     match_states leak_context_init numstep_init.

  Definition constant_time_strong_cube_diagram_ltransf:=
  forall i i' h a a' α α' b b' β β' k k' t τ τ',
    match_states i a α k h ->
    match_states i' a' α' k' h ->
    strongest_same_point eq_world pL1 a a' ->
    same_point pL2 α α' ->
    Step p1 a t b ->
    Step p1 a' t b' ->
    StarN p2 k α τ β ->
    StarN p2 k' α' τ' β' ->
    τ = τ' /\ k = k'.

    Hypothesis CUBE: constant_time_strong_cube_diagram_ltransf.

  Hypothesis CT1: constant_time eq_world pL1.

  Hypothesis match_init_from_world:
    forall w s1, initial_state_from_world pL1 w s1 ->
                 exists i s2, initial_state_from_world pL2 w s2 /\
                              match_states i s1 s2
                                           numstep_init
                                           (leak_context_init_world w).

  Hypothesis match_states_steps_functional:
    ∀ (s1 : state p1) (s2 : state p2) (nstep : nat) i lcontext
      (s1' : state p1) (s2' : state p2) (nstep' : nat) i',
      match_states i s1 s2 nstep lcontext ->
      match_states i' s1' s2' nstep' lcontext ->
      same_point pL1 s1 s1' ->
      same_point pL2 s2 s2' →
      nstep = nstep'.

  Hypothesis match_states_ttransf_functional:
    ∀ (s1 : state p1) (s2 : state p2) (nstep : nat) i lcontext
      (s1' : state p1) (s2' : state p2) (nstep' : nat) t i',
      match_states i s1 s2 nstep lcontext ->
      match_states i' s1' s2' nstep' lcontext ->
      strongest_same_point eq_world pL1 s1 s1' ->
      same_point pL2 s2 s2' ->
      leak_context_transformer s1 s2 lcontext t =
      leak_context_transformer s1' s2' lcontext t.

  Hypothesis leak_context_init_world_eq_world: forall w w',
      eq_world w w' → leak_context_init_world w = leak_context_init_world w'.


  Lemma ltransf_match_initial_states_from_world_inv:
    forall w s2,
      safe_world pL1 w ->
      initial_state_from_world pL2 w s2 ->
      exists i, exists s1,
          initial_state_from_world pL1 w s1 /\
          match_states i s1 s2 numstep_init (leak_context_init_world w).
  Proof.
    intros w s2 Hs Hi.
    destruct Hs as [s1 Hs Hs'].
    exploit match_init_from_world; eauto.
    intros (i & s2' & Hi2 & Hm).
    exists i; econstructor; split; eauto.
    assert (s2' = s2) by (eapply initial_state_from_world_is_functional; eauto).
    subst; auto.
  Qed.

  Corollary leak_transform_fsim_preserves_never_stuck:
    ∀ (i : index) (s1 : state p1) (s2 : state p2) nstep lcontext,
      match_states i s1 s2 nstep lcontext ->
      never_stuck p1 s1 ->
      never_stuck p2 s2.
  Proof.
    intros. inv FSim.
    eapply simulation_preserves_never_stuck; eauto.
    - intros. instantiate (1 := fun i s1 s2 => exists nstep lcontext,
                                    match_states i s1 s2 nstep lcontext).
      simpl in H2; destruct H2 as (nstep' & lcontext' & Hm).
      exploit ltransf_fsim_simulation; eauto.
      intros [i' [s2' [t' [nstep'' [[A1 A2] [B1 B2]]]]]].
      exists i'. exists t'. exists s2'. split; eauto.
      destruct nstep'.
      + right; split; eauto.
        inv A1. eapply star_refl.
      + left. inv A1; econstructor; eauto.
        eapply starN_star; eauto.
    - simpl. intros. destruct H1 as (nstep' & lcontext' & Hm).
      eapply ltransf_fsim_match_final_states; eauto.
    - simpl. eauto.
  Qed.


  Theorem cube_soundness_lstransf : constant_time eq_world pL2.
  Proof.
    unfold constant_time.
    assert (forall n i,
             forall i' h a a' α α' β β' k k' T T',
               match_states i a α k h ->
               match_states i' a' α' k' h ->
               strongest_same_point eq_world pL1 a a' ->
               same_point pL2 α α' ->
               StarN p2 n α T β ->
               StarN p2 n α' T' β' ->
               T = T' /\ ((∃ r : int, final_state p1 a' r) \/ k = k')).
    {
      intros n i. pattern n,i. apply pair_ind with order; [eapply ltransf_fsim_order_wf;eauto|idtac].
      clear n i.
      intros n i Hind.
      intros i' h a a' α α' β β' k k' T T' Hm Hm' Hsm1 Hsm2 Hstep Hstep'.
      destruct (strongest_same_point_never_stuck _ _ _ _ Hsm1) as [Safe1 Safe2].
      assert (Hsafe:(exists r, final_state p1 a r) \/ (exists t, exists b, Step p1 a t b)).
      { eapply Safe1; apply star_refl. }
      assert (Hsafe':(exists r, final_state p1 a' r) \/ (exists t', exists b', Step p1 a' t' b')).
      { eapply Safe2; apply star_refl. }
      destruct Hsafe as [Hsafe|(t & b & Hstep_a)].
      - destruct Hsafe as [r Hfinal].
        exploit (same_point_final_equiv _ pL1); eauto using strongest_same_pointW.
        intros [r' Hfinal'].
        exploit (ltransf_fsim_match_final_states); eauto. intros HfinalT'.
        revert Hm'; exploit (ltransf_fsim_match_final_states); eauto. intros HfinalT Hm'.
        inv Hstep; inv Hstep'; eauto.
        eelim (Determinism.det_final_nostep); eauto. 
      - assert (Hf:forall r', ~ final_state p1 a' r').
        { red; intros.
          destruct (same_point_final_equiv _ pL1 a' a r') as [r Hfinal]; [eauto|apply same_point_commutative;auto|auto|idtac].
          eauto using strongest_same_pointW.
          eapply (Determinism.det_final_nostep p1); eauto. }
        destruct Hsafe' as [(r' & Hff)|(t' & b' & Hstep_a')]; [eelim Hf; eauto|idtac].
        assert (t=t').
        { apply (strongest_same_point_constant_time _ _ _ _ CT1 Hsm1 1%nat _ _ b b');
          auto using starN_one. }
        subst t'.
        exploit ltransf_fsim_simulation; eauto.
        intros (j' & γ' & τ' & nstep' & (Hstar' & Hm0') & (Ht' & Hms')).
        revert Hstep_a'.
        exploit ltransf_fsim_simulation; eauto.
        intros (j & γ & τ & nstep & (Hstar & Hm0) & (Ht & Hms)) Hstep_a'.
        assert (Hsm:same_point pL1 b b').
        { eapply same_leak_same_target; eauto using strongest_same_pointW. }
        assert (Hc:τ=τ' /\ k=k').
        { apply CUBE with i i' h a a' α α' b b' γ γ' t; auto. }
        destruct Hc; subst τ'; subst k'.
        split; auto.
        subst.
        rewrite <- H in *.
        assert (Hsm':same_point pL2 γ γ').
        { eapply same_leak_star_same_target; eauto. }
        assert (Hk:(k=0 \/ (0<k<=n) \/ k>n)%nat) by omega.
        destruct Hk as [Hk|[Hk | Hk]].
        + subst k.
          inv Hstar; inv Hstar'.
          eapply (Hind n j) with (a:=b) (a':=b') (α:=γ) (α':=γ'); eauto.
          * right. simpl. auto.
          * erewrite (match_states_ttransf_functional); eauto.
          * eapply strongest_same_point_step; eassumption.
        + (* utilisons Hind sur (n-k) ! *)
          assert (Hn:pair_order index order (n-k,j)%nat (n,i)).
          { left; simpl; omega. }
          assert (HTmt:exists Tmt, StarN p2 (n-k)%nat γ Tmt β /\
                                   T = (snd (leak_context_transformer a α h t))++Tmt).
          { eapply starN_decomposition; eauto; try omega. }
          assert (HTmt':exists Tmt', StarN p2 (n-k)%nat γ' Tmt' β' /\
                                     T' = (snd (leak_context_transformer a α h t))++Tmt').
          { eapply starN_decomposition; eauto; try omega. }
          destruct HTmt as (Tmt & HTmt & HTeq).
          destruct HTmt' as (Tmt' & HTmt'& HTeq').
          assert (Ht:Tmt=Tmt' /\ ((∃ r : int, final_state p1 b' r) \/ nstep = nstep')).
          { eapply (Hind (n-k)%nat j Hn j' (fst (leak_context_transformer a α h t)) b b' γ γ' β β' nstep); auto.
          erewrite (match_states_ttransf_functional); eauto.
          eapply strongest_same_point_step; eassumption.
          }
        destruct Ht as [Ht _].
        subst Tmt'.
        congruence.
      + clear Hsm Hsm'.        
        eapply non_cancelling_is_useless ; eauto.
    }
    intros w w' α α' Heq Hi1 Hi2 n l l' β β' Hs1 Hs2.
    exploit ltransf_match_initial_states_from_world_inv; eauto using eq_world_safe_worldR.
    intros (i' & a' & I1 & I2).
    revert Hi2.
    exploit ltransf_match_initial_states_from_world_inv; eauto using eq_world_safe_worldL.
    intros (i & a & I3 & I4) Hi2.
    assert (He2: strongest_same_point eq_world pL1 a a').
    { econstructor; eauto using starN_refl. }
    destruct (strongest_same_point_never_stuck _ _ _ _ He2)
      as [ok_a ok_a'].
    assert (ok: never_stuck p2 α /\ never_stuck p2 α').
    { split; eapply leak_transform_fsim_preserves_never_stuck; eauto. }
    destruct ok as [ok_α ok_α'].
    assert (SM2:same_point pL2 α α') by (eapply initial_same_point; eauto).
    eapply H. eassumption.
      rewrite (leak_context_init_world_eq_world _ _ Heq); eassumption.
      1-2: assumption.
      1-2: eassumption.
  Qed.

  Lemma ltransf_fsim_properties_preserves_safe_world w w' :
    eq_world w w' → safe_world pL2 w ∧ safe_world pL2 w'.
  Proof.
    intros hew; destruct (eq_world_safe_world _ _ _ hew) as [ok_w ok_w'].
    split.
    - destruct ok_w as [i hi ok_i].
      exploit match_init_from_world; eauto.
      intros (idx & s2 & Hi & Hm).
      econstructor; eauto.
      eapply leak_transform_fsim_preserves_never_stuck; eauto.
    - destruct ok_w' as [i hi ok_i].
      exploit match_init_from_world; eauto.
      intros (idx & s2 & Hi & Hm).
      econstructor; eauto.
      eapply leak_transform_fsim_preserves_never_stuck; eauto.
  Qed.

  Corollary ltransf_cube_ct_preservation :
    exists safe_eq_world2,
      let eq_world2 : SafeEqWorld pL2 := mkSafeEqWorld pL2 eq_world safe_eq_world2 in
      constant_time eq_world2 pL2.
  Proof.
    exists ltransf_fsim_properties_preserves_safe_world.
    exact cube_soundness_lstransf.
  Qed.

End Cube_soundness_ltransf.
  
Section LEAK_TRANSFORM_IMPLIES_CT_PRESERVATION.

  Variable (p1 p2: semantics)
           (pL1:semantics_leakage_compatible p1)
           (pL2:semantics_leakage_compatible p2)
           (eq_world: SafeEqWorld pL1)
           (index: Type)
           (order: index -> index -> Prop)
           (leak_context: Type)
           (leak_context_transformer: state p1 -> state p2 -> leak_context -> trace -> (leak_context * trace))
           (match_states: index -> state p1 -> state p2 -> nat -> leak_context -> Prop)
           (leak_context_init: leak_context)
           (leak_context_init_world: world -> leak_context)
           (numstep_init: nat).

  Hypothesis Deterministic1 : Determinism.sem_deterministic p1.
  Hypothesis Deterministic2 : Determinism.sem_deterministic p2.
  Hypothesis FSim: leak_transform_fsim_properties
                     p1 p2 index order
                     leak_context leak_context_transformer
                     match_states leak_context_init numstep_init.
  Hypothesis CT1: constant_time eq_world pL1.

  Hypothesis match_init_from_world:
    forall w s1, initial_state_from_world pL1 w s1 ->
                 exists i s2, initial_state_from_world pL2 w s2 /\
                              match_states i s1 s2
                                           numstep_init
                                           (leak_context_init_world w).

  Hypothesis match_states_steps_functional:
    ∀ (s1 : state p1) (s2 : state p2) (nstep : nat) i lcontext
      (s1' : state p1) (s2' : state p2) (nstep' : nat) i',
      match_states i s1 s2 nstep lcontext ->
      match_states i' s1' s2' nstep' lcontext ->
      same_point pL1 s1 s1' ->
      same_point pL2 s2 s2' →
      nstep = nstep'.

  Hypothesis match_states_ttransf_functional:
    ∀ (s1 : state p1) (s2 : state p2) (nstep : nat) i lcontext
      (s1' : state p1) (s2' : state p2) (nstep' : nat) t i',
      match_states i s1 s2 nstep lcontext ->
      match_states i' s1' s2' nstep' lcontext ->
      strongest_same_point eq_world pL1 s1 s1' ->
      same_point pL2 s2 s2' ->
      leak_context_transformer s1 s2 lcontext t =
      leak_context_transformer s1' s2' lcontext t.

  Hypothesis leak_context_init_world_eq_world: forall w w',
      eq_world w w' → leak_context_init_world w = leak_context_init_world w'.

  Corollary leak_transform_fsim_ct_preservation :
    exists safe_eq_world2,
      let eq_world2 : SafeEqWorld pL2 := mkSafeEqWorld pL2 eq_world safe_eq_world2 in
      constant_time eq_world2 pL2.
  Proof.
    eapply ltransf_cube_ct_preservation; eauto.
    intros i i' h a a' α α' b b' β β' k k' t τ τ' Hm Hm' Hsm Hsm' Hs Hs' Hst Hst'.
    assert (leak_context_transformer a α h t =
            leak_context_transformer a' α' h t)
      by (eapply match_states_ttransf_functional;
          eauto using strongest_same_point_constant_time, strongest_same_pointW).
    assert (k = k') by (eapply match_states_steps_functional; eauto using strongest_same_pointW).
    split; auto.
    exploit ltransf_fsim_simulation; eauto.
    intros (i1' & s2' & tt' & nstep' & (Hss' & _) & Heq' & _).
    clear Hs'.
    exploit ltransf_fsim_simulation; eauto.
    intros (i1 & s2 & tt & nstep & (Hss & _) & Heq & _).
    assert (tt'=tt) by congruence. subst.
    assert (τ=(snd (leak_context_transformer a α h t)) /\ β=s2).
    { eapply starN_deterministic_starN; eauto. }
    assert (τ'=(snd (leak_context_transformer a' α' h t)) /\ β'=s2').
    { eapply starN_deterministic_starN; eauto. }
    intuition congruence.
  Qed.

End LEAK_TRANSFORM_IMPLIES_CT_PRESERVATION.

Section MEMINJ_IMPLIES_CT_PRESERVATION.

  Variable (p1 p2: semantics)
           (pL1:semantics_leakage_compatible p1)
           (pL2:semantics_leakage_compatible p2)
           (eq_world: SafeEqWorld pL1)
           (index: Type)
           (order: index -> index -> Prop)
           (match_states: index -> meminj -> state p1 -> state p2 -> nat -> Prop)
           (transf_meminj: state p1 -> state p2 -> meminj -> meminj)
           (j_init: meminj)
           (j_init_world: world -> meminj)
           (n0: nat).

  Hypothesis Deterministic1 : Determinism.sem_deterministic p1.
  Hypothesis Deterministic2 : Determinism.sem_deterministic p2.
  Hypothesis FSim: meminj_fsim_properties p1 p2 index order match_states transf_meminj n0.
  Hypothesis CT1: constant_time eq_world pL1.

  Hypothesis match_init_from_world:
    forall w s1, initial_state_from_world pL1 w s1 ->
                 exists i s2, initial_state_from_world pL2 w s2 /\
                            match_states i (j_init_world w) s1 s2 n0.

  Hypothesis match_states_steps_functional:
    ∀ (s1 : state p1) (s2 : state p2) (nstep : nat) i j
      (s1' : state p1) (s2' : state p2) (nstep' : nat) i' j', 
      match_states i j s1 s2 nstep ->
      match_states i' j' s1' s2' nstep' ->
      same_point pL1 s1 s1' ->
      same_point pL2 s2 s2' →
      nstep = nstep'.

  Hypothesis match_states_ttransf_functional:
    ∀ (s1 : state p1) (s2 : state p2) (nstep : nat) i j
      (s1' : state p1) (s2' : state p2) (nstep' : nat) i', 
      match_states i j s1 s2 nstep ->
      match_states i' j s1' s2' nstep' ->
      same_point pL1 s1 s1' ->
      same_point pL2 s2 s2' ->
      forall b, transf_meminj s1 s2 j b = transf_meminj s1' s2' j b.

  Hypothesis j_init_eq_world: forall w w',
      eq_world w w' → j_init_world w = j_init_world w'.

  
  Lemma CFPWHinj :
    counting_fsim_properties_with_historic
      p1 p2 index order meminj
      (fun j i s1 s2 n => match_states i j s1 s2 n)
      transf_meminj
      j_init_world
      n0
      pL1 pL2.
  Proof.
    inv FSim; constructor; eauto.
    - intros s1 t s1' H h i s2 nstep H0.
      exploit meminj_fsim_simulation; eauto.
      intros (i' & s2' & t' & nstep' & Hs & Hc & Hm & Horder).
      exists i'; auto.
      do 2 econstructor; eauto.
    - intros i s1 s2 nstep i' s1' s2' nstep' h H H0 H1 H2.
      eapply Axioms.extensionality.
      eauto.
  Qed.
  
  Theorem meminj_fsim_ct_preservation':
    constant_time eq_world pL2.
  Proof.
    eapply cube_soundness_historic; eauto.
    - eapply CFPWHinj.
    - intros HF i i' h a a' α α' b b' β β' k k' t τ τ' H0 H1 H2 H3 H4 H5 H6 H7.
      inv FSim.
      exploit meminj_fsim_simulation; eauto.
      intros (i2' & s2' & t' & nstep' & Hs & Hc & Hm & Horder).
      generalize (starN_deterministic_starN _ Deterministic2 _ _ _ _ H7 _ _ Hs).
      destruct 1; subst.      
      revert H4. intros H4.
      exploit meminj_fsim_simulation; eauto.
      intros (i2'' & s2'' & t'' & nstep'' & Hs' & Hc' & Hm' & Horder').
      generalize (starN_deterministic_starN _ Deterministic2 _ _ _ _ H6 _ _ Hs').
      destruct 1; subst.
      split; eauto.
      eapply ct_inject_functionnal; eauto.
  Qed.

  Lemma meminj_fsim_preserves_safe_world w w' :
    eq_world w w' → safe_world pL2 w ∧ safe_world pL2 w'.
  Proof.
    eapply hcounting_fsim_properties_preserves_safe_world; eauto.
    apply CFPWHinj.
  Qed.

  Corollary meminj_fsim_ct_preservation :
    exists safe_eq_world2,
      let eq_world2 : SafeEqWorld pL2 := mkSafeEqWorld pL2 eq_world safe_eq_world2 in
      constant_time eq_world2 pL2.
  Proof.
    exists meminj_fsim_preserves_safe_world.
    exact (meminj_fsim_ct_preservation').
  Qed.

End MEMINJ_IMPLIES_CT_PRESERVATION.


Section PRESERVE_OR_ERASE_IMPLIES_CT_PRESERVATION.

  Variable (p1 p2: semantics)
           (pL1:semantics_leakage_compatible p1)
           (pL2:semantics_leakage_compatible p2)
           (eq_world: SafeEqWorld pL1)
           (index: Type)
           (order: index -> index -> Prop)
           (match_states: index -> state p1 -> state p2 -> nat -> Prop)
           (n0: nat).

  Hypothesis Deterministic1 : Determinism.sem_deterministic p1.
  Hypothesis Deterministic2 : Determinism.sem_deterministic p2.
  Hypothesis FSim: weak_fsim_properties p1 p2 index order match_states n0.
  Hypothesis CT1: constant_time eq_world pL1.

  Hypothesis match_init_from_world:
    forall w s1, initial_state_from_world pL1 w s1 ->
            exists i s2, initial_state_from_world pL2 w s2 /\ match_states i s1 s2 n0.

  Lemma match_init_from_world_forward_weak_fsim:
    forall w s1 s2, initial_state_from_world pL1 w s1 ->
               initial_state_from_world pL2 w s2 ->
               exists i s1', initial_state_from_world pL1 w s1' /\ match_states i s1' s2 n0.
  Proof.
    intros. exploit match_init_from_world; eauto.
    intros [i [s2' [A B]]].
    exists i. exists s1. repeat split; auto.
    assert (s2' = s2) by (eapply initial_state_from_world_is_functional; eauto).
    subst s2'; auto.
  Qed.

  Lemma match_init_from_world_backward_weak_fsim:
      forall w s2,
        safe_world pL1 w ->
        initial_state_from_world pL2 w s2 ->
        exists i, exists s1, initial_state_from_world pL1 w s1 /\ match_states i s1 s2 n0.
  Proof. intros w s2 []; eapply match_init_from_world_forward_weak_fsim; eauto. Qed.

  Hypothesis match_states_steps_functional:
    ∀ (i : index) (s1 : state p1) (s2 : state p2) (nstep : nat)
      (i' : index) (s1' : state p1) (s2' : state p2) (nstep' : nat), 
      match_states i s1 s2 nstep ->
      match_states i' s1' s2' nstep' ->
      same_point pL1 s1 s1' ->
      same_point pL2 s2 s2' →
      nstep = nstep'.

  Theorem weak_fsim_ct_preservation':
    constant_time eq_world pL2.
  Proof.
    eapply (cube_soundness p1 p2); eauto.
    - inv FSim. econstructor; [econstructor|idtac]; eauto.
      intros. exploit weak_fsim_simulation; eauto.
      intros [i' [s2' [t' [nstep' [[A B] [C D]]]]]].
      eauto.
    - red; intros. inv FSim. exploit weak_fsim_simulation; eauto.
      intros [i2 [β2' [τ2' [nstep' [[A' B'] [C' D']]]]]]. 
      generalize (starN_deterministic_starN _ Deterministic2 _ _ _ _ H7 _ _ A').
      intros [X2 Y2]; subst τ2'; subst β2'.
      exploit (weak_fsim_simulation _ _ _ H4); eauto.
      intros [i1 [β1 [τ1 [nstep1' [[A B] [C D]]]]]].
      generalize (starN_deterministic_starN _ Deterministic2 _ _ _ _ H6 _ _ A).
      intros [X1 Y1]; subst τ1; subst β1.
      destruct C as [C | [C1 C2]]; destruct C' as [C' | [C1' C2']].
      + congruence.
      + rewrite C2' in *.
        exploit (same_point_empty_along_path p2 pL2 k k α' β' α); eauto.
        { eapply same_point_commutative; auto. }
        intros [γ [XA XB]].
        exploit (starN_decomposition p2 k α γ β); eauto.
        intros [T [HA HB]]. replace ((k - k)%nat) with 0%nat in HA; try omega.
        inv HA. traceEq.
      + rewrite C2 in *.
        exploit (same_point_empty_along_path p2 pL2 k k α β α'); eauto.
        intros [γ' [XA XB]].
        exploit (starN_decomposition p2 k α' γ' β'); eauto.
        intros [T [HA HB]]. replace ((k - k)%nat) with 0%nat in HA; try omega.
        inv HA. traceEq.
      + congruence.
  Qed.

  Lemma weak_fsim_preserves_safe_world w w' :
    eq_world w w' → safe_world pL2 w ∧ safe_world pL2 w'.
  Proof.
    pose proof (weak_fsim_preserves_never_stuck _ _ _ _ _ _ FSim Deterministic2) as NS.
    intros hew; destruct (eq_world_safe_world _ _ _ hew) as [ok_w ok_w'].
    split.
      destruct ok_w as [i hi ok_i].
      destruct (match_init_from_world _ _ hi) as [idx [j [ok_j hij]]].
      econstructor; eauto.
    destruct ok_w' as [i hi ok_i].
    destruct (match_init_from_world _ _ hi) as [idx [j [ok_j hij]]].
    econstructor; eauto.
  Qed.

  Corollary weak_fsim_ct_preservation :
    exists safe_eq_world2,
      let eq_world2 : SafeEqWorld pL2 := mkSafeEqWorld pL2 eq_world safe_eq_world2 in
      constant_time eq_world2 pL2.
  Proof.
    exists weak_fsim_preserves_safe_world.
    exact (weak_fsim_ct_preservation').
  Qed.

End PRESERVE_OR_ERASE_IMPLIES_CT_PRESERVATION.

