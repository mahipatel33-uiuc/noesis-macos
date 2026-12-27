# NOESIS architecture

The macOS 14+ SwiftUI target is built with Swift 6.1.2 in Swift 5 mode on macOS 15.7.9, SDK 15.5, M4, 16 GB. The development build used Command Line Tools. Swift Package Manager is the command-line build and test path. Xcode project validation requires full Xcode.

## Boundaries

Root and Study coordinate navigation, drafts and persistence. Six primary destinations contain contextual tools. Model holds Codable records. Grade policies, recommendation rules and numerical models are pure functions of records, times and settings. Views never supply fictitious observations. Native Charts and Canvas handle plotting. Import runs off the UI thread. PDFKit and Vision output untrusted text. No instruction execution or automatic policy changes. Explicitly selected evidence is the boundary for optional inference.

## Local schema v1

Application Support/Noesis/library.sqlite contains a single aggregate table library(id INTEGER PRIMARY KEY CHECK(id=1), payload BLOB NOT NULL). Each upsert atomically replaces a version-compatible JSON snapshot. The small single-user library favors consistency over SQL analytics. Migrate the original library.json only when the database lacks a snapshot. Preserve decode errors and block writes. Large collections will need normalized page and attempt tables.

- courses keyed by UUID contain name, code, notes, linked file URLs, user grades, optional semester and policy. Policies own categories, assessment points, weights, replacement links, grade thresholds and credits.
- topics keyed by UUID reference a course, optional prerequisite UUIDs and a challenge, answer, hint, scratch draft and ordered attempts. Attempts carry timestamp, confidence, outcome and optional observation fields.
- deadlines reference courses and store title, type, date and completion.
- Imported source pages retain document and page provenance. Optional collections and fields allow decoding older snapshots. Appearance settings use UserDefaults. No shared project storage.

## Implemented modules

- App coordinates sheets, nav and examination isolation. Ocean and Home define adaptive colors, artwork, accessibility and summary views.
- Storage wraps SQLite statements and uses bound blobs. Materials indexes PDFKit pages, Vision OCR and UTF-8 locally. Source URLs and extracted text are stored locally. Plaintext exports include sensitive data.
- Grades computes point and category totals, replacement maxima, drops, threshold GPA and scenario search with separate intervals at unequal-drop boundaries. GradeBook edits the policy.
- Learning evaluates prerequisite gaps, due times, academic risk, energy and available minutes. Map shows immediate edges. Study records recall, hints and strategy. Analytics, Focus and Exam provide independent views.
- Exam adds optional bank and results arrays with snapshots of questions, exact keys and response records. Numeric templates compare analytical answers with numerical checks.
- Numerics and Labs provide a restricted expression parser, Accelerate mean and interactive models across six disciplines. No expression is executed as code.
- TutorProvider uses an ephemeral session with redirects denied. Default loopback requests carry no provider key. Remote settings permit an explicit HTTPS host with a separate Keychain item per endpoint. The budget reserves a user-configured integer amount before dispatch. The client checks structured JSON, a literal quotation and presence of fields. It cannot establish semantic entailment.
- Vault uses CryptoKit authenticated encryption for opt-in snapshots. A magic prefix selects the decryption path, and an unreadable snapshot blocks automatic replacement. Legacy JSON is read only when the SQLite row is absent. Study coalesces scratchpad and in-exam writes for 250 ms and flushes on exit, losing activation or termination. Other writes are immediate. Journal handling uses SQLite secure_delete. The original files and OS backup systems are separate.
- Intake uses a bounded, read-only stream of named Office XML parts from the system unzip tool. It rejects XML document types and external entities. Source text remains untrusted. Diagram and Ink use normalized coordinates and Vision.
- Optional schema additions include grade samples, assessment blueprints, active test position and answers, manual points, scale-specific 2PL parameters, trial assignments, image masks, stroke paths and weekday availability. These are embedded in the existing aggregate.
- Blueprint uses matching to meet overlapping quotas without duplicate prompts. Calibration filters duplicate and self-graded responses. Evidence uses keyed accuracy, repeated probes, unassisted delayed recall, timed items, transfer, calibration, flagged errors and prerequisites. It reports descriptive uncertainty. Outcomes exports grade, attempt and exam rows.
- Schedule uses EventKit write-only access on demand and one-shot local notifications. It schedules a single configurable interval per weekday. The WidgetKit extension uses only a date and navigation URLs.

## Experiments and local tutoring

