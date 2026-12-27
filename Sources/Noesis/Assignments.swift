import SwiftUI
import PDFKit
import UniformTypeIdentifiers

enum AssignmentReview {
    static func numbered(_ input:String)->String {
        input.components(separatedBy:"\n").enumerated().map{"L\($0.offset+1) \($0.element)"}.joined(separator:"\n")
    }
    static func inspect(_ input:String,lab:Bool)->String {
        let rows = input.components(separatedBy:"\n").enumerated().filter{$0.element.filled}
        if !lab {
            var findings = ["\(rows.count) nonblank lines · static review only"]
            for (i,line) in rows {
                let lower = line.lowercased().trimmingCharacters(in:.whitespaces)
                if lower.contains("todo") || lower.contains("fixme") || lower == "pass" || lower.contains("notimplemented") {
                    findings.append("L\(i+1) · possible unfinished implementation")
                }
                if ["def ","func ","function ","class ","async def "].contains(where:{lower.hasPrefix($0)}) {
                    findings.append("L\(i+1) · "+String(line.prefix(90)))
                }
            }
            if !rows.contains(where:{ $0.element.lowercased().contains("assert") || $0.element.contains("expect(") }) {
                findings.append("No obvious assertion found. Check normal, empty and boundary cases.")
            }
            return findings.joined(separator:"\n")
        }
        var invalid = false
        var pairs = [SIMD2<Double>](), issues = [String]()
        for (i,line) in rows {
            let fields = line.split(omittingEmptySubsequences:false,whereSeparator:{$0 == "," || $0 == "\t"}).map{$0.trimmingCharacters(in:.whitespacesAndNewlines)}
            if fields.count == 2,let x = Double(fields[0]),let y = Double(fields[1]),x.isFinite,y.isFinite {
                pairs.append(SIMD2(x,y))
            } else if i == rows.first?.offset,fields.count == 2,fields.allSatisfy({$0.contains(where:\.isLetter) && Double($0) == nil}) {
                issues.append("Columns · "+line)
                if fields.contains(where:{!$0.contains("(") && !$0.contains("[")}) { issues.append("Check units on both columns.") }
            } else { invalid = true; issues.append("L\(i+1) · expected two finite numbers") }
        }
        let warnings = issues.joined(separator:"\n")
        guard pairs.count>=2,!invalid else { return warnings+"\nFit withheld. Supply at least two complete x,y rows." }
        let mean = pairs.reduce(SIMD2<Double>.zero,+)/Double(pairs.count)
        let centered = pairs.map{$0-mean}
        let xx = centered.reduce(0){$0+$1.x*$1.x}
        guard xx>0 else { return warnings+"\nFit withheld. Vary x." }
        let slope = centered.reduce(0){$0+$1.x*$1.y}/xx
        let intercept = mean.y-slope*mean.x
        let error = centered.reduce(0){$0+pow($1.y-slope*$1.x,2)}
        let total = centered.reduce(0){$0+$1.y*$1.y}
        guard [slope,intercept,error,total,xx].allSatisfy(\.isFinite) else { return "Rescale data before fitting." }
        let r2 = total>0 ? (1-error/total).labNumber:"undefined for constant y"
        return warnings+"\n\(pairs.count) pairs · least squares slope \(slope.labNumber), intercept \(intercept.labNumber), R² \(r2), RMSE \(sqrt(error/Double(pairs.count)).labNumber).\nCheck units, residuals and uncertainty. A fit alone cannot establish causality."
    }
    static func review(_ brief:String,input:String,lab:Bool,root:URL? = OnDeviceRun.bundled) async throws ->String {
        let task = lab ? "Identify variables, units and requested deliverables. Discuss supplied fit, uncertainty, missing controls and evidence for conclusions. Never invent measurements or give experimental procedures." : "Identify required inputs, outputs, constraints and deliverables. Compare the code with the brief. Cite actual line numbers for issues. Suggest a minimal test and expected result. Never claim execution."
        return try await Guided.ask(task+" Separate explicit requirements from assumptions. Give concise study feedback.","Brief:\n\(brief)\nWork:\n\(numbered(input))\nStatic checks:\n\(inspect(input,lab:lab))",root:root)
    }
}
struct AssignmentDesk:View {
    @State var lab = false
    @State var brief = ""
    @State var input = ""
    @State var report = ""
    @State var reply = ""
    @State var work:Task<Void,Never>?
    func reset() { report = ""; reply = "" }
    var body:some View {
        OceanGlassCard {
            Text("Assignment review").font(Design.serif(24))
            Group {
                Picker("Assignment type",selection:$lab) {
                    Text("Programming").tag(false)
                    Text("Lab data").tag(true)
                }.pickerStyle(.segmented)
                TextField("Paste assignment instructions and grading criteria",text:$brief,axis:.vertical).lineLimit(2...8)
                Text(lab ? "Two numeric columns separated by commas or tabs. Optional header, e.g. time (s),distance (m).":"Paste source code. Review never runs it.")
                TextEditor(text:$input).font(.system(.body,design:.monospaced)).frame(height:175)
                    .accessibilityLabel(lab ? "Measurements":"Source code")
                HStack {
                    Button("Open text file…") {
                        let panel = NSOpenPanel()
                        panel.allowedContentTypes = [.text,.sourceCode,.commaSeparatedText,.plainText]
                        guard panel.runModal() == .OK,let url = panel.url else { return }
                        do {
                            guard (try url.resourceValues(forKeys:[.fileSizeKey]).fileSize ?? 0)<=100000 else { throw StorageIssue("Choose a file under 100 KB.") }
                            input = try String(contentsOf:url,encoding:.utf8)
                        } catch { reply = error.localizedDescription }
                    }
                    Button(lab ? "Check data":"Check code") { report = AssignmentReview.inspect(input,lab:lab) }.disabled(!input.filled)
                    Button("Interpret with local tutor") {
                        report = AssignmentReview.inspect(input,lab:lab); reply = "Reviewing on this Mac…"
                        work = Task {
                            defer { work = nil }
                            do { reply = "AI feedback · verify against your assignment\n"+(try await AssignmentReview.review(brief,input:input,lab:lab)) }
                            catch { reply = Task.isCancelled ? "Cancelled":error.localizedDescription }
                        }
                    }.disabled(!brief.filled)
                }
            }.disabled(work != nil)
            if work != nil { Button("Cancel") { work?.cancel() } }
            if report.filled { Text(report).textSelection(.enabled) }
            if reply.filled { Text(reply).textSelection(.enabled) }
        }.onChange(of:lab){ reset() }.onChange(of:brief){ reset() }.onChange(of:input){ reset() }
            .onDisappear{ work?.cancel() }
    }
}

