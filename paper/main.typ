#import "template.typ": *
#show: template

// ABSTRACT

= Introduction
== Background and Motivation
Digital arithmetic circuits form the foundational building blocks of modern processors, where even a single logical flaw in an adder or Arithmetic Logic Unit (ALU) can propagate into catastrophic system failures. Because exhaustive physical testing becomes infeasible as bit-widths grow, formal verification using interactive theorem provers to mathematically prove circuit invariants has become a standard methodology in hardware design.

While industrial verification typically targets hardware description languages such as Verilog or VHDL, the underlying combinational logic is substrate-independent. _Minecraft_'s Redstone system provides a discrete, Turing-complete environment in which physical in-game components map directly to Boolean logic gates: Redstone torches act as signal inverters (`NOT`), converging dust lines act as disjunctions (`OR`), and their combinations yield `AND` and `XOR` gates. Consequently, a Redstone circuit serves as an accessible, visual analogue for prototyping and reasoning about real-world digital hardware.

#figure(
  image("images/4bit_iso_1011_0110.png", width: 100%),
  caption: [Isometric view of the 4-bit Minecraft Redstone Ripple Carry Adder computing $1011_2 + 0110_2 = 10001_2$ ($11 + 6 = 17$), with the leftmost output lamp indicating an active carry-out flag.],
) <fig-hero>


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
    image("images/half_adder_11.png", width: 100%),
    image("images/full_adder_111.png", width: 100%),
  ),
  caption: [Top-down views of the modular adder stages: Half Adder computing $1 + 1 = 10_2$ (left) and Full Adder computing $1 + 1 + 1 = 11_2$ (right).],
) <fig-adders>

#figure(
  image("images/4bit_1011_0110.png", width: 100%),
  caption: [Top-down schematic view of the 4-bit Ripple Carry Adder computing $1011_2 + 0110_2 = 10001_2$, highlighting the purple carry-propagation bus across all four Full Adder stages.],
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


== Component Equivalence Invariants


== Arithmetic Correctness


== Carry-Out Integrity


= Results and Discussion
== Verification Summary and Proof Tactics


== Concrete Execution vs. Universal Proof


== Limitations and Modeling Assumptions


= Conclusion


#bibliography("references.yml", title: "9   References", full: true, style: "ieee")