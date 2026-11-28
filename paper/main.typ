#import "template.typ": *
#show: template

#abstract-block(
  abstract: [
    A single mistake in an adder circuit can break everything built on top of it. _Minecraft_'s Redstone lets us build such circuits inside a game, but testing them by hand is slow and can never try every possible input. This paper builds a 4-bit _Minecraft_ Redstone Ripple Carry Adder and proves it correct with the Rocq Prover (formerly Coq). We describe each Redstone part (torches, dust junctions, and the gates made from them) as a small function, and we organize the proofs into three files: `Primitives.v`, `Adders.v`, and `RippleCarry4Bit.v`. The small gates are proved by trying every input. The 4-bit adder is proved by combining the smaller proofs with `lia`, a Rocq tactic that solves linear arithmetic. The proofs show three things: each gate matches its Boolean definition, the adder computes the correct sum, and the carry-out lamp turns on exactly when the sum is larger than 15. These results hold for all 256 input pairs, and we never check those pairs one by one.
    ],
  keywords: (
    "Formal Verification",
    "Rocq Prover",
    "Minecraft Redstone",
    "Ripple Carry Adder",
    "Combinational Logic",
    ),
)

= Introduction
== Background and Motivation

Adders sit at the heart of every processor. A mistake in an adder, or in the larger Arithmetic Logic Unit (ALU) that contains it, spreads to everything that depends on it. Real chips have been hurt by this. In 1994, a rare error in the division unit of the Intel Pentium led to a recall of the chip @pratt1995. Testing every input becomes impossible as the number of bits grows, so hardware designers also use proof assistants, which are programs that check a mathematical proof step by step, to show that a circuit always behaves correctly. Formal verification of arithmetic circuits is now part of Intel's standard design process @kaivola2009.

#figure(
  image("images/4bit_iso_1011_0110.png", width: 100%),
  caption: [Isometric view of the 4-bit Minecraft Redstone Ripple Carry Adder computing $1011_2 + 0110_2 = 10001_2$ ($11 + 6 = 17$). The leftmost output lamp is on, which means the carry-out is set.],
) <fig-hero>

Industry usually describes hardware in languages such as Verilog or VHDL. But the logic inside an adder does not depend on what it is built from. _Minecraft_ Redstone works with two states, on and off, and its parts map directly onto Boolean logic gates. A Redstone torch inverts a signal (`NOT`). Two dust lines that meet give `OR`. Combining these gives `AND` and `XOR`. This makes a Redstone circuit an easy, visual way to practice reasoning about real digital hardware.

We chose _Minecraft_ on purpose. It is popular, as one of the best-selling video games ever made @minecraft-425-million-sift-dimension, and almost anyone can open it and build a working circuit with no special hardware or software. That raises a question: if anyone can build circuits this way, can anyone also check them as carefully as industry does? We show that they can. Proving a circuit made of game blocks correct treats a game build as a serious design. It also shows that formal verification is not limited to industrial tools and hardware description languages, it can be used on unconventional circuits too.


== Problem Statement and Objectives
The usual way to test a Redstone circuit is to flip the input levers and watch the output lamps. This is slow and easy to get wrong. Even a small 4-bit adder has $2^4 times 2^4 = 256$ input combinations. Trying a few of them cannot rule out small mistakes, such as swapped bit lanes or a bug when the sum overflows.

To remove this doubt, we model a 4-bit Minecraft Redstone Ripple Carry Adder in the Rocq Prover @bertot2004 and prove it correct. Our goal is to describe the Redstone circuit as plain math, and then prove that it adds correctly for all 256 inputs.


== Scope and Contributions
This work looks at the settled behavior of a 4-bit Ripple Carry Adder, meaning the outputs once every signal has stopped changing. We leave out Redstone tick delays and the 15-block limit on how far a signal can travel. The proof has three parts, and each part builds on the one before it:

- *Component Equivalence (`Primitives.v`):* We define Redstone torches, dust junctions, and the `AND` and `XOR` gates built from them. Then we prove that each gate matches its standard Boolean truth table.
- *Arithmetic Correctness (`Adders.v`, `RippleCarry4Bit.v`):* We build a Half Adder and a Full Adder, and then chain four Full Adders into a 4-bit adder. We prove that the value on the output lamps, including the carry-out lamp, equals $A + B$ for every pair of 4-bit inputs.
- *Carry-Out Integrity (`RippleCarry4Bit.v`):* We prove that the carry-out lamp is on if and only if $A + B$ is greater than 15, the largest value that fits in 4 bits.

