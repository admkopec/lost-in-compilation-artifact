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

(** RTL function inlining: semantic preservation *)

Require Import Coqlib Wfsimpl Maps Errors Integers.
Require Import AST Linking Values Memory Globalenvs Events Smallstep.
Require Import Op Registers RTL.
Require Import Inlining Inliningspec.

Definition match_prog (prog: program) (tprog: program):=
  match_program (fun cunit f tf => transf_fundef cunit f = OK tf) eq prog tprog.

Lemma transf_program_match:
  forall prog tprog, transf_program prog = OK tprog -> match_prog prog tprog.
Proof.
  intros. eapply match_transform_partial_program_contextual; eauto.
Qed.

Section INLINING.

Variable prog: program.
Variable tprog: program.
Hypothesis TRANSF: match_prog prog tprog.
Let ge := Genv.globalenv prog.
Let tge := Genv.globalenv tprog.

Lemma symbols_preserved:
  forall (s: ident), Genv.find_symbol tge s = Genv.find_symbol ge s.
Proof. eapply (Genv.find_symbol_match TRANSF). Qed.

Lemma senv_preserved:
  Senv.equiv ge tge.
Proof (Genv.senv_match TRANSF).

Lemma functions_translated:
  forall (v: val) (f: fundef),
  Genv.find_funct ge v = Some f ->
  exists cu f', Genv.find_funct tge v = Some f' /\ transf_fundef cu f = OK f' /\ linkorder cu prog.
Proof. apply (Genv.find_funct_match TRANSF). Qed.

Lemma function_ptr_translated:
  forall (b: block) (f: fundef),
  Genv.find_funct_ptr ge b = Some f ->
  exists cu f', Genv.find_funct_ptr tge b = Some f' /\ transf_fundef cu f = OK f' /\ linkorder cu prog.
Proof. apply (Genv.find_funct_ptr_match TRANSF). Qed.

Lemma sig_function_translated:
  forall cu f f', transf_fundef cu f = OK f' -> funsig f' = funsig f.
Proof.
  intros. destruct f; Errors.monadInv H.
  exploit transf_function_spec; eauto. simpl. intros SP; inv SP. auto.
  auto.
Qed.

(** ** Properties of contexts and relocations *)

Remark sreg_below_diff:
  forall ctx r r', Plt r' ctx.(dreg) -> sreg ctx r <> r'.
Proof.
  intros. zify. unfold sreg; rewrite shiftpos_eq. xomega.
Qed.

Remark context_below_diff:
  forall ctx1 ctx2 r1 r2,
  context_below ctx1 ctx2 -> Ple r1 ctx1.(mreg) -> sreg ctx1 r1 <> sreg ctx2 r2.
Proof.
  intros. red in H. zify. unfold sreg; rewrite ! shiftpos_eq. xomega.
Qed.

Remark context_below_lt:
  forall ctx1 ctx2 r, context_below ctx1 ctx2 -> Ple r ctx1.(mreg) -> Plt (sreg ctx1 r) ctx2.(dreg).
Proof.
  intros. red in H. unfold Plt; zify. unfold sreg; rewrite shiftpos_eq.
  xomega.
Qed.

(** ** Agreement between register sets before and after inlining. *)

