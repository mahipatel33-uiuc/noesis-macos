import SwiftUI
import UniformTypeIdentifiers

enum EquationReview {
    // Normalize the exact polynomial left minus right up to nonzero rational scaling.
    static func normalized(_ line:String) -> [Int]? {
        let sides = line.components(separatedBy:"=")
        guard sides.count == 2, line.range(of:#"[0-9]\s+[0-9]"#,options:.regularExpression) == nil,
              let left = Polynomial.coefficients(sides[0]),let right = Polynomial.coefficients(sides[1]) else { return nil }
        var values = (0..<max(left.count,right.count)).map{ (left.indices.contains($0) ? left[$0] : 0) - (right.indices.contains($0) ? right[$0] : 0) }
        while values.count>1 && values.last == 0 { values.removeLast() }
        var divisor = 0
        for value in values {
            var b = abs(value)
            while b != 0 { (divisor,b) = (b,divisor%b) }
        }
        if divisor == 0 { return [0] }
        if values.last! < 0 { divisor = -divisor }
        return values.map{$0/divisor}
    }
    static func review(_ work:String)->String {
        let lines = work.components(separatedBy:.newlines).filter(\.filled)
        guard (2...20).contains(lines.count) else { return "Enter 2–20 equations, one per line." }
        var prior:[Int]?
        for (i,line) in lines.enumerated() {
            guard let current = normalized(line) else { return "Line \(i+1) is unsupported. Use integer coefficients, x, +, -, *, parentheses and nonnegative integer powers." }
            if let prior,prior != current {
                if prior.count<=2 && current.count<=2 { return "Line \(i+1) changes the solution set. Check signs and apply the same operation to both sides." }
                return "Line \(i+1) is inconclusive. The residuals are not proportional. Check for lost or added roots."
            }
            prior = current
        }
        return "Verified \(lines.count-1) transitions by exact polynomial comparison. This checks equivalence, not whether the last line finishes the problem."
    }
}

struct EquationPanel:View {
    @State private var work = ""
    @State private var report = ""
    let attach:(String)->Void
    var body:some View {
        DisclosureGroup("Check algebra steps") {
            VStack(alignment:.leading) {
                Text("Enter one equation per line. Use * for multiplication. The check compares left minus right up to nonzero constant factors.")
                TextEditor(text:$work).font(.body.monospaced()).frame(height:96).onChange(of:work){report = ""}
                HStack {
                    Button("Verify steps") { report = EquationReview.review(work) }.disabled(!work.filled)
                    Button("Use in question") { attach(work+"\n"+report) }.disabled(!report.filled || work.count+report.count>1190)
                }
                Text(report).foregroundStyle(report.hasPrefix("Verified") ? Color.bio : Color.rose).textSelection(.enabled)
            }
        }
    }
}

struct ScanQuestion:View {
    @Binding var question:String
    @State private var loading = false
    @State private var notice = ""
    var body:some View {
        HStack {
            Button { read() } label: { Label("Read image text",systemImage:"text.viewfinder") }
                .disabled(loading || question.count>=1298)
            if loading { ProgressView().controlSize(.small) }
            Text(notice.isEmpty ? "Extract text locally. Review equations before asking." : notice).font(.caption).foregroundStyle(Color.sea)
        }
    }
    func read() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        loading = true
        Task {
            defer { loading = false }
            do {
                let text = try await Task.detached { try SourcePage.read(url).map(\.text).joined(separator:"\n") }.value
                let room = max(0,1300-question.count-(question.isEmpty ? 0:1))
                question += (question.isEmpty ? "" : "\n")+String(text.prefix(room))
                notice = text.count>room ? "Only part of the scan fits. Review the text." : "Review recognized text. Diagram geometry is omitted."
            } catch { notice = error.localizedDescription }
        }
    }
}

struct IndependentDrill:View {
    @Environment(Study.self) var s
    @State private var kind = Generator.linear
    @State private var problem:Item?
    @State private var response = ""
    @State private var draft = ""
    @State private var attempts = 0
    @State private var streak = 0
    @State private var hints = 0
    @State private var solved = false
    @State private var revealed = false
    @State private var last = ""
    @State private var scaffold = 3
    var cues:[String] {
        switch kind {
        case .linear: ["Identify the operations applied to x.","Undo the addition on both sides first.","Divide both sides by the coefficient of x. Substitute back to check."]
        case .derivative: ["Which rule gives the slope of a power?","Bring the exponent down and reduce the exponent by one.","For a·x² the slope is 2·a·x. Substitute the supplied x."]
        case .area: ["Look for a function whose derivative gives the integrand.","Raise the exponent by one and divide by the new exponent.","For c·x use c·x²/2 at the upper limit minus the same expression at the lower limit."]
        }
    }
    var body:some View {
        OceanGlassCard {
            Text("Independent practice").font(Design.serif(24))
            Picker("Skill",selection:$kind) {
                ForEach(Generator.allCases,id:\.self){Text($0.rawValue).tag($0)}
            }.onChange(of:kind){ streak = 0; next() }
            Text("Try the problem first. Each first-try success removes a hint from the next problem. This session does not change grades or mastery.").foregroundStyle(Color.sea)
            if let problem {
                Text(problem.question).font(.title2)
                TextField("Explain your approach",text:$draft,axis:.vertical).lineLimit(2...5).disabled(revealed)
                TextField("Numerical answer",text:$response).disabled(revealed)
                ForEach(0..<hints,id:\.self) { i in Text(cues[i]).foregroundStyle(Color.tide) }
                if !revealed {
                    HStack {
                        Button("Check attempt") {
                            attempts += 1; last = response
                            solved = problem.check(response)
                            if solved { revealed = true; streak = attempts == 1 && hints == 0 ? streak+1:0 }
                            else { streak = 0 }
                        }.disabled(Double(response.trimmingCharacters(in:.whitespaces))?.isFinite != true || last == response)
                        if attempts>0 && hints<scaffold { Button("Next hint") { hints += 1 } }
                        if attempts>=2 { Button("Reveal and review") { revealed = true } }
                    }
                    if attempts>0 { Text("The previous answer didn’t match. Revise your calculation.").foregroundStyle(Color.rose) }
                } else {
                    Text((solved ? "Correct" : "Reference answer")+" · "+problem.key).foregroundStyle(Color.bio)
                    Text(cues.last!)
                    AttemptCoach(topic:Topic(id:problem.id,course:problem.topic,title:kind.rawValue,prompt:problem.question,answer:problem.key,draft:draft+"\nMy answer: "+response)).id(problem.id)
                }
                HStack {
                    Text("First-try streak · \(streak)    Hints used · \(hints)/\(scaffold)").font(.caption)
                    Spacer()
                    Button(revealed ? "Next problem":"Skip problem") { if !revealed { streak = 0 }; next() }
                }
            } else { Text("No unused question found. Try another skill.") }
        }.textFieldStyle(.roundedBorder).onAppear { if problem == nil { next() } }
    }
    func next() {
        var excluded = Set((s.library.bank ?? []).map(\.normalized))
        excluded.formUnion((s.library.results ?? []).flatMap(\.answers).map{$0.item.normalized})
        if let problem { excluded.insert(problem.normalized) }
        problem = nil
        for _ in 0..<64 {
            if let item = kind.make(topic:UUID(),a:Int.random(in:2...12),b:Int.random(in:2...20)),!excluded.contains(item.normalized) {
                problem = item; break
            }
        }
        response = ""; draft = ""; attempts = 0; hints = 0; revealed = false; solved = false; last = ""; scaffold = max(0,3-streak)
    }
}
