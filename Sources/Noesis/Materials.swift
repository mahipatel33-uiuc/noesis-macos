import SwiftUI
import PDFKit
import Vision
import UniformTypeIdentifiers

struct SourcePage: Identifiable,Codable {
    var id = UUID()
    var source:URL
    var number:Int
    var text:String
    var scanned:Bool?
    var corrected:Bool?
    var citation:String { source.lastPathComponent+" · p. "+String(number) }
    static func read(_ url:URL,words:[String] = []) throws -> [SourcePage] {
        func ocr(_ cg:CGImage) throws -> String {
            try Transcript.scan(cg,words:words).text
        }
        var pages:[SourcePage] = []
        if ["pptx","docx"].contains(url.pathExtension.lowercased()) {
            pages = try OfficeXML.pages(url)
        } else if url.pathExtension.lowercased() == "pdf" {
            guard let pdf = PDFDocument(url:url), !pdf.isLocked else { throw StorageIssue("Cannot read this PDF. Check its permissions or password.") }
            for i in 0..<pdf.pageCount {
                guard let page = pdf.page(at:i) else { continue }
                var text = page.string ?? ""
                let scanned = !text.filled
                if scanned,let cg = page.thumbnail(of:NSSize(width:1600,height:2000),for:.mediaBox).cgImage(forProposedRect:nil,context:nil,hints:nil) {
                    text = try ocr(cg)
                }
                if text.filled { pages.append(SourcePage(source:url,number:i+1,text:text,scanned:scanned)) }
            }
        } else if let image = CGImageSourceCreateWithURL(url as CFURL,nil),let cg = CGImageSourceCreateImageAtIndex(image,0,nil) {
            pages = [SourcePage(source:url,number:1,text:try ocr(cg),scanned:true)]
        } else {
            pages = [SourcePage(source:url,number:1,text:try String(contentsOf:url,encoding:.utf8))]
        }
        guard pages.contains(where:{$0.text.filled}) else { throw StorageIssue("No readable text. Try a clearer scan or a text export.") }
        return pages
    }
    var candidates:[String] {
        text.components(separatedBy:.newlines).filter { line in
            ["exam","quiz","due","chapter","unit ","lecture ","module ","learning outcome","lesson ","section ","topic ","%","grade","objective","prerequisite","assignment"].contains { line.localizedCaseInsensitiveContains($0) }
        }
    }
    static func search(_ query:String,in pages:[SourcePage]) -> [SourcePage] {
        let words = Set(query.lowercased().split(whereSeparator:{$0.isWhitespace}).map(String.init))
        if words.isEmpty { return pages }
        return pages.map { page in (page,words.filter{page.text.localizedCaseInsensitiveContains($0)}.count) }
            .filter{$0.1 > 0}.sorted{$0.1 > $1.1}.map{$0.0}
    }
}
struct Materials:View {
    @Environment(Study.self) var s
    let course:Course
    @State var query = ""
    @State var busy = false
    @State var message = ""
    @State var pending:SourcePage?
    @State var vocabulary = ""
    var terms:String {
        vocabulary+" "+s.library.topics.filter{$0.course == course.id}.map(\.title).joined(separator:" ")
    }
    func importFile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.pdf,.image,.plainText]+["pptx","docx"].compactMap{UTType(filenameExtension:$0)}
        guard panel.runModal() == .OK, let url = panel.url else { return }
        busy = true
        Task {
            defer { busy = false }
            do {
                let words = Transcript.vocabulary(terms)
                let pages = try await Task.detached(priority:.userInitiated){ try SourcePage.read(url,words:words) }.value
                guard let i = s.library.courses.firstIndex(where:{$0.id == course.id}) else { return }
                var updated = s.library.courses[i]
                updated.pages = (updated.pages ?? []).filter{$0.source != url}+pages
                if !updated.materials.contains(url) { updated.materials.append(url) }
                s.library.courses[i] = updated
                message = "Indexed \(pages.count) pages. Check all excerpts before saving details."
            } catch { message = error.localizedDescription }
        }
    }
    var body:some View {
        let vocabularyHint = terms
        let hits = SourcePage.search(query,in:course.pages ?? [])
        OceanGlassCard {
            TextField("Optional course vocabulary for handwriting · separate terms with spaces",text:$vocabulary)
            Button("Import syllabus, notes or image") { importFile() }.buttonStyle(GlowButton()).disabled(busy)
            if busy { ProgressView("Reading locally…") }
            Text("PDF, PPTX, DOCX, image or UTF-8 text. Word files are indexed as a single section. Extracted text stays on this Mac. Original files stay in place.").foregroundStyle(Color.muted)
            Text(message)
            ForEach(course.materials,id:\.self) { url in
                HStack {
                    Button(url.lastPathComponent) {
                        if FileManager.default.fileExists(atPath:url.path) { NSWorkspace.shared.activateFileViewerSelecting([url]) }
                        else { message = "Original moved or missing. Import again to refresh." }
                    }
                    Spacer()
                    Button("Forget") { pending = SourcePage(source:url,number:0,text:"") }
                }
            }
            TextField("Search source pages",text:$query).textFieldStyle(.roundedBorder)
            Text("\(hits.count) matching pages · Suggested lines are unconfirmed")
        }.alert("Remove the index and link? Your original stays in place.",isPresented:Binding(get:{pending != nil},set:{if !$0 {pending = nil}})) {
            Button("Remove",role:.destructive) {
                if let i = s.library.courses.firstIndex(where:{$0.id == course.id}),let url = pending?.source {
                    s.library.courses[i].materials.removeAll{$0 == url}
                    s.library.courses[i].pages?.removeAll{$0.source == url}
                }
            }
            Button("Cancel",role:.cancel) {}
        }
        OutlineReview(course:course)
        LazyVStack {
            ForEach(hits) { page in
                OceanGlassCard {
                    HStack {
                        Text(page.citation).font(.headline).foregroundStyle(Color.tide)
                        Spacer()
                        Button("Study this page") {
                            s.explain(TutorSeed(title:page.citation,details:"",question:"Explain the central idea on this page.",course:course.id,pinned:page.id))
                        }
                    }
                    ForEach(Array(page.candidates.prefix(12).enumerated()),id:\.offset) { _,line in
                        HStack {
                            Text(line).textSelection(.enabled)
                            Spacer()
                            Button("Review date") {
                                let detector = try? NSDataDetector(types:NSTextCheckingResult.CheckingType.date.rawValue)
                                let date = detector?.firstMatch(in:line,range:NSRange(line.startIndex...,in:line))?.date
                                s.sheet = .event(Deadline(course:course.id,title:line,kind:"Other",date:date ?? Date(),sourceNote:page.citation+(date == nil ? " · No date found. Set the date manually." : " · Check the detected date.")))
                            }
                            Button("Draft topic") { s.sheet = .topic(Topic(course:course.id,title:line,prompt:"Explain "+line,answer:page.citation+"\n"+page.text)) }
                        }
                    }
                    PageTranscription(course:course.id,page:page,words:vocabularyHint)
                    DisclosureGroup("Read page") { Text(page.text).textSelection(.enabled) }
                }
            }
        }
    }
}
