# NOESIS user guide

After building, open NOESIS.app from the project folder or move it to Applications. Look for the turquoise shell with an open book. The application is independent and works offline. It ships without personal records. The six sections use ⌘1 through ⌘6. Use ⌘K to search and ⌘, for Settings outside study and exam sessions.

## First course

1. Choose Add Course on Home. A name is enough. Semester and code help group records. Grades typed on the course form are display labels.
2. In Materials import a PDF, PPTX, DOCX, image or UTF-8 text file. Export other formats as PDF. Text-only PowerPoint import follows slide order and skips visual content. DOCX uses one continuous section. Keep the originals. Check inferred dates, weights, topics and OCR against them.
3. In Grades review suggested weights and add every planned assessment, including future items. Leave pending scores blank. Use the scale editor for your university’s thresholds. Save the policy to record a grade sample and enable projections. If the policy changes later, older snapshots reflect the rules in force when saved.
4. Set deadlines in Assessments. Optional reminders and Calendar copies require separate actions. Copies may sync through the system default calendar. NOESIS never reads calendar contents. Calendar changes and library changes do not sync back to one another.
5. Create topics with challenges, model answers and objectives. Put one hint or example step per line. A diagram can have several masked areas. Use the prerequisite menu to connect topics within or across courses.

## Study tools

- The knowledge map suggests links when another topic title occurs in a prompt, hint, objective or answer. Check the direction before linking. A topic without an unaided attempt is marked untested.
- Under Learn → Tutor → Assignments, paste instructions and code or two columns of data. Check the lines or fit before asking for local feedback. This workspace is temporary. Save your originals separately.
- Under Practice, choose a specific topic in Coverage. AI practice accepts exact terms from your topic answer or linear equations with integer solutions. Only the unseen remainder of a generated batch can be sent to the bank. Set the coverage, format and difficulty filters to match. Adaptive exams let you adjust target success.
- In the physics experiments, switch between RC circuit and Damped spring. Pause and move the probe, choose a series or save a baseline before changing a parameter.

## Checking handwritten work

In Materials, type optional vocabulary before importing a scan. Topic titles for this course are included automatically. The hints apply to handwriting and image recognition. Leave the field empty for a general reading. For a PDF or scan, choose **Check handwriting against original** on the page. The original file must still be available. Zoom the image, select a line and compare the alternatives. **Reread just this line with local AI** sends only the selected crop to the bundled vision model on this Mac. It can invent or misread details. Verify symbols, units, signs, arrows and line order against the image.

Edit the text and save the corrected index. The original document stays unchanged. Reimporting the same source rebuilds the index, replacing its corrections. Draw → Read writing uses the same review tools before inserting text into the scratchpad.

## Grading typed or handwritten practice

Open **Learn → Tutor → Written grading** to enter the prompt, criteria and total points. Type an answer or choose a scan. For a PDF, choose the page and press **Read page**. Compare the transcript, check lines against the image and choose **Append reviewed page**. Repeat for additional pages. Optional vocabulary suggestions leave your writing untouched until you select one.

Choose **Grade with local tutor**. A failed quote check can leave a single row pending. Literal naming criteria can be checked against whole terms in the original response. Review every decision before applying. Optionally enter the instructor’s score to see the difference on the same scale. This value stays outside the AI prompt. **Export review** writes a plain-text copy of your question, response, decisions, evidence and score. Export before leaving this temporary workspace. Changing the prompt, rubric, points or response invalidates the prior result.

## Reviewing a written exam response

Each rubric line starts with weight 1. For instance, use `[2] Explains why the acceleration is zero` to give one criterion twice the weight of an unmarked line. Use a space after each bracketed integer from 1 through 99. Include relevant expected values and units in your criteria.

The offline tutor makes two readings with the criteria in opposite order. NOESIS checks quoted evidence and some measurement conversions. The same model can repeat a mistake. Resolve **Needs review** rows, edit any verdicts and check the final points before applying. The weighted fraction is rounded once to whole points. Applied rows remain available with the exam. Assigning a different total manually clears the stored breakdown. The score is for study feedback and is excluded from keyed accuracy. Inputs beyond the local context limit, unsupported output formats and unverifiable quotes can require manual grading.

## Studying

