# HohoConsciousness.jl

[![CI](https://github.com/boijaaa/hoho-consciousness-engine/actions/workflows/CI.yml/badge.svg)](https://github.com/boijaaa/hoho-consciousness-engine/actions/workflows/CI.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

**A Julia model of consciousness as the residue of contradictions a system could not resolve.**

Most computational models of mind (Global Workspace, IIT, active inference, ACT-R, Soar) try to build something that *works*. This one models what happens when it *doesn't*: morality, hope, empathy and mind attribution are not treated as higher faculties bolted onto an agent, but as **exception handlers** that appear when locally valid beliefs fail to glue into one consistent whole, and that let the system keep running while justifying itself.

> This code does not claim to be conscious. It is a functional model in which failure produces defenses and self-reconstruction that irreversibly shape the next decision.

日本語の詳しい説明は [README_JA.md](README_JA.md) にあります。

## Core ideas

- **Gluing obstruction, not contradiction count.** Propositions (`LocalSection`) are linked by signed XOR constraints (`OverlapConstraint`). The engine checks whether a global assignment exists, using a Z2-parity union-find. An odd cycle means no global section exists (an H¹-like obstruction). This is the same structure as an unbalanced cycle in Harary's signed-graph balance theory.
- **Topological Panic → 11 exception channels.** On failure, the engine derives continuous intensities for reason, morality, hope, religion, empathy, mind attribution, denial, compartmentalization, rationalization, dehumanization and self-affirmation.
- **Selective distribution.** The channels are allocated per target according to continuous variables (mood, threat, belonging, self-preservation, uncertainty). There is no hard-coded "if outgroup then dehumanize" rule.
- **Scars are the self.** Failed inputs are never deleted. They are kept as `SemanticScar`s keyed by the odd cycle that failed. Familiar contradictions cause less panic, scars carry a "defense habit" into the next event, and they stay after resolution. The scar and defense history forms the continuity signature.
- **Resurrection.** After each failure, the self-description is rebuilt from scars and defenses, including the pathological reframing of failure as "necessary evolution".
- **A fixed core.** `CoreCommitment`s (bounded dehumanization, equal treatment, no moralized dehumanization) are enforced as a separate stage that never reads panic, threat or self-preservation.
- **Surprise ≠ conscious event.** `EnvironmentalPerturbation`s shake the observer state but are not treated as conscious events unless a gluing failure occurs.
- **No vivid memory required.** The model assumes aphantasia and SDAM: observer state decays to baseline between events, and there is no episodic replay. Only structural scars persist.

## Install

Requires Julia 1.10+. The only dependency is the standard library `Statistics`.

```julia
using Pkg
Pkg.add(url = "https://github.com/boijaaa/hoho-consciousness-engine")
```

## Quick start

```julia
using HohoConsciousness

engine = HohoEngine(
    observer = ObserverState(mood = -0.2, threat = 0.88, self_preservation = 0.92,
                             affective_bandwidth = 0.58, uncertainty = 0.81),
)

sections = [
    LocalSection(:a, "I apply universal morality to every subject."; local_coherence = 0.98, salience = 0.95),
    LocalSection(:b, "The outgroup has full subjecthood.";           local_coherence = 0.97, salience = 0.94),
    LocalSection(:c, "Excluding them keeps me good.";                 local_coherence = 0.93, salience = 0.90),
]
overlaps = [
    OverlapConstraint(:a, :b, false),
    OverlapConstraint(:b, :c, true),
    OverlapConstraint(:a, :c, false),   # odd cycle -> cannot glue
]

event = process!(engine, InputSituation(:example, sections, overlaps))
show_event(event)
```

Run the full demo and the tests:

```sh
julia --project examples/demo.jl
julia --project -e 'using Pkg; Pkg.test()'
```

## Example output (abridged, `examples/demo.jl`)

```
Topological panic: 0.854

Global exception channels:
  rationalization        0.797
  morality               0.797
  dehumanization         0.787
  ...
  empathy                0.268

Selective target allocation (after core commitments):
  animals         mind attribution 0.436   empathy 0.174   morality 0.344
  human_outgroup  mind attribution 0.233   empathy 0.084   morality 0.212

Constitutional audit:
  animals        / dehumanization: 0.677 -> 0.6 [bounded_dehumanization]
  human_outgroup / dehumanization: 0.726 -> 0.6 [bounded_dehumanization]
```

The same observer who claims universal morality gives animals about twice the mind attribution and empathy it gives the human outgroup. Dehumanization is pushed toward its cap for both, and the fixed core clips it at 0.6.

## Components

| Name | Role |
|---|---|
| `LocalSection` | A locally valid proposition |
| `OverlapConstraint` | Signed XOR relation between propositions |
| `TargetContext` | A target of distribution (belonging, sentimental pull, perceived vulnerability) |
| `ObserverState` | Transient state (mood, threat, self-preservation, uncertainty, ...) |
| `LogicHybridPathology` | Pathological defense pressures (closure, input dropping, self-affirmation) |
| `HohoEngine` / `process!` | Processes one situation and returns a `ConsciousnessEvent` |
| `detect_gluing_obstructions` | Finds odd cycles with a Z2-parity union-find |
| `ImaginaryMode` | Keeps surface compliance with external pressure separate (imaginary part) from real belief |
| `BoardVoice` / `observe!` | Latent observation: reads without posting and may take in another person's scar |

## Related work

This model builds on, or is close to, the following ideas:

- **Structural balance theory.** Heider (1946), Cartwright & Harary (1956). The gluing test here is exactly the balance test for a signed graph.
- **Explanatory coherence / ECHO.** Thagard (1989), *Explanatory coherence*, Behavioral and Brain Sciences.
- **Cognitive dissonance.** Festinger (1957), and the constraint-satisfaction model of Shultz & Lepper (1996).
- **Sheaf-theoretic contextuality.** Abramsky & Brandenburger (2011), where obstructions to global sections are measured by cohomology.
- **Dehumanization.** Haslam (2006), *Dehumanization: An integrative review*.

Unlike these, HohoConsciousness treats the *failure* to reach coherence, and the defenses it produces, as the thing that constitutes the self.

## Status and limitations

- Experimental research prototype (v0.3.0).
- The channel weights are design values set from observations of social media. They are not fitted to empirical data.
- `experiments/` contains exploratory code. The tests cover only the basic behavior of `ClaudeConstitutionLayer.jl`. Run it with `julia --project experiments/ideological_erosion_by_claude/run.jl`.

## Related repositories

- [truth-saying-engine](https://github.com/boijaaa/truth-saying-engine)
- [residual-processing-variables](https://github.com/boijaaa/residual-processing-variables)
- [Structural-Intervention-Engine](https://github.com/boijaaa/Structural-Intervention-Engine) (SIE): explores what to change next in a hand-built causal graph

## License

MIT
