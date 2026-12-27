import SwiftUI

struct Item:Codable,Identifiable {
    var id = UUID()
    var topic:UUID
    var question = "", key = "", kind = "Short answer", level = "Standard"
    var points = 1
    var transfer = false
    var image:Diagram?
    var calibration:Calibration?
    var normalized:String { question.lowercased().split(whereSeparator:{$0.isWhitespace}).joined(separator:" ") }
    func check(_ response:String) -> Bool {
        let text = response.trimmingCharacters(in:.whitespacesAndNewlines)
        let expected = key.trimmingCharacters(in:.whitespacesAndNewlines)
        guard !text.isEmpty else { return false }
        if kind == "Numeric" {
            guard let x = Double(text),let y = Double(expected),x.isFinite,y.isFinite else { return false }
            return abs(x-y) <= 1e-8*max(1,abs(y))
        }
        return text.caseInsensitiveCompare(expected) == .orderedSame
    }
}
struct Answer:Codable,Identifiable {
    var id = UUID()
    var item:Item
    var response = ""
    var seconds = 0.0
    var confidence = 0.5
    var awarded:Int?
    var reviewRows:[Marking.Row]?
    var keyed:Bool { item.kind != "Free response" }
    var correct:Bool { keyed && item.check(response) }
    var points:Int? { keyed ? (correct ? item.points : 0) : awarded }
}
struct ResultSet:Codable,Identifiable {
    var position:Int?
    var touched:Date?
    var id = UUID()
    var date = Date()
    var minutes:Int
    var answers:[Answer]
    var summary:String {
        if answers.contains(where:{$0.points == nil}) { return "Rubric pending" }
        return fraction.formatted(.percent)+(answers.contains(where:{!$0.keyed}) ? " including rubric scores" : "")
    }
    var fraction:Double {
        let points = answers.reduce(0){$0+$1.item.points}
        return Double(answers.compactMap(\.points).reduce(0,+))/Double(max(1,points))
    }
}
extension Library {
    func fresh(topic:UUID?,level:String,kind:String) -> [Item] {
        var used = Set((results ?? []).flatMap(\.answers).map{$0.item.normalized})
        used.formUnion(topics.map{Item(topic:$0.id,question:$0.prompt).normalized})
        return (bank ?? []).filter { i in
            (topic == nil || i.topic == topic) && (level == "All" || level == i.level) &&
            (kind == "All" || kind == i.kind) && used.insert(i.normalized).inserted
        }
    }
}
struct ExamSetup:View {
    @Environment(Study.self) var s
    @State var chosen:UUID?
    @State var template = Generator.linear
    @State var minutes = 20
    @State var count = 5
    @State var level = "All"
    @State var kind = "All"
    @State var draft = Item(topic:UUID())
    @State var adaptive = false
    @State var target = 0.7
    @State var editDiagram = false
    let kinds = ["Free response","Diagram","Short answer","Numeric","Multiple choice","Passage","Data analysis"]
    let levels = ["Foundational","Standard","Advanced"]
    var body:some View {
        let items = s.library.fresh(topic:chosen,level:level,kind:kind)
        OceanGlassCard {
            Text("Mock examination").font(Design.serif(26))
            Text("Use authorized, original questions. Answers are compared to your key ignoring case and outer spaces. Numeric tolerance is 10⁻⁸ × max(1, |key|). Include choices or data in the prompt. Free responses support local rubric grading after submission.")
            if s.library.topics.isEmpty { Text("Create a course topic first.") }
            else {
                DisclosureGroup("Add an evaluation question") {
                    Picker("Topic",selection:$draft.topic) {
                        ForEach(s.library.topics) { Text($0.title).tag($0.id) }
                    }
                    TextField("Question and choices if applicable",text:$draft.question,axis:.vertical).lineLimit(2...6)
                    TextField(draft.kind == "Free response" ? "Rubric · one criterion per line (1–6)" : "Exact answer",text:$draft.key,axis:.vertical)
                    if draft.kind == "Free response" { Text("Equal weights by default. Start a criterion with [2] to give it double weight. Use weights 1–99.").font(.caption) }
                    if draft.kind == "Diagram" {
                        Button("Set diagram and masks") { editDiagram = true }
                            .sheet(isPresented:$editDiagram) { DiagramEditor(diagram:$draft.image) }
                    }
                    Picker("Format",selection:$draft.kind) { ForEach(kinds,id:\.self) { Text($0) } }
                    Picker("Difficulty",selection:$draft.level) { ForEach(levels,id:\.self) { Text($0) } }
                    if draft.kind != "Free response" { CalibrationFields(item:$draft) }
                    Toggle("New application of this topic",isOn:$draft.transfer)
                    Stepper("\(draft.points) points",value:$draft.points,in:1...100)
                    Button("Add to exam pool") {
                        if draft.kind == "Free response" { draft.calibration = nil }
                        s.library.bank = (s.library.bank ?? [])+[draft]
                        draft = Item(topic:draft.topic)
                    }.disabled((draft.kind != "Free response" && draft.calibration?.usable == false) || (draft.kind == "Diagram" && draft.image == nil) || !draft.question.filled || !draft.key.filled || (draft.kind == "Numeric" && Double(draft.key)?.isFinite != true))
                }.onAppear { if !s.library.topics.contains(where:{$0.id == draft.topic}) { draft.topic = s.library.topics[0].id } }
                DisclosureGroup("Generate verified math questions") {
                    Text("Choose a topic below to attach five new numerical problems. Use this only for a matching math topic.")
                    Picker("Template",selection:$template) {
                        ForEach(Generator.allCases,id:\.self) { Text($0.rawValue).tag($0) }
                    }
                    Button("Generate five questions") {
                        guard let chosen else { return }
                        let generated = (1...5).compactMap { _ in template.make(topic:chosen,a:Int.random(in:2...40),b:Int.random(in:1...50)) }
                        s.library.bank = (s.library.bank ?? [])+generated
                        kind = "Numeric"; level = "All"
                    }.disabled(chosen == nil)
                }
                Divider()
                Picker("Coverage",selection:$chosen) {
                    Text("Cumulative").tag(UUID?.none)
                    ForEach(s.library.topics) { Text($0.title).tag(Optional($0.id)) }
                }
                if let topic = s.library.topics.first(where:{$0.id == chosen}) { AuthorPractice(topic:topic).id(topic.id) }
                else { Text("Choose a topic under Coverage to generate AI practice.").font(.caption) }
                Picker("Difficulty",selection:$level) { ForEach(["All"]+levels,id:\.self) { Text($0) } }
                Picker("Format",selection:$kind) { ForEach(["All"]+kinds,id:\.self) { Text($0) } }
                Stepper(minutes == 0 ? "Untimed" : "\(minutes) minutes · zero for untimed",value:$minutes,in:0...240,step:5)
                Stepper("Up to \(count) questions · \(items.count) unused matches",value:$count,in:1...100)
                BlueprintEditor(minutes:minutes,kinds:kinds,levels:levels)
                Toggle("Prioritize weak topics and adjust difficulty from recent keyed responses",isOn:$adaptive)
                if adaptive {
                    Text("Target success · "+target.formatted(.percent))
                    Slider(value:$target,in:0.5...0.9,step:0.05).accessibilityLabel("Target success").accessibilityValue(target.formatted(.percent))
                    Text("One item per available topic each round. Estimates use keyed attempts with extra weight on recent results. Sparse histories rely on difficulty labels.").font(.caption)
                }
                Button("Begin exam") {
                    s.exam = ResultSet(minutes:minutes,answers:(adaptive ? s.library.adaptivePool(items,target:target) : items.shuffled()).prefix(count).map{Answer(item:$0)})
                }.buttonStyle(GlowButton()).disabled(items.isEmpty)
            }
        }
        Readiness()
    }
}
struct ExamRoom:View {
    @Environment(Study.self) var s
    @State var test:ResultSet
    @State var index:Int
    init(test:ResultSet) {
        _test = State(initialValue:test)
        _index = State(initialValue:test.position ?? 0)
        _last = State(initialValue:test.minutes == 0 ? Date() : test.touched ?? test.date)
    }
    func checkpoint() {
        guard s.exam?.id == test.id else { return }
        test.position = index; test.touched = last
        s.exam = test
    }
    @State var last = Date()
    @State var confirm = false
    @State var restore = false
    var end:Date { test.date.addingTimeInterval(Double(test.minutes*60)) }
    func move(_ target:Int) {
        let now = test.minutes == 0 ? Date() : min(Date(),end)
        test.answers[index].seconds += max(0,now.timeIntervalSince(last))
        last = now; index = target; checkpoint()
    }
    func finish() {
        guard s.exam != nil else { return }
        move(index)
        var library = s.library
        library.results = (library.results ?? [])+[test]
        library.activeExam = nil
        s.lastExam = true
        s.library = library
    }
    var body:some View {
        VStack(alignment:.leading,spacing:24) {
            HStack {
                Text("Question \(index+1) of \(test.answers.count)").font(.title)
                Spacer()
                if test.minutes > 0 { Text(timerInterval:test.date...end,countsDown:true).monospacedDigit().frame(width:90) }
            }
            ProgressView(value:Double(index+1),total:Double(test.answers.count))
            let a = test.answers[index]
            Text("\(a.item.kind) · \(a.item.points) points")
            ScrollView { if let d = a.item.image { DiagramView(diagram:d).frame(maxHeight:240) }; Text(a.item.question).font(.title2).frame(maxWidth:.infinity,alignment:.leading) }
            TextField("Answer",text:$test.answers[index].response,axis:.vertical).textFieldStyle(.roundedBorder).lineLimit(2...8)
                .onChange(of:test.answers[index].response) { checkpoint() }
            Slider(value:$test.answers[index].confidence) { Text("Confidence \(a.confidence,format:.percent)") }
                .onChange(of:test.answers[index].confidence) { checkpoint() }
            HStack {
                Button("Previous") { move(index-1) }.disabled(index == 0)
                Button("Next") { move(index+1) }.disabled(index+1 == test.answers.count)
                Spacer()
                Button("Submit exam") { confirm = true }.buttonStyle(GlowButton())
            }
        }.padding(60).frame(maxWidth:960).alert("Submit all answers? Blank answers receive zero.",isPresented:$confirm) {
            Button("Submit") { finish() }; Button("Keep working",role:.cancel) {}
        }.task {
            if test.minutes > 0 && Date() >= end { finish(); return }
            if let window = NSApp.keyWindow,!window.styleMask.contains(.fullScreen) {
                restore = true; window.toggleFullScreen(nil)
            }
            guard test.minutes > 0 else { return }
            while !Task.isCancelled && Date() < end { try? await Task.sleep(for:.milliseconds(250)) }
            if !Task.isCancelled { finish() }
        }.onDisappear {
            if restore,let window = NSApp.keyWindow,window.styleMask.contains(.fullScreen) { window.toggleFullScreen(nil) }
        }
    }
}
struct Readiness:View {
    @Environment(Study.self) var s
    @AppStorage("threshold") var threshold = 0.9
    var body:some View {
        let tests = s.library.results ?? []
        OceanGlassCard {
            Text("Independent exam history").font(Design.serif(24))
            Slider(value:$threshold,in:0.5...1,step:0.01) { Text("Accuracy goal \(threshold,format:.percent)") }
            Text("Scores use your keys. Authoring questions can inflate results. No calibrated grade prediction.").foregroundStyle(Color.muted)
            CalibrationReport(answers:tests.flatMap(\.answers))
            if tests.isEmpty { Text("Take a mock exam to start.") }
            ForEach(s.library.topics) { t in
                let groups = tests.map{$0.answers.filter{$0.keyed && $0.item.topic == t.id}}.filter{!$0.isEmpty}
                let answers = groups.flatMap{$0}
                if !answers.isEmpty {
                    let rate = Double(answers.filter(\.correct).count)/Double(answers.count)
                    let transfer = answers.filter{$0.item.transfer}
                    Text("\(t.title) · \(rate,format:.percent) · \(groups.count) exams · Transfer \(transfer.filter(\.correct).count)/\(transfer.count)")
                    let evidence = Evidence(t,in:s.library)
                    Text(evidence.next(threshold)).foregroundStyle(Color.sea)
                    DisclosureGroup("View evidence") {
                        Text(evidence.interval+" · Descriptive only. Items may be related.")
                        Text("Confidence minus accuracy · "+((evidence.bias ?? 0)*100).decimal+" percentage points")
                        Text("Timed items · \(evidence.timed.count) · Delayed self-checks · \(evidence.delayed.count)")
                        Button("Practice next step") { s.start(evidence.gaps.first ?? t) }
                    }
                }
            }
            ForEach(tests.reversed()) { test in
                DisclosureGroup("\(test.date.formatted()) · \(test.minutes == 0 ? "Untimed" : "Timed") · \(test.summary)") {
                    ForEach(test.answers) { a in
                        VStack(alignment:.leading) {
                            Text(a.item.question).bold()
                            if let d = a.item.image { DiagramView(diagram:d,reveal:true).frame(maxHeight:180) }
                            Rubric(answer:a,test:test.id)
                            Text("Response · \(a.response)    Key · \(a.item.key)    \(a.keyed ? (a.correct ? "Matched" : "Review") : "Rubric")")
                            Text("\(a.seconds.decimal)s · Confidence \(a.confidence,format:.percent)")
                        }.frame(maxWidth:.infinity,alignment:.leading)
                    }
                }
            }
        }
    }
}

enum Generator:String,CaseIterable {
    case linear = "Linear equations",derivative = "Power rule",area = "Definite integral"
    func make(topic:UUID,a:Int,b:Int) -> Item? {
        let prompt:String,expected:Int,check:Double
        switch self {
        case .linear:
            prompt = "Solve for x: \(a)x + \(b) = \(a*b+b)."
            expected = b
            check = MathLab.root({Double(a)*$0+Double(b)-Double(a*b+b)},0,100) ?? .nan
        case .derivative:
            prompt = "Evaluate the derivative of \(a)x² at x = \(b)."
            expected = 2*a*b
            check = MathLab.derivative({Double(a)*$0*$0},Double(b))
        case .area:
            prompt = "Integrate \(2*a)x from 0 to \(b)."
            expected = a*b*b
            check = MathLab.integral({Double(2*a)*$0},0,Double(b))
        }
        guard abs(Double(expected)-check) < 1e-6 else { return nil }
        return Item(topic:topic,question:prompt,key:String(expected),kind:"Numeric")
    }
}