- Learn ranks topics, explains each choice, provides a weekly plan and links to focus tools, source tutoring and research. Only enter available time after commitments. Add multiple free periods per weekday or choose Day off. Overlapping periods merge. Use daily budget restores the default. Changes update the plan. No passive background monitoring occurs.
- In a challenge use the scratchpad or Draw. Check recognized text manually. Submit to see the reference answer and classify any error. The optional Worked example strategy reveals guided material on request and marks that attempt assisted.
- Practice contains the exam bank, labs and math tools. Add authorized, separate questions or generate numerical items for a matching topic. Assemble a mixed blueprint or select a filtered set. Timed exams keep their original deadline after reopening. An expired exam submits when reopened. For free responses, enter up to six criteria on separate lines. After submission, choose Grade with local tutor, check the evidence and apply or edit the points. These scores stay separate from keyed accuracy.
- Review shows scheduled prompts and recurring mistakes. Progress includes outcome trends, confidence, exports, rubric scoring and randomized pairs of techniques. No self-assessment can certify readiness. See EVIDENCE.md and VALIDATION.md.
- If macOS shows NOESIS shortcuts in the widget gallery, the widget opens Learn, Practice or Review without exposing course data. Availability of a locally signed extension depends on the installed system and signing setup.

## Privacy and inference

Data lives in ~/Library/Application Support/Noesis/library.sqlite. Settings can opt into AES-GCM protection with the local login Keychain. The key stays on this device. Make a private backup before enabling protection. Losing access to the original key can make the library unreadable. Original documents, previously migrated JSON, plaintext exports, system calendar copies, preferences and focus notes are outside the encrypted snapshot. Deleting the library clears local study records and pending app reminders. Remove external keys separately under Tutor.

## On-device tutor and experiments

With both optional model downloads, the Apple silicon build includes Qwen3 4B and Qwen2.5 1.5B Instruct with llama.cpp for offline text. No account or API key is needed. Choose Learn → Tutor → On this Mac. Select General knowledge or a course. Course questions search excerpts by keyword, so include terms from the material. Expand matched passages to check the evidence. The model can make mistakes even when quoting a source. Math mode can independently evaluate an expression at x. Only that calculation is checked.

Use Socratic for a prompt, Check reasoning for feedback on a proposed solution or Practice for a fresh challenge. One previous exchange can inform the next reply. Save locally keeps a copy including matched passages and any lab context until removed. Leaving the tool discards unsaved conversation state. In a regular study session, submit a typed attempt to unlock local feedback against the reference answer.

Open Practice → STEM labs → Experiments. Choose a subject, pin a baseline, change one input and run again. Click the graph or drag the probe to inspect a sample. Choose a plot channel and expand Parameter sweep to compare seven input values. Each row loads that run. Save to notebook before leaving to keep predictions, reflections, probe position and baseline. Discuss with tutor transfers a summary for review. Press Ask tutor to run the model. Export CSV writes the active run only. Concepts contains the earlier plots and diagrams.

## Other providers

Under Learn → Tutor → Other providers, for local server inference start a trusted offline model server with a compatible chat completions API on 127.0.0.1. Set its port and model ID in Learn → Tutor. Only use a server whose logging and forwarding behavior you understand. For an external service, explicitly enable it in this view, enter the compatible provider hostname and model, store a key in Keychain and specify limits in US cents. No inference runs on its own.

For Other providers only, the selected service receives the model ID, instruction, question, mode, depth, first 4,500 characters of the selected page and any approved image. Read the provider’s terms first. Each attempt needs consent and consumes request allowance. External attempts reserve the configured cost even if unsuccessful. The local reservation is an estimate. Set an enforceable provider-side cap if needed. A matching quotation does not verify the model’s interpretation. Never use the tutor for prohibited assessments.

## Build and check

For a clean source checkout on Apple silicon, run `bash inference.sh fetch` once to download the pinned model and runtime into .build (about 1.1 GB). Normal builds work without downloading anything. A build without these cached files requires Other providers for AI. For optional vision, larger text model and chemistry resources, also run `bash extras.sh fetch` before packaging. This requires compatible Python wheels and several GB of storage. The check script exercises real local generation when the model is present.

From this folder with Swift 6.1 and macOS SDK 15.5, run `bash check.sh` for a debug package, the Swift Testing suite and local signature verification. Run `CONFIGURATION=release bash build.sh` for an optimized local package. Open NOESIS.xcodeproj for the app in full Xcode, or Package.swift for SwiftPM tests, including the conditional XCTest cases where available. Run `python3 project.py` to refresh the Xcode metadata after changing the source file list. The widget build uses widget.sh. After a debug build only, `bash qa.sh` creates a separate in-memory test app under .build with a single clearly labeled QA course. Never use this QA app for real work. See DEVELOPMENT_STATUS.md for verification and open limitations.

## More ways to study