I also built the circuit myself. Every component was assembled by hand in _Minecraft_ from circuit diagrams alone, so the build verified here is my own work. All Rocq proof files and the _Minecraft_ world save are publicly available at #link("https://github.com/ptrn23/cs171-4bitadder")[`github.com/ptrn23/cs171-4bitadder`]. The _Minecraft_ world is on version 26.3.


= System Model and Redstone Mechanics
== Redstone Primitives and Boolean Abstraction
In _Minecraft_, a Redstone signal has a strength from $0$ (off) to $15$ (full power). To model the logic, we reduce this to two states. A wire with strength $0$ is `false` ($0$). A wire with any higher strength is `true` ($1$). On long buses, Redstone repeaters restore the signal to strength $15$ and let it flow in only one direction, so it cannot travel backward.

With this simplification, we build four gates and map each one to a Boolean operation:
- *Inverter (`NOT`):* One Redstone torch on a block gives `true` exactly when the block is unpowered ($not A$).
- *Either-or (`OR`):* Joining two separate dust lines into one output wire gives `true` when either input is on ($A or B$).
- *Both (`AND`):* Two torches invert the inputs and feed one shared dust line. A third torch then inverts that line. By De Morgan's Law, the result is the same as $A and B$: $not(not A or not B) equiv A and B$.
- *One but not both (`XOR`):* Two `AND` branches are joined by an `OR`. One branch is $A$ and not $B$, and the other is not $A$ and $B$: $(A and not B) or (not A and B) equiv A xor B$.

We color-code the build by what each part does, as the table below shows. @fig-primitives shows the four gates on their own.

#academic-table(
  columns: (1.2fr, 1fr, 1.8fr),
  caption: [Color Coding of the Redstone Build],
  table.header(
    [*Circuit Role*], [*Block Color*], [*Functional Purpose*],
  ),
  [Input Bus $A$], [Blue Wool], [Carries 4-bit operand $A$ from input levers],
  [Input Bus $B$], [Light Blue Wool], [Carries 4-bit operand $B$ from input levers],
  [Sum Logic (`XOR`)], [Yellow Wool], [Computes the sum bit for each position],
  [Carry Logic (`AND`)], [Orange Wool], [Makes the carry signal for each bit],
  [Ripple Carry Bus], [Purple Wool], [Passes each stage's carry-out ($C_"out"$) to the next stage],
  [Output Bus], [Green Wool], [Sends the sum bits and the final $C_"out"$ to the Redstone lamps],
)

#figure(
  grid(
    columns: (1fr, 1fr),
    gutter: 6pt,
    image("images/not_iso.png", width: 100%),
    image("images/or_iso.png", width: 100%),
    image("images/and_iso.png", width: 100%),
    image("images/xor_iso.png", width: 100%),
  ),
  caption: [The four Redstone gates on their own: `NOT` (top-left), `OR` (top-right), `AND` (bottom-left), and `XOR` (bottom-right).],
) <fig-primitives>

== Modular Circuit Architecture
Instead of wiring one large 4-bit truth table, we build the adder from three smaller pieces. Each piece is reused by the next:

1. *Half Adder:* One `XOR` gate and one `AND` gate share the inputs $A$ and $B$. The `XOR` gives the sum bit ($S = A xor B$) and the `AND` gives the carry bit ($C = A and B$).
2. *Full Adder:* Two Half Adders are chained so the adder can also accept a carry-in bit ($C_"in"$). The first Half Adder adds $A + B$. The second adds $C_"in"$ to that result. A Redstone dust junction (`OR`) then combines the two carry bits into $C_"out"$.
3. *4-Bit Ripple Carry Adder:* Four Full Adders are placed in a row. The carry-in of the lowest bit ($b_0$) is tied to `false` ($0$). Each stage's $C_"out"$ goes straight into the $C_"in"$ of the next stage along the purple carry bus. The last carry-out goes to the leftmost output lamp.

I built every one of these components by hand in-game. The only guide was the circuit diagrams in @fig-adders and @fig-4bit-top. I did not copy any existing builds, world downloads, or schematic files.

@fig-adders shows the Half Adder and the Full Adder on their own, using inputs that produce a carry. @fig-4bit-top shows the complete 4-bit adder from above.

