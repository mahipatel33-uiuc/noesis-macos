import SwiftUI

struct TutorSeed:Identifiable {
    var id = UUID()
    let title:String
    let details:String
    var question:String = "Explain this result and suggest one change I could test."
    var course:UUID?
    var comparison:String?
    var pinned:UUID?
}
struct TutorDesk:View {
    @Environment(Study.self) var s
    @State var configured = 0
    var body:some View {
        Picker("Tutor",selection:$configured) {
            Text("On this Mac").tag(0)
            Text("Independent practice").tag(1)
            Text("Assignments").tag(3)
            Text("Written grading").tag(4)
            Text("Other providers").tag(2)
        }.pickerStyle(.segmented).labelsHidden()
        if configured == 4 { WrittenAssignment() } else if configured == 3 { AssignmentDesk() } else if configured == 2 { Tutor() } else if configured == 1 { IndependentDrill() } else { OfflineDesk() }
    }
}
struct OfflineDesk:View {
    @Environment(Study.self) var s
    @AppStorage("advancedTextTutor") private var advanced = true
    var larger:Bool { advanced && OnDeviceRun.hasAdvanced(OnDeviceRun.bundled) }
    var engineName:String { larger ? "Qwen3 4B":"Qwen 1.5B" }
    @State private var course:UUID?
    @State private var pinned:UUID?
    @State private var earlier:[TutorTurn] = []
    @State private var question = ""
    @State private var level = "University"
    @State private var method = Teaching.explain
    @State private var answer:TutorTurn?
    @State private var continueTurn = true
    @State private var seed:TutorSeed?
    @State private var error = ""
    @State private var task:Task<Void,Never>?
    @State private var contextTopic:UUID?
    @State private var figure:StudyFigure?
    @State private var figureStatus = ""
    @State private var lastImage:UUID?
    @State private var lastBox:CGRect?
    @State private var lastChoices:[String:CrossingChoice] = [:]
    @State private var formula = ""
    @State private var point = 1.0
    @FocusState private var editing:Bool
    var selected:Course? { s.library.courses.first{$0.id == course} }
    var topics:[Topic] { s.library.topics.filter{ $0.course == course } }
    var body:some View {
        OceanGlassCard {
            HStack {
                Text("Study with your tutor").font(Design.serif(26))
                Spacer()
                Label(method == .extract ? "Offline · source text" : (figure == nil ? "Offline · "+engineName:"Offline · Qwen3-VL 2B"),systemImage:"lock.shield").foregroundStyle(Color.tide)
            }
            if method != .extract && !OnDeviceRun.available(OnDeviceRun.bundled) {
                Text("Direct calculations and excerpts work offline. For generated answers, run the model setup in README or select Other providers.").foregroundStyle(Color.rose)
            }
            if let seed {
                HStack {
                    Label(seed.title,systemImage:"waveform.path.ecg")
                    Spacer()
                    Button("Detach") { self.seed = nil; continueTurn = false }.disabled(task != nil)
                }
                if let comparison = seed.comparison {
                    Label("Computed comparison · 7 runs",systemImage:"checkmark.circle").foregroundStyle(Color.tide)
                    Text(comparison).monospacedDigit().textSelection(.enabled)
                }
                Text(seed.details).font(.callout).textSelection(.enabled)
            }
            if figure == nil && method != .extract && OnDeviceRun.hasAdvanced(OnDeviceRun.bundled) {
                Picker("Local model",selection:$advanced) {
                    Text("Qwen3 4B · larger").tag(true)
                    Text("Qwen 1.5B · faster").tag(false)
                }.pickerStyle(.segmented).disabled(task != nil)
            }
            settings.disabled(task != nil)
            if !earlier.isEmpty {
                DisclosureGroup("Earlier in this session · \(earlier.count)") {
                    ForEach(earlier) { turn in
                        VStack(alignment:.leading) {
                            Text(turn.prompt).bold()
                            Text(turn.computed == true ? "Direct calculation" : ((turn.isExtract || turn.lookup == true) ? "Course excerpt" : "Unverified AI answer")).font(.caption).foregroundStyle(Color.sea)
                            if turn.requiresReview { DisclosureGroup("Flagged response") { TutorProse(value:turn.response) } }
                            else { TutorProse(value:turn.response) }
                            Divider()
                        }.frame(maxWidth:.infinity,alignment:.leading)
                    }
                }
            }
            if let answer {
                Divider()
                response(answer)
            }
            composer
            if error.filled { Text(error).foregroundStyle(Color.rose) }
        }.textFieldStyle(.roundedBorder)
        .onAppear {
            if let initial = s.tutorSeed {
                seed = initial.pinned == nil ? initial:nil; question = initial.question; course = initial.course; pinned = initial.pinned
                if initial.comparison != nil { method = .design }
                s.tutorSeed = nil
            }
        }.onDisappear { task?.cancel(); task = nil }
        if let turns = s.library.conversations,!turns.isEmpty {
            OceanGlassCard {
                DisclosureGroup("Saved explanations · \(turns.count)") {
                    ForEach(turns.reversed()) { turn in
                        HStack {
                            Button(turn.prompt) {
                                course = turn.course; contextTopic = nil
                                figure = nil; answer = turn; continueTurn = !turn.requiresReview; question = ""; earlier = []; pinned = s.library.courses.first{$0.id == turn.course}?.pages?.first{$0.id == turn.pinned}?.id
                                method = Teaching(rawValue:turn.method) ?? .explain
                                seed = turn.experiment.map{TutorSeed(title:"Saved context",details:$0,comparison:turn.comparison)}
                            }.lineLimit(2)
                            Spacer()
                            Text(turn.date,format:.dateTime.month().day())
                            Button("Remove",role:.destructive) { s.library.conversations?.removeAll{$0.id == turn.id} }
                        }
                    }
                }
            }.disabled(task != nil)
        }
    }
    @ViewBuilder var settings:some View {
        HStack {
            Picker("Source",selection:$course) {
                Text("General knowledge").tag(UUID?.none)
                ForEach(s.library.courses) { Text($0.name).tag(Optional($0.id)) }
            }
            .onChange(of:course){
                contextTopic = nil
                if selected?.pages?.contains(where:{$0.id == pinned}) != true { pinned = nil }
            }
            Picker("Depth",selection:$level) {
                ForEach(["Foundations","University","Advanced"],id:\.self){Text($0)}
            }
        }
        if let c = selected {
            Text("\(c.pages?.count ?? 0) indexed pages · Uses matching excerpts and course notes only.").font(.caption).foregroundStyle(Color.sea)
            if let pages = c.pages,!pages.isEmpty {
                Picker("Search within",selection:$pinned) {
                    Text("All pages and notes").tag(UUID?.none)
                    ForEach(pages) { Text($0.citation).tag(Optional($0.id)) }
                }
                if pinned != nil { Text("One page pinned. Broad questions use the beginning of that page.").font(.caption) }
            }
            if !topics.isEmpty {
                Picker("Adapt to",selection:$contextTopic) {
                    Text("No activity history").tag(UUID?.none)
                    ForEach(topics) { Text($0.title).tag(Optional($0.id)) }
                }
            }
        }
        Picker("Teaching approach",selection:$method) {
            ForEach(Teaching.allCases,id:\.self) { Text($0.rawValue).tag($0) }
        }
        if selected != nil && method == .explain && figure == nil {
            Text("Try “What is the mass of Cart B?” or “Compare the masses of Cart A and Cart B”. Use the labels in your notes.").font(.caption).foregroundStyle(Color.sea)
        }
        if method == .extract {
            Text("Select a course and enter a search phrase. Returns indexed text directly, without AI generation.").foregroundStyle(Color.sea)
        }
        if method == .math || method == .check {
            EquationPanel { text in question = "Explain the first step that needs review, if any.\n"+text }
        }
        if method == .math {
            Text("Direct checks in General knowledge · try 18% of 250, solve 3x + 2 = 17 or differentiate x^3 - 4*x. Other questions use the model.").font(.caption)
            HStack {
                TextField("Optional check, e.g. x^2+1",text:$formula)
                Text("x ="); TextField("x",value:$point,format:.number).frame(width:80)
            }
            if formula.filled { Text(mathCheck).foregroundStyle(Color.sea) }
        }
    }
    var mathCheck:String {
        let result = Formula.value(formula,point)
        return result.isFinite ? "Direct evaluation · \(formula) at x = \(point) gives \(result)" : "Expression undefined or unsupported. Use * for multiplication."
    }
    @ViewBuilder func response(_ turn:TutorTurn) -> some View {
        Text(turn.prompt).font(.headline)
        if turn.lookup == true {
            Label("Course measurement lookup · no AI generation",systemImage:"text.magnifyingglass").foregroundStyle(Color.bio)
        } else if turn.computed == true {
            Label(turn.figureName == nil ? "Calculated locally · no AI generation":"Computed from detected pixels · verify against the original",systemImage:"function").foregroundStyle(Color.bio)
        } else {
            Text(turn.isExtract ? "Indexed course text · check OCR against the original" : (turn.engine ?? "AI")+" · unverified").font(.caption.bold()).foregroundStyle(turn.isExtract ? Color.bio : Color.rose)
        }
        if let image = turn.figureName { Text("Diagram · "+image+" · original image not saved").font(.caption) }
        if let observations = turn.figureObservations {
            DisclosureGroup("Inspect recognized labels and panel notes") {
                Text("OCR and AI observations can be wrong. Saving this reply includes these notes.").font(.caption)
                Text(verbatim:observations).textSelection(.enabled).fixedSize(horizontal:false,vertical:true)
            }.id(turn.id)
        }
        if let checks = turn.checks {
            ForEach(checks,id: \.self) { Text($0).foregroundStyle(Color.rose).textSelection(.enabled) }
        }
        if let warning = turn.citationNotice { Text(warning).foregroundStyle(Color.rose) }
        if turn.requiresReview {
            if turn.lookup != true,let source = turn.sources.first {
                Text("Check the retrieved evidence first").font(.headline)
                Text(verbatim:source).textSelection(.enabled).fixedSize(horizontal:false,vertical:true)
            }
            if turn.lookup == true || turn.computed == true { TutorProse(value:turn.response) }
            else { DisclosureGroup("Read flagged AI response") { TutorProse(value:turn.response) }.id(turn.id) }
        } else { TutorProse(value:turn.response) }
        if !turn.isExtract && turn.lookup != true && turn.computed != true { Text("Check the reasoning against your material. A citation alone cannot verify the answer.").foregroundStyle(Color.muted).font(.caption) }
        if !turn.sources.isEmpty && !turn.isExtract {
            DisclosureGroup("Inspect matched passages · \(turn.sources.count)") {
                ForEach(Array(turn.sources.enumerated()),id:\.offset) { i,passage in
                    Text(verbatim:"[\(i+1)] "+passage).textSelection(.enabled).padding(.vertical,5)
                }
            }
        }
        HStack {
            if !turn.requiresReview { Toggle("Use this answer for the next question",isOn:$continueTurn) }
            Spacer()
            if !(s.library.conversations ?? []).contains(where:{$0.id == turn.id}) {
                Button("Save locally") { s.library.conversations = (s.library.conversations ?? [])+[turn] }
            }
            if !s.library.courses.isEmpty && !turn.requiresReview {
                Menu("Draft study topic") {
                    ForEach(s.library.courses){ c in
                        Button(c.name) {
                            let practice = turn.method == Teaching.generate.rawValue
                            s.sheet = .topic(Topic(course:c.id,title:String(turn.prompt.prefix(55)),prompt:practice ? turn.response:turn.prompt,answer:practice ? "" : (turn.isExtract ? "" : "Unverified tutor draft\n")+turn.response))
                        }
                    }
                }
            }
        }.disabled(task != nil)
    }
    var directAnswer:String? {
        guard figure == nil,selected == nil,seed == nil,method == .math || method == .explain else { return nil }
        return TutorCalculation.answer(question)
    }
    var canAsk:Bool {
        if method == .extract { return selected != nil }
        if OnDeviceRun.available(OnDeviceRun.bundled) || directAnswer != nil { return true }
        guard method == .explain,seed == nil else { return false }
        if selected != nil { return figure == nil && CourseFact.request(question) != nil }
        guard let figure else { return false }
        let text = question.trimmingCharacters(in:.whitespacesAndNewlines).lowercased()
        return (figure.flow && (text.hasPrefix("trace ") || text.hasPrefix("can "))) || (figure.curves && text=="compare colored traces")
    }
    @ViewBuilder var composer:some View {
        if method != .extract {
            FigureReader(figure:$figure,question:$question,pinnedPage:selected?.pages?.first{$0.id == pinned}).disabled(task != nil)
        }
        ScanQuestion(question:$question).disabled(task != nil)
        TextField(answer == nil ? "What are you trying to understand?" : "Ask a follow-up or try the next step",text:$question,axis:.vertical)
            .lineLimit(3...7).focused($editing).disabled(task != nil)
        HStack {
            if let task {
                ProgressView().controlSize(.small)
                Text(method == .extract ? "Searching…" : (figureStatus.isEmpty ? "Thinking on this Mac…":figureStatus))
                Button("Stop") { task.cancel() }
            } else {
                Button(method == .extract ? "Find excerpts" : (answer == nil ? "Ask tutor" : "Continue")) { ask() }
                    .buttonStyle(GlowButton()).keyboardShortcut(.return,modifiers:.command)
                    .disabled(!question.filled || question.count>1300 || !canAsk)
                Button("Start over") { question = ""; answer = nil; seed = nil; error = ""; contextTopic = nil; continueTurn = true; earlier = []; pinned = nil; formula = ""; figure = nil }
                Spacer()
                Text("\(question.count)/1300 · ⌘↩").font(.caption).foregroundStyle(Color.muted)
            }
        }
        Text("Runs locally. Save only what you want to keep. Use for permitted practice.").font(.caption).foregroundStyle(Color.muted)
    }
    func ask() {
        guard let root = OnDeviceRun.bundled,task == nil else { return }
        let sameImage = figure == nil || (figure?.identity == lastImage && figure?.box == lastBox && figure?.choices == lastChoices)
        let previous = sameImage && answer?.requiresReview != true && continueTurn && answer?.figureName == figure?.description && answer?.course == course && answer?.pinned == pinned && method != .extract ? answer : nil
        let q = question
        let attached = method == .extract ? nil : figure
        let selectedCourse = selected, page = pinned
        if let computed = directAnswer {
            if let answer { earlier = Array((earlier+[answer]).suffix(10)) }
            answer = TutorTurn(prompt:q,response:computed,method:method.rawValue,sources:[],computed:true)
            error = ""; question = ""; continueTurn = true; editing = true
            return
        }
        let topic = topics.first{$0.id == contextTopic}
        let lookup = q+" "+(topic?.title ?? "")+" "+(previous?.prompt ?? "")
        var context = seed?.details ?? ""
        if let comparison = seed?.comparison { context = comparison+"\n"+context }
        if method == .math && formula.filled { context = mathCheck+"\n"+context }
        if let topic {
            context += "\nObjective: "+(topic.objective ?? topic.title)
            if let recent = topic.history.last {
                context += recent.recalled ? ". Prior recall successful. Ask about transfer." : ". Previous attempt needs practice. Scaffold the first step."
                if let miss = recent.errorType { context += " Error category: "+miss }
            }
        }
        error = ""
        task = Task {
            defer { task = nil; figureStatus = "" }
            do {
                let direct = method == .explain && attached == nil && seed == nil
                let (fact,sources) = await Task.detached { () -> (CourseFact?,[Passage]) in
                    guard let selectedCourse else { return (nil,[]) }
                    if direct,let fact = CourseFact.find(q,course:selectedCourse,pinned:page) { return (fact,[]) }
                    return (nil,Passage.evidence(lookup,course:selectedCourse,pinned:page))
                }.value
                try Task.checkCancellation()
                if fact == nil && selectedCourse != nil && sources.isEmpty && attached == nil { throw StorageIssue("No relevant course passage found. Try a term from your notes, import material, or switch to General knowledge.") }
                let req = TeachingRequest(question:q,method:method,level:level,passages:sources,context:context,previous:previous,grounding:selectedCourse != nil || seed != nil || (method == .math && formula.filled))
                let citations = fact?.evidence ?? sources.map{$0.source+"\n"+$0.body}
                let result:String
                var analysis:FigureAnalysis?
                if let fact { result = fact.response }
                else if method == .extract { result = citations.joined(separator:"\n\n") }
                else if let attached {
                    let interpretation = try await FigureAnalysis.analyze(attached,request:req,root:root) { figureStatus = $0 }
                    analysis = interpretation
                    result = interpretation.answer
                } else { result = try await OnDeviceRun(root:root,advanced:larger).generate(req.prompt) }
                try Task.checkCancellation()
                if let answer { earlier = Array((earlier+[answer]).suffix(10)) }
                lastImage = attached?.identity; lastBox = attached?.box; lastChoices = attached?.choices ?? [:]
                answer = TutorTurn(course:course,prompt:q,response:result,method:method.rawValue,sources:citations,experiment:seed?.details,comparison:seed?.comparison,pinned:page,figureName:attached?.description,checks:method == .extract ? nil : (fact?.checks ?? analysis?.checks ?? req.audit(result)),computed:analysis?.direct,engine:attached == nil ? engineName : "Qwen3-VL 2B",figureObservations:analysis?.observations,lookup:fact != nil)
                question = ""; continueTurn = answer?.requiresReview != true; editing = true
            } catch { self.error = Task.isCancelled ? "Stopped. Your question is still here." : error.localizedDescription }
        }
    }
}