- In Courses → Materials, open Review course outline. Labeled unit, module, chapter, topic, subtopic and objective lines can populate a draft. Check the title, inferred path and links, then add a question and reference answer before saving. Prerequisite matching uses a unique exact title in the same course.
- Choose Study this page to pin one indexed page in Learn → Tutor. Use Source excerpts only to see matching indexed text without generation. For broad requests a pinned page can return its opening excerpt. When a model omits numbered references or cites an unavailable number, check the warning and inspect the passages. Text extraction can contain OCR errors.
- Read image text appends locally recognized text to your question. Check the transcription before submitting. For Math or Check reasoning, expand Check algebra steps. Enter one equation per line, such as 3*(x-2)=9, then 3*x=15, then x=5. Enter * explicitly. The checker tests proportional polynomial residuals with integer coefficients. Nonproportional nonlinear steps can be inconclusive.
- Independent practice offers checked numerical equations, derivatives and integrals. Submit before unlocking clues. A first-try streak reduces the available hints. After a correct answer or two attempts, review your approach with the local model. Practice streaks and unsaved attempts are scoped to the view.
- The six additional experiments are under the subject picker. Try SN2 inversion in Chemistry, Magnetic orbit in Physics, Quadrature in Calculus, Polymer ensemble in Molecular biology, Synaptic depression in Neuroscience or Interval coverage in Statistics. A baseline difference appears only at matching horizontal coordinates. Time, temperature, trial number, reaction progress and grid refinement have different meanings. Check the axis before interpreting playback.

To include the printed-image OCR test, run `NOESIS_VISION_TEST=1 bash check.sh` from a normal macOS Terminal. A restricted development sandbox can prevent Vision from initializing. The model test requires the inference files. For a test-only run that preserves the release package, use `NOESIS_VISION_TEST=1 NOESIS_MODEL_TEST="$PWD/NOESIS.app/Contents/Resources/Inference" swift test --disable-sandbox`.

## Molecules and chemistry

Choose Practice → STEM labs → Molecules. Select a built-in example or enter a connected small organic molecule in SMILES. Choose the sample count and press Predict 3D. Drag to rotate, zoom with the slider, and click atom centers or use the coordinates list. Two selections measure a distance in angstroms. Three give the angle at the second selection. Export conformers writes an SDF containing the retained coordinates and energies. Discuss geometry sends a summary to the local tutor for review. Ask tutor starts inference.

This estimates conformers for a supplied molecular graph. It does not determine unknown connectivity from a formula, fold proteins or predict laboratory outcomes. Specify stereochemistry and charge. Compare energies only within the same molecule and force field. The search can miss lower minima. Heavy-atom count is limited to 2–48 with up to 12 rotatable bonds. Only supported closed-shell molecules with available parameters and converged geometries are displayed. This build bundles RDKit 2024.9.6, NumPy 1.26.4 and Pillow 11.3.0 for Apple silicon and uses the Command Line Tools Python 3.9 already installed on this Mac.

Practice → STEM labs → Experiments → Chemistry includes Reaction network and Diprotic titration. In the reaction network, set kp to zero to observe reversible association alone. Pin that run, restore a positive kp and compare intermediate C with product D. In the titration, vary the pKa separation to compare two well-resolved steps with overlapping dissociations.

## Local figure interpretation

Choose Learn → Tutor → On this Mac → Attach diagram or PDF. Pick a page using the stepper, or open a pinned course PDF page. Drag a rectangle and preview the selected image before asking. Whole figure clears the crop. The Ask about menu provides prompts for trends, flow, panels and chemical drawings. Use Read image text separately if you want editable OCR. The image model can misread axes, arrow direction, symbols and small text. Ask about one region at a time and compare against the original. The geometry predictor accepts explicit SMILES, never a guessed image transcription automatically.

With the optional vision download, images use the Qwen3-VL 2B model locally. Only the selected crop is passed to inference. A temporary PNG in a private folder is removed on normal completion, cancellation or failure. A forced quit can leave a temporary file. Explicitly saved answers include the file name, crop description, recognized labels, panel notes and generated text. They do not contain the image itself. Course retrieval and numerical audit checks are limited to the supplied text. Flagged replies are collapsed, excluded from automatic follow-up context and unavailable for drafting a topic. Repeated numbers and valid citation indices alone cannot establish correctness.

For a clean source build run `bash inference.sh fetch` and then `bash extras.sh fetch` before building. The second command obtains about 1.55 GB of pinned vision weights, 2.50 GB of additional text weights and the chemistry libraries. The packaged app already includes both. The bundled weights and libraries remain in the ignored build cache and app bundle.

## Protein folding

