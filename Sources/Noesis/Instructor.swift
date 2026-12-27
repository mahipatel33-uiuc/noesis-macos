import SwiftUI
import PDFKit
import UniformTypeIdentifiers

struct InstructorNote:Identifiable {
    let id:String,author:String,paragraph:Int,original:String,comment:String
}
struct TestReport {
    struct Miss:Identifiable {
        let id:Int,chosen:String,key:String
    }
    let rows:[Miss]
    static func parse(_ input:String) throws ->Self {
        guard let heading = input.firstMatch(of:#/(?i)SUMMARY OF THE\s+([0-9]+)\s+ITEM\(S\) YOU MISSED/#),
              let count = Int(heading.1), count<=5000 else { throw StorageIssue("Expected a MERMAC missed-item summary with selectable text.") }
        let body = input[heading.range.upperBound...]
        let matches = body.matches(of:#/\b([0-9]{1,4})\.\s*([A-E])\s+([A-E])\b/#)
        let rows = matches.compactMap { match -> Miss? in
            guard let n = Int(match.1), n>0,match.2 != match.3 else { return nil }
            return Miss(id:n,chosen:String(match.2),key:String(match.3))
        }
        guard matches.count == count,rows.count == count,Set(rows.map(\.id)).count == count else {
            throw StorageIssue("The item count or choices do not match the summary. Check the original report.")
        }
        return Self(rows:rows)
    }
}
struct MarkedWork:View {
    @Binding var response:String
    @Binding var sourceID:UUID
    @State private var notes = [InstructorNote]()
    @State private var author = ""
    @State private var selected:String?
    @State private var report:TestReport?
    @State private var message = ""
    @State private var revealed = false
    @State private var busy = false
    func read() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.pdf,UTType(filenameExtension:"docx") ?? .data]
        guard panel.runModal() == .OK,let url = panel.url else { return }
        busy = true; message = ""; author = ""; selected = nil; notes = []; report = nil; revealed = false
        Task {
            defer { busy = false }
            do {
                if url.pathExtension.lowercased()=="pdf" {
                    report = try await Task.detached { try TestReport.parse(PDFDocument(url:url)?.string ?? "") }.value
                } else {
                    notes = try await Task.detached { try OfficeXML.feedback(url) }.value
                    if notes.isEmpty { message = "No linked Word comments found." }
                }
            } catch { message = "Could not read this marked file. "+error.localizedDescription }
        }
    }
    var body:some View {
        DisclosureGroup("Compare with marked work") {
            Text("Import a commented Word document or a MERMAC missed-item PDF. Feedback stays outside the grading prompt.").font(.caption)
            Button("Choose marked work…") { read() }.disabled(busy)
            if busy { ProgressView() }
            if message.filled { Text(message) }
            if let report {
                Text("\(report.rows.count) missed questions · shown separately from written grading. Verify the exam form before using any other key.")
                Grid(alignment:.leading) {
                    GridRow { Text("Item"); Text("Your answer"); Text("Reported key") }.bold()
                    ForEach(report.rows) { row in
                        GridRow { Text("\(row.id)"); Text(row.chosen); Text(row.key) }
                    }
                }
            }
            if !notes.isEmpty {
                Picker("Reviewer",selection:$author) {
                    Text("Choose the instructor").tag("")
                    ForEach(Set(notes.map(\.author)).sorted(),id:\.self) { Text($0).tag($0) }
                }.onChange(of:author){ selected = nil; revealed = false }
                if author.filled {
                    let matches = notes.filter{$0.author == author}
                    Picker("Comment location",selection:$selected) {
                        Text("Choose a paragraph").tag(String?.none)
                        ForEach(matches) { item in Text("Paragraph \(item.paragraph) · comment \(item.id)").tag(Optional(item.id)) }
                    }.onChange(of:selected) { revealed = false }
                    if let note = matches.first(where:{$0.id == selected}) {
                        Text("Original paragraph before tracked edits. Verify the selected passage. A comment may span more than one paragraph.").font(.caption)
                        Text(note.original).lineLimit(6).textSelection(.enabled)
                        Button(response.filled ? "Replace response with this paragraph":"Use this paragraph") {
                            response = note.original; sourceID = UUID(); revealed = false
                        }.disabled(!note.original.filled)
                        Toggle("Show reviewer feedback",isOn:$revealed)
                        if revealed { Text(note.comment).textSelection(.enabled) }
                    }
                }
            }
        }
    }
}