#figure(
  grid(
    columns: (1fr, 1fr),
    gutter: 8pt,
    align: horizon,
    image("images/Half_Adder.svg", width: 45%),
    image("images/Full-adder_logic_diagram.svg", width: 95%),
    image("images/half_adder_11.png", width: 100%),
    image("images/full_adder_111.png", width: 100%),
  ),
  caption: [The adder stages: standard logic diagrams (top @inductiveload-half-adder @inductiveload-full-adder) and the matching Minecraft Redstone builds seen from above (bottom). The Half Adder (left) computes $1 + 1 = 10_2$, and the Full Adder (right) computes $1 + 1 + 1 = 11_2$. Note that by this point, the `XOR` component was changed to a more compact layout than the one in @fig-primitives by using two Redstone comparators, but it still computes the same function.],
) <fig-adders>

The table below lists all eight input-output states of a single Full Adder, which also correspond to the eight cases checked in `Adders.v`.

#academic-table(
  columns: (3em, 3em, 3em, 3em, 3em),
  caption: [Full Adder Truth Table ($A + B + C_"in" = 2 C_"out" + S$)],
  table.header(
    [*$A$*], [*$B$*], [*$C_"in"$*], [*$S$*], [*$C_"out"$*],
  ),
  [0], [0], [0], [0], [0],
  [0], [0], [1], [1], [0],
  [0], [1], [0], [1], [0],
  [0], [1], [1], [0], [1],
  [1], [0], [0], [1], [0],
  [1], [0], [1], [0], [1],
  [1], [1], [0], [0], [1],
  [1], [1], [1], [1], [1],
) <tab-full-adder>

#figure(
  grid(
    rows: 2,
    gutter: 8pt,
    align: center,
    image("images/4-bit_ripple_carry_adder.svg", width: 55%),
    image("images/4bit_1011_0110.png", width: 100%),
  ),
  caption: [The complete 4-bit Ripple Carry Adder: a standard block diagram (top @cburnett-ripple-carry) and the Minecraft Redstone build seen from above (bottom), computing $1011_2 + 0110_2 = 10001_2$. The purple bus carries the carry signal through all four Full Adder stages.],
) <fig-4bit-top>


== Empirical Hardware Validation
Before the formal proofs, we tested the physical build with six cases. We chose them to catch wiring mistakes such as signal decay, reversed repeaters, and crosstalk between neighboring lanes. The build passed all six. This includes the longest possible carry chain ($0001_2 + 1111_2 = 10000_2$) and the largest inputs ($1111_2 + 1111_2 = 11110_2$), both shown in @fig-stress-tests. These tests give us good confidence in the build, but six cases cannot cover all 256 inputs. For that, we need the Rocq proofs in the next section.

#academic-table(
  columns: (1.2fr, 1.1fr, 0.9fr, 1.5fr),
  caption: [Results of the Six In-Game Tests],
  table.header(
    [*Test Case*], [*Inputs ($A + B$)*], [*Output*], [*Fault It Looks For*],
  ),
  [Zero Identity], [`0000 + 0000`], [`00000`], [Outputs stuck on, or inverted torches],
  [Worst-Case Ripple], [`1111 + 0001`], [`10000`], [Carry traveling through all four stages],
  [Largest Inputs], [`1111 + 1111`], [`11110`], [Every gate active at once],
  [No Carry], [`1010 + 0101`], [`01111`], [Signals leaking between lanes],
  [Swapped Inputs], [`0001 + 1111`], [`10000`], [Input buses behaving differently],
  [One Bit at a Time], [`0001`..`1000` + `0`], [`00001`..`01000`], [Bit lanes in the wrong order],
)

#figure(
  grid(
    columns: (1fr, 1fr),
    gutter: 8pt,
    image("images/4bit_0001_1111.png", width: 100%),
    image("images/4bit_1111_1111.png", width: 100%),
  ),
  caption: [In-game stress tests: the longest carry chain $0001_2 + 1111_2 = 10000_2$ (left) and the largest inputs $1111_2 + 1111_2 = 11110_2$ (right).],
) <fig-stress-tests>


= Property Specification
== Formalization Strategy in Rocq
To connect Redstone circuits to arithmetic, we split the work into two layers: one for Boolean signals and one for natural numbers. Each Redstone wire is a `bool`. A 4-bit bus is a `Record` called `bits4`, with its fields ordered from the least significant bit (`b0`) to the most significant bit (`b3`).

