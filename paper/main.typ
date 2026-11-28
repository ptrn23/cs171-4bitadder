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