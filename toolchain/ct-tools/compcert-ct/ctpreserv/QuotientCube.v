(** Two-dimensional lemma implying constant-time preservation.

This diagram exploits the same-point relations at source and target levels: if
for each source step, the number of corresponding target steps and their leakage
can be predicted only from the quotiented states and the source leakage, then
the whole target leakage trace can be predicted from the initial world and
source leakage trace.

*)

From Coq Require ssrbool.
Import ssreflect ssrfun ssrbool.

Require ConstantTime.
Require Import Fu MoreSimulation.
Import Relations.
Import Determinism Smallstep.
Import AST Events Globalenvs.
Import ConstantTime.

Set Primitive Projections.
Set Implicit Arguments.

Section Section.

Context
  (P Q: semantics)
  (semP: semantics_leakage_compatible P)
  (semQ: semantics_leakage_compatible Q)
  (cfP cfQ: Type)
.

Record data := Data {
  measure: state P -> nat;
  cf_of_stateP: state P -> cfP;
  cf_of_stateQ: state Q -> cfQ;
  target_leakage: cfP -> cfQ -> trace -> list (option event);
  match_states: state P -> state Q -> Prop;
}.

Context (D: data).

Record spec := Spec {
  determP: sem_deterministic P;
  determQ: sem_deterministic Q;
  same_point_cfP : forall p p', same_point semP p p' <-> D.(cf_of_stateP) p = D.(cf_of_stateP) p';
  same_point_cfQ : forall q q', same_point semQ q q' <-> D.(cf_of_stateQ) q = D.(cf_of_stateQ) q';

  match_initial_states : forall w p,
      initial_state_from_world semP w p ->
      exists q,
        [/\ initial_state_from_world semQ w q,
         D.(match_states) p q &
         forall tr p', Step P p tr p' -> 1 = length (D.(target_leakage) (D.(cf_of_stateP) p) (D.(cf_of_stateQ) q) tr) ];

  match_final_states:
    forall p q r,
      D.(match_states) p q ->
      final_state P p r -> final_state Q q r;

  simulation:
     forall p t p',
       Step P p t p' ->
       forall q,
         D.(match_states) p q ->
         let cf := D.(cf_of_stateP) p in
         let cf' := D.(cf_of_stateQ) q in
         let n := D.(target_leakage) cf cf' t in
         if is_nil n
         then (D.(measure) p' < D.(measure) p)%nat /\ t = E0 /\ D.(match_states) p' q
         else
           let t' := omap id n in
           leak_erase t = leak_erase t' /\
           exists2 q', StarN Q (length n) q t' q' & D.(match_states) p' q';

  public_preserved: Senv.public_symbol (symbolenv Q) =1 Senv.public_symbol (symbolenv P);
}.

Context (correct: spec).

Let index := nat.

Variant ms : index -> state P -> state Q -> nat -> Prop :=
| MS n p q :
    D.(match_states) p q ->
    (forall tr p',
        Step P p tr p' ->
        n = length (D.(target_leakage) (D.(cf_of_stateP) p) (D.(cf_of_stateQ) q) tr)) ->
    ms (D.(measure) p) p q n.

Lemma msI i p q n :
  ms i p q n ->
  [/\ i = D.(measure) p,
   D.(match_states) p q & (forall tr p', Step P p tr p' -> n = length (D.(target_leakage) (D.(cf_of_stateP) p) (D.(cf_of_stateQ) q) tr)) ].
Proof. by case; split. Qed.

Lemma counting_fsim :
  counting_fsim_properties P Q index lt ms 1 semP semQ.
Proof.
  constructor.
  - exact: Wf_nat.lt_wf.
  - by move => w p /correct.(match_initial_states) [q] [???]; exists (D.(measure) p), q.
  - move => _ p q r n /msI[] _ pq _; exact: correct.(match_final_states).
  - (* simulation *)
    move => p t p' ptp' _ q n /msI[-> pq hn].
    have -> := hn _ _ ptp' => { hn n }.
    have /= := correct.(simulation) _ _ _ ptp' _ pq.
    case: (D.(target_leakage) _ _ _) => /= [ | x y ].
    + case => p'p [ ? p'q ]; subst t.
      exists (D.(measure) p') => //.
      exists q, E0; first exact: starN_refl.
      case: (Classical_Prop.classic (exists t' p'', Step P p' t' p'')).
      * case => [ t' [ p'' p't'p'' ] ].
        exists (length (D.(target_leakage) (D.(cf_of_stateP) p') (D.(cf_of_stateQ) q) t')).
        by apply: MS => // ? ? /(det_step _ correct.(determP) _ _ _ _ _ p't'p'') [_ <-].
      * move => k; exists 0.
        by apply: MS => // ???; elim: k; eauto.
    + case => t_xy [q' qq' p'q'].
      exists (D.(measure) p') => //.
      exists q', (omap id (x :: y)) => //.
      case: (Classical_Prop.classic (exists t' p'', Step P p' t' p'')).
      * case => [ t' [ p'' p't'p'' ] ].
        exists (length (D.(target_leakage) (D.(cf_of_stateP) p') (D.(cf_of_stateQ) q') t')).
        by apply: MS => // ? ? /(det_step _ correct.(determP) _ _ _ _ _ p't'p'') [_ <-].
      * move => k; exists 0.
        by apply: MS => // ???; elim: k; eauto.
  - exact: public_preserved.
Qed.

Lemma strong_cube :
  constant_time_strong_cube_diagram _ _ index lt ms 1 semP semQ.
Proof.
  move => CFSIM _ _ a a' α α' b b' β β' k k' t τ τ' /msI [_ ms_a ok_k] /msI [_ ms_a' ok_k']
    /correct.(same_point_cfP) eq_a_a' /correct.(same_point_cfQ) eq_α_α' a_t_b a'_t'_b'.
  move: ok_k => /(_ _ _ a_t_b) -> {k}.
  move: ok_k' => /(_ _ _ a'_t'_b') -> {k'}.
  rewrite -eq_a_a' -eq_α_α' => α_τ_β α'_τ'_β'.
  refine (conj _ eq_refl).
  move: (correct.(simulation) _ _ _ a_t_b _ ms_a) (correct.(simulation) _ _ _ a'_t'_b' _ ms_a') α_τ_β α'_τ'_β' => /=.
  rewrite -eq_a_a' -eq_α_α'; case: (target_leakage _ _) => /= [ | x y ].
  - by move => _ _ /starNI [_] -> /starNI [_] ->.
  - by case => _ [γ] α_γ _ [] _ [γ'] α'_γ' _ /(starN_deterministic correct.(determQ) α_γ) [<- _] /(starN_deterministic correct.(determQ) α'_γ') [<- _].
Qed.

Theorem constant_time_preservation :
  ConstantTimePreserved semP semQ.
Proof.
  move => eq_world.
  apply: strong_cube_ct_preservation;
    [ exact: determP | exact: determQ
     | exact: counting_fsim
     | exact: strong_cube ].
Qed.

End Section.