To state facts about numbers, we need a way to read a bus as a number. Two functions do this. `b2n` turns `true` into $1$ and `false` into $0$. `bits4_to_nat` turns a 4-bit bus into its value, where each bit counts for its place value:
$ "val"(x) = b_0 + 2 b_1 + 4 b_2 + 8 b_3 $

#zebraw(
  lang: [#strong[RippleCarry4Bit.v]],
  highlight-lines: (11, 12),
  highlight-color: FILL_COLOR,
  numbering-offset: 3,
)[
```v
(* 4-bit bus representation *)
(* b0 is the least significant bit (2^0), b3 is the most significant bit (2^3) *)
Record bits4 : Type := mkBits4 {
  b0 : bool;
  b1 : bool;
  b2 : bool;
  b3 : bool
}.

(* convert a 4-bit redstone bus into its mathematical integer value *)
Definition bits4_to_nat (x : bits4) : nat :=
  b2n (b0 x) + 2 * b2n (b1 x) + 4 * b2n (b2 x) + 8 * b2n (b3 x).
```
]


== Component Equivalence Invariants 

Before we prove anything about addition, we check that our Redstone gates in `Primitives.v` behave exactly like standard Boolean logic. We define `redstone_torch` as negation (`negb`) and `redstone_dust_join` as OR (`orb`). Every other gate is built only from these two. The clearest example is `redstone_and`, which follows the in-game layout and De Morgan's Law, $not (not a or not b)$.

We state three facts. Two torches in a row cancel out (`double_torch_cancel`). Our `AND` gate equals the Boolean `AND` (`redstone_and_equiv`). Our `XOR` gate equals the Boolean `XOR` (`redstone_xor_equiv`).

#zebraw( 
    lang: [#strong[Primitives.v]],
    highlight-color: FILL_COLOR, 
    numbering-offset: 10, 
)[
```v
(* classic minecraft AND gate: NOT( (NOT a) OR (NOT b) ) *)
Definition redstone_and (a b : bool) : bool :=
  redstone_torch (redstone_dust_join (redstone_torch a) (redstone_torch b)).
```
]

#zebraw( 
    lang: false,
    highlight-color: FILL_COLOR, 
    numbering-offset: 20, 
)[
```v
(* two torches in series cancel out *)
Lemma double_torch_cancel : forall a : bool,
  redstone_torch (redstone_torch a) = a.
```
]

#zebraw( 
    lang: false,
    highlight-color: FILL_COLOR, 
    numbering-offset: 28, 
)[
```v
(* prove the physical AND gate matches standard boolean AND *)
Theorem redstone_and_equiv : forall a b : bool,
  redstone_and a b = andb a b.
```
]

#linebreak()

#zebraw( 
    lang: false,
    highlight-color: FILL_COLOR, 
    numbering-offset: 40, 
)[
```v
(* prove the physical XOR gate matches standard boolean XOR *)
Theorem redstone_xor_equiv : forall a b : bool,
  redstone_xor a b = xorb a b.
```
]

== Arithmetic Correctness 

We state arithmetic correctness one layer at a time, across `Adders.v` and `RippleCarry4Bit.v`. We do not prove the 4-bit circuit straight from the raw gates. Instead, each layer gets its own equation, and each equation builds on the one below it.

- *Half Adder (`half_adder_correct`)*: For any input bits $a, b$, the output pair `(sum, carry)` satisfies $"b2n"("sum") + 2 dot "b2n"("carry") = "b2n"(a) + "b2n"(b)$.
- *Full Adder (`full_adder_correct`)*: This is the same equation with an added carry-in bit $c_"in"$. The two chained Half Adders and the carry `OR` junction satisfy $"b2n"("sum") + 2 dot "b2n"(c_"out") = "b2n"(a) + "b2n"(b) + "b2n"(c_"in")$.
- *4-Bit Ripple Carry Adder (`adder_4bit_correct`)*: Four Full Adders in a row, with the first carry-in tied to false, produce a 4-bit sum and a final carry-out bit worth $2^4 = 16$.

