# Educational validation protocol

With opt-in only, preselect comparable topics within courses using baseline difficulty and prior quiz scores. Randomly assign within pairs to study strategies with equal minutes. Reserve unseen test and transfer items and blind the scorer to condition. Record immediate accuracy, independent seven-day and thirty-day accuracy, novel application rubric scores, and correct responses per active minute. Separately compare entered course outcomes to predeclared baselines, accounting for grading changes. Report paired differences, sample sizes, missing follow-ups and uncertainty. Track hint use, fatigue and interruptions. Treat small samples as descriptive and avoid causal conclusions from grades. Recalibrate estimates only on separate training data and evaluate on held-out semesters. Software tests cannot establish educational benefit.

## Private coursework checks

Tests/NoesisTests/ReviewTests.swift contains opt-in tests. A temporary directory passed in NOESIS_LOCAL_PACK holds documents.txt with one UTF-8 record per PDF. Each record uses pipe-separated fields for the relative PDF filename, a distinctive retrieval term and optionally one space-separated term list per leading page to compare with Vision. terms.txt contains optional vocabulary. When NOESIS_FIGURE_TEST points to a model directory, title.txt supplies a PDF filename and expected first line separated by a pipe. Use only disposable test directories. No coursework is checked into the repository.

The term check counts expected whole tokens anywhere on their respective pages. It does not measure exact transcription, false additions, correct placement or mathematical notation. Some vocabulary was selected after inspecting the first two pages. Any performance estimate should use separate pages and reference transcripts unseen during development.

NOESIS_MARKING_TEST points to local inference resources for the extended written-response checks. Synthetic reference marks exercise known cases. Estimating grading quality would require unseen responses marked independently by instructors, per-criterion agreement, unresolved rates and a record of score discrepancies.

An optional rubric.txt in the test directory enables a positive end-to-end trial with one PDF filename, one page number, one question and then one criterion per line. The trial checks an unedited scan against practice criteria written for that page. An instructor-scored assessment is still needed to assess agreement on open-ended answers.

NOESIS_REVIEW_FILE selects a private text manifest containing two commented Word document paths, the selected reviewer name, a text-based MERMAC summary path and then comment IDs followed by pipe-separated criteria. The named author and feedback do not enter the grading prompt. The instructor trial checks data separation and records decisions for qualitative comparison. It does not calculate numerical agreement from comments.

NOESIS_SYMBOL_SAMPLES selects a local manifest with a PDF path followed by a one-based page number and crop x, y, width and height in a 620-unit-high preview. Each row ends with a pipe and expected notation. The trial compares readings after normalizing spacing and subscript digits. The sample check covers transcription availability separately from exact-match counts.
