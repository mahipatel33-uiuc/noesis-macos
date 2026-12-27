import SwiftUI

struct OutlineEntry:Identifiable {
    let id = UUID()
    let page:SourcePage
    let title:String
    let path:String
    var objective = ""
    var requirements = ""
    static func extract(_ pages:[SourcePage])->[OutlineEntry] {
        var rows:[OutlineEntry] = []
        var last:URL?, unit = "",chapter = "",parent = "",current:Int?
        for page in pages {
            if page.source != last { unit = ""; chapter = ""; parent = ""; current = nil; last = page.source }
            let lines = page.text.split(whereSeparator:{$0.isNewline})
            for i in lines.indices.prefix(12) where i > 0 {
                let heading = lines[i].trimmingCharacters(in:.whitespaces)
                guard heading.range(of:#"(?i)^(?:handouts? for )?lectures?\s+\d+(?:\s*(?:[-–,]|and|&)\s*\d+)*$"#,options:.regularExpression) != nil else { continue }
                var title = lines[i-1].trimmingCharacters(in:.whitespaces)
                if i>1, let word = lines[i-2].split(whereSeparator:\.isWhitespace).last?.lowercased(),
                   ["and","of","to","in","for","the","or","&"].contains(word) {
                    title = lines[i-2].trimmingCharacters(in:.whitespaces)+" "+title
                }
                guard (3...140).contains(title.count),title.contains(where:\.isLetter),!title.contains("©"),
                      !title.hasSuffix("."),!title.lowercased().hasPrefix("topic:") else { continue }
                rows.append(OutlineEntry(page:page,title:title,path:heading))
                break
            }
            for raw in lines {
                let line = String(raw).trimmingCharacters(in:CharacterSet(charactersIn:" •–-\t"))
                guard line.count<320,let split = line.firstIndex(where:{": \t".contains($0)}) else { continue }
                let kind = line[..<split].lowercased()
                let tail = String(line[split...]).trimmingCharacters(in:CharacterSet(charactersIn:" :–-\t"))
                guard tail.filled else { continue }
                switch kind {
                case "unit","module":
                    unit = line; chapter = ""; parent = ""; current = nil
                case "chapter":
                    chapter = line; parent = ""; current = nil
                case "topic","subtopic","lesson","section":
                    if kind != "subtopic" { parent = "" }
                    let path = [unit,chapter,parent].filter(\.filled).joined(separator:" › ")
                    current = rows.count
                    rows.append(OutlineEntry(page:page,title:tail,path:path))
                    if kind != "subtopic" { parent = tail }
                case "objective","objectives","outcome","learning":
                    guard let current, kind != "learning" || tail.lowercased().hasPrefix("objective") || tail.lowercased().hasPrefix("outcome") else { continue }
                    rows[current].objective += (rows[current].objective.isEmpty ? "" : "\n")+line
                case "prerequisite","prerequisites","requires":
                    if let current { rows[current].requirements = tail }
                default: break
                }
            }
        }
        return rows
    }
    func draft(course:UUID,topics:[Topic])->Topic {
        let names = requirements.components(separatedBy:CharacterSet(charactersIn:",;")).map{$0.trimmingCharacters(in:.whitespacesAndNewlines).lowercased()}
        let links = names.compactMap { name -> UUID? in
            let matches = topics.filter{$0.title.lowercased() == name && $0.course == course}
            return matches.count == 1 ? matches.first?.id:nil
        }
        return Topic(course:course,title:title,prompt:"Explain "+title+" in your own words.",prerequisites:Array(Set(links)),objective:objective,section:path,origin:page.citation)
    }
}

struct OutlineReview:View {
    @Environment(Study.self) var study
    let course:Course
    @State private var entries:[OutlineEntry] = []
    @State private var ready = false
    @State private var search = ""
    var body:some View {
        if let pages = course.pages,!pages.isEmpty {
            OceanGlassCard {
                DisclosureGroup("Review course outline · \(entries.count) proposed topics") {
                    VStack(alignment:.leading,spacing:10) {
                        Text("Reads labeled headings and titles above lecture numbers. Check objectives and suggested prerequisite links before saving. Supply a model answer in the editor.").foregroundStyle(Color.sea)
                        if ready && entries.isEmpty { Text("No labeled topics found. Use Draft topic on a page or add a topic manually.") }
                        if !entries.isEmpty {
                            TextField("Filter by chapter, topic or objective",text:$search).textFieldStyle(.roundedBorder)
                            let filtered = entries.filter{search.isEmpty || ($0.path+" "+$0.title+" "+$0.objective).localizedCaseInsensitiveContains(search)}
                            if filtered.count>50 { Text("Showing the first 50 matches. Refine your search for more.") }
                            ForEach(filtered.prefix(50)) { entry in
                                Divider()
                                Text([entry.path,entry.page.citation].filter(\.filled).joined(separator:" · ")).font(.caption).foregroundStyle(Color.tide)
                                Text(entry.title).bold()
                                if entry.objective.filled { Text(entry.objective) }
                                if entry.requirements.filled { Text("Stated prerequisites · "+entry.requirements) }
                                HStack {
                                    Button("Review draft") { study.sheet = .topic(entry.draft(course:course.id,topics:study.library.topics)) }
                                    Button("Study source") {
                                        study.explain(TutorSeed(title:entry.title,details:"",question:"Explain "+entry.title+" from this page.",course:course.id,pinned:entry.page.id))
                                    }
                                }
                            }
                        }
                    }.frame(maxWidth:.infinity,alignment:.leading)
                }
            }.task(id:pages.map(\.id)) {
                ready = false; entries = []
                let result = await Task.detached { OutlineEntry.extract(pages) }.value
                if !Task.isCancelled { entries = result; ready = true }
            }
        }
    }
}
