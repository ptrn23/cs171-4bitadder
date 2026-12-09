(* NECASIO, Paul Timothy R. 2023-15087 *)

(*Problem Set 10, total of 10 pts.*)
(*You need to make and import Maps.v / Imp.v / Hoare.v*)

Set Warnings "-notation-overridden".
From LF Require Import Maps.
From LF Require Export Imp.
From LF Require Export Hoare.
From Stdlib Require Import Bool.
From Stdlib Require Import Arith.
From Stdlib Require Import EqNat.
From Stdlib Require Import PeanoNat. Import Nat.
From Stdlib Require Import Lia.

(*1pt. *)
Example one : 
  {{ Y = 3 }}
    X := 3
  {{ Y = X }}.
Proof.
  eapply hoare_consequence_pre.
  - apply hoare_asgn.
  - intros st H.
    unfold assertion_sub, t_update in *.
    simpl in *.
    assumption.
Qed.

(*1pt. *)
Example two : 
  {{ Y = X + 1 }}
    X := X + 1
  {{ Y = X }}.
Proof.
  eapply hoare_consequence_pre.
  - apply hoare_asgn.
  - intros st H.
    unfold assertion_sub, t_update in *.
    simpl in *.
    assumption.
Qed.

(*1pt. *)
Example three : 
  {{ Y > 0 }}
  X := Y + 3
  {{ X > 3 }}.
Proof.
  eapply hoare_consequence_pre.
  - apply hoare_asgn.
  - intros st H.
    unfold assertion_sub, t_update in *.
    simpl in *.
    lia.
Qed.

(*1pt. *)
Example four : 
  {{ X = 5 }}
  X := X + 1
  {{ X > 0 }}.
Proof.
  eapply hoare_consequence_pre.
  - apply hoare_asgn.
  - intros st H.
    unfold assertion_sub, t_update in *.
    simpl in *.
    lia.
Qed.

(*1pt. *)
Example five : 
  {{ X > 2 }}
  X := X + 1;
  X := X + 2
  {{ X > 5 }}.
Proof.
  eapply hoare_seq with (Q := fun st => st X > 3).
  - eapply hoare_consequence_pre.
    + apply hoare_asgn.
    + intros st H.
      unfold assertion_sub, t_update in *.
      simpl in *.
      lia.
  - eapply hoare_consequence_pre.
    + apply hoare_asgn.
    + intros st H.
      unfold assertion_sub, t_update in *.
      simpl in *.
      lia.
Qed.

(*1pt. *)
Axiom axone: forall X a (st : state), ((st X > a) /\ (st X <=? a) = true) -> False.

(*You may use Axiom axone. *)
Example six :
  {{ X > 2 }}
  if X > 2 then Y := 1 else Y := 0 end
  {{ Y = 1 }}.
Proof.
  apply hoare_if.
  - eapply hoare_consequence_pre.
    + apply hoare_asgn.
    + intros st H.
      unfold assertion_sub, t_update in *.
      simpl in *.
      reflexivity.
  - eapply hoare_consequence_pre.
    + apply hoare_asgn.
    + intros st [H1 H2].
      unfold assertion_sub, t_update in *.
      simpl in *.
      destruct (st X <=? 2) eqn:E.
      * exfalso. apply (axone X 2 st). split; assumption.
      * simpl in H2. exfalso. apply H2. reflexivity.
Qed.

(*1pt. *)
Example seven :
  {{ X >= 0 }}
  while X > 0 do X := X - 1 end
  {{ X = 0 }}.
Proof.
  eapply hoare_consequence_post.
  - apply hoare_while.
    eapply hoare_consequence_pre.
    + apply hoare_asgn.
    + intros st H.
      unfold assertion_sub, t_update in *.
      simpl in *.
      lia.
  - intros st [H1 H2].
    simpl in *.
    destruct (st X <=? 0) eqn:E.
    + rewrite leb_le in E. lia.
    + simpl in H2. exfalso. apply H2. reflexivity.
Qed.

(*1pt. *)
(* whatever that means *)
Example eight :
  {{ True }}
  X := 0;
  Y := 0;
  while (~ (X = Z)) do
    X := X + 1;
    Y := Y + ((2 * X)-1)
  end
  {{ Y = Z * Z }}.
