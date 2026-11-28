#import "template.typ": *
#show: template

#abstract-block(
  abstract: [
    Digital arithmetic circuits are foundational to modern computing, where even a single logical defect can cause catastrophic system failures. While _Minecraft_'s Redstone system provides a discrete, Turing-complete analogue for prototyping combinational logic, validating physical circuits through manual in-game testing scales poorly and cannot guarantee correctness across all possible input states. This paper presents the physical construction and formal verification of a 4-bit _Minecraft_ Redstone Ripple Carry Adder using the Rocq Prover (formerly Coq). We abstract physical Redstone components—torches, dust junctions, and composite gates—into a modular three-layer verification pipeline (`Primitives.v`, `Adders.v`, and `RippleCarry4Bit.v`). Combining exhaustive case analysis for low-arity components with compositional lemmas and Linear Integer Arithmetic (`lia`) for the 4-bit cascade, we mechanically prove Component Equivalence, Arithmetic Correctness, and Carry-Out Integrity across all 256 possible input combinations without brute-force state enumeration.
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

Digital arithmetic circuits form the foundational building blocks of modern processors, where even a single logical flaw in an adder or Arithmetic Logic Unit (ALU) can propagate into catastrophic system failures. Because exhaustive physical testing becomes infeasible as bit-widths grow, formal verification using interactive theorem provers to mathematically prove circuit invariants has become a standard methodology in hardware design.

#figure(
  image("images/4bit_iso_1011_0110.png", width: 100%),
  caption: [Isometric view of the 4-bit Minecraft Redstone Ripple Carry Adder computing $1011_2 + 0110_2 = 10001_2$ ($11 + 6 = 17$), with the leftmost output lamp indicating an active carry-out flag.],
) <fig-hero>

While industrial verification typically targets hardware description languages such as Verilog or VHDL, the underlying combinational logic is substrate-independent. _Minecraft_'s Redstone system provides a discrete, Turing-complete environment in which physical in-game components map directly to Boolean logic gates: Redstone torches act as signal inverters (`NOT`), converging dust lines act as disjunctions (`OR`), and their combinations yield `AND` and `XOR` gates. Consequently, a Redstone circuit serves as an accessible, visual analogue for prototyping and reasoning about real-world digital hardware.


== Problem Statement and Objectives
Validating a physical Redstone circuit through manual in-game testing, as in toggling input levers and observing output lamps, is inherently error-prone and scales poorly. Even a modest 4-bit adder possesses $2^4 times 2^4 = 256$ distinct input combinations, and empirical spot-checking cannot rule out subtle wiring defects, swapped bit lanes, or edge-case overflow bugs.

To eliminate this uncertainty, this project models and formally verifies a 4-bit Minecraft Redstone Ripple Carry Adder using the Rocq Prover. The primary objective is to abstract the physical Redstone architecture into a pure mathematical specification and mechanically prove that its combinational logic guarantees exact binary addition across all 256 possible input states.


== Scope and Contributions
This work focuses on the steady-state combinational logic of a 4-bit Ripple Carry Adder, abstracting away temporal Redstone tick delays and 15-block signal strength attenuation. The primary contributions are structured as a three-layer compositional verification pipeline:

- *Component Equivalence (`Primitives.v`):* Formalizing physical Redstone torches, dust junctions, and composite `AND`/`XOR` structures, and proving their equivalence to standard Boolean truth tables.
- *Arithmetic Correctness (`Adders.v`, `RippleCarry4Bit.v`):* Constructing modular Half Adder and Full Adder circuits, cascading four Full Adders into a 4-bit bus, and proving that the integer value of the output strictly equals $A + B$ for all 4-bit inputs.
- *Carry-Out Integrity (`RippleCarry4Bit.v`):* Proving the biconditional invariant that the carry-out flag is asserted if and only if the mathematical sum of the inputs exceeds the 4-bit unsigned limit of 15.


= System Model and Redstone Mechanics
== Redstone Primitives and Boolean Abstraction
In _Minecraft_, Redstone components transmit discrete signal strengths ranging from $0$ (unpowered) to $15$ (fully powered). For combinational logic modeling, we abstract this range into binary Boolean states: any unpowered wire ($0$) represents logical `false` ($0$), while any powered wire ($>0$) represents logical `true` ($1$). Redstone repeaters are placed along long buses to restore signal strength to $15$ and enforce unidirectional signal flow, preventing unintended back-propagation.

