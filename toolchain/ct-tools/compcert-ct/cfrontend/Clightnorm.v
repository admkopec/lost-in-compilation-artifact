Require Import Coqlib.
Require Import AST Linking.
Require Import Ctypes Cop Clight.

Open Scope string_scope.
Open Scope list_scope.

(* Coq implementation of Clightnorm.ml *)

Section Fresh_ident.

  Fixpoint max_ident_in_expr (e: expr) (acc: ident): ident :=
    match e with
    | Econst_int x x0 => acc
    | Econst_float x x0 => acc 
    | Econst_single x x0 => acc
    | Econst_long x x0 => acc
    | Evar x x0 => if plt acc x then x else acc
    | Etempvar x x0 => if plt acc x then x else acc
    | Ederef x x0 => max_ident_in_expr x acc
    | Eaddrof x x0 => max_ident_in_expr x acc
    | Eunop x x0 x1 => max_ident_in_expr x0 acc
    | Ebinop x x0 x1 x2 => max_ident_in_expr x1 (max_ident_in_expr x0 acc)
    | Ecast x x0 => max_ident_in_expr x acc
    | Efield x x0 x1 => if plt acc x0 then max_ident_in_expr x x0 else max_ident_in_expr x acc
    | Esizeof x x0 => acc
    | Ealignof x x0 => acc
    end.

  Fixpoint max_ident_in_stmt (s: statement) (acc: ident): ident :=
    match s with
    | Sskip => acc
    | Sassign x x0 => max_ident_in_expr x0 (max_ident_in_expr x acc)
    | Sset x x0 => if plt acc x then max_ident_in_expr x0 x else max_ident_in_expr x0 acc
    | Scall x x0 x1 =>
      match x with
      | Some id => if plt acc id then fold_right max_ident_in_expr id (x0::x1) else
                    fold_right max_ident_in_expr acc (x0::x1)
      | None => fold_right max_ident_in_expr acc (x0::x1)
      end
    | Sbuiltin x x0 x1 x2 => 
      match x with
      | Some id => if plt acc id then fold_right max_ident_in_expr id x2 else
                    fold_right max_ident_in_expr acc x2
      | None => fold_right max_ident_in_expr acc x2
      end
    | Ssequence x x0 => max_ident_in_stmt x0 (max_ident_in_stmt x acc)
    | Sifthenelse x x0 x1 => max_ident_in_stmt x1 (max_ident_in_stmt x0 (max_ident_in_expr x acc))
    | Sloop x x0 => max_ident_in_stmt x0 (max_ident_in_stmt x acc)
    | Sbreak => acc
    | Scontinue => acc
    | Sreturn x =>
      match x with
      | Some e => max_ident_in_expr e acc
      | None => acc
      end
    | Sswitch x x0 => max_ident_in_lstmt x0 (max_ident_in_expr x acc)
    | Slabel x x0 => max_ident_in_stmt x0 acc
    | Sgoto x => acc
    end
  with max_ident_in_lstmt (ls: labeled_statements) (acc: ident): ident :=
         match ls with
         | LSnil => acc
         | LScons n s ls' => max_ident_in_lstmt ls' (max_ident_in_stmt s acc)
         end.

  Definition new_ident_for_function (f: function): ident :=
    Pos.succ (max_ident_in_stmt (fn_body f) (fold_right (fun x y => if plt x y then y else x) (1%positive) (var_names (fn_vars f) ++ var_names (fn_params f) ++ var_names (fn_temps f)))).

  Record state: Type :=
    mkstate {
        st_next: ident;
        st_trail: list (ident * type)
      }.

  Definition new_id (s: state) (ty: type): ident * state :=
    (st_next s, mkstate (Pos.succ (st_next s)) ((st_next s, ty) :: st_trail s)).

  Definition init_state_for_function (f: function): state :=
    mkstate (new_ident_for_function f) nil.

End Fresh_ident.