struct AttemptCoach:View {
    @AppStorage("advancedTextTutor") private var advanced = true
    let topic:Topic
    @State private var reply = ""
    @State private var job:Task<Void,Never>?
    var body:some View {
        if let root = OnDeviceRun.bundled,OnDeviceRun.available(root),topic.draft.filled,topic.answer.filled {
            Divider()
            if let job {
                HStack {
                    ProgressView().controlSize(.small)
                    Button("Stop review") { job.cancel() }
                }
            } else {
                Button("Review reasoning on this Mac") {
                    let evidence = Passage(id:topic.id,course:topic.course,source:"Reference answer",body:topic.answer)
                    let request = TeachingRequest(question:"My attempt: "+topic.draft,method:.check,level:"University",passages:[evidence],context:"Problem: "+topic.prompt,grounding:true)
                    job = Task {
                        defer { job = nil }
                        do {
                            let text = try await OnDeviceRun(root:root,advanced:advanced).generate(request.prompt)
                            try Task.checkCancellation()
                            reply = (request.audit(text)+[text]).joined(separator:"\n\n")
                        } catch { reply = Task.isCancelled ? "" : error.localizedDescription }
                    }
                }.disabled(topic.draft.count>1270 || topic.answer.count>830 || topic.prompt.count>1480)
            }
            Text("AI feedback compares typed work with the reference. It does not change your score. Limited to 1,270 input characters, 830 reference characters and a 1,480-character prompt.").font(.caption).foregroundStyle(Color.muted).onDisappear { job?.cancel() }
            if reply.filled { TutorProse(value:reply) }
        }

    }
}

struct TutorProse:View {
    let value:String
    var body:some View {
        let parts = value.components(separatedBy:"**")
        parts.enumerated().reduce(Text("")) { output,item in
            let piece = Text(verbatim:item.element)
            return output + (item.offset%2 == 1 && item.offset < parts.count-1 ? piece.bold() : piece)
        }.textSelection(.enabled).fixedSize(horizontal:false,vertical:true).lineSpacing(4)
    }
}