Using these binary abstractions, four foundational logic gates are constructed and mapped directly to Boolean operations:
- *Inverter (`NOT`):* A single Redstone torch attached to an input block outputs `true` if and only if the input block is unpowered ($not A$).
- *Disjunction (`OR`):* Converging two isolated Redstone dust lines onto a shared output wire yields `true` whenever either input is powered ($A or B$).
- *Conjunction (`AND`):* Constructed via De Morgan's Law by feeding two input torches into a shared dust line and inverting the result with a third output torch ($not(not A or not B) equiv A and B$).
- *Exclusive Disjunction (`XOR`):* Constructed by combining two `AND` branches with inverted counterparts into a shared `OR` output ($(A and not B) or (not A and B) equiv A xor B)$.

To maintain visual clarity across the physical layout, the circuit is color-coded by functional role as summarized below, and the four isolated gate primitives are shown in @fig-primitives.

#academic-table(
  columns: (1.2fr, 1fr, 1.8fr),
  caption: [Color-Coding Convention for the Physical Redstone Build],
  table.header(
    [*Circuit Role*], [*Block Color*], [*Functional Purpose*],
  ),
  [Input Bus $A$], [Blue Concrete], [Carries 4-bit operand $A$ from input levers],
  [Input Bus $B$], [Light Blue Concrete], [Carries 4-bit operand $B$ from input levers],
  [Sum Logic (`XOR`)], [Yellow Concrete], [Computes bitwise parity for sum outputs],
  [Carry Logic (`AND`)], [Orange Concrete], [Generates local carry signals per bit],
  [Ripple Carry Bus], [Purple Concrete], [Propagates carry-out ($C_"out"$) to the next stage],
  [Output Bus], [Green Concrete], [Routes final sum bits and $C_"out"$ to Redstone lamps],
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
  caption: [Isolated Minecraft Redstone primitive gates: `NOT` (top-left), `OR` (top-right), `AND` (bottom-left), and `XOR` (bottom-right).],
) <fig-primitives>

== Modular Circuit Architecture
Rather than wiring a monolithic 4-bit truth table, the physical adder is assembled hierarchically from three modular layers:

1. *Half Adder:* Combines one `XOR` gate and one `AND` gate sharing inputs $A$ and $B$ to produce a single sum bit ($S = A plus B$) and a carry bit ($C = A and B$).
2. *Full Adder:* Cascades two Half Adders to incorporate an incoming carry bit ($C_"in"$). The first Half Adder computes $A + B$, the second adds $C_"in"$ to that intermediate sum, and a Redstone dust junction (`OR`) merges both carry outputs into $C_"out"$.
3. *4-Bit Ripple Carry Adder:* Connects four Full Adders in series. The initial carry-in of the least significant bit ($b_0$) is grounded to `false` ($0$), while each stage's $C_"out"$ feeds directly into the $C_"in"$ of the next stage along the purple carry bus, terminating at the leftmost output lamp.

@fig-adders illustrates the isolated Half Adder and Full Adder modules under active carry-generating states, while @fig-4bit-top presents the top-down schematic of the complete 4-bit cascade.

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
  caption: [Modular adder stages: standard logic schematics (top) paired with their corresponding top-down Minecraft Redstone builds (bottom) for the Half Adder ($1 + 1 = 10_2$, left) and Full Adder ($1 + 1 + 1 = 11_2$, right).],
) <fig-adders>

#figure(
  grid(
    rows: 2,
    gutter: 8pt,
    align: center,
    image("images/4-bit_ripple_carry_adder.svg", width: 55%),
    image("images/4bit_1011_0110.png", width: 100%),
  ),
  caption: [Complete 4-bit Ripple Carry Adder architecture: standard block-level schematic (top) paired with the top-down Minecraft Redstone build computing $1011_2 + 0110_2 = 10001_2$ (bottom), highlighting the purple carry-propagation bus across all four Full Adder stages.],
) <fig-4bit-top>


== Empirical Hardware Validation
Prior to formal verification, the physical Minecraft build was subjected to a targeted six-case hardware stress test to rule out spatial wiring defects such as signal decay, reversed repeaters, or adjacent-lane crosstalk. As detailed below, the build passed every empirical check—including the worst-case full-chain carry ripple ($0001_2 + 1111_2 = 10000_2$) and maximum saturation ($1111_2 + 1111_2 = 11110_2$), both shown in @fig-stress-tests. While these tests establish high empirical confidence in the physical construction, formally guaranteeing correctness across all 256 possible input states requires the mechanized Rocq proofs detailed in the following section.

