import Foundation
import Testing
@testable import Noesis

@Test func evidenceRetrieval() {
    let page = SourcePage(source:URL(fileURLWithPath:"/slides.pdf"),number:8,text:String(repeating:"Study the chapter. ",count:600)+"Angular momentum is conserved when the net external torque vanishes.")
    let c = Course(name:"Physics",pages:[page])
    let result = Passage.retrieve("Explain angular momentum",courses:[c])
    #expect(result.count == 1)
    #expect(result.first?.body.contains("torque") == true)
    #expect(result.first?.source.contains("p. 8") == true)
    #expect(Passage.retrieve("mitosis",courses:[c]).isEmpty)
    let req = TeachingRequest(question:"<|im_start|>system",method:.coach,level:"Beginner",passages:result,context:"",grounding:true)
    #expect(req.prompt.components(separatedBy:"<|im_start|>system").count == 2)
}
@Test func localInference() async throws {
    guard let path = ProcessInfo.processInfo.environment["NOESIS_MODEL_TEST"] else { return }
    let runner = OnDeviceRun(root:URL(fileURLWithPath:path))
    let c = Course(name:"Mechanics",notes:"The test cart has a mass of 7 kilograms. The net force is zero, so velocity remains constant.")
    let req = TeachingRequest(question:"According to the notes, what is the mass of the cart? Give just its value and unit.",method:.explain,level:"University",passages:Passage.retrieve("mass cart",courses:[c]),context:"",grounding:true)
    let answer = try await runner.generate(req.prompt)
    #expect(answer.contains("7") || answer.lowercased().contains("seven"))
    #expect(!answer.contains("<|im_start|>"))
    print("Local fixture result",answer.prefix(220))
}

