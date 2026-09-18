(** A few useful functions and lemmas missing from CompCert.
*)
From Coq
Require Import Utf8 ssreflect.

From compcert
Require Import Globalenvs.
Import Coqlib Integers Values AST Memory.

Definition arbitrary_positive : positive.
Proof.
  exact 1%positive.
Qed.

Definition pointer_block_of_val (v: val) : block :=
  if v is Vptr b _ then b else arbitrary_positive.

Section GENV.

Context {F V: Type} (ge: Genv.t F V).

Lemma genv_find_functI vf fd :
  Genv.find_funct ge vf = Some fd ->
  vf = Vptr (pointer_block_of_val vf) Ptrofs.zero /\ Genv.find_funct_ptr ge (pointer_block_of_val vf) = Some fd.
Proof.
  case: vf => //= b ofs.
  by case: Ptrofs.eq_dec => // ->.
Qed.

Lemma invert_symbol_injective b b' n :
  Genv.invert_symbol ge b' = Genv.invert_symbol ge b ->
  Genv.invert_symbol ge b = Some n ->
  b' = b.
Proof.
  intros e ok_b.
  suff: Some b = Some b' by case.
  rewrite - (Genv.invert_find_symbol _ _ ok_b).
  rewrite - e in ok_b.
  exact: (Genv.invert_find_symbol _ _ ok_b).
Qed.

Definition block_of_symbol (f: ident) : block :=
  if Genv.find_symbol ge f is Some b then b else arbitrary_positive.

End GENV.

Lemma snd_mem_allocE m lo hi :
  snd (Mem.alloc m lo hi) = Mem.nextblock m.
Proof. reflexivity. Qed.

Lemma mem_loadvI {κ m ptr v} :
  Mem.loadv κ m ptr = Some v ->
  match ptr with
  | Vptr b ofs => Mem.load κ m b (Ptrofs.unsigned ofs) = Some v
  | _ => False
  end.
Proof. now case ptr. Qed.