#academic-table(
  columns: (1.2fr, 1.1fr, 0.9fr, 1.5fr),
  caption: [Empirical 6-Case Hardware Stress Test Results],
  table.header(
    [*Test Case*], [*Inputs ($A + B$)*], [*Output*], [*Target Fault Class*],
  ),
  [Zero Identity], [`0000 + 0000`], [`00000`], [Stuck-at-1 / inverted torches],
  [Worst-Case Ripple], [`1111 + 0001`], [`10000`], [Full 4-stage carry propagation],
  [Max Saturation], [`1111 + 1111`], [`11110`], [Simultaneous full-gate load],
  [Zero-Carry], [`1010 + 0101`], [`01111`], [Inter-lane signal crosstalk],
  [Commutativity], [`0001 + 1111`], [`10000`], [Input bus symmetry],
  [Walking Ones], [`0001`..`1000` + `0`], [`00001`..`01000`], [Bit-order lane swaps],
)

#figure(
  grid(
    columns: (1fr, 1fr),
    gutter: 8pt,
    image("images/4bit_0001_1111.png", width: 100%),
    image("images/4bit_1111_1111.png", width: 100%),
  ),
  caption: [In-game empirical stress tests: worst-case carry propagation $0001_2 + 1111_2 = 10000_2$ (left) and maximum saturation $1111_2 + 1111_2 = 11110_2$ (right).],
) <fig-stress-tests>


= Property Specification
== Formalization Strategy in Rocq
To bridge the gap between physical Redstone circuits and formal arithmetic, we separate the verification into a structural layer (Boolean signals) and an arithmetic layer (natural numbers). Individual Redstone wires are typed as standard Booleans (`bool`), while a 4-bit bus is modeled as a structured `Record` (`bits4`) ordered from the least significant bit (`b0`) to the most significant bit (`b3`).

To state numerical properties over these Boolean circuits, we define two interpretation functions: `b2n`, which maps `true` to $1$ and `false` to $0$, and `bits4_to_nat`, which evaluates a 4-bit bus into its weighted unsigned integer sum:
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

(* convert a 4-bit redstone bus into its mat hematical integer value *)
Definition bits4_to_nat (x : bits4) : nat :=
  b2n (b0 x) + 2 * b2n (b1 x) + 4 * b2n (b2 x) + 8 * b2n (b3 x).