#zebraw( 
    lang: [#strong[RippleCarry4Bit.v]], 
    highlight-lines: (12, 13, 14, 15), 
    highlight-color: FILL_COLOR, 
    numbering-offset: 16, 
    )[
```v
(* 4-bit ripple carry adder *)
(* cascades four full adders, first carry-in is grounded to false (0) *)
Definition ripple_carry_adder_4bit (a b : bits4) : bits4 * bool :=
  let '(s0, c1)   := full_adder (b0 a) (b0 b) false in
  let '(s1, c2)   := full_adder (b1 a) (b1 b) c1 in
  let '(s2, c3)   := full_adder (b2 a) (b2 b) c2 in
  let '(s3, cout) := full_adder (b3 a) (b3 b) c3 in
  (mkBits4 s0 s1 s2 s3, cout).

(* arithmetic correctness *)
(* for any 4-bit inputs A and B, Sum + 16*Cout = A + B *)
Theorem adder_4bit_correct : forall a b : bits4,
  let '(sum, cout) := ripple_carry_adder_4bit a b in
  bits4_to_nat sum + 16 * b2n cout = bits4_to_nat a + bits4_to_nat b.
```
]

== Carry-Out Integrity 

In unsigned 4-bit hardware, detecting overflow matters as much as getting the sum right. We want the leftmost lamp to light up exactly when the sum does not fit in 4 bits, with no false alarms and no missed overflows. First, we state two helper facts that cap the size of a value:
- `b2n_bound` ($forall b, "b2n"(b) <= 1$)
- `bits4_bound` ($forall x, "bits4_to_nat"(x) <= 15$).

Using these bounds together with `adder_4bit_correct`, we state overflow detection as an if-and-only-if ($arrow.l.r.long$) in `carry_out_integrity`. The carry-out is true exactly when the sum of the two operands is greater than $15$.

#zebraw( 
    lang: [#strong[RippleCarry4Bit.v]], 
    highlight-lines: (20, 21, 22), 
    highlight-color: FILL_COLOR, 
    numbering-offset: 45, )[
```v
(* carry-out integrity *)
(* helper lemmas bounding any 4-bit value to at most 15 *)
Lemma b2n_bound : forall b : bool, b2n b <= 1.
Proof.
  intros b. destruct b; simpl; lia.
Qed.

Lemma bits4_bound : forall x : bits4, bits4_to_nat x <= 15.
Proof.
  intros [x0 x1 x2 x3].
  unfold bits4_to_nat; simpl.
  pose proof (b2n_bound x0).
  pose proof (b2n_bound x1).
  pose proof (b2n_bound x2).
  pose proof (b2n_bound x3).
  lia.
Qed.

(* carry-out is true if and only if the mathematical sum exceeds 15 *)
Theorem carry_out_integrity : forall a b : bits4,
  let '(_, cout) := ripple_carry_adder_4bit a b in
  cout = true <-> bits4_to_nat a + bits4_to_nat b > 15.
```
]

= Results and Discussion
== Verification Summary and Proof Tactics
All three modules (`Primitives.v`, `Adders.v`, and `RippleCarry4Bit.v`) compile in the Rocq Prover with no admitted lemmas and no axioms. The table below lists every property we proved, the module it lives in, and the main tactics used. A tactic is a command that moves a proof forward.

#academic-table(
  columns: (1.5fr, 1fr, 1.3fr, 0.7fr),
  caption: [Lemmas and Theorems Proved in Rocq],
  table.header(
    [*Theorem / Lemma*], [*Module*], [*Primary Tactics*], [*Status*],
  ),
  [`double_torch_cancel`], [`Primitives.v`], [`destruct`, `reflexivity`], [Proven],
  [`redstone_and_equiv`], [`Primitives.v`], [`destruct`, `reflexivity`], [Proven],
  [`redstone_xor_equiv`], [`Primitives.v`], [`destruct`, `reflexivity`], [Proven],
  [`half_adder_correct`], [`Adders.v`], [`destruct`, `reflexivity`], [Proven],
  [`full_adder_correct`], [`Adders.v`], [`destruct`, `reflexivity`], [Proven],
  [`adder_4bit_correct`], [`RippleCarry4Bit.v`], [`pose proof`, `lia`], [Proven],
  [`b2n_bound` / `bits4_bound`], [`RippleCarry4Bit.v`], [`destruct`, `lia`], [Proven],
  [`carry_out_integrity`], [`RippleCarry4Bit.v`], [`split`, `discriminate`, `lia`], [Proven],
  [`test`], [`RippleCarry4Bit.v`], [`reflexivity`], [Proven],
) <tab-verification-summary>

The main lesson of this work is the difference between checking every case and building on smaller proofs. The small components (`redstone_and`, `redstone_xor`, `half_adder`, and `full_adder`) have at most $2^3 = 8$ possible inputs. Here, `destruct` splits the goal into one case for each row of the truth table, and `reflexivity` closes each case by simply computing the answer.

