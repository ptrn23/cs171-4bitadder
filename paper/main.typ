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


== Empirical Hardware Validation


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