```
]


== Component Equivalence Invariants 

Before verifying arithmetic behavior, we must establish that our physical Redstone gate constructions in `Primitives.v` strictly obey standard Boolean algebra without undefined states. We define `redstone_torch` directly as negation (`negb`) and `redstone_dust_join` as disjunction (`orb`). Composite gates are built strictly from these two primitives, most notably `redstone_and`, which mirrors the physical Minecraft layout via De Morgan's Law, $not (not a or not b)$.

We specify three foundational invariants: double inversion cancellation (`double_torch_cancel`), conjunction equivalence (`redstone_and_equiv`), and exclusive disjunction equivalence (`redstone_xor_equiv`).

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

Arithmetic correctness is specified compositionally across `Adders.v` and `RippleCarry4Bit.v`. Rather than proving the 4-bit circuit directly from raw gates, each architectural layer is assigned its own algebraic invariant:

- Half Adder (`half_adder_correct`): For any input bits $a, b$, the resulting pair `(sum, carry)` satisfies $"b2n"("sum") + 2 dot "b2n"("carry") = "b2n"(a) + "b2n"(b)$.
- Full Adder (`full_adder_correct`): Extending the invariant to an incoming carry bit $c_"in"$, the cascaded Half Adders and carry `OR` junction satisfy $"b2n"("sum") + 2 dot "b2n"(c_"out") = "b2n"(a) + "b2n"(b) + "b2n"(c_"in")$.
- 4-Bit Ripple Carry Adder (`adder_4bit_correct`): Cascading four Full Adders with the initial carry-in grounded to false yields a 4-bit sum bus and a final carry-out bit weighted at $2^4 = 16$.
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

In unsigned 4-bit hardware, overflow detection is as critical as the sum itself. To verify that the leftmost output lamp accurately signals overflow without false positives or false negatives, we first specify two upper-bound helper lemmas: 
- `b2n_bound` ($forall b, "b2n"(b) <= 1$)
- `bits4_bound` ($forall x, "bits4_to_nat"(x) <= 15$).

Using these bounds alongside `adder_4bit_correct`, we formalize overflow detection as a strict biconditional ($arrow.l.r.long$) in `carry_out_integrity`: the carry-out flag evaluates to true if and only if the exact mathematical sum of the two 4-bit operands exceeds $15$.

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
All three verification modules (`Primitives.v`, `Adders.v`, and `RippleCarry4Bit.v`) compiled cleanly under the Rocq Prover without admitted lemmas or axioms. The table below summarizes the complete suite of verified properties, their target modules, and the primary proof tactics employed.

#academic-table(
  columns: (1.5fr, 1fr, 1.3fr, 0.7fr),
  caption: [Summary of Formally Verified Lemmas and Theorems in Rocq],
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
  [`fig1_test`], [`RippleCarry4Bit.v`], [`reflexivity`], [Proven],
) <tab-verification-summary>

A key finding of this formalization is the contrast between exhaustive case analysis and compositional proof automation. For low-arity components (`redstone_and`, `redstone_xor`, `half_adder`, and `full_adder`), the input space is at most $2^3 = 8$ states. Applying `destruct` splits the proof goal into every truth-table row, each of which reduces immediately via `reflexivity`.

However, applying naive case analysis to the 4-bit adder would force Rocq to expand $2^8 = 256$ subgoals—an approach that degrades rapidly for 8-bit or 16-bit architectures. Instead, `adder_4bit_correct` leverages compositionality: it instantiates `full_adder_correct` four times using `pose proof` to introduce four linear equations into the proof context, then invokes Rocq's Linear Integer Arithmetic decision procedure (`lia`) to resolve the cascaded binary weighting automatically. Similarly, `carry_out_integrity` combines `adder_4bit_correct` with `bits4_bound` ($lt.eq 15$) and uses `discriminate` to discharge the contradictory branch where `cout = false` while $A + B > 15$.


== Concrete Execution vs. Universal Proof
To anchor the formal model directly to our physical _Minecraft_ build, `RippleCarry4Bit.v` includes a concrete sanity check (`fig1_test`) replicating the exact input state captured in @fig-hero and @fig-4bit-top: $1011_2 + 0110_2 = 10001_2$ ($11 + 6 = 17$).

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

While `fig1_test` and the six-case in-game stress test confirm that specific configurations behave as expected, they remain point validations. By contrast, `adder_4bit_correct` and `carry_out_integrity` are universally quantified `(forall a b : bits4)`, providing a deductive guarantee that no untested combination among the 256 possible input pairs can produce an erroneous sum or a false overflow flag.


== Limitations and Modeling Assumptions 

Because this formalization models the Redstone circuit as a pure combinational function, several physical Minecraft mechanics are intentionally abstracted away:

- Temporal Propagation Delay: In-game Redstone torches and repeaters introduce discrete tick delays (1 Redstone tick = 0.1 seconds). Our model verifies steady-state correctness after all signals have settled, rather than transient glitches during carry propagation.
- Signal Strength Attenuation: Redstone dust loses one unit of signal strength per block traveled, decaying to zero after 15 blocks. Our Boolean abstraction assumes repeaters are placed at valid intervals to maintain signal integrity, which was verified empirically in-game rather than geometrically in Rocq.
- Chunk Loading and Game State: The model assumes the entire circuit resides within loaded chunks and operates free of external interference from game entities or block updates.


= Conclusion

This project demonstrated the end-to-end formal verification of a 4-bit Minecraft Redstone Ripple Carry Adder using the Rocq Prover. By abstracting physical in-game components: Redstone torches, dust junctions, and composite gates, into a modular three-layer formalization, we mechanically proved Component Equivalence (`Primitives.v`), Arithmetic Correctness (`Adders.v` and `RippleCarry4Bit.v`), and Carry-Out Integrity (`RippleCarry4Bit.v`) across all 256 possible 4-bit input states. Combining compositional lemmas with automated integer arithmetic (`lia`) eliminated the need for brute-force state enumeration while maintaining a clear 1:1 correspondence with the physical build.

Future work can extend this verified foundation in two directions: expanding the circuit into a full 4-bit Arithmetic Logic Unit (ALU) by formalizing a multiplexer, bitwise logic operations, and two's-complement subtraction, or incorporating a discrete-time state machine model to formally verify worst-case Redstone tick latency and glitch-free propagation across the carry chain.

#heading(numbering: none)[Acknowledgments]
The author acknowledges the _Minecraft_ Redstone community and specifically MumboJumbo, whose minimalist resource pack aesthetic was used to capture clear, high-contrast circuit figures throughout this paper.

#bibliography("references.yml", title: "9   References", full: true, style: "ieee")

https://en.wikipedia.org/wiki/Adder_(electronics)