import SwiftUI

struct Queue: View {
    @State var tool = "Queue"
    @AppStorage("energy") var energy = 3
    @Environment(Study.self) var s
    let now: Date
    var body: some View {
        let tools = s.page == .learn ? ["Queue","Weekly plan","Focus","Tutor","Research"] : s.page == .practice ? ["Queue","Exams","STEM labs","Math"] : ["Queue","Mistakes"]
        if tools.count > 1 {
            Picker("Tools",selection:$tool) { ForEach(tools,id:\.self) { Text($0) } }.pickerStyle(.segmented).labelsHidden().onAppear {
                if s.page == .learn && s.tutorSeed != nil { tool = "Tutor" }
                if s.page == .practice && s.lastExam { tool = "Exams"; s.lastExam = false }
            }
        }
        if tool == "Weekly plan" { Plan(now:now) }
        else if tool == "Focus" { FocusLab() }
        else if tool == "Tutor" { TutorDesk() }
        else if tool == "Research" { Research() }
        else if tool == "STEM labs" { Laboratory() }
        else if tool == "Math" { Calculator(); UnitLab() }
        else if tool == "Exams" { ExamSetup() }
        else if tool == "Mistakes" { Mistakes() }
        else { queue }
    }
    @ViewBuilder var queue:some View {
        let due = s.library.ranked(at:now,energy:energy)
        let review = s.page == .review
        let practice = s.page == .practice
        let topics = practice ? s.library.topics : due.filter { !review || !$0.history.isEmpty }
        HStack {
            Text(review ? "Due for review" : practice ? "Practice library" : "Your next challenge").font(Design.serif(30))
            Spacer()
            if !review && !topics.isEmpty { Button(s.library.courses.isEmpty ? "Add Course" : "Add Topic") { s.add() } }
        }
        if topics.isEmpty {
            if review {
                OceanGlassCard {
                    Text("No reviews due").font(.title2)
                    if let date = s.library.topics.compactMap(\.due).min() {
                        Text("Next review · "+date.formatted())
                    } else { Text("Complete your first challenge to schedule a review.") }
                    Button("Go to Learn") { s.page = .learn }.buttonStyle(GlowButton())
                }
            } else { LearningSessionCard(next:nil) }
        } else {
            if !practice { LearningSessionCard(next:topics.first) }
            ForEach(topics) { t in TopicRow(t:t) }
        }
    }
}
struct TopicRow: View {
    @Environment(Study.self) var s
    let t:Topic
    var body:some View {
        OceanGlassCard {
            HStack {
                VStack(alignment:.leading,spacing:6) {
                    if let path = t.section,path.filled { Text(path).font(.caption).foregroundStyle(Color.tide) }
                    Text(t.title).font(.headline)
                    Text("\(s.library.name(t.course)) · \(t.minutes) min").foregroundStyle(Color.sea)
                    if let due = t.due { Text("Scheduled for "+due.formatted()).font(.caption) }
                }
                Spacer()
                Button("Edit") { s.sheet = .topic(t) }
                Button(t.draft.isEmpty ? "Start" : "Resume") { s.start(t) }
            }
        }
    }
}
struct Session: View {
    @Environment(Study.self) var s
    @Binding var topic:Topic
    @State var submitted = false
    @State var previousHelp = false
    @State var guided = false
    @State var guide = true
    @State var timer:Date?
    @State var confidence = 0.5
    @State var hint = false
    @State var hints = 0
    @State var started = Date()
    @State var category = "Unclassified"
    @State var focus = 3
    @State var effort = 3
    @State var strategy = "Recall"
    @AppStorage("energy") var energy = 3
    func finish(_ recalled:Bool) {
        let delayed = topic.history.last.map { Date().timeIntervalSince($0.date) >= 86400 } ?? false
        let reason = s.library.why(topic,at:started)
        let record = Attempt(recalled:recalled,confidence:confidence,hinted:hint || previousHelp,seconds:Date().timeIntervalSince(started),errorType:recalled ? nil : category,strategy:strategy,energy:energy,focus:focus,delayed:delayed,response:topic.draft,rationale:reason,effort:effort,sketch:topic.strokes,trial:s.trial)
        topic.history.append(record)
        topic.draft = ""
        topic.assisted = nil
        topic.strokes = nil
        s.session = nil
    }
    var body:some View {
        VStack(alignment:.leading,spacing:20) {
            HStack {
                Button("Save & exit") { if submitted { topic.assisted = true }; s.session = nil }.keyboardShortcut(.cancelAction)
                Spacer()
                if let timer {
                    Text(timerInterval:timer...timer.addingTimeInterval(Double(topic.minutes*60)),countsDown:true).monospacedDigit().frame(width:78)
                }
                Button(timer == nil ? "Start focus timer" : "Stop timer") { timer = timer == nil ? Date() : nil }
                Button("Guidance") { guide.toggle() }
            }
            Text(topic.title).font(Design.serif(32))
            if let objective = topic.objective { Text(objective) }
            if !submitted {
                Picker("Strategy",selection:$strategy) {
                    ForEach(["Recall","Explain why","Teach back","Predict","Reconstruct","Worked example"],id:\.self) { Text($0) }
                }.pickerStyle(.segmented).disabled(hint || s.trial != nil)
            }
            Text("Attempt before you feel ready.").font(Design.serif(19)).italic().foregroundStyle(Color.rose)
            HStack(alignment:.top,spacing:16) {
                ScrollView {
                    OceanGlassCard {
                        Text("Challenge").font(.headline).foregroundStyle(Color.tide)
                        Text(topic.format ?? "Free recall").foregroundStyle(Color.muted)
                        if let image = topic.diagram { DiagramView(diagram:image,reveal:submitted) }
                        Text(topic.prompt).textSelection(.enabled)
                        if !submitted {
                            switch strategy {
                            case "Explain why": Text("Why does each step follow? Connect it to a prerequisite.")
                            case "Teach back": Text("Explain this to a beginner using an everyday example.")
                            case "Predict": Text("Predict the outcome, then justify it.")
                            case "Reconstruct": Text("Rebuild the equation or sequence without notes.")
                            case "Worked example":
                                Button("Reveal guided steps") { guided = true; hint = true; topic.assisted = true }
                                if guided {
                                    let steps = topic.answer.components(separatedBy:"\n")
                                    Text(steps.prefix(max(1,steps.count-topic.independent.filter(\.recalled).count)).joined(separator:"\n"))
                                }
                            default: EmptyView()
                            }
                        }
                        if submitted {
                            Divider()
                            Text("Model answer").foregroundStyle(Color.tide)
                            Text(topic.answer).textSelection(.enabled)
                            if s.trial == nil { AttemptCoach(topic:topic).id(topic.id) }
                        } else if !topic.hint.isEmpty {
                            let cues = topic.hint.components(separatedBy:"\n").filter(\.filled)
                            if hints>0 { Text(cues.prefix(hints).joined(separator:"\n")).foregroundStyle(Color.sea) }
                            if hints<cues.count { Button("Show next hint") { hints += 1; hint = true; topic.assisted = true } }
                        }
                    }
                }.frame(maxWidth:310)
                ScientificScratchpad(draft:$topic.draft,strokes:$topic.strokes,vocabulary:topic.title+" "+topic.prompt).disabled(submitted)
                if guide { AdaptiveLearningPanel(topic:topic,submitted:submitted).frame(width:210) }
            }
            if submitted {
                HStack {
                    Picker("If missed",selection:$category) { ForEach(Errors.labels,id:\.self) { Text($0) } }
                    Stepper("Focus \(focus)/5",value:$focus,in:1...5)
                    Stepper("Effort \(effort)/5",value:$effort,in:1...5)
                }
            }
            HStack {
                if submitted {
                    Text("How did your solution compare?")
                    Spacer()
                    Button("Needs more practice") { finish(false) }
                    Button("Recalled it") { finish(true) }.buttonStyle(GlowButton())
                } else {
                    Slider(value:$confidence) { Text("Confidence  \(Int(confidence*100))%") }.frame(width:310)
                    Spacer()
                    Button("Submit Attempt") { previousHelp = topic.assisted == true; topic.assisted = true; submitted = true }.buttonStyle(GlowButton()).disabled(!topic.draft.filled && topic.strokes?.isEmpty != false)
                }
            }
        }
    }
}
struct ScientificScratchpad: View {
    @Binding var draft:String
    @Binding var strokes:[[CGPoint]]?
    var vocabulary = ""
    @State var drawing = false
    @State var handwriting = false
    var body:some View {
        OceanGlassCard {
            HStack {
                Text("Scratchpad").font(.headline); Spacer()
                Toggle("Draw",isOn:$drawing)
                Toggle("Script",isOn:$handwriting)
            }
            if drawing { InkEditor(strokes:$strokes,text:$draft,vocabulary:vocabulary).frame(minHeight:200) } else {
            LazyVGrid(columns:[GridItem(.adaptive(minimum:31))]) {
                ForEach(["√","π","∫","Σ","Δ","²","→","±","÷","×"],id:\.self) { symbol in
                    Button(symbol) { draft += symbol }
                }
            }
            TextEditor(text:$draft).accessibilityLabel("Scratchpad response").font(handwriting ? .custom("Noteworthy",size:19) : .system(size:16,design:.monospaced))
                .scrollContentBackground(.hidden).padding(8).background(Color.midnight.opacity(0.6),in:.rect(cornerRadius:10))
            }
        }
    }
}
struct AdaptiveLearningPanel: View {
    let topic:Topic
    let submitted:Bool
    var body:some View {
        OceanGlassCard {
            Text(submitted ? "2 · Reflect" : "1 · Attempt").font(.headline)
            ProgressView(value:submitted ? 1 : 0.5)
            Text(topic.method).foregroundStyle(Color.tide)
            Text(submitted ? "Compare each step with the model answer. Rate your recall to schedule the next review." : topic.reason)
        }
    }
}
struct Progress: View {
    @Environment(Study.self) var s
    @AppStorage("target") var target = 4.0
    let now:Date
    var body:some View {
        let attempts = s.library.attempts
        Metrics(now:now,target:target)
        Analytics()
        Experiments()
        Readiness()
        AcademicProgressChart(attempts:attempts)
        OceanGlassCard {
            Text("Confidence & recall").font(Design.serif(22))
            if attempts.isEmpty { Text("Rate your confidence during a challenge to compare it with your self-assessment.") }
            else {
                let confidence = attempts.map(\.confidence).reduce(0,+)/Double(attempts.count)
                let recall = Double(attempts.filter(\.recalled).count)/Double(attempts.count)
                Text("Average confidence \(confidence,format:.percent) · Recalled \(recall,format:.percent) · \(attempts.count) attempts")
            }
            Text("Self-reports are not validated mastery scores or exam predictions.").foregroundStyle(Color.muted)
        }
        ForEach(s.library.courses) { c in CourseCard(course:c) }
    }
}