Doing the same for the 4-bit adder would produce $2^8 = 256$ cases. That is already slow, and it gets much worse for 8-bit or 16-bit adders, so `adder_4bit_correct` takes a different route. It uses `pose proof` to bring four copies of `full_adder_correct` into the proof, one for each stage. Each copy is a linear equation, then `lia`, Rocq's solver for linear integer arithmetic, combines the four equations and works out the place values on its own. `carry_out_integrity` works in a similar way. It uses `adder_4bit_correct` and `bits4_bound` ($lt.eq 15$), and it uses `discriminate` to rule out the impossible case where `cout = false` but $A + B > 15$.


== Concrete Execution vs. Universal Proof
To tie the formal model back to our Minecraft build, `RippleCarry4Bit.v` includes a concrete check called `test`. It uses the same input shown in @fig-hero and @fig-4bit-top: $1011_2 + 0110_2 = 10001_2$ ($11 + 6 = 17$).

#zebraw(
  lang: [#strong[RippleCarry4Bit.v]],
  highlight-lines: (4, 5, 6, 7),
  highlight-color: FILL_COLOR,
  numbering-offset: 81,
)[
```v
(* EXAMPLE *)
(* note: mkBits4 takes (b0, b1, b2, b3) from LSB to MSB *)
Example test :
  ripple_carry_adder_4bit
    (mkBits4 true true false true)   (* 1011 = 11 *)
    (mkBits4 false true true false)  (* 0110 = 6  *)
  = (mkBits4 true false false false, true). (* 0001 with Cout = 1 -> 10001 = 17 *)
Proof.
  reflexivity.
Qed.
```
]

`test` and the six in-game tests show that specific inputs give the right answer, but they only cover those inputs. By contrast, `adder_4bit_correct` and `carry_out_integrity` are stated for every input (`forall a b : bits4`). They prove that none of the 256 input pairs can give a wrong sum or a false overflow flag, including the pairs we never tried.


== Limitations and Modeling Assumptions 

Our model treats the Redstone circuit as a plain function from inputs to outputs. This means it leaves out several things that happen in the real game:

- *Timing delays:* Redstone torches and repeaters in the game take time to respond (1 Redstone tick = 0.1 seconds). Our model checks the result once all signals have settled. It does not check for the brief wrong values that can appear while the carry travels down the chain.
- *Signal strength:* Redstone dust loses one unit of strength for each block it travels, and drops to zero after 15 blocks. Our Boolean model assumes repeaters are placed often enough to prevent this. We checked this by testing in-game, not by proving it in Rocq.
- *Loaded chunks and outside interference:* The model assumes the whole circuit sits inside loaded chunks, which are the parts of the world the game is actively running. It also assumes nothing else, such as mobs or block updates from outside the circuit, disturbs it.


= Conclusion

This project proved that a 4-bit Minecraft Redstone Ripple Carry Adder is correct, using the Rocq Prover. We described the in-game parts (torches, dust junctions, and the gates built from them) as small functions, and we organized the proofs into three layers. We proved that each gate matches its Boolean definition (`Primitives.v`), that the adder computes the correct sum (`Adders.v` and `RippleCarry4Bit.v`), and that the carry-out lamp turns on exactly when the sum overflows (`RippleCarry4Bit.v`). These results cover all 256 possible inputs. Combining smaller proofs with `lia` meant we never had to check the inputs one by one, and the proofs still match the physical build part for part.

Future work can build on this in two directions. The first is to grow the adder into a full 4-bit Arithmetic Logic Unit (ALU). This would add a multiplexer (a part that picks between signals), bitwise logic operations, and subtraction using two's complement. The second is to model time as discrete steps. This would let us prove how long the carry takes to settle in the worst case, and that the outputs show no glitches along the carry chain.

#heading(numbering: none)[Acknowledgments]
All screenshots in this paper were taken with the CodeCrafted resource pack, using the modern port by pkalman00 @codecrafted-port of the original pack by CodeCrafted @codecrafted-orig. I chose it because its clean, high-contrast textures make Redstone wiring easy to read. I also chose it as a nod to MumboJumbo, a popular Redstone creator, who is where I first saw the pack.

#bibliography("references.yml", title: "6   References", full: true, style: "association-for-computing-machinery")