Definition agree_regs (F: meminj) (ctx: context) (rs rs': regset) :=
  (forall r, Ple r ctx.(mreg) -> Val.inject F rs#r rs'#(sreg ctx r))
/\(forall r, Plt ctx.(mreg) r -> rs#r = Vundef).

Definition val_reg_charact (F: meminj) (ctx: context) (rs': regset) (v: val) (r: reg) :=
  (Plt ctx.(mreg) r /\ v = Vundef) \/ (Ple r ctx.(mreg) /\ Val.inject F v rs'#(sreg ctx r)).

Remark Plt_Ple_dec:
  forall p q, {Plt p q} + {Ple q p}.
Proof.
  intros. destruct (plt p q). left; auto. right; xomega.
Qed.

Lemma agree_val_reg_gen:
  forall F ctx rs rs' r, agree_regs F ctx rs rs' -> val_reg_charact F ctx rs' rs#r r.
Proof.
  intros. destruct H as [A B].
  destruct (Plt_Ple_dec (mreg ctx) r).
  left. rewrite B; auto.
  right. auto.
Qed.

Lemma agree_val_regs_gen:
  forall F ctx rs rs' rl,
  agree_regs F ctx rs rs' -> list_forall2 (val_reg_charact F ctx rs') rs##rl rl.
Proof.
  induction rl; intros; constructor; auto. apply agree_val_reg_gen; auto.
Qed.

Lemma agree_val_reg:
  forall F ctx rs rs' r, agree_regs F ctx rs rs' -> Val.inject F rs#r rs'#(sreg ctx r).
Proof.
  intros. exploit agree_val_reg_gen; eauto. instantiate (1 := r). intros [[A B] | [A B]].
  rewrite B; auto.
  auto.
Qed.

Lemma agree_val_regs:
  forall F ctx rs rs' rl, agree_regs F ctx rs rs' -> Val.inject_list F rs##rl rs'##(sregs ctx rl).
Proof.
  induction rl; intros; simpl. constructor. constructor; auto. apply agree_val_reg; auto.
Qed.

Lemma agree_set_reg:
  forall F ctx rs rs' r v v',
  agree_regs F ctx rs rs' ->
  Val.inject F v v' ->
  Ple r ctx.(mreg) ->
  agree_regs F ctx (rs#r <- v) (rs'#(sreg ctx r) <- v').
Proof.
  unfold agree_regs; intros. destruct H. split; intros.
  repeat rewrite Regmap.gsspec.
  destruct (peq r0 r). subst r0. rewrite peq_true. auto.
  rewrite peq_false. auto. apply shiftpos_diff; auto.
  rewrite Regmap.gso. auto. xomega.
Qed.

Lemma agree_set_reg_undef:
  forall F ctx rs rs' r v',
  agree_regs F ctx rs rs' ->
  agree_regs F ctx (rs#r <- Vundef) (rs'#(sreg ctx r) <- v').
Proof.
  unfold agree_regs; intros. destruct H. split; intros.
  repeat rewrite Regmap.gsspec.
  destruct (peq r0 r). subst r0. rewrite peq_true. auto.
  rewrite peq_false. auto. apply shiftpos_diff; auto.
  rewrite Regmap.gsspec. destruct (peq r0 r); auto.
Qed.

Lemma agree_set_reg_undef':
  forall F ctx rs rs' r,
  agree_regs F ctx rs rs' ->
  agree_regs F ctx (rs#r <- Vundef) rs'.
Proof.
  unfold agree_regs; intros. destruct H. split; intros.
  rewrite Regmap.gsspec.
  destruct (peq r0 r). subst r0. auto. auto.
  rewrite Regmap.gsspec. destruct (peq r0 r); auto.
Qed.

Lemma agree_regs_invariant:
  forall F ctx rs rs1 rs2,
  agree_regs F ctx rs rs1 ->
  (forall r, Ple ctx.(dreg) r -> Plt r (ctx.(dreg) + ctx.(mreg)) -> rs2#r = rs1#r) ->
  agree_regs F ctx rs rs2.
Proof.
  unfold agree_regs; intros. destruct H. split; intros.
  rewrite H0. auto.
  apply shiftpos_above.
  eapply Pos.lt_le_trans. apply shiftpos_below. xomega.
  apply H1; auto.
Qed.

Lemma agree_regs_incr:
  forall F ctx rs1 rs2 F',
  agree_regs F ctx rs1 rs2 ->
  inject_incr F F' ->
  agree_regs F' ctx rs1 rs2.
Proof.
  intros. destruct H. split; intros. eauto. auto.
Qed.

Remark agree_regs_init:
  forall F ctx rs, agree_regs F ctx (Regmap.init Vundef) rs.
Proof.
  intros; split; intros. rewrite Regmap.gi; auto. rewrite Regmap.gi; auto.
Qed.

Lemma agree_regs_init_regs:
  forall F ctx rl vl vl',
  Val.inject_list F vl vl' ->
  (forall r, In r rl -> Ple r ctx.(mreg)) ->
  agree_regs F ctx (init_regs vl rl) (init_regs vl' (sregs ctx rl)).
Proof.
  induction rl; simpl; intros.
  apply agree_regs_init.
  inv H. apply agree_regs_init.
  apply agree_set_reg; auto.
Qed.

(** ** Executing sequences of moves *)

Lemma tr_moves_init_regs:
  forall F stk f sp m ctx1 ctx2, context_below ctx1 ctx2 ->
  forall rdsts rsrcs vl pc1 pc2 rs1,
  tr_moves f.(fn_code) pc1 (sregs ctx1 rsrcs) (sregs ctx2 rdsts) pc2 ->
  (forall r, In r rdsts -> Ple r ctx2.(mreg)) ->
  list_forall2 (val_reg_charact F ctx1 rs1) vl rsrcs ->
  exists rs2,
    starN step tge (min (length rdsts) (length rsrcs)) (State stk f sp pc1 rs1 m)
                                                    E0 (State stk f sp pc2 rs2 m)
  /\ agree_regs F ctx2 (init_regs vl rdsts) rs2
  /\ forall r, Plt r ctx2.(dreg) -> rs2#r = rs1#r.
Proof.
  induction rdsts; simpl; intros.
(* rdsts = nil *)
  inv H0. exists rs1; split. apply starN_refl. split. apply agree_regs_init. auto.
(* rdsts = a :: rdsts *)
  inv H2. inv H0.
  exists rs1; split. simpl. apply starN_refl. split. apply agree_regs_init. auto.
  simpl in H0. simpl. inv H0.
  exploit IHrdsts; eauto. intros [rs2 [A [B C]]].
  exists (rs2#(sreg ctx2 a) <- (rs2#(sreg ctx1 b1))).
  split. replace E0 with (E0 ** E0) by reflexivity.
  eapply ConstantTime.starN_step'. eauto.  eapply exec_Iop; eauto.
  split. destruct H3 as [[P Q] | [P Q]].
  subst a1. eapply agree_set_reg_undef; eauto.
  eapply agree_set_reg; eauto. rewrite C; auto.  apply context_below_lt; auto.
  intros. rewrite Regmap.gso. auto. apply not_eq_sym. eapply sreg_below_diff; eauto.
  destruct H2; discriminate.
Qed.

(** ** Memory invariants *)

(** A stack location is private if it is not the image of a valid
   location and we have full rights on it. *)

Definition loc_private (F: meminj) (m m': mem) (sp: block) (ofs: Z) : Prop :=
  Mem.perm m' sp ofs Cur Freeable /\
  (forall b delta, F b = Some(sp, delta) -> ~Mem.perm m b (ofs - delta) Max Nonempty).

(** Likewise, for a range of locations. *)

Definition range_private (F: meminj) (m m': mem) (sp: block) (lo hi: Z) : Prop :=
  forall ofs, lo <= ofs < hi -> loc_private F m m' sp ofs.

Lemma range_private_invariant:
  forall F m m' sp lo hi F1 m1 m1',
  range_private F m m' sp lo hi ->
  (forall b delta ofs,
      F1 b = Some(sp, delta) ->
      Mem.perm m1 b ofs Max Nonempty ->
      lo <= ofs + delta < hi ->
      F b = Some(sp, delta) /\ Mem.perm m b ofs Max Nonempty) ->
  (forall ofs, Mem.perm m' sp ofs Cur Freeable -> Mem.perm m1' sp ofs Cur Freeable) ->
  range_private F1 m1 m1' sp lo hi.
Proof.
  intros; red; intros. exploit H; eauto. intros [A B]. split; auto.
  intros; red; intros. exploit H0; eauto. omega. intros [P Q].
  eelim B; eauto.
Qed.

Lemma range_private_perms:
  forall F m m' sp lo hi,
  range_private F m m' sp lo hi ->
  Mem.range_perm m' sp lo hi Cur Freeable.
Proof.
  intros; red; intros. eapply H; eauto.
Qed.

Lemma range_private_alloc_left:
  forall F m m' sp' base hi sz m1 sp F1,
  range_private F m m' sp' base hi ->
  Mem.alloc m 0 sz = (m1, sp) ->
  F1 sp = Some(sp', base) ->
  (forall b, b <> sp -> F1 b = F b) ->
  range_private F1 m1 m' sp' (base + Z.max sz 0) hi.
Proof.
  intros; red; intros.
  exploit (H ofs). generalize (Z.le_max_r sz 0). omega. intros [A B].
  split; auto. intros; red; intros.
  exploit Mem.perm_alloc_inv; eauto.
  destruct (eq_block b sp); intros.
  subst b. rewrite H1 in H4; inv H4.
  rewrite Zmax_spec in H3. destruct (zlt 0 sz); omega.
  rewrite H2 in H4; auto. eelim B; eauto.
Qed.

Lemma range_private_free_left:
  forall F m m' sp base sz hi b m1,
  range_private F m m' sp (base + Z.max sz 0) hi ->
  Mem.free m b 0 sz = Some m1 ->
  F b = Some(sp, base) ->
  Mem.inject F m m' ->
  range_private F m1 m' sp base hi.
Proof.
  intros; red; intros.
  destruct (zlt ofs (base + Z.max sz 0)) as [z|z].
  red; split.
  replace ofs with ((ofs - base) + base) by omega.
  eapply Mem.perm_inject; eauto.
  eapply Mem.free_range_perm; eauto.
  rewrite Zmax_spec in z. destruct (zlt 0 sz); omega.
  intros; red; intros. destruct (eq_block b b0).
  subst b0. rewrite H1 in H4; inv H4.
  eelim Mem.perm_free_2; eauto. rewrite Zmax_spec in z. destruct (zlt 0 sz); omega.
  exploit Mem.mi_no_overlap; eauto.
  apply Mem.perm_cur_max. apply Mem.perm_implies with Freeable; auto with mem.
  eapply Mem.free_range_perm. eauto.
  instantiate (1 := ofs - base). rewrite Zmax_spec in z. destruct (zlt 0 sz); omega.
  eapply Mem.perm_free_3; eauto.
  intros [A | A]. congruence. omega.

  exploit (H ofs). omega. intros [A B]. split. auto.
  intros; red; intros. eelim B; eauto. eapply Mem.perm_free_3; eauto.
Qed.

Lemma range_private_extcall:
  forall F F' m1 m2 m1' m2' sp base hi,
  range_private F m1 m1' sp base hi ->
  (forall b ofs p,
     Mem.valid_block m1 b -> Mem.perm m2 b ofs Max p -> Mem.perm m1 b ofs Max p) ->
  Mem.unchanged_on (loc_out_of_reach F m1) m1' m2' ->
  Mem.inject F m1 m1' ->
  inject_incr F F' ->
  inject_separated F F' m1 m1' ->
  Mem.valid_block m1' sp ->
  range_private F' m2 m2' sp base hi.
Proof.
  intros until hi; intros RP PERM UNCH INJ INCR SEP VB.
  red; intros. exploit RP; eauto. intros [A B].
  split. eapply Mem.perm_unchanged_on; eauto.
  intros. red in SEP. destruct (F b) as [[sp1 delta1] |] eqn:?.
  exploit INCR; eauto. intros EQ; rewrite H0 in EQ; inv EQ.
  red; intros; eelim B; eauto. eapply PERM; eauto.
  red. destruct (plt b (Mem.nextblock m1)); auto.
  exploit Mem.mi_freeblocks; eauto. congruence.
  exploit SEP; eauto. tauto.
Qed.

(** ** Relating global environments *)

Inductive match_globalenvs (F: meminj) (bound: block): Prop :=
  | mk_match_globalenvs
      (DOMAIN: forall b, Plt b bound -> F b = Some(b, 0))
      (IMAGE: forall b1 b2 delta, F b1 = Some(b2, delta) -> Plt b2 bound -> b1 = b2)
      (SYMBOLS: forall id b, Genv.find_symbol ge id = Some b -> Plt b bound)
      (FUNCTIONS: forall b fd, Genv.find_funct_ptr ge b = Some fd -> Plt b bound)
      (VARINFOS: forall b gv, Genv.find_var_info ge b = Some gv -> Plt b bound).

Lemma find_function_agree:
  forall ros rs fd F ctx rs' bound,
  find_function ge ros rs = Some fd ->
  agree_regs F ctx rs rs' ->
  match_globalenvs F bound ->
  exists cu fd',
  find_function tge (sros ctx ros) rs' = Some fd' /\ transf_fundef cu fd = OK fd' /\ linkorder cu prog.
Proof.
  intros. destruct ros as [r | id]; simpl in *.
- (* register *)
  assert (EQ: rs'#(sreg ctx r) = rs#r).
  { exploit Genv.find_funct_inv; eauto. intros [b EQ].
    assert (A: Val.inject F rs#r rs'#(sreg ctx r)). eapply agree_val_reg; eauto.
    rewrite EQ in A; inv A.
    inv H1. rewrite DOMAIN in H5. inv H5. auto.
    apply FUNCTIONS with fd.
    rewrite EQ in H; rewrite Genv.find_funct_find_funct_ptr in H. auto.
  }
  rewrite EQ. eapply functions_translated; eauto.
- (* symbol *)
  rewrite symbols_preserved. destruct (Genv.find_symbol ge id); try discriminate.
  eapply function_ptr_translated; eauto.
Qed.

Lemma find_inlined_function:
  forall fenv id rs fd f,
  fenv_compat prog fenv ->
  find_function ge (inr id) rs = Some fd ->
  fenv!id = Some f ->
  fd = Internal f.
Proof.
  intros.
  apply H in H1. apply Genv.find_def_symbol in H1. destruct H1 as (b & A & B).
  simpl in H0. unfold ge, fundef in H0. rewrite A in H0.
  rewrite <- Genv.find_funct_ptr_iff in B.
  congruence.
Qed.

(** Translation of builtin arguments. *)

Lemma tr_builtin_arg:
  forall F bound ctx rs rs' sp sp' m m',
  match_globalenvs F bound ->
  agree_regs F ctx rs rs' ->
  F sp = Some(sp', ctx.(dstk)) ->
  Mem.inject F m m' ->
  forall a v,
  eval_builtin_arg ge (fun r => rs#r) (Vptr sp Ptrofs.zero) m a v ->
  exists v', eval_builtin_arg tge (fun r => rs'#r) (Vptr sp' Ptrofs.zero) m' (sbuiltinarg ctx a) v'
          /\ Val.inject F v v'.
Proof.
  intros until m'; intros MG AG SP MI. induction 1; simpl.
- exists rs'#(sreg ctx x); split. constructor. eapply agree_val_reg; eauto.
- econstructor; eauto with barg.
- econstructor; eauto with barg.
- econstructor; eauto with barg.
- econstructor; eauto with barg.
- exploit Mem.loadv_inject; eauto.
  instantiate (1 := Vptr sp' (Ptrofs.add ofs (Ptrofs.repr (dstk ctx)))).
  simpl. econstructor; eauto. rewrite Ptrofs.add_zero_l; auto.
  intros (v' & A & B). exists v'; split; auto. constructor. simpl. rewrite Ptrofs.add_zero_l; auto.
- econstructor; split. constructor. simpl. econstructor; eauto. rewrite ! Ptrofs.add_zero_l; auto.
- assert (Val.inject F (Senv.symbol_address ge id ofs) (Senv.symbol_address tge id ofs)).
  { unfold Senv.symbol_address; simpl; unfold Genv.symbol_address.
    rewrite symbols_preserved. destruct (Genv.find_symbol ge id) as [b|] eqn:FS; auto.
    inv MG. econstructor. eauto. rewrite Ptrofs.add_zero; auto. }
  exploit Mem.loadv_inject; eauto. intros (v' & A & B).
  exists v'; eauto with barg.
- econstructor; split. constructor.
  unfold Senv.symbol_address; simpl; unfold Genv.symbol_address.
  rewrite symbols_preserved. destruct (Genv.find_symbol ge id) as [b|] eqn:FS; auto.
  inv MG. econstructor. eauto. rewrite Ptrofs.add_zero; auto.
- destruct IHeval_builtin_arg1 as (v1' & A1 & B1).
  destruct IHeval_builtin_arg2 as (v2' & A2 & B2).
  econstructor; split. eauto with barg. apply Val.longofwords_inject; auto.
- destruct IHeval_builtin_arg1 as (v1' & A1 & B1).
  destruct IHeval_builtin_arg2 as (v2' & A2 & B2).
  econstructor; split. eauto with barg.
  destruct Archi.ptr64; auto using Val.add_inject, Val.addl_inject.
Qed.

Lemma tr_builtin_args:
  forall F bound ctx rs rs' sp sp' m m',
  match_globalenvs F bound ->
  agree_regs F ctx rs rs' ->
  F sp = Some(sp', ctx.(dstk)) ->
  Mem.inject F m m' ->
  forall al vl,
  eval_builtin_args ge (fun r => rs#r) (Vptr sp Ptrofs.zero) m al vl ->
  exists vl', eval_builtin_args tge (fun r => rs'#r) (Vptr sp' Ptrofs.zero) m' (map (sbuiltinarg ctx) al) vl'
          /\ Val.inject_list F vl vl'.
Proof.
  induction 5; simpl.
- exists (@nil val); split; constructor.
- exploit tr_builtin_arg; eauto. intros (v1' & A & B).
  destruct IHlist_forall2 as (vl' & C & D).
  exists (v1' :: vl'); split; constructor; auto.
Qed.

(** ** Relating stacks *)
(* bool = true -> is untailcall *)
Inductive match_stacks (F: meminj) (m m': mem): list (bool * nlist context) ->
             list stackframe -> list stackframe -> block -> Prop :=
  | match_stacks_nil: forall bound1 bound
        (MG: match_globalenvs F bound1)
        (BELOW: Ple bound1 bound),
      match_stacks F m m' nil nil nil bound
  | match_stacks_cons: forall res f sp pc rs stk f' sp' rs' stk' bound fenv lctx ctx pc0 pc1
        (MS: match_stacks_inside F m m' lctx stk stk' f' ctx sp' rs')
        (COMPAT: fenv_compat prog fenv)
        (FB: tr_funbody fenv f'.(fn_stacksize) (nfirst ctx) f f'.(fn_code))
        (AG: agree_regs F (nfirst ctx) rs rs')
        (SP: F sp = Some(sp', (nfirst ctx).(dstk)))
        (PRIV: range_private F m m' sp' ((nfirst ctx).(dstk) + (nfirst ctx).(mstk)) f'.(fn_stacksize))
        (SSZ1: 0 <= f'.(fn_stacksize) < Ptrofs.max_unsigned)
        (SSZ2: forall ofs, Mem.perm m' sp' ofs Max Nonempty -> 0 <= ofs <= f'.(fn_stacksize))
        (RES: Ple res (nfirst ctx).(mreg))
        (BELOW: Plt sp' bound),
      match_stacks F m m'
                   ((false, ctx)::lctx)
                   (Stackframe res f (Vptr sp Ptrofs.zero) pc0 pc rs :: stk)
                   (Stackframe (sreg (nfirst ctx) res) f' (Vptr sp' Ptrofs.zero) pc1 (spc (nfirst ctx) pc) rs' :: stk')
                   bound
  | match_stacks_untailcall: forall stk res f' sp' rpc rs' stk' bound ctx rpc0 lctx
        (MS: match_stacks_inside F m m' lctx stk stk' f' ctx sp' rs')
        (PRIV: range_private F m m' sp' (nfirst ctx).(dstk) f'.(fn_stacksize))
        (SSZ1: 0 <= f'.(fn_stacksize) < Ptrofs.max_unsigned)
        (SSZ2: forall ofs, Mem.perm m' sp' ofs Max Nonempty -> 0 <= ofs <= f'.(fn_stacksize))
        (RET: (nfirst ctx).(retinfo) = Some (rpc, res))
        (BELOW: Plt sp' bound),
      match_stacks F m m'
                   ((true, ctx)::lctx)
                   stk
                   (Stackframe res f' (Vptr sp' Ptrofs.zero) rpc0 rpc rs' :: stk')
                   bound

with match_stacks_inside (F: meminj) (m m': mem): list (bool * nlist context) ->
        list stackframe -> list stackframe -> function -> nlist context -> block -> regset -> Prop :=
  | match_stacks_inside_base: forall stk stk' f' ctx sp' rs' lctx
        (MS: match_stacks F m m' lctx stk stk' sp')
        (RET: ctx.(retinfo) = None)
        (DSTK: ctx.(dstk) = 0),
      match_stacks_inside F m m' lctx stk stk' f' (nbase ctx) sp' rs'
  | match_stacks_inside_inlined: forall res f sp pc rs stk stk' f' fenv ctx sp' rs' ctx' pc0 lctx
        (MS: match_stacks_inside F m m' lctx stk stk' f' ctx' sp' rs')
        (COMPAT: fenv_compat prog fenv)
        (FB: tr_funbody fenv f'.(fn_stacksize) (nfirst ctx') f f'.(fn_code))
        (AG: agree_regs F (nfirst ctx') rs rs')
        (SP: F sp = Some(sp', (nfirst ctx').(dstk)))
        (PAD: range_private F m m' sp' ((nfirst ctx').(dstk) + (nfirst ctx').(mstk)) ctx.(dstk))
        (RES: Ple res (nfirst ctx').(mreg))
        (RET: ctx.(retinfo) = Some (spc (nfirst ctx') pc, sreg (nfirst ctx') res))
        (BELOW: context_below (nfirst ctx') ctx)
        (SBELOW: context_stack_call (nfirst ctx') ctx),
      match_stacks_inside F m m' lctx (Stackframe res f (Vptr sp Ptrofs.zero) pc0 pc rs :: stk)
                                 stk' f' (ncons ctx ctx') sp' rs'.

(** Properties of match_stacks *)

Section MATCH_STACKS.

Variable F: meminj.
Variables m m': mem.

Lemma match_stacks_globalenvs:
  forall stk stk' bound lctx,
  match_stacks F m m' lctx stk stk' bound -> exists b, match_globalenvs F b
with match_stacks_inside_globalenvs:
  forall stk stk' f ctx sp rs' lctx,
  match_stacks_inside F m m' lctx stk stk' f ctx sp rs' -> exists b, match_globalenvs F b.
Proof.
  induction 1; eauto.
  induction 1; eauto.
Qed.

Lemma match_globalenvs_preserves_globals:
  forall b, match_globalenvs F b -> meminj_preserves_globals ge F.
Proof.
  intros. inv H. red. split. eauto. split. eauto.
  intros. symmetry. eapply IMAGE; eauto.
Qed.

Lemma match_stacks_inside_globals:
  forall stk stk' f ctx sp rs' lctx,
  match_stacks_inside F m m' lctx stk stk' f ctx sp rs' -> meminj_preserves_globals ge F.
Proof.
  intros. exploit match_stacks_inside_globalenvs; eauto. intros [b A].
  eapply match_globalenvs_preserves_globals; eauto.
Qed.

Lemma match_stacks_bound:
  forall stk stk' bound bound1 lctx,
  match_stacks F m m' lctx stk stk' bound ->
  Ple bound bound1 ->
  match_stacks F m m' lctx stk stk' bound1.
Proof.
  intros. inv H.
  apply match_stacks_nil with bound0. auto. eapply Ple_trans; eauto.
  eapply match_stacks_cons; eauto. eapply Pos.lt_le_trans; eauto.
  eapply match_stacks_untailcall; eauto. eapply Pos.lt_le_trans; eauto.
Qed.

Variable F1: meminj.
Variables m1 m1': mem.
Hypothesis INCR: inject_incr F F1.

Lemma match_stacks_invariant:
  forall stk stk' bound lctx, match_stacks F m m' lctx stk stk' bound ->
  forall (INJ: forall b1 b2 delta,
               F1 b1 = Some(b2, delta) -> Plt b2 bound -> F b1 = Some(b2, delta))
         (PERM1: forall b1 b2 delta ofs,
               F1 b1 = Some(b2, delta) -> Plt b2 bound ->
               Mem.perm m1 b1 ofs Max Nonempty -> Mem.perm m b1 ofs Max Nonempty)
         (PERM2: forall b ofs, Plt b bound ->
               Mem.perm m' b ofs Cur Freeable -> Mem.perm m1' b ofs Cur Freeable)
         (PERM3: forall b ofs k p, Plt b bound ->
               Mem.perm m1' b ofs k p -> Mem.perm m' b ofs k p),
  match_stacks F1 m1 m1' lctx stk stk' bound

with match_stacks_inside_invariant:
  forall stk stk' f' ctx sp' rs1 lctx,
  match_stacks_inside F m m' lctx stk stk' f' ctx sp' rs1 ->
  forall rs2
         (RS: forall r, Plt r (nfirst ctx).(dreg) -> rs2#r = rs1#r)
         (INJ: forall b1 b2 delta,
               F1 b1 = Some(b2, delta) -> Ple b2 sp' -> F b1 = Some(b2, delta))
         (PERM1: forall b1 b2 delta ofs,
               F1 b1 = Some(b2, delta) -> Ple b2 sp' ->
               Mem.perm m1 b1 ofs Max Nonempty -> Mem.perm m b1 ofs Max Nonempty)
         (PERM2: forall b ofs, Ple b sp' ->
               Mem.perm m' b ofs Cur Freeable -> Mem.perm m1' b ofs Cur Freeable)
         (PERM3: forall b ofs k p, Ple b sp' ->
               Mem.perm m1' b ofs k p -> Mem.perm m' b ofs k p),
  match_stacks_inside F1 m1 m1' lctx stk stk' f' ctx sp' rs2.

Proof.
  induction 1; intros.
  (* nil *)
  apply match_stacks_nil with (bound1 := bound1).
  inv MG. constructor; auto.
  intros. apply IMAGE with delta. eapply INJ; eauto. eapply Pos.lt_le_trans; eauto.
  auto. auto.
  (* cons *)
  apply match_stacks_cons with (fenv := fenv) (ctx := ctx); auto.
  eapply match_stacks_inside_invariant; eauto.
  intros; eapply INJ; eauto; xomega.
  intros; eapply PERM1; eauto; xomega.
  intros; eapply PERM2; eauto; xomega.
  intros; eapply PERM3; eauto; xomega.
  eapply agree_regs_incr; eauto.
  eapply range_private_invariant; eauto.
  (* untailcall *)
  apply match_stacks_untailcall with (ctx := ctx); auto.
  eapply match_stacks_inside_invariant; eauto.
  intros; eapply INJ; eauto; xomega.
  intros; eapply PERM1; eauto; xomega.
  intros; eapply PERM2; eauto; xomega.
  intros; eapply PERM3; eauto; xomega.
  eapply range_private_invariant; eauto.

  induction 1; intros.
  (* base *)
  eapply match_stacks_inside_base; eauto.
  eapply match_stacks_invariant; eauto.
  intros; eapply INJ; eauto; xomega.
  intros; eapply PERM1; eauto; xomega.
  intros; eapply PERM2; eauto; xomega.
  intros; eapply PERM3; eauto; xomega.
  (* inlined *)
  apply match_stacks_inside_inlined with (fenv := fenv) (ctx' := ctx'); auto.
  apply IHmatch_stacks_inside; auto.
  intros. apply RS. red in BELOW. simpl; xomega.
  apply agree_regs_incr with F; auto.
  apply agree_regs_invariant with rs'; auto.
  intros. apply RS. red in BELOW. simpl; xomega.
  eapply range_private_invariant; eauto.
    intros. split. eapply INJ; eauto. xomega. eapply PERM1; eauto. xomega.
    intros. eapply PERM2; eauto. xomega.
Qed.

Lemma match_stacks_empty:
  forall stk stk' bound lctx,
  match_stacks F m m' lctx stk stk' bound -> stk = nil -> stk' = nil /\ lctx = nil
with match_stacks_inside_empty:
  forall stk stk' f ctx sp rs lctx,
  match_stacks_inside F m m' lctx stk stk' f ctx sp rs -> stk = nil -> stk' = nil /\ match ctx with nbase ctx => ctx.(retinfo) = None | _ => False end.
Proof.
  induction 1; intros.
  auto.
  discriminate.
  exploit match_stacks_inside_empty; eauto. intros [A B]. destruct ctx; try congruence. simpl in RET. congruence. inv B.
  induction 1; intros.
  split. eapply match_stacks_empty; eauto. auto.
  discriminate.
Qed.

End MATCH_STACKS.

(** Preservation by assignment to a register *)

Lemma match_stacks_inside_set_reg:
  forall F m m' stk stk' f' ctx sp' rs' r v lctx,
  match_stacks_inside F m m' lctx stk stk' f' ctx sp' rs' ->
  match_stacks_inside F m m' lctx stk stk' f' ctx sp' (rs'#(sreg (nfirst ctx) r) <- v).
Proof.
  intros. eapply match_stacks_inside_invariant; eauto.
  intros. apply Regmap.gso. zify. unfold sreg; rewrite shiftpos_eq. xomega.
Qed.

Lemma match_stacks_inside_set_res:
  forall F m m' stk stk' f' ctx sp' rs' res v lctx,
  match_stacks_inside F m m' lctx stk stk' f' ctx sp' rs' ->
  match_stacks_inside F m m' lctx stk stk' f' ctx sp' (regmap_setres (sbuiltinres (nfirst ctx) res) v rs').
Proof.
  intros. destruct res; simpl; auto.
  apply match_stacks_inside_set_reg; auto.
Qed.

(** Preservation by a memory store *)

Lemma match_stacks_inside_store:
  forall F m m' stk stk' f' ctx sp' rs' chunk b ofs v m1 chunk' b' ofs' v' m1' lctx,
  match_stacks_inside F m m' lctx stk stk' f' ctx sp' rs' ->
  Mem.store chunk m b ofs v = Some m1 ->
  Mem.store chunk' m' b' ofs' v' = Some m1' ->
  match_stacks_inside F m1 m1' lctx stk stk' f' ctx sp' rs'.
Proof.
  intros.
  eapply match_stacks_inside_invariant; eauto with mem.
Qed.

(** Preservation by an allocation *)

Lemma match_stacks_inside_alloc_left:
  forall F m m' stk stk' f' ctx sp' rs' lctx,
  match_stacks_inside F m m' lctx stk stk' f' ctx sp' rs' ->
  forall sz m1 b F1 delta,
  Mem.alloc m 0 sz = (m1, b) ->
  inject_incr F F1 ->
  F1 b = Some(sp', delta) ->
  (forall b1, b1 <> b -> F1 b1 = F b1) ->
  delta >= (nfirst ctx).(dstk) ->
  match_stacks_inside F1 m1 m' lctx stk stk' f' ctx sp' rs'.
Proof.
  induction 1; intros.
  (* base *)
  eapply match_stacks_inside_base; eauto.
  eapply match_stacks_invariant; eauto.
  intros. destruct (eq_block b1 b).
  subst b1. rewrite H1 in H4; inv H4. eelim Plt_strict; eauto.
  rewrite H2 in H4; auto.
  intros. exploit Mem.perm_alloc_inv; eauto. destruct (eq_block b1 b); intros; auto.
  subst b1. rewrite H1 in H4. inv H4. eelim Plt_strict; eauto.
  (* inlined *)
  eapply match_stacks_inside_inlined; eauto.
  eapply IHmatch_stacks_inside; eauto. destruct SBELOW. simpl in H4; omega.
  eapply agree_regs_incr; eauto.
  eapply range_private_invariant; eauto.
  intros. exploit Mem.perm_alloc_inv; eauto. destruct (eq_block b0 b); intros.
  subst b0. rewrite H2 in H5; inv H5. elimtype False; simpl in H4; xomega.
  rewrite H3 in H5; auto.
Qed.

(** Preservation by freeing *)

Lemma match_stacks_free_left:
  forall F m m' stk stk' sp b lo hi m1 lctx,
  match_stacks F m m' lctx stk stk' sp ->
  Mem.free m b lo hi = Some m1 ->
  match_stacks F m1 m' lctx stk stk' sp.
Proof.
  intros. eapply match_stacks_invariant; eauto.
  intros. eapply Mem.perm_free_3; eauto.
Qed.

Lemma match_stacks_free_right:
  forall F m m' stk stk' sp lo hi m1' lctx,
  match_stacks F m m' lctx stk stk' sp ->
  Mem.free m' sp lo hi = Some m1' ->
  match_stacks F m m1' lctx stk stk' sp.
Proof.
  intros. eapply match_stacks_invariant; eauto.
  intros. eapply Mem.perm_free_1; eauto.
  intros. eapply Mem.perm_free_3; eauto.
Qed.

Lemma min_alignment_sound:
  forall sz n, (min_alignment sz | n) -> Mem.inj_offset_aligned n sz.
Proof.
  intros; red; intros. unfold min_alignment in H.
  assert (2 <= sz -> (2 | n)). intros.
    destruct (zle sz 1). omegaContradiction.
    destruct (zle sz 2). auto.
    destruct (zle sz 4). apply Zdivides_trans with 4; auto. exists 2; auto.
    apply Zdivides_trans with 8; auto. exists 4; auto.
  assert (4 <= sz -> (4 | n)). intros.
    destruct (zle sz 1). omegaContradiction.
    destruct (zle sz 2). omegaContradiction.
    destruct (zle sz 4). auto.
    apply Zdivides_trans with 8; auto. exists 2; auto.
  assert (8 <= sz -> (8 | n)). intros.
    destruct (zle sz 1). omegaContradiction.
    destruct (zle sz 2). omegaContradiction.
    destruct (zle sz 4). omegaContradiction.
    auto.
  destruct chunk; simpl in *; auto.
  apply Z.divide_1_l.
  apply Z.divide_1_l.
  apply H2; omega.
  apply H2; omega.
Qed.

(** Preservation by external calls *)

Section EXTCALL.

Variables F1 F2: meminj.
Variables m1 m2 m1' m2': mem.
Hypothesis MAXPERM: forall b ofs p, Mem.valid_block m1 b -> Mem.perm m2 b ofs Max p -> Mem.perm m1 b ofs Max p.
Hypothesis MAXPERM': forall b ofs p, Mem.valid_block m1' b -> Mem.perm m2' b ofs Max p -> Mem.perm m1' b ofs Max p.
Hypothesis UNCHANGED: Mem.unchanged_on (loc_out_of_reach F1 m1) m1' m2'.
Hypothesis INJ: Mem.inject F1 m1 m1'.
Hypothesis INCR: inject_incr F1 F2.
Hypothesis SEP: inject_separated F1 F2 m1 m1'.

Lemma match_stacks_extcall:
  forall stk stk' bound lctx,
  match_stacks F1 m1 m1' lctx stk stk' bound ->
  Ple bound (Mem.nextblock m1') ->
  match_stacks F2 m2 m2' lctx stk stk' bound
with match_stacks_inside_extcall:
  forall stk stk' f' ctx sp' rs' lctx,
  match_stacks_inside F1 m1 m1' lctx stk stk' f' ctx sp' rs' ->
  Plt sp' (Mem.nextblock m1') ->
  match_stacks_inside F2 m2 m2' lctx stk stk' f' ctx sp' rs'.
Proof.
  induction 1; intros.
  apply match_stacks_nil with bound1; auto.
    inv MG. constructor; intros; eauto.
    destruct (F1 b1) as [[b2' delta']|] eqn:?.
    exploit INCR; eauto. intros EQ; rewrite H0 in EQ; inv EQ. eapply IMAGE; eauto.
    exploit SEP; eauto. intros [A B]. elim B. red. xomega.
  eapply match_stacks_cons; eauto.
    eapply match_stacks_inside_extcall; eauto. xomega.
    eapply agree_regs_incr; eauto.
    eapply range_private_extcall; eauto. red; xomega.
    intros. apply SSZ2; auto. apply MAXPERM'; auto. red; xomega.
  eapply match_stacks_untailcall; eauto.
    eapply match_stacks_inside_extcall; eauto. xomega.
    eapply range_private_extcall; eauto. red; xomega.
    intros. apply SSZ2; auto. apply MAXPERM'; auto. red; xomega.
  induction 1; intros.
  eapply match_stacks_inside_base; eauto.
    eapply match_stacks_extcall; eauto. xomega.
  eapply match_stacks_inside_inlined; eauto.
    eapply agree_regs_incr; eauto.
    eapply range_private_extcall; eauto.
Qed.

End EXTCALL.

(** Change of context corresponding to an inlined tailcall *)

Lemma align_unchanged:
  forall n amount, amount > 0 -> (amount | n) -> align n amount = n.
Proof.
  intros. destruct H0 as [p EQ]. subst n. unfold align. decEq.
  apply Zdiv_unique with (b := amount - 1). omega. omega.
Qed.

Lemma match_stacks_inside_inlined_tailcall:
  forall fenv F m m' stk stk' f' ctx sp' rs' ctx' f lctx,
  match_stacks_inside F m m' lctx stk stk' f' ctx sp' rs' ->
  context_below (nfirst ctx) ctx' ->
  context_stack_tailcall (nfirst ctx) f ctx' ->
  ctx'.(retinfo) = (nfirst ctx).(retinfo) ->
  range_private F m m' sp' (nfirst ctx).(dstk) f'.(fn_stacksize) ->
  tr_funbody fenv f'.(fn_stacksize) ctx' f f'.(fn_code) ->
  match_stacks_inside F m m' lctx stk stk' f' (match ctx with nbase ctx => nbase ctx' | ncons ctx1 ctx2 => ncons ctx' ctx2 end) sp' rs'.
Proof.
  intros. inv H.
  (* base *) simpl in *.
  eapply match_stacks_inside_base; eauto. congruence.
  rewrite H1. rewrite DSTK. apply align_unchanged. apply min_alignment_pos. apply Z.divide_0_r.
  (* inlined *) simpl in *.
  assert (dstk ctx0 <= dstk ctx'). rewrite H1. apply align_le. apply min_alignment_pos.
  eapply match_stacks_inside_inlined; eauto.
  red; intros. destruct (zlt ofs (dstk ctx0)). apply PAD; omega. apply H3. inv H4. xomega.
  congruence.
  unfold context_below in *. xomega.
  unfold context_stack_call in *. omega.
Qed.

(** ** Relating states *)

Definition predict_steps (i1 i2: option instruction) :=
  match i1, i2 with
  | None, _ => 0%nat
  | _, None => 0%nat
  | Some i1, Some i2 => match i1, i2 with
                       | Inop _, Inop _ => 1%nat
                       | Iop _ _ _ _, Iop _ _ _ _ => 1%nat
                       | Iload _ _ _ _ _, Iload _ _ _ _ _ => 1%nat
                       | Istore _ _ _ _ _, Istore _ _ _ _ _ => 1%nat
                       | Icall _ _ _ _ _, Icall _ _ _ _ _ => 1%nat
                       | Icall _ _ _ _ _, Inop _ => 0%nat
                       | Itailcall _ _ _, Itailcall _ _ _ => 1%nat
                       | Itailcall _ _ _, Icall _ _ _ _ _ => 1%nat
                       | Itailcall _ _ _, Inop _ => 0%nat
                       | Ibuiltin _ _ _ _, Ibuiltin _ _ _ _ => 1%nat
                       | Icond _ _ _ _, Icond _ _ _ _ => 1%nat
                       | Ijumptable _ _, Ijumptable _ _ => 1%nat
                       | Ireturn _, Ireturn _ => 1%nat
                       | Ireturn _, Iop _ _ _ _ => 0%nat
                       | Ireturn _, Inop _ => 0%nat
                       | _, _ => 42%nat
                       end
  end.

Fixpoint nmap {A B: Type} (f: A -> B) (l: nlist A): nlist B :=
  match l with
  | nbase a => nbase (f a)
  | ncons a l => ncons (f a) (nmap f l)
  end.

Definition dstkmstkof (c: context) := (dstk c, mstk c).

Inductive match_states: list (bool * nlist (Z * Z)) -> meminj -> RTL.state -> RTL.state -> nat -> Prop :=
  | match_regular_states: forall stk f sp pc rs m stk' f' sp' rs' m' F fenv ctx nstep lctx b
        (MS: match_stacks_inside F m m' lctx stk stk' f' ctx sp' rs')
        (COMPAT: fenv_compat prog fenv)
        (FB: tr_funbody fenv f'.(fn_stacksize) (nfirst ctx) f f'.(fn_code))
        (AG: agree_regs F (nfirst ctx) rs rs')
        (SP: F sp = Some(sp', (nfirst ctx).(dstk)))
        (MINJ: Mem.inject F m m')
        (VB: Mem.valid_block m' sp')
        (PRIV: range_private F m m' sp' ((nfirst ctx).(dstk) + (nfirst ctx).(mstk)) f'.(fn_stacksize))
        (SSZ1: 0 <= f'.(fn_stacksize) < Ptrofs.max_unsigned)
        (SSZ2: forall ofs, Mem.perm m' sp' ofs Max Nonempty -> 0 <= ofs <= f'.(fn_stacksize))
        (NSTEP: predict_steps (f.(fn_code)!pc) (f'.(fn_code)!(spc (nfirst ctx) pc)) = nstep),
      match_states (map (fun bc => (fst bc, nmap dstkmstkof (snd bc))) ((b, ctx)::lctx)) F (State stk f (Vptr sp Ptrofs.zero) pc rs m)
                     (State stk' f' (Vptr sp' Ptrofs.zero) (spc (nfirst ctx) pc) rs' m') nstep
  | match_call_states: forall stk fd args m stk' fd' args' m' cunit F lctx
        (MS: match_stacks F m m' lctx stk stk' (Mem.nextblock m'))
        (LINK: linkorder cunit prog)
        (FD: transf_fundef cunit fd = OK fd')
        (VINJ: Val.inject_list F args args')
        (MINJ: Mem.inject F m m'),
      match_states (map (fun bc => (fst bc, nmap dstkmstkof (snd bc))) lctx) F (Callstate stk fd args m)
                     (Callstate stk' fd' args' m') 1%nat
  | match_call_regular_states: forall stk f vargs m stk' f' sp' rs' m' F fenv ctx ctx' ctx'' pc' pc1' rargs lctx b
        (Hctx'': nfirst ctx'' = ctx)
        (MS: match_stacks_inside F m m' lctx stk stk' f' ctx'' sp' rs')
        (COMPAT: fenv_compat prog fenv)
        (FB: tr_funbody fenv f'.(fn_stacksize) ctx f f'.(fn_code))
        (BELOW: context_below ctx' ctx)
        (NOP: f'.(fn_code)!pc' = Some(Inop pc1'))
        (MOVES: tr_moves f'.(fn_code) pc1' (sregs ctx' rargs) (sregs ctx f.(fn_params)) (spc ctx f.(fn_entrypoint)))
        (VINJ: list_forall2 (val_reg_charact F ctx' rs') vargs rargs)
        (MINJ: Mem.inject F m m')
        (VB: Mem.valid_block m' sp')
        (PRIV: range_private F m m' sp' ctx.(dstk) f'.(fn_stacksize))
        (SSZ1: 0 <= f'.(fn_stacksize) < Ptrofs.max_unsigned)
        (SSZ2: forall ofs, Mem.perm m' sp' ofs Max Nonempty -> 0 <= ofs <= f'.(fn_stacksize)),
      match_states (map (fun bc => (fst bc, nmap dstkmstkof (snd bc))) ((b, ctx'')::lctx)) F (Callstate stk (Internal f) vargs m)
                     (State stk' f' (Vptr sp' Ptrofs.zero) pc' rs' m') (S (min (length f.(fn_params)) (length rargs)))
  | match_return_states: forall stk v m stk' v' m' F lctx
        (MS: match_stacks F m m' lctx stk stk' (Mem.nextblock m'))
        (VINJ: Val.inject F v v')
        (MINJ: Mem.inject F m m'),
      match_states (map (fun bc => (fst bc, nmap dstkmstkof (snd bc))) lctx) F (Returnstate stk v m)
                     (Returnstate stk' v' m') 1%nat
  | match_return_regular_states: forall stk v m stk' f' sp' rs' m' F ctx ctx' pc' or rinfo lctx b
        (MS: match_stacks_inside F m m' lctx stk stk' f' (ncons ctx ctx') sp' rs')
        (RET: ctx.(retinfo) = Some rinfo)
        (AT: f'.(fn_code)!pc' = Some(inline_return ctx or rinfo))
        (VINJ: match or with None => v = Vundef | Some r => Val.inject F v rs'#(sreg ctx r) end)
        (MINJ: Mem.inject F m m')
        (VB: Mem.valid_block m' sp')
        (PRIV: range_private F m m' sp' ctx.(dstk) f'.(fn_stacksize))
        (SSZ1: 0 <= f'.(fn_stacksize) < Ptrofs.max_unsigned)
        (SSZ2: forall ofs, Mem.perm m' sp' ofs Max Nonempty -> 0 <= ofs <= f'.(fn_stacksize)),
      match_states (map (fun bc => (fst bc, nmap dstkmstkof (snd bc))) ((b, (ncons ctx ctx'))::lctx)) F (Returnstate stk v m)
                     (State stk' f' (Vptr sp' Ptrofs.zero) pc' rs' m') 1%nat.

(** ** Forward simulation *)

Definition measure (S: RTL.state) : nat :=
  match S with
  | State _ _ _ _ _ _ => 1%nat
  | Callstate _ _ _ _ => 0%nat
  | Returnstate _ _ _ => 0%nat
  end.

Lemma tr_funbody_inv:
  forall fenv sz cts f c pc i,
  tr_funbody fenv sz cts f c -> f.(fn_code)!pc = Some i -> tr_instr fenv sz cts pc i c.
Proof.
  intros. inv H. eauto.
Qed.

Definition meminj_transf (S: RTL.state) (S': RTL.state) (dstkmstk: list (bool * nlist (Z * Z))) (F: meminj): meminj :=
    match S, S' with
    | Callstate _ (Internal f) _ m, Callstate _ (Internal f') _ m' => Mem.alloc_parallel_inject_fun F (Mem.nextblock m') (Mem.nextblock m) 0 (fn_stacksize f')
    | Callstate _ (Internal f) _ m, State _ _ (Vptr sp' _) _ _ _ =>
      match dstkmstk with
      | dstkmstk::_ =>
        Mem.alloc_left_mapped_inject_fun F (Mem.nextblock m) sp' (fst (nfirst (snd dstkmstk)))
      | nil => F
      end                                      
    | _, _ => F
  end.

Definition ct_mem_leak_fun (j: meminj) (ml: memleak): memleak :=
  match ml with
  | MemLeak n v => match v with
                  | Vptr b ofs => match j b with
                                 | Some (b', delta) => MemLeak n (Vptr b' (Ptrofs.add ofs (Ptrofs.repr delta)))
                                 | None => ml
                                 end
                  | _ => ml
                  end
  end.

Definition ctx_transf (S: RTL.state) (S': RTL.state) (dstkmstk: list (bool * nlist (Z * Z))) (F: meminj) (t: trace): list (bool * nlist (Z * Z)) * trace :=
  match S, S' with
  | State _ f _ pc rs _, State _ f' _ pc' _ _ =>
    match f.(fn_code)!pc, f'.(fn_code)!pc' with
    | Some (Icall _ _ _ _ _), Some (Icall _ _ _ _ _) =>
      match dstkmstk with
      | (b, x)::x1 => ((false, x)::x1, t)
      | _ => (dstkmstk, t)
      end
    | Some (Icall _ ros _ _ _), Some (Inop _) =>
      match t with
      | Event_leak (LeakCall b) :: nil => 
        match Genv.find_funct_ptr ge b with
        | Some (Internal f) =>
          match dstkmstk with
          | (b, dstkmstk)::dstkmstk' => ((b, (ncons (align (fst (nfirst dstkmstk) + snd (nfirst dstkmstk)) (min_alignment (fn_stacksize f)), Z.max (fn_stacksize f) 0) dstkmstk))::dstkmstk', E0)
          | _ => (dstkmstk, t)
          end
        | _ => (dstkmstk, t)
        end
      | _ => (dstkmstk, t)
      end
    | Some (Itailcall _ _ _), Some (Itailcall _ _ _) => match dstkmstk with
                                                       | _::l2 => (l2, t)
                                                       | _ => (dstkmstk, t)
                                                       end
    | Some (Itailcall _ _ _), Some (Icall _ _ _ _ _) =>
      match dstkmstk with
      | (b, x)::x1 => ((true, x)::x1, t)
      | _ => (dstkmstk, t)
      end
    | Some (Itailcall _ ros _), Some (Inop _) =>
      match t with
      | Event_leak (LeakCall b) :: nil => 
        match Genv.find_funct_ptr ge b with
        | Some (Internal f) =>
          match dstkmstk with
          | dstkmstk::dstkmstk' =>
            match dstkmstk with
            | (b, nbase dstkmstk) => ((b, (nbase (align (fst dstkmstk) (min_alignment (fn_stacksize f)), Z.max (fn_stacksize f) 0)))::dstkmstk', E0)
            | (b, ncons dstkmstk dstkmstk1) => ((b, (ncons (align (fst dstkmstk) (min_alignment (fn_stacksize f)), Z.max (fn_stacksize f) 0) dstkmstk1))::dstkmstk', E0)
            end
          | _ => (dstkmstk, t)
          end
        | _ => (dstkmstk, t)
        end
      | _ => (dstkmstk, t)
      end
    | Some (Ireturn _), Some (Ireturn _) =>
      match dstkmstk with
      | _::dstkmstk => (dstkmstk, t)
      | _ => (dstkmstk, t)
      end
    | Some (Iload _ _ _ _ _), Some (Iload _ _ _ _ _) => (dstkmstk, (List.map (fun e => match e with Event_leak (LeakMemAccess l1) => Event_leak (LeakMemAccess (List.map (ct_mem_leak_fun F) l1)) | _ => e end) t))
    | Some (Istore _ _ _ _ _), Some (Istore _ _ _ _ _) => (dstkmstk, (List.map (fun e => match e with Event_leak (LeakMemAccess l1) => Event_leak (LeakMemAccess (List.map (ct_mem_leak_fun F) l1)) | _ => e end) t))
    | _, _ => (dstkmstk, t)
    end
  | Callstate _ (Internal f) _ _, Callstate _ _ _ _ => ((false, nbase (0, Z.max (fn_stacksize f) 0))::dstkmstk, t)
  | Returnstate _ _ _, State _ _ _ _ _ _ =>
    match dstkmstk with
    | (b, ncons _ x1)::x2 => ((b, x1)::x2, t)
    | _ => (dstkmstk, t)
    end
  | Returnstate _ _ _, Returnstate _ _ _ =>
    match dstkmstk with
    | (true, ncons _ x1)::x2 => ((true, x1)::x2, t)
    | _ => (dstkmstk, t)
    end
  | _, _ => (dstkmstk, t)
  end.

Definition leak_context_transformer (s1 s2: RTL.state) (ltransf: meminj * list (bool * nlist (Z * Z))) (t: trace): ((meminj * list (bool * nlist (Z * Z))) * trace) :=
  let (F, ctx) := ltransf in
  let F' := meminj_transf s1 s2 ctx F in
  let (ctx', t') := ctx_transf s1 s2 ctx F t in
  ((F', ctx'), t').

Lemma helper_lemma:
  forall ctx F S1 t S2 S1' nstep,
    t = snd (leak_context_transformer S1 S1' (F, ctx) t) ->
    ((exists S2', exists nstep', starN step tge nstep S1' t S2' /\ match_states (fst (ctx_transf S1 S1' ctx F t)) (meminj_transf S1 S1' ctx F) S2 S2' nstep' /\ (nstep > 0)%nat)
     \/ (nstep = 0)%nat /\ (measure S2 < measure S1 /\ t = E0 /\ (exists nstep', match_states (fst (ctx_transf S1 S1' ctx F t)) (meminj_transf S1 S1' ctx F) S2 S1' nstep'))%nat) ->
    (exists S2' t' nstep', starN step tge nstep S1' t' S2' /\ match_states (fst (ctx_transf S1 S1' ctx F t)) (meminj_transf S1 S1' ctx F) S2 S2' nstep' /\ (t' = snd (leak_context_transformer S1 S1' (F, ctx) t)) /\ (nstep > 0)%nat)
    \/ (nstep = 0)%nat /\ (measure S2 < measure S1 /\ leak_erase t = E0 /\ (exists nstep', match_states (fst (ctx_transf S1 S1' ctx F t)) (meminj_transf S1 S1' ctx F) S2 S1' nstep') /\ snd (leak_context_transformer S1 S1' (F, ctx) t) = E0)%nat.
Proof.
  intros. destruct H0 as [[S2' [nstep' [A [B C]]]] | [A [B [C D]]]].
  - left; eexists; eexists; eexists; repeat split; eauto.
    rewrite <- H; auto.
  - right; repeat split; eauto.
    + rewrite C; reflexivity.
    + rewrite C. simpl. destruct S1; destruct S1'; simpl; auto.
      * case_eq ((fn_code f) ! pc); intros; simpl; auto.
        destruct i; simpl; auto; destruct ((fn_code f0) ! pc0); simpl; auto; destruct i; simpl; auto.
        destruct ctx; simpl; auto. destruct p; simpl; auto.
        destruct ctx; simpl; auto. destruct p; simpl; auto.
        destruct ctx; simpl; auto. destruct ctx; simpl; auto.
      * destruct f; simpl; auto.
      * destruct f; simpl; auto.
      * destruct f; simpl; auto.
      * destruct ctx; simpl; auto. destruct p; simpl; auto.
        destruct n; simpl; auto.
      * destruct ctx; simpl; auto. destruct p; simpl; auto.
        destruct n; simpl; auto; destruct b; simpl; auto.
Qed.

Theorem step_simulation:
  forall ctx F S1 t S2,
  step ge S1 t S2 ->
  forall S1' nstep (MS: match_states ctx F S1 S1' nstep),
    (exists S2' t' nstep', starN step tge nstep S1' t' S2' /\ match_states (fst (ctx_transf S1 S1' ctx F t)) (meminj_transf S1 S1' ctx F) S2 S2' nstep' /\ (t' = snd (leak_context_transformer S1 S1' (F, ctx) t)) /\ (nstep > 0)%nat)
    \/ (nstep = 0)%nat /\ (measure S2 < measure S1 /\ leak_erase t = E0 /\ (exists nstep', match_states (fst (ctx_transf S1 S1' ctx F t)) (meminj_transf S1 S1' ctx F) S2 S1' nstep') /\ snd (leak_context_transformer S1 S1' (F, ctx) t) = E0)%nat.
Proof.
  induction 1; intros; inv MS;
  match goal with
  | _: (fn_code _) ! _ = Some (Icall _ _ _ _ _) |- _ => idtac
  | _: (fn_code _) ! _ = Some (Itailcall _ _ _) |- _ => idtac
  | _: (fn_code _) ! _ = Some (Iload _ _ _ _ _) |- _ => idtac
  | _: (fn_code _) ! _ = Some (Istore _ _ _ _ _) |- _ => idtac
  | _ => apply helper_lemma; try (simpl; rewrite H; simpl; auto; fail); try (simpl; auto; fail)
  end.
 
- (* nop *)
  exploit tr_funbody_inv; eauto. intros TR; inv TR.
  rewrite H3. rewrite H. simpl.
  left; econstructor; econstructor; split.
  eapply starN_one. eapply exec_Inop; eauto.
  split. rewrite H. econstructor; eauto. omega.

- (* op *) rename ctx0 into ctx.
  exploit tr_funbody_inv; eauto. intros TR; inv TR.
  exploit eval_operation_inject.
    eapply match_stacks_inside_globals; eauto.
    eexact SP.
    instantiate (2 := rs##args). instantiate (1 := rs'##(sregs (nfirst ctx) args)). eapply agree_val_regs; eauto.
    eexact MINJ. eauto.
  fold (sop (nfirst ctx) op). intros [v' [A B]].
  rewrite H9; rewrite H; simpl.
  left; econstructor; econstructor; split.
  eapply starN_one. eapply exec_Iop; eauto. erewrite eval_operation_preserved; eauto.
  exact symbols_preserved. split; auto.
  rewrite H. econstructor; eauto.
  apply match_stacks_inside_set_reg; auto.
  apply agree_set_reg; auto.

- (* load *) rename ctx0 into ctx.
  exploit tr_funbody_inv; eauto. intros TR; inv TR.
  exploit eval_addressing_inject.
    eapply match_stacks_inside_globals; eauto.
    eexact SP.
    instantiate (2 := rs##args). instantiate (1 := rs'##(sregs (nfirst ctx) args)). eapply agree_val_regs; eauto.
    eauto.
  fold (saddr (nfirst ctx) addr). intros [a' [P Q]].
  exploit Mem.loadv_inject; eauto. intros [v' [U V]].
  assert (eval_addressing tge (Vptr sp' Ptrofs.zero) (saddr (nfirst ctx) addr) rs' ## (sregs (nfirst ctx) args) = Some a').
  rewrite <- P. apply eval_addressing_preserved. exact symbols_preserved.
  rewrite H11. rewrite H. simpl.
  left; econstructor; econstructor; econstructor; split.
  eapply starN_one. 
   eapply exec_Iload; eauto.
  rewrite H. split; auto. rewrite H11. simpl.
  econstructor; eauto.
  apply match_stacks_inside_set_reg; auto.
  apply agree_set_reg; auto.
  rewrite H11. simpl. repeat (f_equal). unfold LeakMemAddress. repeat f_equal.
  generalize (Fu.mem_loadvI H1); intro X; destruct a; try elim X.
  inv Q. rewrite H5. auto.

- (* store *) rename ctx0 into ctx.
  exploit tr_funbody_inv; eauto. intros TR; inv TR.
  exploit eval_addressing_inject.
    eapply match_stacks_inside_globals; eauto.
    eexact SP.
    instantiate (2 := rs##args). instantiate (1 := rs'##(sregs (nfirst ctx) args)). eapply agree_val_regs; eauto.
    eauto.
  fold saddr. intros [a' [P Q]].
  exploit Mem.storev_mapped_inject; eauto. eapply agree_val_reg; eauto.
  intros [m1' [U V]].
  assert (eval_addressing tge (Vptr sp' Ptrofs.zero) (saddr (nfirst ctx) addr) rs' ## (sregs (nfirst ctx) args) = Some a').
    rewrite <- P. apply eval_addressing_preserved. exact symbols_preserved.
  rewrite H10; rewrite H; simpl.
  left; econstructor; econstructor; econstructor; split.
  eapply starN_one. eapply exec_Istore; eauto.
  destruct a; simpl in H1; try discriminate.
  destruct a'; simpl in U; try discriminate.
  rewrite H. split; auto. rewrite H10. simpl. econstructor; eauto.
  eapply match_stacks_inside_store; eauto.
  eapply Mem.store_valid_block_1; eauto.
  eapply range_private_invariant; eauto.
  intros; split; auto. eapply Mem.perm_store_2; eauto.
  intros; eapply Mem.perm_store_1; eauto.
  intros. eapply SSZ2. eapply Mem.perm_store_2; eauto.
  rewrite H10. simpl. repeat (f_equal). unfold LeakMemAddress. repeat f_equal.
  inv Q. rewrite H6. auto.

- (* call *) rename ctx0 into ctx.
  exploit match_stacks_inside_globalenvs; eauto. intros [bound G].
  exploit find_function_agree; eauto. intros (cu & fd' & A & B & C).
  exploit tr_funbody_inv; eauto. intros TR; inv TR.
+ (* not inlined *)
  apply helper_lemma. repeat econstructor; eauto.
  simpl. rewrite H. rewrite H10. simpl. auto.
  left; econstructor; econstructor; split.
  rewrite H, H10. simpl.
  eapply starN_one. eapply exec_Icall; eauto.
  eapply sig_function_translated; eauto.
  destruct ros; simpl; auto.
  assert (EQ: rs'#(sreg (nfirst ctx) r) = rs#r).
  { simpl in H0. exploit Genv.find_funct_inv; eauto. intros [bX EQ].
    assert (X: Val.inject F rs#r rs'#(sreg (nfirst ctx) r)). eapply agree_val_reg; eauto.
    rewrite EQ in X; inv X.
    inv G. rewrite DOMAIN in H4. inv H4. auto.
    apply FUNCTIONS with fd.
    rewrite EQ in H0. rewrite Genv.find_funct_find_funct_ptr in H0. auto. }
  congruence.
  unfold Fu.block_of_symbol; rewrite symbols_preserved; reflexivity.
  split; auto. simpl; rewrite H, H10; simpl. replace (((false, nmap dstkmstkof ctx) :: map (fun bc : bool * nlist context => (fst bc, nmap dstkmstkof (snd bc))) lctx)) with (map (fun bc : bool * nlist context => (fst bc, nmap dstkmstkof (snd bc))) ((false, ctx)::lctx)) by reflexivity. econstructor; eauto.
  eapply match_stacks_cons; eauto.
  eapply agree_val_regs; eauto. rewrite H, H10; auto.
+ (* inlined *)
  assert (EQ: fd = Internal f0) by (eapply find_inlined_function; eauto).
  subst fd. 
  rewrite H8; rewrite H; simpl.
  right; split. reflexivity. split. simpl; omega. split. auto.
  split; auto. econstructor. simpl; rewrite H, H8.
  simpl in H0. unfold Fu.block_of_symbol. destruct (Genv.find_symbol ge id) eqn:XX; try congruence.
  rewrite H0. simpl.
  replace ((b, ncons (align (fst (nfirst (nmap dstkmstkof ctx)) + snd (nfirst (nmap dstkmstkof ctx))) (min_alignment (fn_stacksize f0)), Z.max (fn_stacksize f0) 0) (nmap dstkmstkof ctx)) :: map (fun bc : bool * nlist context => (fst bc, nmap dstkmstkof (snd bc))) lctx) with (map (fun bc : bool * nlist context => (fst bc, nmap dstkmstkof (snd bc))) ((b, ncons ctx' ctx)::lctx)).
  econstructor; eauto.
  eapply match_stacks_inside_inlined; eauto.
  red; intros. apply PRIV. inv H13. destruct H16. xomega.
  apply agree_val_regs_gen; auto.
  red; intros; apply PRIV. destruct H16. simpl in *. omega.
  simpl. destruct Heqctx' as [x1 [x2 XA]]. f_equal.
  f_equal. f_equal. inv XA; unfold callcontext; simpl; auto. unfold dstkmstkof at 1; simpl.
  f_equal. f_equal. f_equal; destruct ctx; simpl; auto.
  rewrite H, H8; simpl. simpl in H0. unfold Fu.block_of_symbol. destruct (Genv.find_symbol ge id) eqn:XX; try congruence.
  rewrite H0. simpl. auto.

- (* tailcall *) rename ctx0 into ctx.
  exploit match_stacks_inside_globalenvs; eauto. intros [bound G].
  exploit find_function_agree; eauto. intros (cu & fd' & A & B & C).
  assert (PRIV': range_private F m' m'0 sp' (dstk (nfirst ctx)) f'.(fn_stacksize)).
  { eapply range_private_free_left; eauto. inv FB. rewrite <- H4. auto. }
  exploit tr_funbody_inv; eauto. intros TR; inv TR.
+ (* within the original function *)
  apply helper_lemma. simpl; rewrite H; simpl. rewrite H8. simpl. auto.
  inv MS0; simpl in *; try congruence.
  assert (X: { m1' | Mem.free m'0 sp' 0 (fn_stacksize f') = Some m1'}).
    apply Mem.range_perm_free. red; intros.
    destruct (zlt ofs f.(fn_stacksize)).
    replace ofs with (ofs + dstk ctx0) by omega. eapply Mem.perm_inject; eauto.
    eapply Mem.free_range_perm; eauto. omega.
    inv FB. eapply range_private_perms; eauto. simpl. xomega.
  destruct X as [m1' FREE].
  left; econstructor; econstructor; split.
  rewrite H, H8; simpl.
  eapply starN_one. eapply exec_Itailcall; eauto.
  eapply sig_function_translated; eauto.
  destruct ros; simpl; auto.
  assert (EQ: rs'#(sreg ctx0 r) = rs#r).
  { simpl in H0. exploit Genv.find_funct_inv; eauto. intros [bX EQ].
    assert (X: Val.inject F rs#r rs'#(sreg ctx0 r)). eapply agree_val_reg; eauto.
    rewrite EQ in X; inv X.
    inv G. rewrite DOMAIN in H5. inv H5. auto.
    apply FUNCTIONS with fd.
    rewrite EQ in H0. rewrite Genv.find_funct_find_funct_ptr in H0. auto. }
  congruence.
  unfold Fu.block_of_symbol; rewrite symbols_preserved; reflexivity.
  split; auto.
  rewrite H, H8; simpl. econstructor; eauto.
  eapply match_stacks_bound with (bound := sp').
  eapply match_stacks_invariant; eauto.
    intros. eapply Mem.perm_free_3; eauto.
    intros. eapply Mem.perm_free_1; eauto.
    intros. eapply Mem.perm_free_3; eauto.
  erewrite Mem.nextblock_free; eauto. red in VB; xomega.
  eapply agree_val_regs; eauto.
  eapply Mem.free_right_inject; eauto. eapply Mem.free_left_inject; eauto.
  (* show that no valid location points into the stack block being freed *)
  intros. rewrite DSTK in PRIV'. exploit (PRIV' (ofs + delta)). omega. intros [P Q].
  eelim Q; eauto. replace (ofs + delta - delta) with ofs by omega.
  apply Mem.perm_max with k. apply Mem.perm_implies with p; auto with mem.
  rewrite H, H8; simpl; auto.
+ (* turned into a call *)
  apply helper_lemma. simpl; rewrite H, H8; simpl. auto.
  rewrite H8; rewrite H; simpl.
  left; econstructor; econstructor; split.
  eapply starN_one. eapply exec_Icall; eauto.
  eapply sig_function_translated; eauto.
  destruct ros; simpl; auto.
  assert (EQ: rs'#(sreg (nfirst ctx) r) = rs#r).
  { simpl in H0. exploit Genv.find_funct_inv; eauto. intros [bX EQ].
    assert (X: Val.inject F rs#r rs'#(sreg (nfirst ctx) r)). eapply agree_val_reg; eauto.
    rewrite EQ in X; inv X.
    inv G. rewrite DOMAIN in H5. inv H5. auto.
    apply FUNCTIONS with fd.
    rewrite EQ in H0. rewrite Genv.find_funct_find_funct_ptr in H0. auto. }
  congruence.
  unfold Fu.block_of_symbol; rewrite symbols_preserved; reflexivity.
  split; auto. rewrite H, H8.
  replace ((true, nmap dstkmstkof ctx) :: map (fun bc : bool * nlist context => (fst bc, nmap dstkmstkof (snd bc))) lctx) with (map (fun bc : bool * nlist context => (fst bc, nmap dstkmstkof (snd bc))) ((true, ctx)::lctx)) by reflexivity.
  econstructor; eauto.
  eapply match_stacks_untailcall; eauto.
  eapply match_stacks_inside_invariant; eauto.
    intros. eapply Mem.perm_free_3; eauto.
  eapply agree_val_regs; eauto.
  eapply Mem.free_left_inject; eauto.
+ (* inlined *)
  assert (EQ: fd = Internal f0) by (eapply find_inlined_function; eauto).
  subst fd.
  rewrite H6; rewrite H; simpl.
  right; split. reflexivity. split. simpl; omega. split. auto.
  split. econstructor. simpl; rewrite H, H6. simpl in H0.
  unfold Fu.block_of_symbol. destruct (Genv.find_symbol ge id); try congruence. rewrite H0; simpl; auto.
  replace (fst (match nmap dstkmstkof ctx with
    | nbase dstkmstk =>
        ((b, nbase (align (fst dstkmstk) (min_alignment (fn_stacksize f0)), Z.max (fn_stacksize f0) 0))
        :: map (fun bc : bool * nlist context => (fst bc, nmap dstkmstkof (snd bc))) lctx, E0)
    | ncons dstkmstk dstkmstk1 =>
        ((b, ncons (align (fst dstkmstk) (min_alignment (fn_stacksize f0)), Z.max (fn_stacksize f0) 0) dstkmstk1)
        :: map (fun bc : bool * nlist context => (fst bc, nmap dstkmstkof (snd bc))) lctx, E0)
    end)) with (map (fun bc : bool * nlist context => (fst bc, nmap dstkmstkof (snd bc))) ((b, match ctx with nbase ctx => nbase ctx' | ncons ctx ctx2 => ncons ctx' ctx2 end)::lctx)). simpl.
  econstructor; eauto.
  eapply match_stacks_inside_inlined_tailcall; eauto.
  eapply match_stacks_inside_invariant; eauto.
    intros. eapply Mem.perm_free_3; eauto.
  destruct ctx; simpl; eauto.
  destruct ctx; simpl; eauto.
  destruct ctx; simpl; eauto.
  apply agree_val_regs_gen; auto.
  eapply Mem.free_left_inject; eauto.
  red; intros; apply PRIV'.
    assert (dstk (nfirst ctx) <= dstk ctx'). red in H14; rewrite H14. apply align_le. apply min_alignment_pos.
    destruct ctx; simpl in *; omega.
  destruct ctx; simpl; auto; destruct Heqctx' as [x1 [x2 XA]]; inv XA; simpl; auto.
  simpl; rewrite H, H6. simpl in H0.
  unfold Fu.block_of_symbol. destruct (Genv.find_symbol ge id); try congruence. rewrite H0; simpl; auto.
  destruct (nmap dstkmstkof ctx); simpl; auto.

- (* builtin *)
  exploit tr_funbody_inv; eauto. intros TR; inv TR.
  exploit match_stacks_inside_globalenvs; eauto. intros [bound MG].
  exploit tr_builtin_args; eauto. intros (vargs' & P & Q).
  exploit external_call_mem_inject; eauto.
    eapply match_stacks_inside_globals; eauto.
    intros [v1 [m1' [A [B [C [D E]]]]]].
  rewrite H10; rewrite H; simpl.
  left; econstructor; econstructor; split.
  eapply starN_one. eapply exec_Ibuiltin; eauto.
    eapply external_call_symbols_preserved; eauto. apply senv_preserved.
  split; auto. rewrite H. econstructor.
    eapply match_stacks_inside_set_res.
    eapply match_stacks_inside_extcall with (F1 := F) (F2 := F) (m1 := m) (m1' := m'0); eauto.
    intros; eapply external_call_max_perm; eauto.    
    intros; eapply external_call_max_perm; eauto.
    intro; congruence.
  eauto. auto.
  destruct res; simpl; [apply agree_set_reg;auto|idtac|idtac]; eapply agree_regs_incr; eauto.
  auto. auto.
  eapply external_call_valid_block; eauto.
  eapply range_private_extcall; eauto.
  intros; eapply external_call_max_perm; eauto.
  intro; congruence.
  auto.
  intros. apply SSZ2. eapply external_call_max_perm; eauto. eauto.

- (* cond *) rename ctx0 into ctx.
  exploit tr_funbody_inv; eauto. intros TR; inv TR.
  assert (eval_condition cond rs'##(sregs (nfirst ctx) args) m' = Some b).
    eapply eval_condition_inject; eauto. eapply agree_val_regs; eauto.
  rewrite H8; rewrite H; simpl.
  left; econstructor; econstructor; split.
  eapply starN_one. eapply exec_Icond; eauto.
  split; auto. instantiate (1 := if b then predict_steps (fn_code f) ! ifso (fn_code f') ! (spc (nfirst ctx) ifso) else predict_steps (fn_code f) ! ifnot (fn_code f') ! (spc (nfirst ctx) ifnot)).
  destruct b; rewrite H; econstructor; eauto.


- (* jumptable *) rename ctx0 into ctx.
  exploit tr_funbody_inv; eauto. intros TR; inv TR.
  assert (Val.inject F rs#arg rs'#(sreg (nfirst ctx) arg)). eapply agree_val_reg; eauto.
  rewrite H0 in H2; inv H2.
  rewrite H7; rewrite H; simpl.
  left; econstructor; econstructor; split.
  eapply starN_one. eapply exec_Ijumptable; eauto.
  rewrite list_nth_z_map. rewrite H1. simpl; reflexivity.
  split; auto. rewrite H. econstructor; eauto.

- simpl. rewrite H. destruct ((fn_code f') ! (spc (nfirst ctx0) pc)); simpl; auto.
  destruct i; simpl; auto.

- (* return *) rename ctx0 into ctx.
  exploit tr_funbody_inv; eauto. intros TR; inv TR.
+ (* not inlined *)
  inv MS0; simpl in *; try congruence.
  assert (X: { m1' | Mem.free m'0 sp' 0 (fn_stacksize f') = Some m1'}).
    apply Mem.range_perm_free. red; intros.
    destruct (zlt ofs f.(fn_stacksize)).
    replace ofs with (ofs + dstk ctx0) by omega. eapply Mem.perm_inject; eauto.
    eapply Mem.free_range_perm; eauto. omega.
    inv FB. eapply range_private_perms; eauto.
    generalize (Zmax_spec (fn_stacksize f) 0). destruct (zlt 0 (fn_stacksize f)); omega.
  destruct X as [m1' FREE].
  rewrite H2; rewrite H; simpl.
  left; econstructor; econstructor; split.
  eapply starN_one. eapply exec_Ireturn; eauto.
  split; auto. econstructor; eauto.
  eapply match_stacks_bound with (bound := sp').
  eapply match_stacks_invariant; eauto.
    intros. eapply Mem.perm_free_3; eauto.
    intros. eapply Mem.perm_free_1; eauto.
    intros. eapply Mem.perm_free_3; eauto.
  erewrite Mem.nextblock_free; eauto. red in VB; xomega.
  destruct or; simpl. apply agree_val_reg; auto. auto.
  eapply Mem.free_right_inject; eauto. eapply Mem.free_left_inject; eauto.
  (* show that no valid location points into the stack block being freed *)
  intros. inversion FB; subst.
  assert (PRIV': range_private F m' m'0 sp' (dstk ctx0) f'.(fn_stacksize)).
    rewrite H8 in PRIV. eapply range_private_free_left; eauto.
  rewrite DSTK in PRIV'. exploit (PRIV' (ofs + delta)). omega. intros [A B].
  eelim B; eauto. replace (ofs + delta - delta) with ofs by omega.
  apply Mem.perm_max with k. apply Mem.perm_implies with p; auto with mem.

+ (* inlined *)
  rewrite H2; rewrite H; simpl.
  assert ((match inline_return (nfirst ctx) or rinfo with
           | Inop _ | Iop _ _ _ _ => 0
           | Ireturn _ => 1
           | _ => 42
           end = 0)%nat) by (destruct or; destruct rinfo; simpl; auto).
  rename H1 into X; rewrite X.
  right. split. auto. split; auto. split. auto. 
  econstructor. rewrite H, H2.
  assert (X1: match inline_return (nfirst ctx) or rinfo with
    | Ireturn _ => (map (fun bc : bool * nlist context => (fst bc, nmap dstkmstkof (snd bc))) lctx, E0)
    | _ => ((b, nmap dstkmstkof ctx) :: map (fun bc : bool * nlist context => (fst bc, nmap dstkmstkof (snd bc))) lctx, E0)
    end = ((b, nmap dstkmstkof ctx) :: map (fun bc : bool * nlist context => (fst bc, nmap dstkmstkof (snd bc))) lctx, E0)) by (destruct or; destruct rinfo; simpl; auto).
  rewrite X1. simpl. replace ((b, nmap dstkmstkof ctx) :: map (fun bc : bool * nlist context => (fst bc, nmap dstkmstkof (snd bc))) lctx) with (map (fun bc : bool * nlist context => (fst bc, nmap dstkmstkof (snd bc))) ((b, ctx)::lctx)) by reflexivity.
  assert (exists ctx1 ctx2, ctx = ncons ctx1 ctx2).
  { inv MS0; simpl in *; try congruence; eauto. }
  destruct H1 as [ctx1 [ctx2 AA]]. rewrite AA in *; simpl in *.
  econstructor; eauto.
  eapply match_stacks_inside_invariant; eauto.
    intros. eapply Mem.perm_free_3; eauto.
  destruct or; simpl. apply agree_val_reg; auto. auto.
  eapply Mem.free_left_inject; eauto.
  inv FB. rewrite H4 in PRIV. eapply range_private_free_left; eauto.

- (* internal function, not inlined *)
  assert (A: exists f', tr_function cunit f f' /\ fd' = Internal f').
  { Errors.monadInv FD. exists x. split; auto. eapply transf_function_spec; eauto. }
  destruct A as [f' [TR1 EQ]].
  assert (TR: tr_function prog f f').
  { eapply tr_function_linkorder; eauto. }
  inversion TR; subst.
  exploit Mem.alloc_parallel_inject_fun_correct. eauto. eauto. apply Z.le_refl.
    instantiate (1 := fn_stacksize f'). inv H1. xomega. 
  set (F' := Mem.alloc_parallel_inject_fun F (Mem.nextblock m'0) stk 0 (fn_stacksize f')).
  assert (XXX: F' =(Mem.alloc_parallel_inject_fun F (Mem.nextblock m'0) (Mem.nextblock m) 0 (fn_stacksize f'))).
  { unfold F'; repeat f_equal. eapply Mem.alloc_result; eauto. }
  intros [m1' [sp' [A [B [C [D E]]]]]].
  left; econstructor; econstructor; split.
  eapply starN_one. eapply exec_function_internal; eauto.
  rewrite H6. split; auto. simpl.
  replace (0, Z.max (fn_stacksize f) 0) with (dstk ctx, mstk ctx).
  replace ((false, nbase (dstk ctx, mstk ctx)) :: map (fun bc : bool * nlist context => (fst bc, nmap dstkmstkof (snd bc))) lctx) with (map (fun bc : bool * nlist context => (fst bc, nmap dstkmstkof (snd bc))) ((false, nbase ctx)::lctx)) by reflexivity.
  econstructor.
  apply match_stacks_inside_base.
  assert (SP: sp' = Mem.nextblock m'0) by (eapply Mem.alloc_result; eauto).
  rewrite <- SP in MS0. rewrite <- XXX.
  eapply match_stacks_invariant with (1 := C); eauto.
    intros. destruct (eq_block b1 stk).
    subst b1. rewrite D in H8; inv H8. eelim Plt_strict; eauto.
    rewrite E in H8; auto.
    intros. exploit Mem.perm_alloc_inv. eexact H. eauto.
    destruct (eq_block b1 stk); intros; auto.
    subst b1. rewrite D in H8; inv H8. eelim Plt_strict; eauto.
    intros. eapply Mem.perm_alloc_1; eauto.
    intros. exploit Mem.perm_alloc_inv. eexact A. eauto.
    rewrite dec_eq_false; auto.
  auto. auto. auto. eauto. auto.
  rewrite <- XXX.
  rewrite H5. apply agree_regs_init_regs. eauto. auto. inv H1; auto.
  rewrite <- XXX. simpl; congruence.
  rewrite <- XXX. auto.
  eapply Mem.valid_new_block; eauto.
  red; intros. split.
  eapply Mem.perm_alloc_2; eauto. inv H1; simpl in *; xomega.
  intros; red; intros. exploit Mem.perm_alloc_inv. eexact H. eauto.
  destruct (eq_block b stk); intros.
  subst. rewrite <- XXX in *. rewrite D in H9; inv H9. inv H1; simpl in *; xomega.
  subst. rewrite <- XXX in *. rewrite E in H9; auto. eelim Mem.fresh_block_alloc. eexact A. eapply Mem.mi_mappedblocks; eauto.
  auto.
  intros. exploit Mem.perm_alloc_inv; eauto. rewrite dec_eq_true. omega. eauto.
  rewrite H2. destruct Heqctx as [x [x0 XA]]; inv XA; simpl; auto.

- (* internal function, inlined *) 
  inversion FB; subst.
  exploit Mem.alloc_left_mapped_inject_fun_correct.
    eauto.
    eauto.
    (* sp' is valid *)
    instantiate (1 := sp'). auto.
    (* offset is representable *)
    instantiate (1 := dstk (nfirst ctx'')). generalize (Z.le_max_r (fn_stacksize f) 0). omega.
    (* size of target block is representable *)
    intros. right. exploit SSZ2; eauto with mem. inv FB; omega.
    (* we have full permissions on sp' at and above dstk ctx *)
    intros. apply Mem.perm_cur. apply Mem.perm_implies with Freeable; auto with mem.
    eapply range_private_perms; eauto. xomega.
    (* offset is aligned *)
    replace (fn_stacksize f - 0) with (fn_stacksize f) by omega.
    inv FB. apply min_alignment_sound; auto.
    (* nobody maps to (sp, dstk ctx...) *)
    intros. exploit (PRIV (ofs + delta')); eauto. xomega.
    intros [A B]. eelim B; eauto.
    replace (ofs + delta' - delta') with ofs by omega.
    apply Mem.perm_max with k. apply Mem.perm_implies with p; auto with mem.
  set (F' := Mem.alloc_left_mapped_inject_fun F stk sp' (dstk (nfirst ctx''))).
  intros [A [B [C D]]].
  exploit tr_moves_init_regs; eauto. intros [rs'' [P [Q R]]].
  left; econstructor; econstructor; split.
  econstructor. eapply exec_Inop; eauto. eexact P. traceEq.
  split; try omega.
  assert (XX: Mem.alloc_left_mapped_inject_fun F (Mem.nextblock m) sp' (fst (nfirst (nmap dstkmstkof ctx''))) = F').
  { erewrite <- Mem.alloc_result; eauto. unfold F'; f_equal. destruct ctx''; simpl; auto. } simpl. rewrite XX.
  econstructor; eauto.
  eapply match_stacks_inside_alloc_left; eauto.
  eapply match_stacks_inside_invariant; eauto. 
  simpl in *; omega.
  eauto. auto.
  apply agree_regs_incr with F; auto.
  rewrite H2. eapply range_private_alloc_left; eauto.

- (* external function *)
  exploit match_stacks_globalenvs; eauto. intros [bound MG].
  exploit external_call_mem_inject; eauto.
    eapply match_globalenvs_preserves_globals; eauto.
  intros [v1 [m1' [A [B [C [D E]]]]]].
  simpl in FD. inv FD.
  left; econstructor; econstructor; split.
  eapply starN_one. eapply exec_function_external; eauto.
    eapply external_call_symbols_preserved; eauto. apply senv_preserved.
  split; auto. econstructor.
    eapply match_stacks_bound with (Mem.nextblock m'0).
    eapply match_stacks_extcall with (F1 := F) (F2 := F) (m1 := m) (m1' := m'0); eauto.
    intros; eapply external_call_max_perm; eauto.
    intros; eapply external_call_max_perm; eauto.
    intro; congruence.
    xomega.
    eapply external_call_nextblock; eauto.
    auto. auto.

- simpl. destruct (map (fun bc : bool * nlist context => (fst bc, nmap dstkmstkof (snd bc))) lctx); simpl; auto.
  destruct p; destruct b; destruct n; simpl; auto.
- (* return fron noninlined function *)
  inv MS0.
+ (* normal case *)
  left; econstructor; econstructor; split.
  eapply starN_one. eapply exec_return.
  split; auto. simpl. econstructor; eauto.
  apply match_stacks_inside_set_reg; auto.
  apply agree_set_reg; auto.
+ (* untailcall case *)
  inv MS; simpl in *; try congruence.
  simpl in RET; rewrite RET0 in RET; inv RET.
  left; econstructor; econstructor; split.
  eapply starN_one. eapply exec_return.
  split; auto. 
  eapply match_regular_states.
  eapply match_stacks_inside_set_reg; eauto.
  eauto. auto.
  apply agree_set_reg; auto.
  auto. auto. auto.
  red; intros. destruct (zlt ofs (dstk ctx0)). apply PAD; omega. apply PRIV; omega.
  auto. auto. auto.

- (* return from inlined function *)
  inv MS0; try congruence. rewrite RET0 in RET; inv RET.
  unfold inline_return in AT.
  assert (PRIV': range_private F m m' sp' (dstk (nfirst ctx') + mstk (nfirst ctx')) f'.(fn_stacksize)).
    red; intros. destruct (zlt ofs (dstk ctx0)). apply PAD. omega. apply PRIV. omega.
  destruct or.
+ (* with a result *)
  left; econstructor; econstructor; split.
  eapply starN_one. eapply exec_Iop; eauto. simpl. reflexivity.
  split; auto.
  simpl. econstructor; eauto. apply match_stacks_inside_set_reg; auto. apply agree_set_reg; auto.
+ (* without a result *)
  left; econstructor; econstructor; split.
  eapply starN_one. eapply exec_Inop; eauto.
  split; auto. simpl. econstructor; eauto. subst vres. apply agree_set_reg_undef'; auto.
Qed.

Lemma match_globalenvs_init:
  forall m,
  Genv.init_mem prog = Some m ->
  match_globalenvs (Mem.flat_inj (Mem.nextblock m)) (Mem.nextblock m).
Proof.
  intros. constructor.
  intros. unfold Mem.flat_inj. apply pred_dec_true; auto.
  intros. unfold Mem.flat_inj in H0.
  destruct (plt b1 (Mem.nextblock m)); congruence.
  intros. eapply Genv.find_symbol_not_fresh; eauto.
  intros. eapply Genv.find_funct_ptr_not_fresh; eauto.
  intros. eapply Genv.find_var_info_not_fresh; eauto.
Qed.

Definition meminj_init :=
  match Genv.init_mem prog with
  | Some m => Mem.flat_inj (Mem.nextblock m)
  | _ => fun _ => None
  end.

Definition meminj_init_worlds w :=
  match ConstantTime.init_mem_with_world prog w with
  | Some m => Mem.flat_inj (Mem.nextblock m)
  | _ => fun _ => None
  end.

Lemma transf_initial_states_from_world:
  forall w st1, initial_state_from_world prog w st1 -> exists st2, initial_state_from_world tprog w st2 /\ match_states nil (meminj_init_worlds w) st1 st2 1%nat.
Proof.
  intros. inv H.
  exploit function_ptr_translated; eauto. intros (cu & tf & FIND & TR & LINK).
  exists (Callstate nil tf nil m0); split.
  econstructor; eauto.
    eapply ConstantTime.init_mem_match_from_world with (1 := TRANSF); eauto.
    intros. inv H. constructor; auto.
    rewrite symbols_preserved. replace (prog_main tprog) with (prog_main prog). auto.
    symmetry; eapply match_program_main; eauto.
    rewrite <- H3. eapply sig_function_translated; eauto.
  replace nil with (map (fun bc : bool * nlist context => (fst bc, nmap dstkmstkof (snd bc))) nil) by reflexivity. econstructor; eauto.
  apply match_stacks_nil with (Mem.nextblock m0).
  constructor; intros.
    unfold meminj_init_worlds, Mem.flat_inj. rewrite H0. apply pred_dec_true; auto.
    unfold meminj_init_worlds, Mem.flat_inj in H. rewrite H0 in H. destruct (plt b1 (Mem.nextblock m0)); congruence.
    eapply ConstantTime.find_symbol_not_fresh; eauto.
    eapply ConstantTime.find_funct_ptr_not_fresh; eauto.
    eapply ConstantTime.find_var_info_not_fresh; eauto.
    apply Ple_refl.
    unfold meminj_init_worlds. rewrite H0. unfold ConstantTime.init_mem_with_world in H0.
  apply Mem.neutral_inject.
  eapply Genv.alloc_globals_neutral; eauto.
  intros. exploit ConstantTime.find_symbol_not_fresh; eauto.
  apply Mem.empty_inject_neutral.
  apply Ple_refl.
Qed.

Corollary transf_initial_states:
  forall st1, initial_state prog st1 -> exists st2, initial_state tprog st2 /\ match_states nil meminj_init st1 st2 1%nat.
Proof.
  intros st1 h.
  generalize (transf_initial_states_from_world nil st1).
  rewrite ((RTL_semantics_from_world prog).(ConstantTime.initial_stateE) st1).
  intros [st2 [a b]]. exact h. clear h.
  rewrite ((RTL_semantics_from_world tprog).(ConstantTime.initial_stateE) st2) in a.
  now exists st2.
Qed.

Lemma transf_final_states:
  forall F st1 st2 r nstep lctx,
  match_states lctx F st1 st2 nstep -> final_state st1 r -> final_state st2 r.
Proof.
  intros. inv H0. inv H.
  exploit match_stacks_empty; eauto. intros [EQ1 EQ2]; subst. inv VINJ. constructor.
  exploit match_stacks_inside_empty; eauto. intros [A B]. inv B.
Qed.

Lemma ltransf_fsim_ttransf_id_if_not_leak:
  forall s1 s2 nstep lctx F,
    match_states lctx F s1 s2 nstep  ->
    forall t,
      leak_erase t = leak_erase (snd (leak_context_transformer s1 s2 (F, lctx) t)).
Proof.
  intros; inv H; simpl; auto.
  - destruct ((fn_code f) ! pc) eqn:X; simpl; auto.
    destruct i; exploit tr_funbody_inv; eauto; intros TR; inv TR;
    match goal with
    | [ H: ?X = _ |- context [ match ?X with _ => _ end ]] => rewrite H
    end; simpl; auto.
    + induction t; simpl; auto.
      destruct a0; simpl; auto; rewrite IHt; auto.
      destruct l0; simpl; auto.
    + induction t; simpl; auto.
      destruct a0; simpl; auto; rewrite IHt; auto.
      destruct l0; simpl; auto.
    + destruct t; simpl; auto.
      destruct e; simpl; auto.
      destruct l0; simpl; auto.
      destruct t; simpl; auto.
      destruct (Genv.find_funct_ptr ge b0); simpl; auto.
      destruct f1; simpl; auto.
    + destruct t; simpl; auto.
      destruct e; simpl; auto.
      destruct l0; simpl; auto.
      destruct t; simpl; auto.
      destruct (Genv.find_funct_ptr ge b0); simpl; auto.
      destruct f1; simpl; auto.
      destruct (nmap dstkmstkof ctx); simpl; auto.
    + destruct (inline_return (nfirst ctx) o rinfo); simpl; auto.
  - destruct fd; simpl; auto.
  - destruct (map (fun bc : bool * nlist context => (fst bc, nmap dstkmstkof (snd bc))) lctx0); simpl; auto.
    destruct p; simpl; auto. destruct b; simpl; auto. destruct n; simpl; auto.
Qed.

Theorem transf_program_correct_leak_transform_properties:
  leak_transform_fsim_properties (semantics prog) (semantics tprog) _ lt _ leak_context_transformer (fun i s1 s2 nstep ctx => let (F, lctx):= ctx in measure s1 = i /\ match_states lctx F s1 s2 nstep) (meminj_init, nil) 1.
Proof.
  econstructor; eauto.
  - apply lt_wf.
  - intros; exploit transf_initial_states; eauto.
    intros [st2 [A B]].
    eexists. eexists. repeat split; eauto.
  - intros. destruct ltransf as (F, lctx).
    destruct H as [A B].
    exploit transf_final_states; eauto.
  - intros. destruct ltransf as (F, lctx).
    destruct H0 as [A B].
    exploit step_simulation; eauto.
    intros [[S2' [t' [nstep' [C [D [E E']]]]]] | [C [D [E [[nstep' E'] E'']]]]].
    + eexists. eexists. eexists. eexists.
      repeat split; eauto.
      * rewrite <- E. eauto.
      * intro; omega.
      * simpl. destruct (ctx_transf s1 s2 lctx F t) eqn:X; simpl.
        split; eauto.
    + exists (measure s1'), s2, E0, nstep'.
      repeat split; eauto.
      * rewrite C; econstructor.
      * intro; subst i; auto.
      * simpl. destruct (ctx_transf s1 s2 lctx F t) eqn:X; simpl.
        split; eauto.
  - intros. destruct ltransf as (F, lctx). destruct H.
    eapply ltransf_fsim_ttransf_id_if_not_leak; eauto.
  - simpl. intros. destruct ltransf as (F, lctx). destruct H as [HA HB].
    inv HB; simpl; auto.
    + destruct ((fn_code f) ! pc) eqn:X; simpl; auto.
      destruct i; exploit tr_funbody_inv; eauto; intros TR; inv TR;
        match goal with
        | [ H: ?X = _ |- context [ match ?X with _ => _ end ]] => rewrite H
        end; simpl; auto.
      * induction t; simpl; auto.
        exploit leak_only_res_hd_is_leak_event; eauto. intro A.
        simpl in H0. rewrite A in H0. inv H0.
        rewrite H1. erewrite IHt; eauto.
        destruct a0; simpl in *; auto; try congruence.
        destruct l0; simpl; auto.
      * induction t; simpl; auto.
        exploit leak_only_res_hd_is_leak_event; eauto. intro A.
        simpl in H0. rewrite A in H0. inv H0.
        rewrite H1. erewrite IHt; eauto.
        destruct a0; simpl in *; auto; try congruence.
        destruct l0; simpl; auto.
      * destruct t; simpl; auto.
        destruct e; simpl; auto.
        destruct l0; simpl; auto.
        destruct t; simpl; auto.
        destruct (Genv.find_funct_ptr ge b0); simpl; auto.
        destruct f1; simpl; auto.
      * destruct t; simpl; auto.
        destruct e; simpl; auto.
        destruct l0; simpl; auto.
        destruct t; simpl; auto.
        destruct (Genv.find_funct_ptr ge b0); simpl; auto.
        destruct f1; simpl; auto.
        destruct (nmap dstkmstkof ctx); simpl; auto.
      * destruct (inline_return (nfirst ctx) o rinfo); simpl; auto.
    + destruct fd; simpl; auto.
    + destruct (map (fun bc : bool * nlist context => (fst bc, nmap dstkmstkof (snd bc))) lctx0); simpl; auto.
      destruct p; simpl; auto. destruct b; simpl; auto. destruct n; simpl; auto.
  - apply senv_preserved.
Qed.

Theorem transf_program_correct:
  forward_simulation (leak_erased_semantics (RTL.semantics prog)) (leak_erased_semantics (RTL.semantics tprog)).
Proof.
  econstructor. eapply leak_transform_fsim_properties_to_leak_erased_fsim_properties.
  exact transf_program_correct_leak_transform_properties.
Qed.

End INLINING.

Require Import ConstantTime.
Require Import Determinism.

Section CONSTANT_TIME_PRESERVATION.

  Variable prog tprog: RTL.program.

  Hypothesis TRANSF: transf_program prog = OK tprog.

  Definition MATCH: match_prog prog tprog := transf_program_match _ _ TRANSF.

  Definition prog_compatible: semantics_leakage_compatible (leak_only_semantics (RTL.semantics prog)) :=
    rtl_semantics_leakage_compatible prog.
  Definition tprog_compatible: semantics_leakage_compatible (leak_only_semantics (RTL.semantics tprog)) :=
    rtl_semantics_leakage_compatible tprog.

  Theorem ct_preservation: ConstantTimePreserved prog_compatible tprog_compatible.
  Proof.
    intros eq_world1 CT.
    generalize (transf_program_correct_leak_transform_properties _ _ MATCH).
    intro Hleaktransform.
    eapply leak_transform_fsim_ct_preservation; eauto.
    - eapply leak_only_sem_deterministic; eauto.
      eapply semantics_determinate.
    - eapply leak_only_sem_deterministic; eauto.
      eapply semantics_determinate.
    - eapply leak_transform_fsim_properties_to_leak_only_leak_transform_fsim_properties; eauto.
    - simpl. intros w s1 H.
      exists (measure s1).
      exploit transf_initial_states_from_world; eauto.
        exact MATCH.
      intros [?[]]; eauto. eexists; split; eauto.
      instantiate (1 := (fun w => (meminj_init_worlds prog w, nil))). simpl. auto.
    - simpl. intros. destruct lcontext as (F, lctx). destruct H as [HA HB].
      destruct H0 as [HA' HB'].
      inv H1; inv H2; inv HB; inv HB'; auto.
      replace (length rargs0) with (length args') by (eapply list_forall2_length; eauto).
      replace (length rargs) with (length args) by (eapply list_forall2_length; eauto).
      rewrite Hlength. reflexivity.
    - simpl. intros s1 s2 nstep i (F, lctx) s1' s2' nstep' t i' [HA HB] [HA' HB'] eq_s1_s1' H2.
      pose proof (strongest_same_pointW (rtl_semantics_leakage_compatible prog) _ _ _ eq_s1_s1') as H1.
      inv H1; inv H2; inv HB; inv HB'; simpl; auto.
      + rewrite Hnb.
        repeat f_equal.
      + destruct fd; simpl; auto.
        destruct fd0; simpl; auto.
        rewrite Hnb, Hnb0.
        repeat f_equal.
    - intros; simpl; auto.
      f_equal. unfold meminj_init_worlds. intros.
      eapply (eq_world_safe_world eq_world1) in H; eauto.
      destruct H as [Hl Hr].
      inv Hl. inv H. inv Hr. inv H.
      rewrite H6, H1.
      apply init_mem_genv_next in H6.
      apply init_mem_genv_next in H1.
      rewrite <- H6, <- H1. reflexivity.
  Qed.
  
End CONSTANT_TIME_PRESERVATION.
