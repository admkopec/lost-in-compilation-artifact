(* *********************************************************************)
(*                                                                     *)
(*              The Compcert verified compiler                         *)
(*                                                                     *)
(*          Xavier Leroy, INRIA Paris-Rocquencourt                     *)
(*                                                                     *)
(*  Copyright Institut National de Recherche en Informatique et en     *)
(*  Automatique.  All rights reserved.  This file is distributed       *)
(*  under the terms of the GNU General Public License as published by  *)
(*  the Free Software Foundation, either version 2 of the License, or  *)
(*  (at your option) any later version.  This file is also distributed *)
(*  under the terms of the INRIA Non-Commercial License Agreement.     *)
(*                                                                     *)
(* *********************************************************************)

(** The Clight language: a simplified version of Compcert C where all
  expressions are pure and assignments and function calls are
  statements, not expressions. *)

Require Import Coqlib.
Require Import Errors.
Require Import Maps.
Require Import Integers.
Require Import Floats.
Require Import Values.
Require Import AST.
Require Import Memory.
Require Import Events.
Require Import Globalenvs.
Require Import Smallstep.
Require Import Ctypes.
Require Import Cop.
Require Import Switch.
Require Import Fu.

(** * Abstract syntax *)

(** ** Expressions *)

(** Clight expressions correspond to the "pure" subset of C expressions.
  The main omissions are string literals and assignment operators
  ([=], [+=], [++], etc).  In Clight, assignment is a statement,
  not an expression.  Additionally, an expression can also refer to
  temporary variables, which are a separate class of local variables
  that do not reside in memory and whose address cannot be taken.

  As in Compcert C, all expressions are annotated with their types,
  as needed to resolve operator overloading and type-dependent behaviors. *)

Inductive expr : Type :=
  | Econst_int: int -> type -> expr       (**r integer literal *)
  | Econst_float: float -> type -> expr   (**r double float literal *)
  | Econst_single: float32 -> type -> expr (**r single float literal *)
  | Econst_long: int64 -> type -> expr    (**r long integer literal *)
  | Evar: ident -> type -> expr           (**r variable *)
  | Etempvar: ident -> type -> expr       (**r temporary variable *)
  | Ederef: expr -> type -> expr          (**r pointer dereference (unary [*]) *)
  | Eaddrof: expr -> type -> expr         (**r address-of operator ([&]) *)
  | Eunop: unary_operation -> expr -> type -> expr  (**r unary operation *)
  | Ebinop: binary_operation -> expr -> expr -> type -> expr (**r binary operation *)
  | Ecast: expr -> type -> expr   (**r type cast ([(ty) e]) *)
  | Efield: expr -> ident -> type -> expr (**r access to a member of a struct or union *)
  | Esizeof: type -> type -> expr         (**r size of a type *)
  | Ealignof: type -> type -> expr.       (**r alignment of a type *)

(** Extract the type part of a type-annotated Clight expression. *)

Definition typeof (e: expr) : type :=
  match e with
  | Econst_int _ ty => ty
  | Econst_float _ ty => ty
  | Econst_single _ ty => ty
  | Econst_long _ ty => ty
  | Evar _ ty => ty
  | Etempvar _ ty => ty
  | Ederef _ ty => ty
  | Eaddrof _ ty => ty
  | Eunop _ _ ty => ty
  | Ebinop _ _ _ ty => ty
  | Ecast _ ty => ty
  | Efield _ _ ty => ty
  | Esizeof _ ty => ty
  | Ealignof _ ty => ty
  end.

(** ** Statements *)

(** Clight statements are similar to those of Compcert C, with the addition
  of assigment (of a rvalue to a lvalue), assignment to a temporary,
  and function call (with assignment of the result to a temporary).
  The three C loops are replaced by a single infinite loop [Sloop s1
  s2] that executes [s1] then [s2] repeatedly.  A [continue] in [s1]
  branches to [s2]. *)

Definition label := ident.

Inductive statement : Type :=
  | Sskip : statement                   (**r do nothing *)
  | Sassign : expr -> expr -> statement (**r assignment [lvalue = rvalue] *)
  | Sset : ident -> expr -> statement   (**r assignment [tempvar = rvalue] *)
  | Scall: option ident -> expr -> list expr -> statement (**r function call *)
  | Sbuiltin: option ident -> external_function -> typelist -> list expr -> statement (**r builtin invocation *)
  | Ssequence : statement -> statement -> statement  (**r sequence *)
  | Sifthenelse : expr  -> statement -> statement -> statement (**r conditional *)
  | Sloop: statement -> statement -> statement (**r infinite loop *)
  | Sbreak : statement                      (**r [break] statement *)
  | Scontinue : statement                   (**r [continue] statement *)
  | Sreturn : option expr -> statement      (**r [return] statement *)
  | Sswitch : expr -> labeled_statements -> statement  (**r [switch] statement *)
  | Slabel : label -> statement -> statement
  | Sgoto : label -> statement

with labeled_statements : Type :=            (**r cases of a [switch] *)
  | LSnil: labeled_statements
  | LScons: option Z -> statement -> labeled_statements -> labeled_statements.
                      (**r [None] is [default], [Some x] is [case x] *)

(** The C loops are derived forms. *)

Definition Swhile (e: expr) (s: statement) :=
  Sloop (Ssequence (Sifthenelse e Sskip Sbreak) s) Sskip.

Definition Sdowhile (s: statement) (e: expr) :=
  Sloop s (Sifthenelse e Sskip Sbreak).

Definition Sfor (s1: statement) (e2: expr) (s3: statement) (s4: statement) :=
  Ssequence s1 (Sloop (Ssequence (Sifthenelse e2 Sskip Sbreak) s3) s4).

(** ** Functions *)

(** A function definition is composed of its return type ([fn_return]),
  the names and types of its parameters ([fn_params]), the names
  and types of its local variables ([fn_vars]), and the body of the
  function (a statement, [fn_body]). *)

Record function : Type := mkfunction {
  fn_return: type;
  fn_callconv: calling_convention;
  fn_params: list (ident * type);
  fn_vars: list (ident * type);
  fn_temps: list (ident * type);
  fn_body: statement
}.

Definition var_names (vars: list(ident * type)) : list ident :=
  List.map (@fst ident type) vars.

(** Functions can either be defined ([Internal]) or declared as
  external functions ([External]). *)

Definition fundef := Ctypes.fundef function.

(** The type of a function definition. *)

Definition type_of_function (f: function) : type :=
  Tfunction (type_of_params (fn_params f)) (fn_return f) (fn_callconv f).

Definition type_of_fundef (f: fundef) : type :=
  match f with
  | Internal fd => type_of_function fd
  | External id args res cc => Tfunction args res cc
  end.

(** ** Programs *)

(** As defined in module [Ctypes], a program, or compilation unit, is
  composed of:
- a list of definitions of functions and global variables;
- the names of functions and global variables that are public (not static);
- the name of the function that acts as entry point ("main" function).
- a list of definitions for structure and union names
- the corresponding composite environment
- a proof that this environment is consistent with the definitions. *)

Definition program := Ctypes.program function.

(** * Operational semantics *)

(** The semantics uses two environments.  The global environment
  maps names of functions and global variables to memory block references,
  and function pointers to their definitions.  (See module [Globalenvs].)
  It also contains a composite environment, used by type-dependent operations. *)

Record genv := { genv_genv :> Genv.t fundef type; genv_cenv :> composite_env }.

Definition globalenv (p: program) :=
  {| genv_genv := Genv.globalenv p; genv_cenv := p.(prog_comp_env) |}.

(** The local environment maps local variables to block references and
  types.  The current value of the variable is stored in the
  associated memory block. *)

Definition env := PTree.t (block * type). (* map variable -> location & type *)

Definition empty_env: env := (PTree.empty (block * type)).

(** The temporary environment maps local temporaries to values. *)

Definition temp_env := PTree.t val.

(** [deref_loc ty m b ofs v] computes the value of a datum
  of type [ty] residing in memory [m] at block [b], offset [ofs].
  If the type [ty] indicates an access by value, the corresponding
  memory load is performed.  If the type [ty] indicates an access by
  reference or by copy, the pointer [Vptr b ofs] is returned. *)

Inductive deref_loc (ty: type) (m: mem) (b: block) (ofs: ptrofs) : trace -> val -> Prop :=
  | deref_loc_value: forall chunk v,
      access_mode ty = By_value chunk ->
      Mem.loadv chunk m (Vptr b ofs) = Some v ->
      deref_loc ty m b ofs
                (Event_leak (LeakMemAddress chunk (Vptr b ofs)) :: nil)
                v
  | deref_loc_reference:
      access_mode ty = By_reference ->
      deref_loc ty m b ofs E0 (Vptr b ofs)
  | deref_loc_copy:
      access_mode ty = By_copy ->
      deref_loc ty m b ofs E0 (Vptr b ofs).