Lemma mem_storevI {κ m ptr v m'} :
  Mem.storev κ m ptr v = Some m' ->
  exists b, exists2 ofs, ptr = Vptr b ofs & Mem.store κ m b (Ptrofs.unsigned ofs) v = Some m'.
Proof. case ptr => //= b i <-; eauto. Qed.

Lemma mem_loadv_lessdef {κ m ptr v ptr'} :
  Mem.loadv κ m ptr = Some v ->
  Val.lessdef ptr ptr' ->
  ptr' = ptr.
Proof.
  intros h; apply mem_loadvI in h; revert h; case ptr; try easy.
  intros b ofs _ h; inv h; reflexivity.
Qed.

Lemma mem_storev_lessdef {κ m ptr v m' ptr'} :
  Mem.storev κ m ptr v = Some m' ->
  Val.lessdef ptr ptr' ->
  ptr' = ptr.
Proof.
  case/mem_storevI => b [ ofs -> _] h; inv h; reflexivity.
Qed.

Lemma Z_to_nat_unsignedI {x y: int} :
  Z.to_nat (Int.unsigned x) = Z.to_nat (Int.unsigned y) ->
  Int.unsigned x = Int.unsigned y.
Proof. apply Z2Nat.inj; apply Int.unsigned_range. Qed.

Set Implicit Arguments.

Section BUILTIN_RES.

Context (A: Type) (f: A → bool).

Fixpoint all_builtin_res (r: builtin_res A) : bool :=
  match r with
  | BR x => f x
  | BR_none => true
  | BR_splitlong hi lo => if all_builtin_res hi then all_builtin_res lo else false
  end.

End BUILTIN_RES.

Section FORALLB.

Context (A: Type) (p: A → bool).

Lemma forallb_consI a m :
  forallb p (a :: m) = true →
  p a = true /\ forallb p m = true.
Proof. exact: andb_prop. Qed.

End FORALLB.

Section INT_EQP.

Lemma int_eqP i j : reflect (i = j) (Int.eq i j).
Proof. by case: (Int.eq _ _) (Int.eq_spec i j); constructor. Qed.

Lemma long_eqP i j : reflect (i = j) (Int64.eq i j).
Proof. by case: (Int64.eq _ _) (Int64.eq_spec i j); constructor. Qed.

Lemma ptrofs_eqP i j : reflect (i = j) (Ptrofs.eq i j).
Proof. by case: (Ptrofs.eq _ _) (Ptrofs.eq_spec i j); constructor. Qed.

End INT_EQP.

Section VAL_EQB.
Import Floats.

Definition val_eqb (x y: val) : bool :=
  match x with
  | Vundef => if y is Vundef then true else false
  | Vint i => if y is Vint j then Int.eq i j else false
  | Vlong i => if y is Vlong j then Int64.eq i j else false
  | Vfloat f => if y is Vfloat g then Float.eq_dec f g else false
  | Vsingle f => if y is Vsingle g then Float32.eq_dec f g else false
  | Vptr b o => if y is Vptr c p then Pos.eqb b c && Ptrofs.eq o p else false
  end.

Lemma val_eqP x y : reflect (x = y) (val_eqb x y).
Proof.
  case: x y => [ | i | i | f | f | b o ] [ | j | j | g | g | c p ];
  try (constructor; (reflexivity || refine (λ k : _ = _, let: eq_refl := k in I))).
  all: rewrite /=.
  - case: int_eqP; constructor; congruence.
  - case: long_eqP; constructor; congruence.
  - case: Float.eq_dec; constructor; congruence.
  - case: Float32.eq_dec; constructor; congruence.
  - case: Pos.eqb_spec; last by constructor; congruence.
    move => -> /=.
    case: ptrofs_eqP; constructor; congruence.
Qed.

End VAL_EQB.

Section LISTS.
  Context (A B: Type) (w: A) (f: A -> B).

  Lemma repeat_add (x y: nat) :
    repeat w (x + y) = repeat w x ++ repeat w y.
  Proof. by elim: x => //= x ->. Qed.

  Definition is_nil (m: list A) : bool :=
    if m is nil then true else false.

  Lemma is_nil_cat (m n: list A) :
    is_nil (m ++ n) = is_nil m && is_nil n.
  Proof. by case: m. Qed.

  Fixpoint omap (m: list (option A)) : list B :=
    match m with
    | nil => nil
    | None :: m' => omap m'
    | Some a :: m' => f a :: omap m'
    end.

  Lemma omapE x m :
    omap (x :: m) = match x with None => nil | Some a => f a :: nil end ++ omap m.
  Proof. case x; reflexivity. Qed.

  Lemma filter_OOTA (p: A -> bool) m x :
    filter p m = x :: m -> False.
  Proof.
    move => h.
    move: (filter_length p m); rewrite h /=.
    Psatz.lia.
  Qed.

End LISTS.

Lemma omap_repeat A B (f: A -> B) d n :
  omap f (repeat d n) = if d is Some a then repeat (f a) n else nil.
Proof. by elim: n => [ | n ]; case: d => [ a | ] // /= ->. Qed.

Section I.
  Lemma pairI (X Y: Type) (p q: X * Y) :
    p = q ->
    let: (x, y) := p in
    x = fst q /\ y = snd q.
  Proof. by move => <-; case: p. Qed.

  Lemma optionI (X: Type) (a b: option X) :
    a = b ->
    if a is Some x then if b is Some y then x = y else False else if b is None then True else False.
  Proof. by move => <-; case: a. Qed.

  Lemma seqI (X: Type) (a b: list X) :
    a = b ->
    if a is x :: a' then if b is y :: b' then x = y /\ a' = b' else False else if b is nil then True else False.
  Proof. by move => <-; case: a. Qed.

End I.