Dynamics and Mechanics implement the deterministic experiment interface. Each input has a domain, increment and default. Each trace contains ordered samples, named outputs and optional particle coordinates. Laboratory owns playback, baseline, sweep and export. Scope draws the current frame and traces. Sweeps vary one input at seven grid positions. The notebook stores settings, optional baseline settings, selected channel and sample, prediction, conclusion and summary in optional library.labNotes. Replay recomputes with the installed solver version.

OnDevice ranks overlapping word windows by query frequency, rarity and length, selecting up to three distinct source pages or note records. TeachingRequest bounds the prompt, escapes chat delimiters and includes at most one previous turn. OnDeviceRun invokes the bundled arm64 llama-completion executable on CPU with offline mode, a stdin pipe and a time limit. Model text is untrusted. It has no app tools. TutorDesk handles local state. Only explicit saves copy a turn, excerpts and lab summary to optional library.conversations. These snapshots remain independent of source deletions. Both new collections reside in the existing SQLite payload. TutorProvider remains a separate optional network path.

## Expanded study workflow

ExtendedScience adds analytic magnetic motion, a parametric substitution path, exhaustive lattice enumeration, a discrete synaptic resource recurrence, repeated interval sampling and quadrature refinement. The same LabTrace contract drives plotting, probe, baseline, sweep, notebook, CSV and local discussion for all 13 experiments. No observed student outcome is synthesized by these engines.

OutlineEntry scans labeled headings within each imported document. The draft editor requires explicit save and an answer. Topic.section and Topic.origin are optional to support older stores. TutorTurn.pinned stores an optional indexed page ID. A source-only turn directly assembles indexed text without invoking the model. At most ten older turns remain visible in memory, and at most one prior turn is included in a model request. Citation checks validate indices only. TutorChecks uses the existing Vision importer and bounded polynomial parser. IndependentDrill reuses numerically validated generators and excludes current bank and past exam prompts. It never records an academic result.

## Local vision and molecular engines

FigureReader loads a selected image or rendered PDF page, normalizes orientation, clips to a user-drawn rectangle and emits a PNG with a maximum edge of 1,024 pixels. OnDeviceRun shares cancellation and timeout controls between text and image processes. Images use llama-mtmd-cli, the pinned Qwen3-VL 2B Instruct Q4_K_M and Q8 projector. A private temporary folder holds just the PNG during generation. The question is supplied through stdin. Image input never switches on a network provider. Only text, the figure name and region description enter an explicitly saved TutorTurn. TeachingRequest.audit checks for unfamiliar numeric tokens and nonverbatim quotes against supplied text. Citation indices are checked independently. Neither method establishes semantic support.

Molecules.swift is a native SwiftUI viewer with orthographic projection, quaternion rotations, atom selection and coordinate measurements. Engines/conformers.py is a bounded JSON worker using isolated Apple Command Line Tools Python and bundled arm64 RDKit wheels. The subprocess receives the structure via stdin, has no network dependency, and is terminated after a 90-second timeout. Invalid inputs and unconverged candidates are withheld. Geometry is transient until SDF export. This build depends on the installed Python 3.9 ABI. Other Macs and Python versions require a suitable chemistry environment.

The reaction network and diprotic solver use the shared experiment trace format. The network tracks two conserved pools, the diprotic solver uses bisection on charge balance. Both support baseline comparison, sweeps, lab notes, playback, CSV export and local discussion.

## Reference-guided folding

TrpCage.swift embeds 38 sets of 20 alpha-carbon coordinates from PDB 1L2Y. Folding.swift integrates seeded overdamped motion with elastic restraints, excluded volume and a change in noise. It records 301 frames over 6,000 steps. FoldViewer.swift projects the current coordinates, reference and contact links together. The contact map compares selected pairs against the same reference used by the solver. Dynamics.swift and Laboratory.swift expose scalar traces through the shared experiment controls. The time and energy scales are illustrative.

## Tutor answer paths

TutorAccuracy.swift handles supported direct arithmetic, percentages with matching units, equations and polynomial derivatives locally. For generated replies, OnDevice.swift retrieves overlapping passages and ranks query coverage. The text picker defaults to the larger Qwen3 4B model when bundled. The 1.5B model remains available for faster responses. Visual inference uses its own model.

TutorTurn records optional engine and computed fields so older saved turns remain readable. Answer checks compare quotations, numbers and units with cited passages and flag simple arithmetic contradictions. Flagged replies are excluded from automatic follow-up context. These checks can miss semantic errors and can flag correct paraphrases or derived values.