In Practice → STEM labs choose Molecular biology → Protein folding. Choose one of 38 Trp-cage NMR reference models, set the starting state to 0 for an extended chain or 1 for the reference, then run and press Play. The noise changes at reduced time 16. Scrub through frames to inspect changes. Drag the backbone to rotate, switch to NMR reference for comparison and select a contact-map square to measure that pair. Each frame fits the view. Use the radius and end distance to quantify size.

For a controlled comparison, pin a baseline, lower contact strength and rerun with the same seed. Export CSV for the measured series or save the settings and reflection to the notebook. This is an educational simulation of motion toward a known structure. It cannot infer a new protein from its sequence. The shape and the color map show only Cα sites. The 38 reference structures are alternatives from an NMR ensemble, not successive frames of a folding movie.

## Tutor accuracy controls

Learn → Tutor → On this Mac defaults to Qwen3 4B when installed. Qwen 1.5B remains available for faster replies. Image requests use the separate vision model. For supported standalone questions in General knowledge, Explain and Math calculate the result directly. Try “What percentage is 0.4 g of 40 g?”, “solve 3x + 2 = 17”, “solve x^2-5x+6=0” or “differentiate x^3 - 4*x”. The built-in polynomial rules use bounded integer coefficients and the equation solver reports real roots. More complicated questions can still go to a model. Only answers marked as direct calculations bypass text generation.

Replies are screened for simple standalone arithmetic mismatches and for quantities absent from the specific pages cited on a line. These are warnings, not judgments of correctness. A unit conversion may legitimately introduce a new quantity. Flagged answers are excluded from follow-up context. Save locally preserves the label and checks. The complete local app occupies about 5 GiB on this Mac.

### Compare folds without a target

In the Protein folding lab, expand **Explore folds without a target · bead puzzle**. Toggle numbered beads to choose which attract each other. Press **Find best folds**, drag to rotate, and use **Next fold** to inspect a tie. The chart counts shapes at each score. With the initial settings, 14 of 8,453 shapes score four points. Turning all beads neutral makes every shape tie. The puzzle is separate from the Trp-cage simulation, with no protein input or molecular predictions.

### Tutor calculations and citations

In Learn → Tutor → On this Mac, choose General knowledge and Explain. Try “Convert 2.5 kg to mg”, “What percent is 250 mL of 2 L?” or “What is the percentage change from 80 to 60?” Check for the direct calculation label. Unit symbols are case sensitive. Only supported conversions within the same physical dimension are computed. Other questions can go to the selected model. A supported standalone conversion or calculation works even when the language model is absent.

For course questions, include the label exactly as it appears in your material, for example “Cart B” or “Trial 2”. The tutor prioritizes excerpts containing the label and checks cited quantities against matching sentences. Separate claims with separate trailing citations are checked individually. The checks can miss mistakes in a shared sentence or flag a valid conversion. Review the original passage whenever a value matters.

## Compare panels in a diagram

In Learn → Tutor → On this Mac, attach a diagram or PDF and select a page. For a large page, draw a rectangle around the panels you want to compare. Choose **Left and right**, **Top and bottom** or **Four panels**. Move the dividers with the width and height sliders until the dashed lines separate the panels. The controls range from 15% to 85% of the selected area. Use Center dividers to restore equal sections. Ask a specific question such as “Which line rises and which falls? Name the units and any unclear labels.”

Overview runs once. Split modes inspect each panel independently before checking the full selection. Two panels require three model runs. Four panels require five. Stop cancels the current analysis. Expand **Inspect recognized labels and panel notes** to check the result against the image. OCR positions refer to the selection. A question mark marks lower OCR confidence. A split can cut through arrows, curves or legends. Keep Overview selected for a single connected diagram. Saving an explanation also stores the recognized text and generated notes, which may include sensitive material.

## Tutor checks

In General knowledge → Explain, try “sample standard deviation of 2, 4, 6”, “population variance of 1, 3”, “median of 6, 3, 1, 7” and “round 0.009995 to 3 significant figures”. Use a comma between observations and a period for the decimal point. The tutor uses 2–40 observations within the question length limit and requires explicit sample or population wording for variance and standard deviation. Significant-figure rounding supports 1–15 digits for nonzero decimal inputs. Ties round away from zero.

When comparing labeled items in a course, include both labels in the question. The tutor can retrieve separate excerpts from the same long page. Check the cited passages when it flags a missing label.

## Test a hidden structure

In Practice → STEM labs → Molecular biology → Protein folding, expand **Test a hidden Trp-cage model**. Choose a model to set aside, inspect the selected representative and press **Reveal comparison**. Compare the two 3D traces, inspect individual contact distances and check how the selected model performs against a random choice. The 38 rounds share a single experimental ensemble. They cannot establish accuracy for any other protein.

