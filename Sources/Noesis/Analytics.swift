import SwiftUI
import UniformTypeIdentifiers

struct Forecast:View {
    @Environment(Study.self) var s
    @State var semester:String?
    @State var percent = 85.0
    var body:some View {
        OceanGlassCard {
            DisclosureGroup("Academic forecast · \(s.library.courses.count) courses") {
                Picker("Semester",selection:$semester) {
                    Text("All").tag(String?.none)
                    ForEach(Set(s.library.courses.compactMap(\.semester)).sorted(),id:\.self) { Text($0).tag(Optional($0)) }
                }
                Slider(value:$percent,in:0...100) { Text("Pending scores · \(percent.decimal)%") }
                if let projected = s.library.gpa(percent,semester:semester) {
                    Text("GPA from graded work · "+(s.library.gpa(nil,semester:semester)?.decimal ?? "—")+"     Scenario · "+projected.decimal)
                } else { Text("Save a grade policy for every selected course to project GPA.") }
                ForEach(s.library.courses.filter{semester == nil || $0.semester == semester}) { c in
                    HStack {
                        Button(c.name) { s.open(c.id) }
                        Text("Entered · "+(c.grade.filled ? c.grade : "—"))
                        Spacer()
                        if let p = c.policy {
                            Text("Target \(p.target.decimal)% · Projected "+(p.grade(percent)?.decimal ?? "—")+"%")
                            Text(p.required().map{"Need "+$0.decimal+"%"} ?? "Out of reach").foregroundStyle(Color.rose)
                        } else { Text("Target · "+(c.goal.filled ? c.goal : "—")) }
                    }
                }
            }
        }
    }
}
struct Mistakes:View {
    @Environment(Study.self) var s
    var body:some View {
        @Bindable var state = s
        let errors = s.library.attempts.compactMap(\.errorType)
        OceanGlassCard {
            Text("Mistake patterns").font(Design.serif(24))
            if errors.isEmpty { Text("Classify a missed attempt to see patterns.") }
            LazyVGrid(columns:[GridItem(.adaptive(minimum:135))]) {
                ForEach(Set(errors).sorted(),id:\.self) { label in
                    let count = errors.filter{$0 == label}.count
                    Text("\(label) · \(count)").padding(10).background(Color.rose.opacity(min(0.55,0.1*Double(count))),in:.rect(cornerRadius:10))
                }
            }
            ForEach($state.library.topics) { $t in
                ForEach($t.history) { $a in
                    if !a.recalled {
                        Divider()
                        HStack {
                            Button(t.title) { s.start(t) }
                            Text(a.date.formatted())
                            Picker("Category",selection:Binding(get:{a.errorType ?? "Unclassified"},set:{a.errorType = $0})) {
                                ForEach(Errors.labels,id:\.self) { Text($0) }
                            }
                        }
                        Text(Errors.action(a.errorType ?? "")).foregroundStyle(Color.sea)
                    }
                }
            }
        }
    }
}
struct Analytics:View {
    @Environment(Study.self) var s
    @State var filter:UUID?
    @State var error = ""
    var selected:[Topic] { s.library.topics.filter{filter == nil || $0.course == filter} }
    func stats(_ attempts:[Attempt]) -> String {
        guard !attempts.isEmpty else { return "No observations" }
        let n = Double(attempts.count)
        let accuracy = Double(attempts.filter(\.recalled).count)/n
        let elapsed = attempts.compactMap(\.seconds).reduce(0,+)
        let effort = attempts.compactMap(\.effort)
        let rating = effort.isEmpty ? "—" : (Double(effort.reduce(0,+))/Double(effort.count)).decimal
        return accuracy.formatted(.percent) + " · n=\(attempts.count) · \((elapsed/60).decimal) min · effort \(rating)/5"
    }
    var body:some View {
        let all = selected.flatMap(\.history)
        OceanGlassCard {
            Text("Learning history").font(Design.serif(24))
            Picker("Course",selection:$filter) {
                Text("All").tag(UUID?.none)
                ForEach(s.library.courses) { Text($0.name).tag(Optional($0.id)) }
            }
            Text("Unaided self-ratings · "+stats(all.filter{$0.hinted == false}))
            Text("Delayed ≥24 h · "+stats(all.filter{$0.delayed == true}))
            Text("With hints · "+stats(all.filter{$0.hinted == true}))
            Trends(filter:filter)
            compare(all)
            history
            HStack {
                Button("Export CSV") { export(false) }
                Button("Export PDF") { export(true) }
                Text(error)
            }
        }
    }
    func compare(_ all:[Attempt]) -> some View {
            DisclosureGroup("Compare methods") {
                ForEach(Set(all.compactMap(\.strategy)).sorted(),id:\.self) { key in
                    let subset = all.filter{$0.strategy == key}
                    Text(key+" · "+stats(subset))
                    Text("After a day or more · "+stats(subset.filter{$0.delayed == true}))
                }
                Text("Descriptive only. Topic difficulty, prior practice and self-selection may explain differences.").foregroundStyle(Color.muted)
            }
    }
    var history:some View {
            DisclosureGroup("Attempts and recommendation history") {
                ForEach(selected) { t in
                    ForEach(Array(t.history.reversed())) { a in
                        Text("\(t.title) · \(a.date.formatted()) · \(a.recalled ? "Recalled" : "Revisit")")
                        Text(a.rationale ?? "").foregroundStyle(Color.sea)
                        if let lines = a.sketch { Ink(lines:lines).frame(height:180) }
                        Text(a.response ?? "").textSelection(.enabled)
                    }
                }
            }
    }
    @MainActor func export(_ pdf:Bool) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [pdf ? .pdf : .commaSeparatedText]
        panel.nameFieldStringValue = pdf ? "History.pdf" : "History.csv"
        guard panel.runModal() == .OK,let url = panel.url else { return }
        let rows = s.library.rows(for:s.library.courses.filter{filter == nil || $0.id == filter})
        do {
            if pdf {
                var box = CGRect(x:0,y:0,width:840,height:600)
                guard let ctx = CGContext(url as CFURL,mediaBox:&box,nil) else { throw StorageIssue("Cannot create PDF") }
                let lines = rows.dropFirst().flatMap { row -> [String] in
                    let fields = zip(rows[0],row).filter{!$0.1.isEmpty}.map{$0.0+" "+$0.1}
                    var lines = [""]
                    for field in fields {
                        if lines[lines.count-1].count + field.count > 110 { lines.append("") }
                        lines[lines.count-1] += field+"   "
                    }
                    return lines+[""]
                }
                for (i,line) in lines.enumerated() {
                    if i%24 == 0 { ctx.beginPDFPage(nil) }
                    NSGraphicsContext.saveGraphicsState()
                    NSGraphicsContext.current = NSGraphicsContext(cgContext:ctx,flipped:false)
                    (line as NSString).draw(in:CGRect(x:20,y:555-i%24*23,width:800,height:23),withAttributes:[.font:NSFont.systemFont(ofSize:10),.foregroundColor:NSColor.black])
                    NSGraphicsContext.restoreGraphicsState()
                    if i%24 == 23 || i == lines.count-1 { ctx.endPDFPage() }
                }
                ctx.closePDF()
            } else {
                try rows.map{$0.map(Self.csv).joined(separator:",")}.joined(separator:"\r\n").write(to:url,atomically:true,encoding:.utf8)
            }
            error = "Exported"
        } catch { self.error = error.localizedDescription }
    }
    nonisolated static func csv(_ value:String) -> String {
        let unsafe = value.trimmingCharacters(in:.whitespacesAndNewlines).first.map{"=+-@".contains($0)} ?? false
        return "\""+(unsafe ? "'" : "")+value.replacingOccurrences(of:"\"",with:"\"\"")+"\""
    }
}