Proof.
  eapply hoare_seq with (Q := fun st => st X = 0).
  - eapply hoare_seq with (Q := fun st => st Y = st X * st X).
    + eapply hoare_consequence_post.
      * apply hoare_while.
        eapply hoare_seq.
        -- apply hoare_asgn.
        -- eapply hoare_consequence_pre.
           ++ apply hoare_asgn.
           ++ intros st [H _].
              unfold assertion_sub, t_update in *.
              simpl in *.
              rewrite H.
              repeat rewrite mul_add_distr_r.
              repeat rewrite mul_add_distr_l.
              lia.
      * intros st [H1 H2].
        simpl in *.
        destruct (st X =? st Z) eqn:E.
        -- rewrite eqb_eq in E. rewrite <- E. assumption.
        -- simpl in H2. exfalso. apply H2. reflexivity.
    + eapply hoare_consequence_pre.
      * apply hoare_asgn.
      * intros st H.
        unfold assertion_sub, t_update in *.
        simpl in *.
        rewrite H. reflexivity.
  - eapply hoare_consequence_pre.
    + apply hoare_asgn.
    + intros st _.
      unfold assertion_sub, t_update in *.
      simpl in *.
      reflexivity.
Qed.

(*1pt. *)
(* ang haba hahaha *)
Example nine :
  {{ Z > 0 }}
  X := 1;
  Y := X * (X + 1);
  while (~ (X = Z)) do
    X := X + 1;
    Y := Y + (2 * X)
  end
  {{ Y = Z * (Z + 1) }}.
Proof.
  eapply hoare_seq with (Q := fun st => st X = 1).
  - eapply hoare_seq with (Q := fun st => st Y = st X * (st X + 1)).
    + eapply hoare_consequence_post.
      * apply hoare_while.
        eapply hoare_seq.
        -- apply hoare_asgn.
        -- eapply hoare_consequence_pre.
           ++ apply hoare_asgn.
           ++ intros st [H _].
              unfold assertion_sub, t_update in *.
              simpl in *.
              rewrite H.
              repeat rewrite mul_add_distr_r.
              repeat rewrite mul_add_distr_l.
              lia.
      * intros st [H1 H2].
        simpl in *.
        destruct (st X =? st Z) eqn:E.
        -- rewrite eqb_eq in E. rewrite <- E. assumption.
        -- simpl in H2. exfalso. apply H2. reflexivity.
    + eapply hoare_consequence_pre.
      * apply hoare_asgn.
      * intros st H.
        unfold assertion_sub, t_update in *.
        simpl in *.
        reflexivity.
  - eapply hoare_consequence_pre.
    + apply hoare_asgn.
    + intros st _.
      unfold assertion_sub, t_update in *.
      simpl in *.
      reflexivity.
Qed.

(*1pt. *)
(* ang haba hahaha (2) *)
Example ten :
  {{ Z > 0 }}
  X := 1;
  Y := 0;
  while (~((X - 1) = Z)) do
    Y := Y + (2 * X);
    X := X + 1
  end
  {{ Y = Z * (Z + 1) }}.
Proof.
  eapply hoare_seq with (Q := fun st => st X = 1).
  - eapply hoare_seq with (Q := fun st => st Y = (st X - 1) * st X /\ st X >= 1).
    + eapply hoare_consequence_post.
      * apply hoare_while.
        eapply hoare_seq.
        -- apply hoare_asgn.
        -- eapply hoare_consequence_pre.
           ++ apply hoare_asgn.
           ++ intros st [[H1 H2] _].
              unfold assertion_sub, t_update in *.
              simpl in *.
              destruct (st X) as [| k].
              ** lia.
              ** replace (S k - 1) with k in H1 by lia.
                 replace (S k + 1 - 1) with (S k) by lia.
                 rewrite H1.
                 rewrite mul_comm with (n := k).
                 rewrite mul_add_distr_l, mul_succ_r.
                 lia.
      * intros st [[H1 H2] H3].
        simpl in *.
        destruct (st X - 1 =? st Z) eqn:E.
        -- rewrite eqb_eq in E.
           rewrite E in H1.
           replace (st X) with (st Z + 1) in H1 by lia.
           assumption.
        -- simpl in H3. exfalso. apply H3. reflexivity.
    + eapply hoare_consequence_pre.
      * apply hoare_asgn.
      * intros st H.
        unfold assertion_sub, t_update in *.
        simpl in *.
        rewrite H. lia.
  - eapply hoare_consequence_pre.
    + apply hoare_asgn.
    + intros st _.
      unfold assertion_sub, t_update in *.
      simpl in *.
      reflexivity.
Qed.