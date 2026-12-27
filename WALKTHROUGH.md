# How NOESIS checks a tutor answer

Suppose a student asks what percentage 250 mL represents out of 2 L. Dividing the two visible numbers gives a plausible-looking answer that is off by a factor of 1,000. NOESIS can solve this case without sending the question to a language model.

1. [Tutor calculations](Sources/Noesis/TutorAccuracy.swift) recognize a supported percentage question and check the units. Two liters equal 2,000 mL, so the result is 12.5%.
2. For questions tied to notes, [course fact extraction](Sources/Noesis/CourseFact.swift) keeps the source clause with a measurement. A student can check which trial the value describes.
3. For open-ended questions, [local inference](Sources/Noesis/OnDevice.swift) uses pretrained models. [Tutor checks](Sources/Noesis/TutorChecks.swift) add safeguards. Even a valid citation can accompany an incorrect conclusion.

## What changed during development

An early grading trial left four of six rubric decisions unresolved across three essay passages. After giving the model numbered sentences to reference, it returned all six decisions. Two gaps agreed with reviewer comments, but the tutor assessed a thesis more favorably than the reviewer. The criteria were developed with knowledge of the comments. This small trial measures completion and exposes disagreements. It cannot establish grading accuracy.

Handwriting presents a different failure. A geometry check recovered three comparison signs in one difficult example. Only one of three complete expressions matched after normalization. [Symbol recognition](Sources/Noesis/SymbolReader.swift) and [notation tests](Tests/NoesisTests/NotationTests.swift) show why individual symbols and whole expressions need separate checks.

## Other code worth reading

- [Exam assembly](Sources/Noesis/Blueprint.swift) can reassign an earlier question when overlapping quotas would otherwise leave a slot empty.
- [Storage](Sources/Noesis/Storage.swift) saves a single JSON snapshot in SQLite. This simplifies atomic updates for one learner. Large libraries would benefit from separate page and attempt tables.
- [Validation](VALIDATION.md) describes opt-in checks. [Development notes](DEVELOPMENT_STATUS.md) record local results. Private coursework is excluded.

A useful next evaluation would freeze the rubric before viewing independent marks, then report agreement and unresolved decisions separately on unseen responses.
