(** Ghost state for the x86 Asm semantics.

Remembers that there exists a call stack,
and checks that calls and returns are consistent with that stack.

Checks that builtins never write to the PC.
*)

From compcert
Require Export InstrumentedSemantics Asm.
Require Import Fu.

Import Utf8.
Import ssreflect.
Import Coqlib Integers Values AST Globalenvs Memory.

Set Implicit Arguments.

Ltac gs := repeat (rewrite Pregmap.gss || (rewrite Pregmap.gso; [ discriminate | ])).

Section PROGRAM.

Context (p: Asm.program).

Record stackframe := SF { link: val; retaddr: val }.

Definition asm_parent_sp (stk: list stackframe) : val :=
  if stk is f :: _ then link f else Vnullptr.

Definition asm_parent_ra (stk: list stackframe) : val :=
  if stk is f :: _ then retaddr f else Vnullptr.

Definition notPC x : bool :=
  if x is PC then false else true.

Definition wf_instruction i : bool :=
  match i with
  | Pbuiltin _ _ res => all_builtin_res notPC res
  | _ => true
  end.

Definition consistent_ra s i g : bool :=
  match i with
  | Pret => val_eqb (asm_parent_ra g) (let: State rs _ := s in rs # RA)
  | _ => true
  end.

Definition valid_stack (ge: genv) (s: Asm.state) (g: val * list stackframe) : bool :=
  let 'Asm.State rs m := s in
  match rs PC with
  | Vptr b ofs =>
      match Genv.find_funct_ptr ge b with
      | None => false
      | Some (External ef) => consistent_ra s Pret (snd g)
      | Some (Internal f) =>
        match find_instr (Ptrofs.unsigned ofs) f.(fn_code) with
        | None => false
        | Some i => wf_instruction i && consistent_ra s i (snd g)
        end
      end
  | _ => false
  end.

Definition pop_stack_frame (sp_stk : val * list stackframe) :=
  let: (sp, stk) := sp_stk in
  (sp, tl stk).

Definition pop_stack_pointer (sp_stk : val * list stackframe) :=
  let: (_, stk) := sp_stk in
  (asm_parent_sp stk, stk).

Definition push_stack_frame rs (sp_stk : val * list stackframe) :=
  let: (sp, stk) := sp_stk in
  (sp, {| link := sp ; retaddr := Val.offset_ptr rs#PC Ptrofs.one |} :: stk).

Definition fresh_stack_pointer m (sp_stk: val * list stackframe) :=
  let: (_, stk) := sp_stk in
  (Vptr (Mem.nextblock m) Ptrofs.zero, stk).

Definition ghost : instrumentation genv Asm.state :=
  {|
    ghost_state := val * list stackframe; (* current stack pointer and call stack *)
    invariant := valid_stack : genv → Asm.state → val * list stackframe → bool;
    ghost_initial_state := (Vnullptr, nil);
    ghost_step ge sp_stk s tr :=
      let 'Asm.State rs m := s in
      match rs PC with
      | Vptr b ofs =>
        match Genv.find_funct_ptr ge b with
        | None => sp_stk (* absurd case *)
        | Some (External ef) => pop_stack_frame sp_stk
        | Some (Internal f) =>
          match find_instr (Ptrofs.unsigned ofs) f.(fn_code) with
          | None => sp_stk (* absurd case *)
          | Some i =>
            match i with
            | (Pcall_r _ _ | Pcall_s _ _) => push_stack_frame rs sp_stk
            | Pret => pop_stack_frame sp_stk
            | Pallocframe _ _ _ => fresh_stack_pointer m sp_stk
            | Pfreeframe _ _ _ => pop_stack_pointer sp_stk
            | _ => sp_stk
            end
          end
        end
      | _ => sp_stk (* absurd case *)
      end;
  |}.

Definition semantics_with_ghost :=
  instrumented_semantics (semantics p) ghost.

Definition state := Smallstep.state semantics_with_ghost.

Definition GState : val * list stackframe → Asm.state → state :=
  @Istate genv Asm.state ghost.

Definition istep := Smallstep.step semantics_with_ghost.

Import Events Smallstep.

Remark leak_erase_with_ghost :
  forward_simulation
    (leak_erased_semantics semantics_with_ghost)
    (instrumented_semantics (leak_erased_semantics (Asm.semantics p)) ghost).
Proof.
  eapply (forward_simulation_step (leak_erased_semantics semantics_with_ghost) (instrumented_semantics (leak_erased_semantics (Asm.semantics p)) ghost) (fun x => eq_refl) eq); simpl; eauto.
  - intros; subst; auto.
  - move => x _ _ [tr y] [i h g] _ <-.
    by exists y.
Qed.

Remark leak_only_with_ghost :
  forward_simulation
    (leak_only_semantics semantics_with_ghost)
    (instrumented_semantics (leak_only_semantics (Asm.semantics p)) ghost).
Proof.
  eapply (forward_simulation_step (leak_only_semantics semantics_with_ghost) (instrumented_semantics (leak_only_semantics (Asm.semantics p)) ghost) (fun x => eq_refl) eq); simpl; eauto.
  - intros; subst; auto.
  - move => x _ _ [tr y htr] [i h g] _ <-.
    by exists y.
Qed.

End PROGRAM.

Arguments GState {p} _ _.
Arguments istep {p} ge _ _ _.

Remark wf_builtin_res ef args res :
  wf_instruction (Pbuiltin ef args (map_builtin_res preg_of res)) = true.
Proof.
  move=> /= {ef args}.
  by elim: res => [ [] | | ] //= hi -> lo ->.
Qed.

(** Control-flow part of the state *)
Definition pc (s: instrumented_state ghost) : val :=
  let: State rs _ := state_of s in
  rs # PC.

Definition nb (s: instrumented_state ghost) : block :=
  let: State _ m := state_of s in
  Mem.nextblock m.

Definition control_flow_state : Type := (ghost_state ghost * val * block)%type.

Definition control_flow_of_state (s: instrumented_state ghost) : control_flow_state :=
  (ghost_of s, pc s, nb s).