(** Symmetrically, [assign_loc ty m b ofs v m'] returns the
  memory state after storing the value [v] in the datum
  of type [ty] residing in memory [m] at block [b], offset [ofs].
  This is allowed only if [ty] indicates an access by value or by copy.
  [m'] is the updated memory state. *)

Inductive assign_loc (ce: composite_env) (ty: type) (m: mem) (b: block) (ofs: ptrofs):
                                            trace -> val -> mem -> Prop :=
  | assign_loc_value: forall v chunk m',
      access_mode ty = By_value chunk ->
      Mem.storev chunk m (Vptr b ofs) v = Some m' ->
      assign_loc ce ty m b ofs
                 (Event_leak (LeakMemAddress chunk (Vptr b ofs)) :: nil)
                 v m'
  | assign_loc_copy: forall b' ofs' bytes m',
      access_mode ty = By_copy ->
      (sizeof ce ty > 0 -> (alignof_blockcopy ce ty | Ptrofs.unsigned ofs')) ->
      (sizeof ce ty > 0 -> (alignof_blockcopy ce ty | Ptrofs.unsigned ofs)) ->
      b' <> b \/ Ptrofs.unsigned ofs' = Ptrofs.unsigned ofs
              \/ Ptrofs.unsigned ofs' + sizeof ce ty <= Ptrofs.unsigned ofs
              \/ Ptrofs.unsigned ofs + sizeof ce ty <= Ptrofs.unsigned ofs' ->
      Mem.loadbytes m b' (Ptrofs.unsigned ofs') (sizeof ce ty) = Some bytes ->
      Mem.storebytes m b (Ptrofs.unsigned ofs) bytes = Some m' ->
      assign_loc ce ty m b ofs E0 (Vptr b' ofs') m'.

Section SEMANTICS.

Variable ge: genv.

(** Allocation of function-local variables.
  [alloc_variables e1 m1 vars e2 m2] allocates one memory block
  for each variable declared in [vars], and associates the variable
  name with this block.  [e1] and [m1] are the initial local environment
  and memory state.  [e2] and [m2] are the final local environment
  and memory state. *)

Inductive alloc_variables: env -> mem ->
                           list (ident * type) ->
                           env -> mem -> Prop :=
  | alloc_variables_nil:
      forall e m,
      alloc_variables e m nil e m
  | alloc_variables_cons:
      forall e m id ty vars m1 b1 m2 e2,
      Mem.alloc m 0 (sizeof ge ty) = (m1, b1) ->
      alloc_variables (PTree.set id (b1, ty) e) m1 vars e2 m2 ->
      alloc_variables e m ((id, ty) :: vars) e2 m2.

(** Initialization of local variables that are parameters to a function.
  [bind_parameters e m1 params args m2] stores the values [args]
  in the memory blocks corresponding to the variables [params].
  [m1] is the initial memory state and [m2] the final memory state. *)

Inductive bind_parameters (e: env):
                           mem -> list (ident * type) -> list val ->
                           mem -> Prop :=
  | bind_parameters_nil:
      forall m,
      bind_parameters e m nil nil m
  | bind_parameters_cons:
      forall m id ty params v1 vl b m1 m2 tr,
      PTree.get id e = Some(b, ty) ->
      assign_loc ge ty m b Ptrofs.zero tr v1 m1 ->
      bind_parameters e m1 params vl m2 ->
      bind_parameters e m ((id, ty) :: params) (v1 :: vl) m2.

(** Initialization of temporary variables *)

Fixpoint create_undef_temps (temps: list (ident * type)) : temp_env :=
  match temps with
  | nil => PTree.empty val
  | (id, t) :: temps' => PTree.set id Vundef (create_undef_temps temps')
 end.

(** Initialization of temporary variables that are parameters to a function. *)

Fixpoint bind_parameter_temps (formals: list (ident * type)) (args: list val)
                              (le: temp_env) : option temp_env :=
 match formals, args with
 | nil, nil => Some le
 | (id, t) :: xl, v :: vl => bind_parameter_temps xl vl (PTree.set id v le)
 | _, _ => None
 end.

(** Return the list of blocks in the codomain of [e], with low and high bounds. *)

Definition block_of_binding (id_b_ty: ident * (block * type)) :=
  match id_b_ty with (id, (b, ty)) => (b, 0, sizeof ge ty) end.

Definition blocks_of_env (e: env) : list (block * Z * Z) :=
  List.map block_of_binding (PTree.elements e).

(** Optional assignment to a temporary *)

Definition set_opttemp (optid: option ident) (v: val) (le: temp_env) :=
  match optid with
  | None => le
  | Some id => PTree.set id v le
  end.

(** Selection of the appropriate case of a [switch], given the value [n]
  of the selector expression. *)

Fixpoint select_switch_default (sl: labeled_statements): labeled_statements :=
  match sl with
  | LSnil => sl
  | LScons None s sl' => sl
  | LScons (Some i) s sl' => select_switch_default sl'
  end.

Fixpoint select_switch_case (n: Z) (sl: labeled_statements): option labeled_statements :=
  match sl with
  | LSnil => None
  | LScons None s sl' => select_switch_case n sl'
  | LScons (Some c) s sl' => if zeq c n then Some sl else select_switch_case n sl'
  end.

Definition select_switch (n: Z) (sl: labeled_statements): labeled_statements :=
  match select_switch_case n sl with
  | Some sl' => sl'
  | None => select_switch_default sl
  end.

Fixpoint switch_table (ls: labeled_statements) (k: nat) {struct ls} : list (Z * nat) * nat :=
  match ls with
  | LSnil =>
      (nil, k)
  | LScons None _ rem =>
      let (tbl, dfl) := switch_table rem (S k) in (tbl, k)
  | LScons (Some ni) _ rem =>
      let (tbl, dfl) := switch_table rem (S k) in ((ni, k) :: tbl, dfl)
  end.

(** Turn a labeled statement into a sequence *)

Fixpoint seq_of_labeled_statement (sl: labeled_statements) : statement :=
  match sl with
  | LSnil => Sskip
  | LScons _ s sl' => Ssequence s (seq_of_labeled_statement sl')
  end.

(** ** Evaluation of expressions *)

Section EXPR.

Variable e: env.
Variable le: temp_env.
Variable m: mem.

(** [eval_expr ge e m a v] defines the evaluation of expression [a]
  in r-value position.  [v] is the value of the expression.
  [e] is the current environment and [m] is the current memory state. *)

Inductive eval_expr: expr -> val -> Prop :=
  | eval_Econst_int:   forall i ty,
      eval_expr (Econst_int i ty) (Vint i)
  | eval_Econst_float:   forall f ty,
      eval_expr (Econst_float f ty) (Vfloat f)
  | eval_Econst_single:   forall f ty,
      eval_expr (Econst_single f ty) (Vsingle f)
  | eval_Econst_long:   forall i ty,
      eval_expr (Econst_long i ty) (Vlong i)
  | eval_Etempvar:  forall id ty v,
      le!id = Some v ->
      eval_expr (Etempvar id ty) v
  | eval_Eaddrof: forall a ty loc ofs,
      eval_lvalue a loc ofs ->
      eval_expr (Eaddrof a ty) (Vptr loc ofs)
  | eval_Eunop:  forall op a ty v1 v,
      eval_expr a v1 ->
      sem_unary_operation op v1 (typeof a) m = Some v ->
      eval_expr (Eunop op a ty) v
  | eval_Ebinop: forall op a1 a2 ty v1 v2 v,
      eval_expr a1 v1 ->
      eval_expr a2 v2 ->
      sem_binary_operation ge op v1 (typeof a1) v2 (typeof a2) m = Some v ->
      eval_expr (Ebinop op a1 a2 ty) v
  | eval_Ecast:   forall a ty v1 v,
      eval_expr a v1 ->
      sem_cast v1 (typeof a) ty m = Some v ->
      eval_expr (Ecast a ty) v
  | eval_Esizeof: forall ty1 ty,
      eval_expr (Esizeof ty1 ty) (Vptrofs (Ptrofs.repr (sizeof ge ty1)))
  | eval_Ealignof: forall ty1 ty,
      eval_expr (Ealignof ty1 ty) (Vptrofs (Ptrofs.repr (alignof ge ty1)))

(** [eval_lvalue ge e m a b ofs] defines the evaluation of expression [a]
  in l-value position.  The result is the memory location [b, ofs]
  that contains the value of the expression [a]. *)

with eval_lvalue: expr -> block -> ptrofs -> Prop :=
  | eval_Evar_local:   forall id l ty,
      e!id = Some(l, ty) ->
      eval_lvalue (Evar id ty) l Ptrofs.zero
  | eval_Evar_global: forall id l ty,
      e!id = None ->
      Genv.find_symbol ge id = Some l ->
      eval_lvalue (Evar id ty) l Ptrofs.zero
  | eval_Ederef: forall a ty l ofs,
      eval_expr a (Vptr l ofs) ->
      eval_lvalue (Ederef a ty) l ofs
 | eval_Efield_struct:   forall a i ty l ofs id co att delta,
      eval_expr a (Vptr l ofs) ->
      typeof a = Tstruct id att ->
      ge.(genv_cenv)!id = Some co ->
      field_offset ge i (co_members co) = OK delta ->
      eval_lvalue (Efield a i ty) l (Ptrofs.add ofs (Ptrofs.repr delta))
 | eval_Efield_union:   forall a i ty l ofs id co att,
      eval_expr a (Vptr l ofs) ->
      typeof a = Tunion id att ->
      ge.(genv_cenv)!id = Some co ->
      eval_lvalue (Efield a i ty) l ofs.

Scheme eval_expr_ind2 := Minimality for eval_expr Sort Prop
  with eval_lvalue_ind2 := Minimality for eval_lvalue Sort Prop.
Combined Scheme eval_expr_lvalue_ind from eval_expr_ind2, eval_lvalue_ind2.

(** [eval_exprlist ge e m al tyl vl] evaluates a list of r-value
  expressions [al], cast their values to the types given in [tyl],
  and produces the list of cast values [vl].  It is used to
  evaluate the arguments of function calls. *)

Inductive eval_exprlist: list expr -> typelist -> list val -> Prop :=
  | eval_Enil:
      eval_exprlist nil Tnil nil
  | eval_Econs:   forall a bl ty tyl v1 v2 vl,
      eval_expr a v1 ->
      sem_cast v1 (typeof a) ty m = Some v2 ->
      eval_exprlist bl tyl vl ->
      eval_exprlist (a :: bl) (Tcons ty tyl) (v2 :: vl).

End EXPR.

(** ** Transition semantics for statements and functions *)

(** Continuations *)

Inductive cont: Type :=
  | Kstop: cont
  | Kseq: statement -> cont -> cont       (**r [Kseq s2 k] = after [s1] in [s1;s2] *)
  | Kloop1: statement -> statement -> cont -> cont (**r [Kloop1 s1 s2 k] = after [s1] in [Sloop s1 s2] *)
  | Kloop2: statement -> statement -> cont -> cont (**r [Kloop1 s1 s2 k] = after [s2] in [Sloop s1 s2] *)
  | Kswitch: cont -> cont       (**r catches [break] statements arising out of [switch] *)
  | Kcall: option ident ->                  (**r where to store result *)
           function ->                      (**r calling function *)
           env ->                           (**r local env of calling function *)
           temp_env ->                      (**r temporary env of calling function *)
           cont -> cont.

(** Pop continuation until a call or stop *)

Fixpoint call_cont (k: cont) : cont :=
  match k with
  | Kseq s k => call_cont k
  | Kloop1 s1 s2 k => call_cont k
  | Kloop2 s1 s2 k => call_cont k
  | Kswitch k => call_cont k
  | _ => k
  end.

Definition is_call_cont (k: cont) : Prop :=
  match k with
  | Kstop => True
  | Kcall _ _ _ _ _ => True
  | _ => False
  end.

(** States *)

Inductive state: Type :=
  | State
      (f: function)
      (s: statement)
      (k: cont)
      (e: env)
      (le: temp_env)
      (m: mem) : state
  | Callstate
      (fd: fundef)
      (args: list val)
      (k: cont)
      (m: mem) : state
  | Returnstate
      (res: val)
      (k: cont)
      (m: mem) : state.

(** Find the statement and manufacture the continuation
  corresponding to a label *)

Fixpoint find_label (lbl: label) (s: statement) (k: cont)
                    {struct s}: option (statement * cont) :=
  match s with
  | Ssequence s1 s2 =>
      match find_label lbl s1 (Kseq s2 k) with
      | Some sk => Some sk
      | None => find_label lbl s2 k
      end
  | Sifthenelse a s1 s2 =>
      match find_label lbl s1 k with
      | Some sk => Some sk
      | None => find_label lbl s2 k
      end
  | Sloop s1 s2 =>
      match find_label lbl s1 (Kloop1 s1 s2 k) with
      | Some sk => Some sk
      | None => find_label lbl s2 (Kloop2 s1 s2 k)
      end
  | Sswitch e sl =>
      find_label_ls lbl sl (Kswitch k)
  | Slabel lbl' s' =>
      if ident_eq lbl lbl' then Some(s', k) else find_label lbl s' k
  | _ => None
  end

with find_label_ls (lbl: label) (sl: labeled_statements) (k: cont)
                    {struct sl}: option (statement * cont) :=
  match sl with
  | LSnil => None
  | LScons _ s sl' =>
      match find_label lbl s (Kseq (seq_of_labeled_statement sl') k) with
      | Some sk => Some sk
      | None => find_label_ls lbl sl' k
      end
  end.

(** Semantics for allocation of variables and binding of parameters at
  function entry.  Two semantics are supported: one where
  parameters are local variables, reside in memory, and can have their address
  taken; the other where parameters are temporary variables and do not reside
  in memory.  We parameterize the [step] transition relation over the
  parameter binding semantics, then instantiate it later to give the two
  semantics described above. *)

Variable function_entry: function -> list val -> mem -> env -> temp_env -> mem -> Prop.

(** Transition relation *)

Inductive step: state -> trace -> state -> Prop :=

  | step_assign:   forall f a1 a2 k e le m loc ofs v2 v m' tr,
      eval_lvalue e le m a1 loc ofs ->
      eval_expr e le m a2 v2 ->
      sem_cast v2 (typeof a2) (typeof a1) m = Some v ->
      assign_loc ge (typeof a1) m loc ofs tr v m' ->
      step (State f (Sassign a1 a2) k e le m)
        tr (State f Sskip k e le m')

  | step_load:   forall f id a k e le m loc ofs v tr,
      eval_lvalue e le m a loc ofs ->
      deref_loc (typeof a) m loc ofs tr v ->
      step (State f (Sset id a) k e le m)
        tr (State f Sskip k e (PTree.set id v le) m)
        
  | step_set:   forall f id a k e le m v,
      eval_expr e le m a v ->
      step (State f (Sset id a) k e le m)
        E0 (State f Sskip k e (PTree.set id v le) m)

  | step_call:   forall f optid a al k e le m tyargs tyres cconv vf vargs fd t,
      classify_fun (typeof a) = fun_case_f tyargs tyres cconv ->
      eval_expr e le m a vf ->
      eval_exprlist e le m al tyargs vargs ->
      Genv.find_funct ge vf = Some fd ->
      type_of_fundef fd = Tfunction tyargs tyres cconv ->
      t = Event_leak (LeakCall (pointer_block_of_val vf)) :: nil ->
      step (State f (Scall optid a al) k e le m)
         t (Callstate fd vargs (Kcall optid f e le k) m)

  | step_builtin:   forall f optid ef tyargs al k e le m vargs t vres m',
      eval_exprlist e le m al tyargs vargs ->
      external_call ef ge vargs m t vres m' ->
      step (State f (Sbuiltin optid ef tyargs al) k e le m)
         t (State f Sskip k e (set_opttemp optid vres le) m')

  | step_seq:  forall f s1 s2 k e le m,
      step (State f (Ssequence s1 s2) k e le m)
        E0 (State f s1 (Kseq s2 k) e le m)
  | step_skip_seq: forall f s k e le m,
      step (State f Sskip (Kseq s k) e le m)
        E0 (State f s k e le m)
  | step_continue_seq: forall f s k e le m,
      step (State f Scontinue (Kseq s k) e le m)
        E0 (State f Scontinue k e le m)
  | step_break_seq: forall f s k e le m,
      step (State f Sbreak (Kseq s k) e le m)
        E0 (State f Sbreak k e le m)

  | step_ifthenelse:  forall f a s1 s2 k e le m v1 b,
      eval_expr e le m a v1 ->
      bool_val v1 (typeof a) m = Some b ->
      step (State f (Sifthenelse a s1 s2) k e le m)
           (Event_leak (LeakBranching b) :: nil)
           (State f (if b then s1 else s2) k e le m)

  | step_loop: forall f s1 s2 k e le m,
      step (State f (Sloop s1 s2) k e le m)
        E0 (State f s1 (Kloop1 s1 s2 k) e le m)
  | step_skip_or_continue_loop1:  forall f s1 s2 k e le m x,
      x = Sskip \/ x = Scontinue ->
      step (State f x (Kloop1 s1 s2 k) e le m)
        E0 (State f s2 (Kloop2 s1 s2 k) e le m)
  | step_break_loop1:  forall f s1 s2 k e le m,
      step (State f Sbreak (Kloop1 s1 s2 k) e le m)
        E0 (State f Sskip k e le m)
  | step_skip_loop2: forall f s1 s2 k e le m,
      step (State f Sskip (Kloop2 s1 s2 k) e le m)
        E0 (State f (Sloop s1 s2) k e le m)
  | step_break_loop2: forall f s1 s2 k e le m,
      step (State f Sbreak (Kloop2 s1 s2 k) e le m)
        E0 (State f Sskip k e le m)

  | step_return_0: forall f k e le m m',
      Mem.free_list m (blocks_of_env e) = Some m' ->
      step (State f (Sreturn None) k e le m)
        E0 (Returnstate Vundef (call_cont k) m')
  | step_return_1: forall f a k e le m v v' m',
      eval_expr e le m a v ->
      sem_cast v (typeof a) f.(fn_return) m = Some v' ->
      Mem.free_list m (blocks_of_env e) = Some m' ->
      step (State f (Sreturn (Some a)) k e le m)
        E0 (Returnstate v' (call_cont k) m')
  | step_skip_call: forall f k e le m m',
      is_call_cont k ->
      Mem.free_list m (blocks_of_env e) = Some m' ->
      step (State f Sskip k e le m)
        E0 (Returnstate Vundef k m')

  | step_switch: forall f a sl k e le m v n,
      eval_expr e le m a v ->
      sem_switch_arg v (typeof a) = Some n ->
      step (State f (Sswitch a sl) k e le m)
           (Event_leak (LeakSwitch (switch_target n (snd (switch_table sl O)) (fst (switch_table sl O)))) :: nil)
           (State f (seq_of_labeled_statement (select_switch n sl)) (Kswitch k) e le m)
  | step_skip_break_switch: forall f x k e le m,
      x = Sskip \/ x = Sbreak ->
      step (State f x (Kswitch k) e le m)
        E0 (State f Sskip k e le m)
  | step_continue_switch: forall f k e le m,
      step (State f Scontinue (Kswitch k) e le m)
        E0 (State f Scontinue k e le m)

  | step_label: forall f lbl s k e le m,
      step (State f (Slabel lbl s) k e le m)
        E0 (State f s k e le m)

  | step_goto: forall f lbl k e le m s' k',
      find_label lbl f.(fn_body) (call_cont k) = Some (s', k') ->
      step (State f (Sgoto lbl) k e le m)
        E0 (State f s' k' e le m)

  | step_internal_function: forall f vargs k m e le m1,
      function_entry f vargs m e le m1 ->
      step (Callstate (Internal f) vargs k m)
        E0 (State f f.(fn_body) k e le m1)

  | step_external_function: forall ef targs tres cconv vargs k m vres t m',
      external_call ef ge vargs m t vres m' ->
      step (Callstate (External ef targs tres cconv) vargs k m)
         t (Returnstate vres k m')

  | step_returnstate: forall v optid f e le k m,
      step (Returnstate v (Kcall optid f e le k) m)
        E0 (State f Sskip k e (set_opttemp optid v le) m).

(** ** Whole-program semantics *)

(** Execution of whole programs are described as sequences of transitions
  from an initial state to a final state.  An initial state is a [Callstate]
  corresponding to the invocation of the ``main'' function of the program
  without arguments and with an empty continuation. *)

Inductive initial_state (p: program): state -> Prop :=
  | initial_state_intro: forall b f m0,
      let ge := Genv.globalenv p in
      Genv.init_mem p = Some m0 ->
      Genv.find_symbol ge p.(prog_main) = Some b ->
      Genv.find_funct_ptr ge b = Some f ->
      type_of_fundef f = Tfunction Tnil type_int32s cc_default ->
      initial_state p (Callstate f nil Kstop m0).

(** A final state is a [Returnstate] with an empty continuation. *)

Inductive final_state: state -> int -> Prop :=
  | final_state_intro: forall r m,
      final_state (Returnstate (Vint r) Kstop m) r.

End SEMANTICS.

(** The two semantics for function parameters.  First, parameters as local variables. *)

Inductive function_entry1 (ge: genv) (f: function) (vargs: list val) (m: mem) (e: env) (le: temp_env) (m': mem) : Prop :=
  | function_entry1_intro: forall m1,
      list_norepet (var_names f.(fn_params) ++ var_names f.(fn_vars)) ->
      alloc_variables ge empty_env m (f.(fn_params) ++ f.(fn_vars)) e m1 ->
      bind_parameters ge e m1 f.(fn_params) vargs m' ->
      le = create_undef_temps f.(fn_temps) ->
      function_entry1 ge f vargs m e le m'.

Definition step1 (ge: genv) := step ge (function_entry1 ge).

(** Second, parameters as temporaries. *)

Inductive function_entry2 (ge: genv)  (f: function) (vargs: list val) (m: mem) (e: env) (le: temp_env) (m': mem) : Prop :=
  | function_entry2_intro:
      list_norepet (var_names f.(fn_vars)) ->
      list_norepet (var_names f.(fn_params)) ->
      list_disjoint (var_names f.(fn_params)) (var_names f.(fn_temps)) ->
      alloc_variables ge empty_env m f.(fn_vars) e m' ->
      bind_parameter_temps f.(fn_params) vargs (create_undef_temps f.(fn_temps)) = Some le ->
      function_entry2 ge f vargs m e le m'.

Definition step2 (ge: genv) := step ge (function_entry2 ge).

(** Wrapping up these definitions in two small-step semantics. *)

Definition semantics1 (p: program) :=
  let ge := globalenv p in
  Semantics_gen step1 (initial_state p) final_state ge ge.

Definition semantics2 (p: program) :=
  let ge := globalenv p in
  Semantics_gen step2 (initial_state p) final_state ge ge.

(** This semantics is receptive to changes in events. *)

Lemma semantics_receptive:
  forall (p: program), receptive (semantics1 p).
Proof.
  intros. unfold semantics1.
  set (ge := globalenv p). constructor; simpl; intros.
(* receptiveness *)
  assert (t1 = E0 -> exists s2, step1 ge s t2 s2).
    intros. subst. inv H0. exists s1; auto.
    inversion H; subst; auto.
  (* store *)
  assert (t1=t2).
  { inv H5; inv H0; auto. }
  subst; do 2 econstructor; eauto.
  (* load *)
  assert (t1=t2).
  { inv H3; inv H0; auto. }
  subst; do 2 econstructor; eauto.
  (* call *)
  exploit Genv.find_funct_inv; eauto.
  intros [b HA]; subst vf.
  destruct (Genv.invert_symbol ge b); inv H0; eexists; eauto; try (econstructor; eauto; fail).
  (* builtin *)
  exploit external_call_receptive; eauto. intros [vres2 [m2 EC2]].
  econstructor; econstructor; eauto.
  (* ifthenelse *)
  inv H0; econstructor. econstructor; eauto.
  (* switch *)
  inv H0. econstructor. econstructor; eauto.
  (* external *)
  exploit external_call_receptive; eauto. intros [vres2 [m2 EC2]].
  exists (Returnstate vres2 k m2). econstructor; eauto.
(* trace length *)
  red; simpl; intros. inv H; simpl; try omega.
  inv H3; simpl; try omega.
  inv H1; simpl; try omega.
  eapply external_call_trace_length; eauto.
  eapply external_call_trace_length; eauto.
Qed.

Lemma semantics2_receptive:
  forall (p: program), receptive (semantics2 p).
Proof.
  intros. unfold semantics2.
  set (ge := globalenv p). constructor; simpl; intros.
(* receptiveness *)
  assert (t1 = E0 -> exists s2, step2 ge s t2 s2).
    intros. subst. inv H0. exists s1; auto.
    inversion H; subst; auto.
  (* store *)
  assert (t1=t2).
  { inv H5; inv H0; auto. }
  subst; do 2 econstructor; eauto.
  (* load *)
  assert (t1=t2).
  { inv H3; inv H0; auto. }
  subst; do 2 econstructor; eauto.
  (* call *)
  exploit Genv.find_funct_inv; eauto.
  intros [b HA]; subst vf.
  destruct (Genv.invert_symbol ge b); inv H0; eexists; eauto; try (econstructor; eauto; fail).
  (* builtin *)
  exploit external_call_receptive; eauto. intros [vres2 [m2 EC2]].
  econstructor; econstructor; eauto.
  (* ifthenelse *)
  inv H0; econstructor. econstructor; eauto.
  (* switch *)
  inv H0. econstructor. econstructor; eauto.
  (* external *)
  exploit external_call_receptive; eauto. intros [vres2 [m2 EC2]].
  exists (Returnstate vres2 k m2). econstructor; eauto.
(* trace length *)
  red; simpl; intros. inv H; simpl; try omega.
  inv H3; simpl; try omega.
  inv H1; simpl; try omega.
  eapply external_call_trace_length; eauto.
  eapply external_call_trace_length; eauto.
Qed.

(* This semantics is determinate *)

(* Copy pasted from Remi *)

Lemma assign_loc_determ:
  forall (ce : composite_env) (ty : type) (m : Memory.Mem.mem) (b : block) (ofs : ptrofs) (v: val) tr1 tr2
         (m1 m2: Memory.Mem.mem),
    assign_loc ce ty m b ofs tr1 v m1 ->
    assign_loc ce ty m b ofs tr2 v m2 ->
    tr1 = tr2 /\ m1 = m2.
Proof.
  intros ce ty m b ofs v tr1 tr2 m1 m2.
  intros E1 E2.
  generalize dependent m2.
  induction E1.
  - intros m2 E2; inversion E2; subst.
    + rewrite H1 in H.
      inversion H.
      rewrite H4 in H2.
      rewrite H2 in H0.
      inversion H0.
      auto.
    + rewrite H1 in H.
      inversion H.
  - intros v2 E2; inversion E2; subst.
    + rewrite H5 in H.
      inversion H. 
    + rewrite H12 in H3.
      inversion H3.
      rewrite H6 in H14.
      rewrite H14 in H4.
      inversion H4.
      auto.
Qed.

Lemma deref_loc_determ:
  forall (ty: type) (m: Memory.Mem.mem) (b: block) (ofs: ptrofs) (v1 v2: val) tr1 tr2,
    deref_loc ty m b ofs tr1 v1 ->
    deref_loc ty m b ofs tr2 v2 ->
    tr1 = tr2 /\ v1 = v2.
Proof.
  intros ty m b ofs v1 v2 tr1 tr2.
  intros E1 E2.
  generalize dependent v2.
  induction E1.
  - intros v2 E2; inversion E2; subst.
    + rewrite H1 in H.
      inversion H.
      rewrite H4 in H2.
      rewrite H2 in H0.
      inversion H0.
      auto.
    + rewrite H1 in H.
      inversion H.
    + rewrite H1 in H.
      inversion H.
  - intros v2 E2; inversion E2; subst.
    + rewrite H0 in H.
      inversion H.
    + auto.
    + auto.
  - intros v2 E2; inversion E2; subst.
    + rewrite H0 in H.
      inversion H.
    + rewrite H0 in H.
      inversion H.
    + auto.
Qed.

Lemma eval_expr_determ:
  forall (ge : genv) (e : env) (le : temp_env) (m : Memory.Mem.mem) x v1 v2,
    eval_expr ge e le m x v1 ->
    eval_expr ge e le m x v2 ->
    v1 = v2
with eval_lvalue_determ:
  forall (ge : genv) (e : env) (le : temp_env) (m : Memory.Mem.mem) x b1 b2 ofs1 ofs2,
    eval_lvalue ge e le m x b1 ofs1 ->
    eval_lvalue ge e le m x b2 ofs2 ->
    b1 = b2 /\ ofs1 = ofs2.
Proof.
  - intros ge e le m x v1 v2.
    intros E1 E2.
    generalize dependent v2.
    induction E1.
    + intros v2 E2; inversion E2; subst.
      * reflexivity.
    + intros v2 E2; inversion E2; subst.
      * reflexivity.
    + intros v2 E2; inversion E2; subst.
      * reflexivity.
    + intros v2 E2; inversion E2; subst.
      * reflexivity.
    + intros v2 E2; inversion E2; subst.
      * rewrite H3 in H. inversion H. auto.
    + intros v2 E2; inversion E2; subst.
      * pose proof eval_lvalue_determ _ _ _ _ _ _ _ _ _ H H3 as [Hloc Hofs].
        subst. reflexivity.
    + intros v2 E2; inversion E2; subst.
      * apply IHE1 in H4.
        rewrite H4 in H.
        rewrite H5 in H.
        inversion H.
        reflexivity.
    + intros v0 E2; inversion E2; subst.
      * apply IHE1_1 in H5.
        apply IHE1_2 in H6.
        rewrite H5, H6 in H.
        rewrite H7 in H.
        inversion H.
        reflexivity.
    + intros v2 E2; inversion E2; subst.
      * apply IHE1 in H2.
        rewrite H2 in H.
        rewrite H4 in H.
        inversion H.
        reflexivity.
    + intros v2 E2; inversion E2; subst.
      * reflexivity.
    + intros v2 E2; inversion E2; subst.
      * reflexivity.
  - intros ge e le m x b1 b2 ofs1 ofs2.
    intros E1 E2.
    generalize dependent ofs2.
    generalize dependent b2.
    induction E1.
    + intros b2 ofs2 E2; inversion E2; subst.
      * rewrite H4 in H.
        inversion H.
        split; reflexivity.
      * rewrite H2 in H.
        inversion H.
    + intros b2 ofs2 E2; inversion E2; subst.
      * rewrite H5 in H.
        inversion H.
      * rewrite H6 in H0.
        inversion H0.
        split; reflexivity.
    + intros b2 ofs2 E2; inversion E2; subst.
      pose proof eval_expr_determ _ _ _ _ _ _ _ H H4 as Hv.
      inversion Hv.
      split; reflexivity.
    + intros b2 ofs2 E2; inversion E2; subst.
      * pose proof eval_expr_determ _ _ _ _ _ _ _ H H6 as Hv.
        inversion Hv.
        rewrite H7 in H0.
        inversion H0. subst.
        rewrite H10 in H1.
        inversion H1. subst.
        rewrite H11 in H2.
        inversion H2.
        split; reflexivity.
      * rewrite H9 in H0.
        inversion H0.
    + intros b2 ofs2 E2; inversion E2; subst.
      * rewrite H6 in H0.
        inversion H0.
      * pose proof eval_expr_determ _ _ _ _ _ _ _ H H5 as Hv.
        inversion Hv.
        split; reflexivity.
Qed.

Lemma eval_exprlist_determ:
  forall (ge : genv) (e : env) (le : temp_env) (m : Memory.Mem.mem) x ty v1,
    eval_exprlist ge e le m x ty v1 ->
    forall v2, eval_exprlist ge e le m x ty v2 ->
          v1 = v2.
Proof.
  induction 1; intros.
  - inv H; auto.
  - inv H2. exploit IHeval_exprlist; eauto.
    intros; subst vl0.
    generalize (eval_expr_determ _ _ _ _ _ _ _ H H7). intros; subst v3.
    assert (v2 = v4) by congruence; subst v4.
    reflexivity.
Qed.

Lemma alloc_variables_determ:
  forall ge e m l e1 m1 e2 m2,
    alloc_variables ge e m l e1 m1 ->
    alloc_variables ge e m l e2 m2 ->
    e1 = e2 /\ m1 = m2.
Proof.
  induction 1; intros.
  - inv H; auto.
  - inv H1. assert (m4 = m1) by congruence; subst.
    assert (b0 = b1) by congruence; subst.
    eapply IHalloc_variables; auto.
Qed.

Lemma semantics2_determinate:
  forall (p: program), determinate (semantics2 p).
Proof.
  intros. econstructor.
  - intros. inv H; inv H0; match goal with
                           | [ H: ?a = ?b \/ ?a = ?c |- _ ] => destruct H; discriminate
                           | _ => try (split; auto; econstructor; fail)
                           end.
    + generalize (eval_expr_determ _ _ _ _ _ _ _ H2 H14). intros; subst v2.
      generalize (eval_lvalue_determ _ _ _ _ _ _ _ _ _ H1 H13). intros [A B]; subst loc0; subst ofs0.
      assert (v1 = v) by congruence. subst v1.
      generalize (assign_loc_determ _ _ _ _ _ _ _ _ _ _ H4 H16). intros [A B]; subst.
      split; auto. inv H4; econstructor.
    + generalize (eval_lvalue_determ _ _ _ _ _ _ _ _ _ H1 H11). intros [A B]; subst.
      assert (v0 = v) by (inv H2; inv H12; congruence). subst v0.
      assert (t1=t2) by (inv H12; inv H2; congruence). subst t2.
      split; auto.
      inv H2; econstructor.
    + inv H1; inv H11.
    + inv H1; inv H10.
    + generalize (eval_expr_determ _ _ _ _ _ _ _ H1 H10). intros; subst.
      split; auto. econstructor.
    + generalize (eval_expr_determ _ _ _ _ _ _ _ H2 H16); intros; subst vf0.
      assert (fd0 = fd) by congruence. subst fd0.
      assert (tyargs0 = tyargs) by congruence. subst.
      generalize (eval_exprlist_determ _ _ _ _ _ _ _ H3 _ H17). intros; subst vargs0.
      split; auto. econstructor.
    + generalize (eval_exprlist_determ _ _ _ _ _ _ _ H1 _ H13). intros; subst vargs0.
      exploit external_call_determ. exact H2. exact H14. intros [A B].
      split; auto. intros; destruct B; auto. subst vres0; subst m'0. auto.
    + inv H7.
    + generalize (eval_expr_determ _ _ _ _ _ _ _ H1 H12). intros; subst v0.
      assert (b0 = b) by congruence; subst b0.
      split; auto. econstructor.
    + inv H9.
    + inv H7.
    + assert (m'0 = m') by congruence; intros; subst.
      split; auto; econstructor.
    + assert (m'0 = m') by congruence; intros; subst.
      generalize (eval_expr_determ _ _ _ _ _ _ _ H1 H11); intros; subst v0.
      assert (v'0 = v') by congruence; subst.
      split; auto. econstructor.
    + inv H1.
    + inv H1.
    + inv H1.
    + assert (m'0 = m') by congruence; intros; subst.
      split; auto; econstructor.
    + inv H1.
    + generalize (eval_expr_determ _ _ _ _ _ _ _ H1 H11); intros; subst v0.
      assert (n0 = n) by congruence; subst.
      split; auto. constructor.
    + inv H9.
    + rewrite H9 in H1; inv H1.
      split; auto. constructor.
    + inv H1; inv H7.
      assert (le0 = le) by congruence; subst.
      generalize (alloc_variables_determ _ _ _ _ _ _ _ _ H8 H3). intros [A B]; subst.
      split; auto. constructor.
    + exploit external_call_determ. exact H1. exact H10. intros [A B].
      split; auto. intros; destruct B; auto. subst vres0; subst m'0. auto.
  - red; intros. inv H; simpl; try omega.
    + inv H3; auto.
    + inv H1; auto.
    + eapply external_call_trace_length; eauto.
    + eapply external_call_trace_length; eauto.
  - intros; inv H; inv H0; f_equal; try congruence.
    assert (ge = ge0) by reflexivity. subst ge0.
    congruence.
  - intros. inv H.
    red; intros. red; intros.
    inv H.
  - intros. inv H; inv H0; auto.
Qed.

Theorem semantics1_receptive:
  forall p, receptive (semantics1 p).
Proof.
  intros; constructor; intros.
  - inv H; match goal with
           | [H: match_traces _ E0 _ |- _] => try (inv H; eexists; econstructor; eauto; fail)
           | _ => idtac
           end.
    + assert (t1=t2).
      { inv H4; inv H0; auto. }
      subst; do 2 econstructor; eauto.
    + assert (t1=t2).
      { inv H2; inv H0; auto. }
      subst t2.
      eexists; econstructor; eauto.
    + eexists; econstructor; eauto.
      inv H0; eauto.
    + exploit external_call_receptive; eauto.
      intros [vres2 [m2 A]].
      eexists; econstructor; eauto.
    + inv H0; eexists; econstructor; eauto.
    + inv H0. eexists. econstructor; eauto.
    + exploit external_call_receptive; eauto.
      intros [vres2 [m2 A]].
      eexists; econstructor; eauto.
  - red; intros. inv H; simpl; try omega.
    + inv H3; auto.
    + inv H1; auto.
    + eapply external_call_trace_length; eauto.
    + eapply external_call_trace_length; eauto.
Qed.

Inductive lbl_stmt_tail: labeled_statements -> nat -> labeled_statements -> Prop :=
  | lstail_O: forall sl,
      lbl_stmt_tail sl O sl
  | lstail_S: forall c s sl n sl',
      lbl_stmt_tail sl n sl' ->
      lbl_stmt_tail (LScons c s sl) (S n) sl'.

Lemma lbl_stmt_tail_determ:
  forall n ls ls1 ls2,
    lbl_stmt_tail ls n ls1 ->
    lbl_stmt_tail ls n ls2 ->
    ls1 = ls2.
Proof.
  induction n; intros.
  - inv H; inv H0; auto.
  - inv H; inv H0. eapply IHn; eauto.
Qed.

Lemma switch_table_default:
  forall sl base,
  exists n,
     lbl_stmt_tail sl n (select_switch_default sl)
  /\ snd (switch_table sl base) = (n + base)%nat.
Proof.
  induction sl; simpl; intros.
- exists O; split. constructor. omega.
- destruct o.
  + destruct (IHsl (S base)) as (n & P & Q). exists (S n); split.
    constructor; auto.
    destruct (switch_table sl (S base)) as [tbl dfl]; simpl in *. omega.
  + exists O; split. constructor.
    destruct (switch_table sl (S base)) as [tbl dfl]; simpl in *. auto.
Qed.

Lemma switch_table_case:
  forall i sl base dfl,
  match select_switch_case i sl with
  | None =>
      switch_target i dfl (fst (switch_table sl base)) = dfl
  | Some sl' =>
      exists n,
         lbl_stmt_tail sl n sl'
      /\ switch_target i dfl (fst (switch_table sl base)) = (n + base)%nat
  end.
Proof.
  induction sl; simpl; intros.
- auto.
- destruct (switch_table sl (S base)) as [tbl1 dfl1] eqn:ST.
  destruct o; simpl.
  rewrite dec_eq_sym. destruct (zeq i z).
  exists O; split; auto. constructor.
  specialize (IHsl (S base) dfl). rewrite ST in IHsl. simpl in *.
  destruct (select_switch_case i sl).
  destruct IHsl as (x & P & Q). exists (S x); split. constructor; auto. omega.
  auto.
  specialize (IHsl (S base) dfl). rewrite ST in IHsl. simpl in *.
  destruct (select_switch_case i sl).
  destruct IHsl as (x & P & Q). exists (S x); split. constructor; auto. omega.
  auto.
Qed.

Lemma switch_table_select:
  forall i sl,
  lbl_stmt_tail sl
                (switch_target i (snd (switch_table sl O)) (fst (switch_table sl O)))
                (select_switch i sl).
Proof.
  unfold select_switch; intros.
  generalize (switch_table_case i sl O (snd (switch_table sl O))).
  destruct (select_switch_case i sl) as [sl'|].
  intros (n & P & Q). replace (n + O)%nat with n in Q by omega. congruence.
  intros E; rewrite E.
  destruct (switch_table_default sl O) as (n & P & Q).
  replace (n + O)%nat with n in Q by omega. congruence.
Qed.

Require Import ConstantTime.
Require Import Behaviors.

Section SEMANTICS_LEAKAGE_COMPATIBLE.

  Variable p: program.

  Definition ge := globalenv p.

  Inductive clight_same_point_cont: cont -> cont -> Prop :=
  | clight_same_point_cont_Kstop:
      clight_same_point_cont Kstop Kstop
  | clight_same_point_cont_Kseq:
      forall s k k',
        clight_same_point_cont k k' ->
        clight_same_point_cont (Kseq s k) (Kseq s k')
  | clight_same_point_cont_Kloop1:
      forall s1 s2 k k',
        clight_same_point_cont k k' ->
        clight_same_point_cont (Kloop1 s1 s2 k) (Kloop1 s1 s2 k')
  | clight_same_point_cont_Kloop2:
      forall s1 s2 k k',
        clight_same_point_cont k k' ->
        clight_same_point_cont (Kloop2 s1 s2 k) (Kloop2 s1 s2 k')
  | clight_same_point_cont_Kswitch:
      forall k k',
        clight_same_point_cont k k' ->
        clight_same_point_cont (Kswitch k) (Kswitch k')
  | clight_same_point_cont_Kcall:
      forall optid f e e' te te' k k' (He: e = e'),
        clight_same_point_cont k k' ->
        clight_same_point_cont (Kcall optid f e te k) (Kcall optid f e' te' k').

  Lemma clight_same_point_cont_call_cont:
    forall k k',
      clight_same_point_cont k k' ->
      clight_same_point_cont (call_cont k) (call_cont k').
  Proof.
    induction 1; simpl; eauto.
    - econstructor.
    - econstructor; eauto.
  Qed.

  Inductive clight_same_point: state -> state -> Prop :=
  | clight_same_point_state:
      forall f s k k' e e' te te' m m' (Hnb: Mem.nextblock m = Mem.nextblock m') (He: e = e'),
        clight_same_point_cont k k' ->
        clight_same_point (State f s k e te m) (State f s k' e' te' m')
  | clight_same_point_callstate:
      forall fd args args' k k' m m' (Hnb: Mem.nextblock m = Mem.nextblock m'),
        clight_same_point_cont k k' ->
        clight_same_point (Callstate fd args k m) (Callstate fd args' k' m')
  | clight_same_point_returnstate:
      forall v v' k k' m m' (Hnb: Mem.nextblock m = Mem.nextblock m'),
        clight_same_point_cont k k' ->
        clight_same_point (Returnstate v k m) (Returnstate v' k' m').

  Lemma clight_same_point_cont_commutative:
    forall k k',
      clight_same_point_cont k k' ->
      clight_same_point_cont k' k.
  Proof.
    induction 1; econstructor; eauto.
  Qed.

  Lemma clight_same_point_commutative:
    forall s s',
      clight_same_point s s' ->
      clight_same_point s' s.
  Proof.
    intros; inv H; econstructor; try (eapply clight_same_point_cont_commutative; eauto); eauto.
  Qed.

  Lemma find_label_none:
    forall lbl s k,
      find_label lbl s k = None ->
      forall k', find_label lbl s k' = None
  with find_label_ls_none:
         forall lbl ls k,
           find_label_ls lbl ls k = None ->
           forall k', find_label_ls lbl ls k' = None.
  Proof.
    { clear find_label_none.
      induction s; intros; simpl in H; simpl; auto.
      - case_eq (find_label lbl s1 (Kseq s2 k)); intros.
        + rewrite H0 in H. inv H.
        + exploit IHs1; eauto.
          intro HA. rewrite HA.
          rewrite H0 in H. eapply IHs2; eauto.
      - case_eq (find_label lbl s1 k); intros.
        + rewrite H0 in H. inv H.
        + exploit IHs1; eauto.
          intro HA. rewrite HA.
          rewrite H0 in H. eapply IHs2; eauto.
      - case_eq (find_label lbl s1 (Kloop1 s1 s2 k)); intros.
        + rewrite H0 in H. inv H.
        + exploit IHs1; eauto.
          intro HA. rewrite HA.
          rewrite H0 in H. eapply IHs2; eauto.
      - eapply find_label_ls_none; eauto.
      - destruct (ident_eq lbl l); try congruence.
        eapply IHs; eauto. }
    { clear find_label_ls_none.
      induction ls; intros; simpl in H; simpl; auto.
      case_eq (find_label lbl s (Kseq (seq_of_labeled_statement ls) k)); intros.
      - rewrite H0 in H. inv H.
      - rewrite H0 in H.
        exploit find_label_none; eauto.
        intro HA; rewrite HA.
        eapply IHls; eauto. }
  Qed.

  Lemma find_label_same_point':
    forall lbl s k k' s1 k1,
      find_label lbl s k = Some (s1, k1) ->
      clight_same_point_cont k k' ->
      exists k2, find_label lbl s k' = Some (s1, k2) /\ clight_same_point_cont k1 k2
  with find_label_ls_same_point':
         forall lbl ls k k' s1 k1,
           find_label_ls lbl ls k = Some (s1, k1) ->
           clight_same_point_cont k k' ->
           exists k2, find_label_ls lbl ls k' = Some (s1, k2) /\ clight_same_point_cont k1 k2.
  Proof.
    { clear find_label_same_point'.
      induction s; intros; simpl in H; try congruence.
      - simpl. case_eq (find_label lbl s1 (Kseq s2 k)); intros.
        + rewrite H1 in H. inv H.
          exploit IHs1; eauto.
          * econstructor; eauto.
          * intros [k2 [HA HB]]. rewrite HA. eauto.
        + rewrite H1 in H.
          exploit IHs2; eauto.
          intros [k2 [HA HB]]. rewrite HA; eauto.
          exploit find_label_none; eauto. intro HC; rewrite HC.
          eauto.
      - simpl. case_eq (find_label lbl s1 k); intros.
        + rewrite H1 in H. inv H.
          exploit IHs1; eauto.
          intros [k2 [HA HB]]. rewrite HA. eauto.
        + rewrite H1 in H.
          exploit IHs2; eauto.
          intros [k2 [HA HB]]. rewrite HA; eauto.
          exploit find_label_none; eauto. intro HC; rewrite HC.
          eauto.
      - simpl. case_eq (find_label lbl s1 (Kloop1 s1 s2 k)); intros.
        + rewrite H1 in H. inv H.
          exploit IHs1; eauto.
          * econstructor; eauto.
          * intros [k2 [HA HB]]. rewrite HA. eauto.
        + rewrite H1 in H.
          exploit IHs2; eauto.
          * econstructor; eauto.
          * intros [k2 [HA HB]]. rewrite HA; eauto.
            exploit find_label_none; eauto. intro HC; rewrite HC.
            eauto.
      - simpl. eapply find_label_ls_same_point'; eauto.
        econstructor; eauto.
      - simpl. destruct (ident_eq lbl l); eauto.
        inv H. eauto. }
    { clear find_label_ls_same_point'.
      induction ls; intros; simpl; simpl in H; try congruence.
      case_eq (find_label lbl s (Kseq (seq_of_labeled_statement ls) k)); intros.
      - rewrite H1 in H. inv H.
        exploit find_label_same_point'; eauto.
        + econstructor; eauto.
        + intros [k2 [HA HB]]. rewrite HA. eauto.
      - rewrite H1 in H. exploit IHls; eauto.
        intros [k2 [HA HB]]. rewrite HA; eauto.
        exploit find_label_none; eauto.
        intro HC; rewrite HC; eauto. }
  Qed.

  Lemma assign_loc_nextblock:
    forall ce ty m b ofs t v m',
      assign_loc ce ty m b ofs t v m' ->
      Mem.nextblock m = Mem.nextblock m'.
  Proof.
    intros; inv H.
    - exploit Mem.nextblock_store; eauto.
    - exploit Mem.nextblock_storebytes; eauto.
  Qed.

  Lemma alloc_variables_same:
    forall ge idtyl e m1 m2 e1 e2 m1' m2',
      alloc_variables ge e m1 idtyl e1 m1' ->
      alloc_variables ge e m2 idtyl e2 m2' ->
      Mem.nextblock m1 = Mem.nextblock m2 ->
      e1 = e2 /\ Mem.nextblock m1' = Mem.nextblock m2'.
  Proof.
    induction idtyl; intros.
    - inv H; inv H0; auto.
    - inv H; inv H0.
      generalize (Mem.alloc_result _ _ _ _ _ H6). intros A.
      generalize (Mem.alloc_result _ _ _ _ _ H10). intros B.
      assert (b1 = b0) by congruence. subst b0. subst b1.
      rewrite H1 in H9.
      exploit (IHidtyl _ _ _ _ _ _ _ H9 H11); eauto.
      rewrite (Mem.nextblock_alloc _ _ _ _ _ H6).
      rewrite (Mem.nextblock_alloc _ _ _ _ _ H10).
      congruence.
  Qed.

  Lemma bind_parameters_nextblock:
    forall ge e m idtyl vl m',
      bind_parameters ge e m idtyl vl m' ->
      Mem.nextblock m = Mem.nextblock m'.
  Proof.
    induction 1; auto.
    erewrite assign_loc_nextblock; eauto.
  Qed.

  Lemma clight_same_point_same_leak_same_target1:
    forall a a' b b' t,
      leak_only_step step1 ge a t b ->
      leak_only_step step1 ge a' t b' ->
      clight_same_point a a' ->
      clight_same_point b b'.
  Proof.
    intros a a' b b' t HA HB HC.
    inv HA; inv HB.
    rename H into HA.
    rename H1 into HB.
    rename H0 into Heq.
    inv HC.
    - inv HA; inv HB;
        try (inv H; econstructor; eauto; fail);
        try (econstructor; eauto; fail);
        try (constructor; constructor; auto; fail);
        try (match goal with
               | [ H1 : clight_same_point_cont _ ?k,
                        H2 : is_call_cont ?k |- _ ] => inv H1; inv H2; fail
             end);
        try (match goal with
               | [ H1 : clight_same_point_cont ?k _,
                        H2 : is_call_cont ?k |- _ ] => inv H1; inv H2; fail
             end);
        try (match goal with
             | [ H: _ = _ \/ _ = _ |- _] => inv H; congruence; fail
             | [ H: clight_same_point_cont ?k1 ?k2 |- _] => match k1 with
                                                          | Kseq _ _ => match k2 with
                                                                       | Kseq _ _ => idtac
                                                                       | _ => inv H; fail
                                                                       end
                                                          | Kstop => match k2 with
                                                                    | Kstop => idtac
                                                                    | _ => inv H; fail
                                                                    end
                                                          | Kloop1 _ _ _ => match k2 with
                                                                           | Kloop1 _ _ _ => idtac
                                                                           | _ => inv H; fail
                                                                           end
                                                          | Kloop2 _ _ _ => match k2 with
                                                                           | Kloop2 _ _ _ => idtac
                                                                           | _ => inv H; fail
                                                                           end
                                                          | Kswitch _ => match k2 with
                                                                        | Kswitch _ => idtac
                                                                        | _ => inv H; fail
                                                                        end
                                                          | Kcall _ _ _ _ _ => match k2 with
                                                                              | Kcall _ _ _ _ _ => idtac
                                                                              | _ => inv H; fail
                                                                              end
                                                          end
             end).
      + econstructor; eauto.
        rewrite <- (assign_loc_nextblock _ _ _ _ _ _ _ _ H11).
        rewrite <- (assign_loc_nextblock _ _ _ _ _ _ _ _ H16). auto.
      + exploit Genv.find_funct_inv; eauto. intros [b' HA']. subst vf0.
        generalize (Genv.find_funct_inv _ _ H11). intros [b HA]. subst vf.
        simpl in H11, H18. destruct (Ptrofs.eq_dec Ptrofs.zero Ptrofs.zero); try congruence.
        inv Heq. assert (fd0 = fd) by congruence; subst fd0.
        econstructor; eauto.
        econstructor; eauto.
      + inv Heq.
        econstructor; eauto.
        replace t0 with t in H9 by congruence.
        rewrite (ec_determ_alloc (external_call_spec _) _ _ _ _ _ _ _ _ _ _ H9 H14 Hnb). reflexivity.
      + econstructor; eauto. econstructor; eauto.
      + inv Heq. econstructor; eauto.
      + econstructor; eauto. econstructor; eauto.
      + inv H. constructor; eauto. constructor. auto.
      + econstructor.
        rewrite <- (Mem.nextblock_free_list _ _ _ H8).
        rewrite <- (Mem.nextblock_free_list _ _ _ H7). auto.
        eapply clight_same_point_cont_call_cont; eauto.
      + econstructor.
        rewrite <- (Mem.nextblock_free_list _ _ _ H10).
        rewrite <- (Mem.nextblock_free_list _ _ _ H13). auto.
        eapply clight_same_point_cont_call_cont; eauto.
      + econstructor; eauto.
        rewrite <- (Mem.nextblock_free_list _ _ _ H10).
        rewrite <- (Mem.nextblock_free_list _ _ _ H9). auto.
      + replace (select_switch n sl) with (select_switch n0 sl).
        * econstructor; eauto. econstructor; eauto.
        * eapply lbl_stmt_tail_determ.
          { eapply switch_table_select. }
          { inv Heq. rewrite H1. eapply switch_table_select. }
      + revert H8; intro H8.
        exploit find_label_same_point'; eauto.
        * eapply clight_same_point_cont_call_cont; eauto.
        * intros [k2 [HA HB]].
          rewrite HA in H9; inv H9.
          econstructor; eauto.
    - inv HA; inv HB.
      + inv H6. inv H7.
        generalize (alloc_variables_same _ _ _ _ _ _ _ _ _ H1 H4 Hnb). intros [A B].
        econstructor; eauto.
        rewrite <- (bind_parameters_nextblock _ _ _ _ _ _ H5).
        rewrite <- (bind_parameters_nextblock _ _ _ _ _ _ H2).
        auto.
      + econstructor; eauto.
        replace t0 with t in H6 by congruence.
        rewrite (ec_determ_alloc (external_call_spec _) _ _ _ _ _ _ _ _ _ _ H6 H10 Hnb). reflexivity.
    - inv HA; inv HB; inv H; econstructor; eauto.
  Qed.

  Lemma clight_same_point_same_leak_same_target2:
    forall a a' b b' t,
      leak_only_step step2 ge a t b ->
      leak_only_step step2 ge a' t b' ->
      clight_same_point a a' ->
      clight_same_point b b'.
  Proof.
    intros a a' b b' t HA HB HC.
    inv HA; inv HB.
    rename H into HA.
    rename H1 into HB.
    rename H0 into Heq.
    inv HC.
    - inv HA; inv HB;
        try (inv H; econstructor; eauto; fail);
        try (econstructor; eauto; fail);
        try (constructor; constructor; auto; fail);
        try (match goal with
               | [ H1 : clight_same_point_cont _ ?k,
                        H2 : is_call_cont ?k |- _ ] => inv H1; inv H2; fail
             end);
        try (match goal with
               | [ H1 : clight_same_point_cont ?k _,
                        H2 : is_call_cont ?k |- _ ] => inv H1; inv H2; fail
             end);
        try (match goal with
             | [ H: _ = _ \/ _ = _ |- _] => inv H; congruence; fail
             | [ H: clight_same_point_cont ?k1 ?k2 |- _] => match k1 with
                                                          | Kseq _ _ => match k2 with
                                                                       | Kseq _ _ => idtac
                                                                       | _ => inv H; fail
                                                                       end
                                                          | Kstop => match k2 with
                                                                    | Kstop => idtac
                                                                    | _ => inv H; fail
                                                                    end
                                                          | Kloop1 _ _ _ => match k2 with
                                                                           | Kloop1 _ _ _ => idtac
                                                                           | _ => inv H; fail
                                                                           end
                                                          | Kloop2 _ _ _ => match k2 with
                                                                           | Kloop2 _ _ _ => idtac
                                                                           | _ => inv H; fail
                                                                           end
                                                          | Kswitch _ => match k2 with
                                                                        | Kswitch _ => idtac
                                                                        | _ => inv H; fail
                                                                        end
                                                          | Kcall _ _ _ _ _ => match k2 with
                                                                              | Kcall _ _ _ _ _ => idtac
                                                                              | _ => inv H; fail
                                                                              end
                                                          end
             end).
      + econstructor; eauto.
        rewrite <- (assign_loc_nextblock _ _ _ _ _ _ _ _ H11).
        rewrite <- (assign_loc_nextblock _ _ _ _ _ _ _ _ H16). auto.
      + exploit Genv.find_funct_inv; eauto. intros [b' HA']. subst vf0.
        generalize (Genv.find_funct_inv _ _ H11). intros [b HA]. subst vf.
        simpl in H11, H18. destruct (Ptrofs.eq_dec Ptrofs.zero Ptrofs.zero); try congruence.
        inv Heq. assert (fd0 = fd) by congruence; subst fd0.
        econstructor; eauto.
        econstructor; eauto.
      + inv Heq.
        econstructor; eauto.
        replace t0 with t in H9 by congruence.
        rewrite (ec_determ_alloc (external_call_spec _) _ _ _ _ _ _ _ _ _ _ H9 H14 Hnb). reflexivity.
      + econstructor; eauto. econstructor; eauto.
      + inv Heq. econstructor; eauto.
      + econstructor; eauto. econstructor; eauto.
      + inv H. constructor; eauto. constructor. auto.
      + econstructor.
        rewrite <- (Mem.nextblock_free_list _ _ _ H8).
        rewrite <- (Mem.nextblock_free_list _ _ _ H7). auto.
        eapply clight_same_point_cont_call_cont; eauto.
      + econstructor.
        rewrite <- (Mem.nextblock_free_list _ _ _ H10).
        rewrite <- (Mem.nextblock_free_list _ _ _ H13). auto.
        eapply clight_same_point_cont_call_cont; eauto.
      + econstructor; eauto.
        rewrite <- (Mem.nextblock_free_list _ _ _ H10).
        rewrite <- (Mem.nextblock_free_list _ _ _ H9). auto.
      + replace (select_switch n sl) with (select_switch n0 sl).
        * econstructor; eauto. econstructor; eauto.
        * eapply lbl_stmt_tail_determ.
          { eapply switch_table_select. }
          { inv Heq. rewrite H1. eapply switch_table_select. }
      + revert H8; intro H8.
        exploit find_label_same_point'; eauto.
        * eapply clight_same_point_cont_call_cont; eauto.
        * intros [k2 [HA HB]].
          rewrite HA in H9; inv H9.
          econstructor; eauto.
    - inv HA; inv HB.
      + inv H6. inv H7.
        generalize (alloc_variables_same _ _ _ _ _ _ _ _ _ H3 H9 Hnb). intros [A B].
        econstructor; eauto.
      + econstructor; eauto.
        replace t0 with t in H6 by congruence.
        rewrite (ec_determ_alloc (external_call_spec _) _ _ _ _ _ _ _ _ _ _ H6 H10 Hnb). reflexivity.
    - inv HA; inv HB; inv H; econstructor; eauto.
  Qed.

  Lemma clight_same_point_final_nostep1:
    forall s s' r,
      clight_same_point s s' ->
      final_state s r ->
      Nostep (leak_only_semantics (semantics1 p)) s'.
  Proof.
    intros s s' r Hsp Hfs t s'' Hs.
    inv Hfs; inv Hsp; inv Hs.
    inv H.
    inv H3.
  Qed.

  Lemma clight_same_point_final_nostep2:
    forall s s' r,
      clight_same_point s s' ->
      final_state s r ->
      Nostep (leak_only_semantics (semantics2 p)) s'.
  Proof.
    intros s s' r Hsp Hfs t s'' Hs.
    inv Hfs; inv Hsp; inv Hs.
    inv H.
    inv H3.
  Qed.

  Lemma clight_same_point_same_leak_length:
    forall a a' b b' t t',
      leak_only_step step1 ge a t b ->
      leak_only_step step1 ge a' t' b' ->
      clight_same_point a a' ->
      length t = length t'.
  Proof.
    intros. inv H; inv H0. inv H1.
    - inv H; inv H2; simpl; auto;
        try (match goal with
             | [ H: _ = _ \/ _ = _ |- _] => inv H; congruence; fail
             end).
      + inv H17; inv H13; simpl; congruence.
      + inv H13; inv H11; simpl; congruence.
      + inv H12; inv H10.
      + inv H11; inv H10.
      + rewrite (ec_trace_leak_only (external_call_spec ef)) with (1:=H15).
        rewrite (ec_trace_leak_only (external_call_spec ef)) with (1:=H11).
        reflexivity.
    - inv H2; inv H; auto.
      rewrite (ec_trace_leak_only (external_call_spec ef)) with (1:=H8).
      rewrite (ec_trace_leak_only (external_call_spec ef)) with (1:=H11).
      reflexivity.
    - inv H2; inv H; auto.
  Qed.

  Lemma clight_same_point_same_leak_length2:
    forall a a' b b' t t',
      leak_only_step step2 ge a t b ->
      leak_only_step step2 ge a' t' b' ->
      clight_same_point a a' ->
      length t = length t'.
  Proof.
    intros. inv H; inv H0. inv H1.
    - inv H; inv H2; simpl; auto;
        try (match goal with
             | [ H: _ = _ \/ _ = _ |- _] => inv H; congruence; fail
             end).
      + inv H17; inv H13; simpl; congruence.
      + inv H13; inv H11; simpl; congruence.
      + inv H12; inv H10.
      + inv H11; inv H10.
      + rewrite (ec_trace_leak_only (external_call_spec ef)) with (1:=H15).
        rewrite (ec_trace_leak_only (external_call_spec ef)) with (1:=H11).
        reflexivity.
    - inv H; inv H2; auto.
      rewrite (ec_trace_leak_only (external_call_spec ef)) with (1:=H8).
      rewrite (ec_trace_leak_only (external_call_spec ef)) with (1:=H11).
      reflexivity.
    - inv H; inv H2; auto.
  Qed.

  Inductive initial_state_from_world (w:world): state -> Prop :=
  | initial_state_fw_intro: forall b f m0,
      let ge := Genv.globalenv p in
      init_mem_with_world p w = Some m0 ->
      Genv.find_symbol ge p.(prog_main) = Some b ->
      Genv.find_funct_ptr ge b = Some f ->
      type_of_fundef f = Tfunction Tnil type_int32s cc_default ->
      initial_state_from_world w (Callstate f nil Kstop m0).

  Lemma clight_initial_state_from_world_is_functional:
      forall w s s', initial_state_from_world w s -> initial_state_from_world w s' -> s = s'.
  Proof.
    intros w s s' Hi Hi'.
    inv Hi; inv Hi'.
    unfold ge0, ge1 in *.
    congruence.
  Qed.

  Definition clight_semantics_from_world1:
    semantics_from_world (leak_only_semantics (semantics1 p)).
  Proof.
    econstructor.
    - instantiate (1 := initial_state_from_world).
      intros w s s' H H0.
      eapply clight_initial_state_from_world_is_functional; eauto.
    - simpl; intros s; split; intros []; econstructor; eassumption.
  Defined.

  Definition clight_semantics_from_world2:
    semantics_from_world (leak_only_semantics (semantics2 p)).
  Proof.
    econstructor.
    - instantiate (1 := initial_state_from_world).
      intros w s s' H H0.
      eapply clight_initial_state_from_world_is_functional; eauto.
    - simpl; intros s; split; intros []; econstructor; eassumption.
  Defined.

  Definition clight_semantics_leakage_compatible1:
    semantics_leakage_compatible (leak_only_semantics (semantics1 p)).
  Proof.
    set (same_point := clight_same_point).
    econstructor.
    - instantiate (1 := same_point).
      intros; eapply clight_same_point_commutative; eauto.
    - intros; eapply clight_same_point_same_leak_same_target1; eauto.
    - intros; eapply clight_same_point_same_leak_length; eauto.
    - instantiate (1 := clight_semantics_from_world1).
      simpl. intros w w' s s' ok_s ok_s' H1 H2.
      inv H1; inv H2.
      unfold ge0, ge1 in *.
      assert (f=f0) by congruence.
      subst; repeat constructor.
      rewrite <- (init_mem_genv_next _ _ _ _ _ H), <- (init_mem_genv_next _ _ _ _ _ H1).
      reflexivity.
    - intros; eapply clight_same_point_final_nostep1; eauto.
  Defined.

  Definition clight_semantics_leakage_compatible2:
    semantics_leakage_compatible (leak_only_semantics (semantics2 p)).
  Proof.
    set (same_point := clight_same_point).
    econstructor.
    - instantiate (1 := same_point).
      intros; eapply clight_same_point_commutative; eauto.
    - intros; eapply clight_same_point_same_leak_same_target2; eauto.
    - intros; eapply clight_same_point_same_leak_length2; eauto.
    - instantiate (1 := clight_semantics_from_world2).
      simpl. intros w w' s s' ok_s ok_s' H1 H2.
      inv H1; inv H2.
      unfold ge0, ge1 in *.
      assert (f=f0) by congruence.
      subst; repeat constructor.
      rewrite <- (init_mem_genv_next _ _ _ _ _ H), <- (init_mem_genv_next _ _ _ _ _ H1).
      reflexivity.
    - intros; eapply clight_same_point_final_nostep2; eauto.
  Defined.

End SEMANTICS_LEAKAGE_COMPATIBLE.