## Grid puzzle and claim checks

BeadLab.swift enumerates self-avoiding walks of eight unit steps from the origin on a cubic grid. Introducing the next unused axis in positive order removes signed permutations of the axes, including reflections. Bead order is retained. For each shape the cache stores its coordinates and the nonconsecutive neighboring pairs as two-bit masks. A nine-bit selection scores each shape by subset tests. A result retains the histogram and all maximizing indices. The puzzle has no biological representation, target, learned weights or interaction with the molecular engines.

TutorCalculation.measurement retains the original case of units and checks dimension tags before applying scale factors. Relative change requires a positive initial value. Formula rejects nonfinite operands before exponentiation. The local composer permits these calculations without model files. Passage ranking rewards recognized labels in the query, and AnswerChecks splits successive trailing citation groups before comparing quotes, signed values, units and labeled sentences. These are lexical checks. A valid passage number alone cannot establish a claim.

## Multi-panel analysis and tutor changes

FigureAnalysis.swift runs local Vision OCR on the selected raster before reducing its size for inference. The raster itself is bounded by StudyFigure.read. The OCR record keeps at most 60 rows with coarse locations. The vision prompt uses a bounded excerpt. Each optional half gets its own cancellable local model call. The overview receives the full selection, OCR excerpt, panel notes, question and course context. Panel summaries are unverified. The numerical audit uses OCR text, question, context and retrieved evidence, excluding generated panel summaries. A conservative phrase check flags opposite trend directions for uniquely named labels. A change to the attachment identity, layout or crop prevents reuse of the prior image interpretation. Saved TutorTurn records use an optional figureObservations string and omit the raster.

Passage.retrieve covers distinct requested labels before filling remaining slots by page rank. This permits two excerpts from one page when separate windows cover different requested labels. TutorStatistics.swift uses compensated sums and a second pass for squared deviations. Significant-figure rounding uses decimal digits and an integer mantissa so that binary conversion cannot shift a decimal tie.

## Within-ensemble comparison

EnsembleCheck.swift derives a 190-distance vector for each of 38 embedded models. Each trial excludes one model from the candidate list and from the score over peers. It selects a remaining model minimizing the mean pair-distance RMS error to the other candidates. Only evaluation uses the withheld row. The baseline is the exact mean error across all 37 remaining choices. FoldViewer switches between simulation and comparison labels. This closed exercise requires no external data or user configuration.

## Adjustable panels and directed paths

StudyFigure stores panel layout, divider positions and the optional arrow check. FigureLayout partitions the selected raster in row-major order using integer boundaries. The last row and column absorb the remainder. The overlay reflects the selection coordinates. Each panel uses a separate local inference call before the overview. Stop cancels the active model. The split and arrow mode appear in the turn description to prevent accidental context reuse across layouts.

FlowCheck converts the crop to grayscale and uses the original Vision label bounds to find surrounding walls. It checks dark shaft coverage and asymmetric filled tips between box sides. Candidates with conflicting directions are discarded. This is a bounded heuristic limited to 40 candidate labels. FlowPreview traverses directed edges breadth first and walks the shortest-path predecessor graph to return up to six routes. The preview updates when the crop changes. The vision prompt includes up to 24 possible edges and the reply audit catches simple reversed statements. The graph stays in memory, and saved text may include suggested edges.

CourseFact matches narrowly worded measurement questions to explicit clauses in indexed text using property-specific unit lists. Only Explain without an image or lab seed uses this path. The optional lookup flag keeps older records decodable. Missing and conflicting readings trigger the existing review gate. AnswerChecks reuses the clause boundaries for simple multi-label statements. This is lexical source matching and cannot establish that the underlying material is correct.

## Crossing review and local comparisons

FlowCheck keeps oriented endpoints of each accepted shaft. FlowDiagram intersects finite shafts, excludes contacts near ports and groups near-coincident points. A dark ring wider than sampled lines suggests a possible dot. Only an explicit Joined selection inserts a shared node. Junctions along each shaft are sorted by distance from its source. The visible graph and direct route answer share the same directed traversal. A separate check flags explicit cross-branch claims unsupported by those routes. At most 24 intersections are reviewed and the visual prompt summarizes at most 12. Changing the crop resets choices. Changing choices prevents reuse of the prior answer as follow-up context.