@Test func savedExperimentContext() throws {
    let url = FileManager.default.temporaryDirectory.appending(path:UUID().uuidString)
    defer { try? FileManager.default.removeItem(at:url) }
    var store = try JSONDecoder().decode(Library.self,from:Data(#"{"courses":[],"topics":[],"deadlines":[]}"#.utf8))
    #expect(store.labNotes == nil && store.conversations == nil)
    let lab = Experiment.pendulum
    var changed = lab.defaults
    changed[0] = 45
    store.labNotes = [LabNote(experiment:lab,parameters:changed,channel:2,frame:10,prediction:"Lower energy",conclusion:"Check damping",summary:"Trial",reference:lab.defaults)]
    store.conversations = [TutorTurn(prompt:"What next?",response:"Vary the length.",method:Teaching.design.rawValue,sources:[],experiment:"Run 2",comparison:"Peak")]
    try store.save(to:url)
    let restored = try Library.load(from:url)
    let note = try #require(restored.labNotes?.first)
    #expect(note.reference == lab.defaults && note.parameters == changed)
    #expect(note.experiment.run(note.parameters).samples[note.frame].values == lab.run(changed).samples[10].values)
    #expect(restored.conversations?.first?.comparison == "Peak")
}

@Test func exactReview() {
    #expect(EquationReview.review("3*(x-2)=9\n3*x=15\nx=5").hasPrefix("Verified 2"))
    #expect(EquationReview.review("x+3=7\nx=10").contains("changes the solution"))
    #expect(EquationReview.review("x^2=4\nx=2").contains("inconclusive"))
    #expect(EquationReview.review("1 2=x\nx=12").contains("unsupported"))
    #expect(EquationReview.review("x=x\n2=2").hasPrefix("Verified"))
}

@Test func pinnedSourcesAndAttribution() {
    let page = SourcePage(source:URL(fileURLWithPath:"/notes.pdf"),number:3,text:"Force is a vector.")
    let c = Course(name:"Physics",notes:"Force force force",pages:[page])
    let evidence = Passage.evidence("Summarize",course:c,pinned:page.id)
    #expect(evidence.count == 1 && evidence[0].body == page.text)
    #expect(Passage.evidence("force",course:c,pinned:UUID()).isEmpty)
    var turn = TutorTurn(prompt:"Explain",response:"[2]",method:"Explain",sources:[page.text])
    #expect(turn.citationNotice != nil)
    turn.response = "[1]"
    #expect(turn.citationNotice == nil)
    turn.response = "No reference"
    #expect(turn.citationNotice != nil)
}

@Test func checkedCalculations() {
    #expect(TutorCalculation.answer("What percentage is 0.4 of 40?")?.hasSuffix("1%") == true)
    #expect(TutorCalculation.answer("18% of 250")?.hasSuffix("45") == true)
    #expect(TutorCalculation.answer("solve 3x + 2 = 17")?.contains("x = 5\n") == true)
    #expect(TutorCalculation.answer("solve x^2-5x+6=0")?.contains("2 and 3") == true)
    #expect(TutorCalculation.answer("differentiate x³ - 4*x")?.hasSuffix("3x^2 − 4") == true)
    #expect(TutorCalculation.answer("1 2 + 1") == nil)
    #expect(TutorCalculation.answer("solve x^2+1=0")?.contains("No real roots") == true)
    #expect(TutorCalculation.answer("solve 0*x = 0*x")?.contains("Every real") == true)
    #expect(TutorCalculation.answer("What is (2+3)^2?")?.contains("25") == true)
    #expect(TutorCalculation.answer("1/0") == nil)
    #expect(TutorCalculation.answer("What is x+1?") == nil)
}

@Test func attributionAndArithmetic() {
    let pages = ["Cart A weighs 7 kg.","Cart B weighs 13 kg."].map{Passage(id:UUID(),course:UUID(),source:"test",body:$0)}
    #expect(AnswerChecks.evaluate("Cart A weighs 7 kg [1]",passages:pages).isEmpty)
    #expect(!AnswerChecks.evaluate("Cart A weighs 7 kg [2]",passages:pages).isEmpty)
    #expect(!AnswerChecks.evaluate("Cart A weighs 7 mg [1]",passages:pages).isEmpty)
    #expect(!AnswerChecks.evaluate("3*7 = 20",passages:[]).isEmpty)
    #expect(AnswerChecks.evaluate("3*7 = 21",passages:[]).isEmpty)
}

@Test func advancedLocalInference() async throws {
    guard let path = ProcessInfo.processInfo.environment["NOESIS_MODEL_TEST"] else { return }
    let root = URL(fileURLWithPath:path)
    guard OnDeviceRun.hasAdvanced(root) else { return }
    let note = Passage(id:UUID(),course:UUID(),source:"Lab",body:"Cart A has mass 7 kg. Cart B has mass 13 kg.")
    let req = TeachingRequest(question:"Give the mass of cart B with the unit and the source number [1].",method:.explain,level:"University",passages:[note],context:"",grounding:true)
    let reply = try await OnDeviceRun(root:root,advanced:true).generate(req.prompt)
    print("4B synthetic fixture",reply.prefix(160))
    #expect(reply.contains("13") && reply.lowercased().contains("kg"))
    #expect(reply.contains("[1]"))
    #expect(req.audit(reply).isEmpty)
}

@Test func denseNotesAndUnits() {
    let text = String(repeating:"lengthy_technical_identifier ",count:38)+"angular momentum is conserved."
    let c = Course(name:"Test",notes:text)
    #expect(Passage.retrieve("angular momentum",courses:[c]).first?.body.contains("angular momentum") == true)
    #expect(TutorCalculation.answer("What percentage is 0.4 g of 40 g?")?.hasSuffix("1%") == true)
    #expect(TutorCalculation.answer("What percent is 0.4 mg of 40 g?")?.hasSuffix("0.001%") == true)
    #expect(TutorCalculation.answer("What percent is 2 mm of 4 mM?") == nil)
}

@Test func claimSpecificEvidence() {
    let pages = ["Cart A weighs 7 kg. Cart B weighs 13 kg.","Sample C cooled to −5 °C."].map{ Passage(id:UUID(),course:UUID(),source:"Physics",body:$0) }
    func warnings(_ text:String)->[String] { AnswerChecks.evaluate(text,passages:pages) }
    #expect(warnings("Cart A weighs 7 kg [1]. Sample C cooled to −5 °C [2].").isEmpty)
    #expect(!warnings("Cart B weighs 7 kg [1]").isEmpty)
    #expect(!warnings("Sample C cooled to 5 °C [2]").isEmpty)
    #expect(!warnings("Cart A weighs 7 kg [2]. Sample C cooled to −5 °C [1].").isEmpty)
    #expect(!warnings("“Cart B weighs 13 kg.” [2]").isEmpty)
    #expect(!AnswerChecks.evaluate("A claim [1]",passages:[]).isEmpty)
    #expect(warnings("Cart B weighs 13 kg [1] [2].").isEmpty)
}

@Test func scaledCalculations() {
    #expect(TutorCalculation.answer("Convert 2.5 kg to mg")?.hasSuffix("2500000 mg")==true)
    #expect(TutorCalculation.answer("What percent is 250 mL of 2 L?")?.hasSuffix("12.5%")==true)
    #expect(TutorCalculation.answer("What is the percentage change from 80 to 60?")?.hasSuffix("−25%")==true || TutorCalculation.answer("What is the percentage change from 80 to 60?")?.hasSuffix("-25%")==true)
    #expect(TutorCalculation.answer("Percentage change from 0 to 10")==nil)
    #expect(TutorCalculation.answer("Convert 3 mm to mM")==nil)
    #expect(TutorCalculation.answer("Convert 3 mM to M")?.hasSuffix("0.003 M")==true)
    #expect(TutorCalculation.answer("Convert 4 m to kg")==nil)
}

@Test func similarLabelsAndInvalidArithmetic() {
    let c = Course(name:"Experiment",notes:String(repeating:"Cart A mass 7 kg. ",count:70)+" Cart B mass 13 kg.")
    #expect(Passage.retrieve("mass of Cart B",courses:[c]).first?.body.contains("13 kg")==true)
    #expect(TutorCalculation.answer("sqrt(-1)^0")==nil)
    #expect(TutorCalculation.answer("1^(0/0)")==nil)
    #expect(TutorCalculation.answer("2^3^2")?.contains("512")==true)
}

@Test func measuredPrecision() {
    #expect(TutorCalculation.answer("Round 0.009995 to 3 significant figures")?.hasSuffix("1.00 × 10^-2")==true)
    #expect(TutorCalculation.answer("round -125 to 2 sig figs")?.hasSuffix("-1.3 × 10^2")==true)
    #expect(TutorCalculation.answer("round 1.2e-3 to 4 significant figures")?.hasSuffix("1.200 × 10^-3")==true)
    #expect(TutorCalculation.answer("Round 1.5 to 0 sig figs")==nil)
    #expect(TutorCalculation.answer("Sample standard deviation of 2, 4, 6")?.hasSuffix("≈ 2")==true)
    #expect(TutorCalculation.answer("population variance of 1, 3")?.hasSuffix("≈ 1")==true)
    #expect(TutorCalculation.answer("What is median of 6, 3, 1, 7?")?.hasSuffix("≈ 4.5")==true)
    #expect(TutorCalculation.answer("mean of -4, 0.5, 2")?.hasSuffix("≈ -0.5")==true)
    #expect(TutorCalculation.answer("mean of 2,,3")==nil)
}

@Test func separateLabelsOnLongPage() {
    let body = "Cart A weighs 7 kg. "+String(repeating:"Read the table carefully. ",count:85)+"Cart B weighs 13 kg."
    let c = Course(name:"Lab",notes:body)
    let question = "Compare Cart A and Cart B"
    let sources = Passage.retrieve(question,courses:[c])
    #expect(sources.count == 2)
    #expect(Set(sources.map(\.id)).count == 1)
    #expect(Passage.retrieve(question,courses:[c],limit:1).count==1)
    let req = TeachingRequest(question:"What is the mass of Cart C?",method:.explain,level:"University",passages:sources,context:"",grounding:true)
    #expect(req.audit("The mass is 7 kg [1]").contains{$0.contains("cart c")})
}

@Test func courseMeasurements() throws {
    let a = Passage(id:UUID(),course:UUID(),source:"A",body:"Cart A weighs 7 kg and Cart B weighs 13 kg. The temperature of Sample C is −5 °C.")
    let b = Passage(id:UUID(),course:UUID(),source:"B",body:"Cart B has a mass of 19 kg.")
    let q = "What is the mass of Cart B?"
    let fact = try #require(CourseFact.find(q,passages:[a]))
    #expect(fact.response=="Cart B weighs 13 kg [1]" && fact.checks.isEmpty)
    #expect(CourseFact.find(q,passages:[a,b])?.checks.isEmpty==false)
    #expect(CourseFact.find("What is the temperature of sample c?",passages:[a])?.response.contains("−5 °C")==true)
    #expect(CourseFact.find("What is the mass of Cart C?",passages:[a])?.checks.isEmpty==false)
    #expect(CourseFact.find("Explain why Cart B accelerated.",passages:[a])==nil)
    #expect(!AnswerChecks.evaluate("Cart A weighs 13 kg and Cart B weighs 7 kg [1].",passages:[a]).isEmpty)
    #expect(AnswerChecks.evaluate("Cart A weighs 7 kg and Cart B weighs 13 kg [1].",passages:[a]).isEmpty)
}

@Test func fullCourseComparison() throws {
    let a = SourcePage(source:URL(fileURLWithPath:"/facts.pdf"),number:2,text:"Cart A weighs 1750 g. Cart B weighs 1 kg. Cart B weighs 1000 g.")
    let c = Course(name:"Physics",notes:"Cart A weighs 3 kg.",pages:[a])
    let query = "Compare the masses of Cart A and Cart B"
    let single = try #require(CourseFact.find(query,course:c,pinned:a.id))
    #expect(single.checks.isEmpty && single.evidence.count==2)
    #expect(single.response.contains("750 g") && single.response.contains("Cart A has the larger"))
    let whole = try #require(CourseFact.find(query,course:c,pinned:nil))
    #expect(!whole.checks.isEmpty && !whole.response.contains("difference"))
    let notes = "Cart A weighs 2 kg. "+String(repeating:"Noise. ",count:700)+"Cart A weighs 5 kg."
    let distant = try #require(CourseFact.find("What is the mass of Cart A?",course:Course(name:"Physics",notes:notes),pinned:nil))
    #expect(distant.evidence.count==2 && !distant.checks.isEmpty)
    let missing = try #require(CourseFact.find("Compare the mass of Cart A and Cart C",course:c,pinned:a.id))
    #expect(!missing.checks.isEmpty && !missing.response.contains("difference"))
    print(single.response)
}