struct WrittenAssignment:View {
    @State private var answer = Answer(item:Item(topic:UUID(),kind:"Free response",points:10))
    @State private var revision = UUID()
    @State private var initial:Marking?
    @State private var sourceID = UUID()
    @State private var file:URL?
    @State private var number = 1
    @State private var pages = 1
    @State private var words = ""
    @State private var progress = ""
    @State private var work:Task<Void,Never>?
    @State private var scan:Transcript?
    @State private var original:CGImage?
    @State private var comparing = false
    @State private var reference = ""
    var count:Int { answer.item.key.split(whereSeparator:\.isNewline).filter{String($0).filled}.count }
    func changed() {
        revision = UUID()
        answer.awarded = nil; answer.reviewRows = nil; initial = nil
    }
    func select() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image,.pdf]
        guard panel.runModal() == .OK,let url = panel.url else { return }
        let pdf = url.pathExtension.lowercased()=="pdf"
        let total = pdf ? PDFDocument(url:url)?.pageCount ?? 0:1
        guard total>0 else { progress = "Unable to read this file."; return }
        file = url; pages = total; number = 1; progress = ""
    }
    func read(_ url:URL) {
        let page = number,terms = Transcript.vocabulary(words+" "+answer.item.question)
        progress = "Comparing readings on this Mac…"
        work = Task {
            defer { work = nil }
            let job = Task.detached(priority:.userInitiated) {
                let image = try Transcript.render(url,number:page,large:false)
                try Task.checkCancellation()
                let large = try Transcript.render(url,number:page,large:true)
                return (large,try Transcript.review(image,words:terms,alternate:large))
            }
            do {
                let result = try await withTaskCancellationHandler(operation:{try await job.value},onCancel:{job.cancel()})
                try Task.checkCancellation()
                original = result.0; scan = result.1; comparing = true; progress = ""
            } catch { progress = Task.isCancelled ? "":error.localizedDescription }
        }
    }
    func export() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.plainText]
        panel.nameFieldStringValue = "Written review.txt"
        guard panel.runModal() == .OK,let url = panel.url else { return }
        do {
            try answer.reviewText.write(to:url,atomically:true,encoding:.utf8)
            progress = "Saved review to "+url.lastPathComponent
        } catch { progress = error.localizedDescription }
    }
    var body:some View {
        OceanGlassCard {
            Text("Written response").font(Design.serif(24))
            Text("Practice outside exam history. Export before leaving this workspace.").foregroundStyle(Color.muted)
            MarkedWork(response:$answer.response,sourceID:$sourceID)
            TextField("Question or assignment instructions",text:$answer.item.question,axis:.vertical).lineLimit(2...6)
            Text("Write one criterion per line. Optional weights like [2] count twice. State expected units and values.")
            TextEditor(text:$answer.item.key).accessibilityLabel("Rubric").frame(height:90)
            Stepper("\(count) of 6 criteria · \(answer.item.points) possible points",value:$answer.item.points,in:1...100)
            HStack {
                Button("Choose handwriting or PDF…") { select() }.disabled(work != nil)
                if let file {
                    Text(file.lastPathComponent).lineLimit(1)
                    if pages>1 { Stepper("Page \(number) of \(pages)",value:$number,in:1...pages).disabled(work != nil) }
                    if work == nil { Button("Read page") { read(file) } }
                    else { Button("Cancel") { work?.cancel() } }
                }
            }
            if file != nil { TextField("Optional vocabulary for the scan",text:$words) }
            if progress.filled { Text(progress) }
            Text("Type or paste an answer, or append reviewed pages below.")
            TextEditor(text:$answer.response).accessibilityLabel("Student response").frame(height:160)
            if answer.item.question.filled && (1...6).contains(count) && answer.response.filled {
                AutoRubric(answer:answer,onProposal:{initial = $0}) { report in
                    answer.reviewRows = report.details; answer.awarded = report.points
                }.id(revision)
            } else { Text("Enter a question, 1–6 criteria and a response to enable grading.") }
            if let awarded = answer.awarded {
                HStack {
                    Text("Reviewed · \(awarded)/\(answer.item.points)").font(.headline)
                    Button("Export review…") { export() }
                }
                TextField("Optional instructor score on the same scale",text:$reference)
                if reference.filled {
                    if let grade = Double(reference),grade>=0,grade<=Double(answer.item.points) {
                        if let initial {
                            if initial.complete {
                                Text("Initial tutor score minus instructor score · "+(Double(initial.points)-grade).labNumber+" points")
                            } else { Text("The tutor deferred some criteria. Only the reviewed total can be compared.") }
                        }
                        Text("Reviewed score minus instructor score · "+(Double(awarded)-grade).labNumber+" points")
                    } else { Text("Use a score between 0 and \(answer.item.points).") }
                }
            }
        }
        .onChange(of:answer.response){ changed(); reference = "" }
        .onChange(of:sourceID){ changed(); reference = "" }
        .onChange(of:answer.item.question){ changed(); reference = "" }
        .onChange(of:answer.item.key){ changed(); reference = "" }
        .onChange(of:answer.item.points){ changed(); reference = "" }
        .onDisappear { work?.cancel() }
        .sheet(isPresented:$comparing,onDismiss:{original = nil; scan = nil}) {
            if let original,let scan {
                CompareWriting(image:original,scan:scan,action:"Append reviewed page") { page in
                    answer.response += (answer.response.filled ? "\n":"")+page
                    if number<pages { number += 1 }
                }
            }
        }
    }
}
extension Answer {
    var reviewText:String {
        let rows = (reviewRows ?? []).map { row in
            let verdict = row.met.map{$0 ? "Met":"Missing"} ?? "Unresolved"
            return ["\(verdict) · \(row.criterion) · weight \(row.weight)","Tutor observation · "+row.evidence,row.concern ?? ""].filter(\.filled).joined(separator:"\n")
        }
        let result = awarded.map{"\($0)/\(item.points)"} ?? "Pending"
        return (["NOESIS · reviewed practice · "+result,item.question,"Response\n"+response,"Rubric review"]+rows).joined(separator:"\n\n")
    }
}