CurveCheck partitions saturated RGB pixels into eight hue ranges. It tracks a narrow contiguous band per column and drops ambiguous columns. A trace must cover over half the crop and pass continuity checks. It compares median endpoint heights and looks for supported changes in pairwise vertical order across small gaps. The horizontal coordinate is normalized to the crop. The preview and direct question use the same summary. No calibrated data values are extracted.

CourseFact scans full indexed text off the main thread for supported single-label and comparison questions. It restricts the scan to the pinned page when selected, matches explicit clauses shorter than 512 bytes, normalizes supported multiplicative units and retains up to three distinct readings per label. Missing values, unsupported conversions and conflicting readings block comparison. This path does not require generation. Other local questions continue to use relevance-ranked passages.

## Study tool refinement

- Library.periods optionally overrides legacy weekday availability. An empty array blocks the day. Windows clip at midnight and merge before scheduling. Ranking indexes topic IDs, earliest deadlines and scores once per pass and limits the interleaving search to 64 candidates.
- KnowledgeMap checks normalized whole phrases against other topics and filters existing edges and cycles. Suggestions require confirmation. The latest keyed exam or unaided recall supplies gap evidence.
- Guided uses the bundled text runner. It accepts a restricted integer equation grammar and substitutes the solved value through Formula. Source completion requires exact reconstruction of an excerpt. The model never supplies the numeric key. Only unseen batch items move to the bank.
- Marking requires one ordered verdict per rubric line and a literal response quote for each positive mark. Semantic correctness still needs review. Applying points writes the existing optional awarded field. Rubric responses stay out of keyed calibration.
- Adaptive exams rank within topic using a smoothed recent hit rate per difficulty or a matching 2PL fit. Rounds distribute coverage. The success target is a preference, with no guarantee of a calibrated outcome.
- AssignmentReview treats files as text, numbers lines, checks common unfinished markers and fits complete finite x,y pairs. No submitted code executes. InkRecognition crops normalized strokes at the measured aspect ratio. Two Vision passes offer alternative transcripts for explicit insertion.
- Circuit and spring models use closed-form trajectories with the shared trace, probe, sweep and export interfaces.

## Evidence review and transcription

Marking.Row records a criterion, weight, observation, optional decision and concern. Both grading passes use the same offline engine with separate prompts. The second receives only the original question, reversed criteria and response. An unconfirmed decision remains nil until reviewed unless an affirmative quote restates a full rubric sentence literally and no other sentence repeats its content terms. The latter case keeps a visible warning and requires explicit application. A saved Answer optionally holds reviewRows, alongside the existing awarded points. Legacy records can omit the new fields. Manual point changes clear the breakdown.

Transcript uses local Vision on the original image and compares recognition passes by overlap of normalized observation rectangles. Alternatives never silently replace the draft. Transcript.isolate converts Vision coordinates to raster coordinates for local visual rereading. SourcePage retains the page identity and citation on correction. Optional scanned and corrected fields support existing saved libraries. The review sheet keeps working images in memory only, and the local inference runner removes temporary image files.

WrittenAssignment holds a temporary Answer and reuses CompareWriting and AutoRubric. Changing any grading input resets the review. The optional comparison score never enters model input or the exported review. If the structured response fails validation, recovery considers unique numbered rows separately, checks quoted text against the student's actual words and can recover an explicit naming criterion through a whole-term match. Unsupported criteria stay unresolved. Vocabulary edit-distance suggestions require a unique nearest word and are always opt-in.

## Instructor comparisons and notation

MarkedWork reads Word document and comment parts through the bounded OfficeXML reader. The feedback path restores deleted text and excludes insertions, groups notes by author and keeps the starting paragraph number. Only the explicitly selected paragraph is copied into WrittenAssignment. Reviewer comments and reference scores remain separate. MERMAC response tables use a count-checked parser and remain separate from tutor evidence.

For long answers over 1,000 characters Marking asks for sentence numbers. Valid references resolve to the original response text, with whitespace normalized. The reverse-order assessment then checks agreement. Missing or duplicated references require review. Initial score comparisons are withheld if any initial criterion remains unresolved.

SymbolReader prepares a padded grayscale-compatible image region, obtains an uncorrected Vision transcription and a local model reading, and looks for comparison signs in connected ink components. Contact with adjacent handwriting, ruling lines, superscript charges and stray marks can change the outcome. Suggestions always require review.

Icon.swift renders the shell and book in ten sizes for NOESIS.icns. The sidebar uses the running application icon. Rebuilding the workspace bundle leaves the installed Applications copy unchanged.
