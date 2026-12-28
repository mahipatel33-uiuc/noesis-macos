<p align="center"><img src="NOESIS-Icon.png" width="100" alt="Turquoise shell holding an open book"></p>
<h1 align="center">NOESIS</h1>
<p align="center"><strong>Study with your notes open to the evidence.</strong><br>SwiftUI · Apple Vision · SQLite · llama.cpp · macOS 14+</p>
<p align="center"><a href="WALKTHROUGH.md">Engineering walkthrough</a> · <a href="USER_GUIDE.md">User guide</a> · <a href="ARCHITECTURE.md">Architecture</a> · <a href="DEVELOPMENT_STATUS.md">Test results</a></p>

NOESIS is a Mac study app that lets students trace answers back to a course page. Import a PDF, ask about a measurement, inspect the passage it came from, then turn the topic into practice. The planner and supported calculations work offline without a model.

## NOESIS demo

[**Watch the 28-second NOESIS demo**](https://mahipatel33-uiuc.github.io/noesis-macos/) · [Open MP4](https://mahipatel33-uiuc.github.io/noesis-macos/NOESIS-Demo.mp4) · [Quick walkthrough](demo/walkthrough.gif) · [Still image](demo/dashboard.png)

A physics report is due soon. Follow a student from the study queue to a practice problem, see how a hint guides the calculation, and compare the student's reasoning with the model answer.

[![NOESIS walkthrough showing a conservation of energy question, a hint, a 98-joule calculation in the scratchpad and the self-assessment screen](demo/NOESIS-Demo.gif)](https://mahipatel33-uiuc.github.io/noesis-macos/)

*Captioned walkthrough using NOESIS screens and a sample course.*

## How it works

```mermaid
flowchart LR
    Q[Student question] --> C{Answer path}
    C --> M[Swift calculation]
    C --> E[Source excerpt]
    C --> R[Retrieve passages]
    R --> L[Local Qwen model]
    L --> V[Citation checks]
    V --> A[Student review]
    E --> A
    M --> A
```

## Three ways to answer

| Question | How the app handles it | Code |
| --- | --- | --- |
| What percent is 250 mL of 2 L? | Convert the units and calculate **12.5%** directly in Swift. | [Unit checks](Sources/Noesis/TutorAccuracy.swift) |
| What was the temperature of Trial 2? | Look for a labeled measurement and retain the source clause. | [Course facts](Sources/Noesis/CourseFact.swift) |
| Can you explain this page? | Retrieve relevant passages for a local Qwen model. Show references and flag possible citation problems. | [Local inference](Sources/Noesis/OnDevice.swift) |

## Try the Algebra demo

On an Apple silicon Mac with Swift 6.1 and macOS SDK 15.5, run these commands from the repository root. The demo has its own temporary course. No model downloads or personal documents are needed.

```bash
bash build.sh
bash qa.sh
open .build/NoesisQA.app
```

In **Learn → Tutor**, choose **General knowledge → Explain** and try the percentage question above. Look for the **Direct calculation** label. Then choose the sample Algebra course and use **Source excerpts only** to find the rule about preserving equality.

## Explore the engineering

- [Exam assembly](Sources/Noesis/Blueprint.swift) reassigns questions to meet overlapping quotas without duplicates.
- [Handwriting review](Sources/Noesis/SymbolReader.swift) checks the geometry of ambiguous symbols. Users can inspect the crop before trusting a reading.
- [Science labs](EVIDENCE.md) document the assumptions behind numerical models. An optional [RDKit worker](Engines/conformers.py) generates candidate small-molecule geometries.
- [Storage](Sources/Noesis/Storage.swift) writes an atomic SQLite snapshot. The [vault](Sources/Noesis/Vault.swift) supports optional encryption.

## Test and extend

Run `swift test --disable-sandbox` for the base suite. **102 tests passed** in the local development run. Model and private-document checks require separate inputs. [Evaluation protocol](VALIDATION.md) · [Tutor tests](Tests/NoesisTests/TutorTests.swift)

For local generation, run `bash inference.sh fetch` before rebuilding. For larger text and vision models plus chemistry tools, also run `bash extras.sh fetch`. These optional downloads require several GB. See the [setup guide](USER_GUIDE.md#build-and-check) for requirements. The repository excludes weights and coursework.

Generated explanations can be wrong even when a citation exists. Written grades are practice feedback. Review handwritten formulas and diagrams against the original.

Developed with coding assistance from OpenAI Codex. Uses pretrained Qwen models through llama.cpp.

**Related project** · [AXON](https://github.com/mahipatel33-uiuc/axon-macos) explores task switching and permission-aware voice commands on macOS.