Section TRANSF.

  Definition is_lvalue (e: expr): bool :=
    match e with
    | Evar _ _ | Ederef _ _ | Efield _ _ _ => true
    | _ => false
    end.

  Definition accesses_memory (e: expr): bool :=
    is_lvalue e && match access_mode (typeof e) with By_value _ => true | _ => false end.

  Fixpoint norm_expr_1 (s: state) (e: expr) {struct e}: state * (list statement * expr) :=
    let norm_expr (s: state) (e: expr): state * (list statement * expr) :=
        let '(s, (sl, e')) := norm_expr_1 s e in
        if accesses_memory e then
          let ty := typeof e in
          let (id, s) := new_id s ty in
          (s, (sl ++ (Sset id e')::nil, Etempvar id ty))
        else
          (s, (sl, e'))
    in
    match e with
    | Econst_int _ _ | Econst_float _ _ | Econst_single _ _ | Econst_long _ _ => (s, (nil, e))
    | Evar _ _ | Etempvar _ _ => (s, (nil, e))
    | Ederef e1 t =>
      let '(s, (sl, e1')) := norm_expr s e1 in (s, (sl, Ederef e1' t))
    | Eaddrof e1 t =>
      let '(s, (sl, e1')) := norm_expr_1 s e1 in (s, (sl, Eaddrof e1' t))
    | Eunop op e1 t =>
      let '(s, (sl, e1')) := norm_expr s e1 in (s, (sl, Eunop op e1' t))
    | Ebinop op e1 e2 t =>
      let '(s, (sl1, e1')) := norm_expr s e1 in
      let '(s, (sl2, e2')) := norm_expr s e2 in
      (s, (sl1 ++ sl2, Ebinop op e1' e2' t))
    | Ecast e1 t =>
      let '(s, (sl, e1')) := norm_expr s e1 in (s, (sl, Ecast e1' t))
    | Efield e1 id t =>
      let '(s, (sl, e1')) := norm_expr s e1 in (s, (sl, Efield e1' id t))
    | Esizeof _ _ | Ealignof _ _ => (s, (nil, e))
    end.

  Fixpoint norm_expr_list s el :=
    match el with
    | nil => (s, (nil, nil))
    | e1 :: el =>
      let '(s, (sl1, e1')) := norm_expr_1 s e1 in
      let '(s, (sl2, el')) := norm_expr_list s el in
      (s, (sl1 ++ sl2, e1' :: el'))
    end.

  Fixpoint add_sequence sl s :=
    match sl with
      nil => s
    | s1 :: sl => Ssequence s1 (add_sequence sl s)
    end.

  Fixpoint norm_stmt st s :=
    match s with
    | Sskip => (st, s)
    | Sassign e1 e2 =>
      let '(st, (sl1, e1')) := norm_expr_1 st e1 in
      let '(st, (sl2, e2')) := norm_expr_1 st e2 in
      (st, add_sequence (sl1 ++ sl2) (Sassign e1' e2'))
    | Sset id e =>
      let '(st, (sl, e')) := norm_expr_1 st e in
      (st, add_sequence sl (Sset id e'))
    | Scall optid e el =>
      let '(st, (sl1, e')) := norm_expr_1 st e in
      let '(st, (sl2, el')) := norm_expr_list st el in
      (st, add_sequence (sl1 ++ sl2) (Scall optid e' el'))
    | Sbuiltin optid ef tyl el =>
      let '(st, (sl, el')) := norm_expr_list st el in
      (st, add_sequence sl (Sbuiltin optid ef tyl el'))
    | Ssequence s1 s2 =>
      let (st, s1) := norm_stmt st s1 in
      let (st, s2) := norm_stmt st s2 in
      (st, Ssequence s1 s2)
    | Sifthenelse e s1 s2 =>
      let '(st, (sl, e')) := norm_expr_1 st e in
      let (st, s1) := norm_stmt st s1 in
      let (st, s2) := norm_stmt st s2 in
      (st, add_sequence sl (Sifthenelse e' s1 s2))
    | Sloop s1 s2 =>
      let (st, s1) := norm_stmt st s1 in
      let (st, s2) := norm_stmt st s2 in
      (st, Sloop s1 s2)
    | Sbreak | Scontinue | Sreturn None => (st, s)
    | Sreturn (Some e) =>
      let '(st, (sl, e')) := norm_expr_1 st e in
      (st, add_sequence sl (Sreturn(Some e')))
    | Sswitch e ls =>
      let '(st, (sl, e')) := norm_expr_1 st e in
      let (st, ls) := norm_lbl_stmt st ls in
      (st, add_sequence sl (Sswitch e' ls))
    | Slabel lbl s1 =>
      let (st, s1) := norm_stmt st s1 in
      (st, Slabel lbl s1)
    | Sgoto lbl => (st, s)
    end
      
  with norm_lbl_stmt st ls: state * labeled_statements :=
         match ls with
         | LSnil => (st, LSnil)
         | LScons n s ls =>
           let (st, s) := norm_stmt st s in
           let (st, ls) := norm_lbl_stmt st ls in
           (st, LScons n s ls)
         end.

  Definition transf_function (f: function): function :=
    let (st, norm_body) := norm_stmt (init_state_for_function f) (fn_body f) in
    mkfunction (fn_return f) (fn_callconv f) (fn_params f) (fn_vars f) (fn_temps f ++ (st_trail st)) norm_body.

End TRANSF.

Definition transf_fundef (fd: Clight.fundef): Clight.fundef :=
  match fd with
  | Internal f => Internal (transf_function f)
  | _ => fd
  end.

Definition transf_program (p: Clight.program): Clight.program :=
  let p' := AST.transform_program transf_fundef p in
  {| prog_defs := AST.prog_defs p';
     prog_public := AST.prog_public p';
     prog_main := AST.prog_main p';
     prog_types := prog_types p;
     prog_comp_env := prog_comp_env p;
     prog_comp_env_eq := prog_comp_env_eq p |}.