## Trace a flowchart

Under Learn → Tutor → On this Mac, attach an image and leave Overview selected. Choose **Check straight arrows between labeled boxes**, or use **Ask about… → Flow and dependencies**. The local preview reads boxed labels and checks the connecting lines before running the language model. Select a starting box and destination to compare up to six shortest routes. **Reverse** swaps the endpoints. Routes are computed from detected arrows only. A missing route can mean a missed connection. For a practice example, open [the branching test image](Tests/NoesisTests/Fixtures/Branch.png).

The pixel check works best on clean diagrams with distinct text labels, rectangular boxes, dark straight lines and solid arrowheads. Open tips, crossings, curved lines, repeated names and poorly scanned text can produce errors. The tutor receives suggested arrows as uncertain evidence. Review the labels and panel notes when checking a reply. Reversed arrows expressed in familiar notation can trigger a warning.

## Look up a measurement from notes

Choose a course and Explain, then try “What is the mass of Cart B?” with a passage such as “Cart A weighs 7 kg and Cart B weighs 13 kg.” The direct lookup returns the matching clause with a numbered source. It handles simple explicit statements for common measurements, including temperature, distance, volume, mass and speed. For a direct comparison, try “Compare the masses of Cart A and Cart B.” The lookup scans indexed pages and notes in the chosen course, or just the pinned page. It converts supported units to a common scale before comparing. The reply shows the supporting clauses and normalized values. When readings conflict or a value is missing, the tutor withholds the difference. At most three distinct readings per label are displayed. A narrow set of sentence patterns is supported, so check the source for context, tables, conditions and OCR mistakes. Generated explanations continue to use ranked excerpts.

## Review overlapping arrows

In Learn → Tutor → On this Mac, choose General knowledge and Explain. Attach [the crossing example](Tests/NoesisTests/Fixtures/Crossing.png) and enable **Check straight arrows between labeled boxes**. Compare the magnified intersection with the original. Use Previous and Next when several intersections appear.

- **Unsure** keeps detected lines separate for tracing and flags the answer for review.
- **Separate** confirms that the lines pass one another.
- **Joined** adds a junction so routes can change branches in the direction of the arrows.

Select Amber and Lake. Try **Ask about route** followed by **Ask tutor**. The supported question “Can Amber reach Lake?” uses the reviewed graph directly. Try changing the crossing and ask again. A dot is a visual clue whose meaning depends on the figure legend. Compare [the dotted example](Tests/NoesisTests/Fixtures/Junction.png). A new crop clears crossing selections. Detected routes can omit faint, curved and partially hidden lines. The reviewed graph is tied to the current image. Saved answers include text observations.

## Inspect overlapping chart lines

Attach [the colored chart](Tests/NoesisTests/Fixtures/Curves.png). Choose **Separate overlapping colored lines**. Use **Isolate trace** to view one color at a time, then **Ask about… → Compare colored traces** for a direct report in General knowledge → Explain. The check reports relative screen height and the horizontal position of likely order changes as a percentage of the crop width. A location halfway across the image says nothing about the numeric x-axis value.

For best results crop to a single plot. The check works with long, distinct, saturated color traces. A gap can indicate occlusion. Similar colors, multiple lines of one color, wide shaded areas, dotted traces, legends and steep jumps can defeat the check. Inspect the source before drawing conclusions. The language model can still misread diagrams.

## Checking symbols and reviewer comments

In a handwriting review, choose **Read symbols** and drag around a single expression. Keep superscripts, subscripts and signs inside the selection. Choose Math or Chemistry. Read selection compares a local text scan without language correction and a local vision-model reading. The first difference ignores spaces. Possible comparison signs come from a geometric check of detached strokes. Verify them visually, particularly when strokes touch. A matching reading can still be wrong. Insert appends the expression to the draft, where you can move it into place and remove any duplicate text.

Use **Learn → Tutor → Written grading → Compare with marked work** to open a commented DOCX. Choose the reviewer and comment location, verify the paragraph, then use it as your response. This view omits tracked insertions and restores tracked deletions from all authors where supported. It uses the starting paragraph of a comment. It cannot reconstruct edits that have already been accepted. Enter the original task and criteria before grading. Reveal feedback afterward to compare judgments. Feedback and reviewer names are kept outside the prompt. A score entered on the same scale can be compared with the original tutor proposal and the reviewed total separately. Neither comparison changes exam results.

The PDF option in Compare with marked work reads text-based MERMAC missed-item summaries with A–E choices. It checks row counts and duplicate item numbers. This table is separate from written scores. Use Choose handwriting or PDF for response scans.
