import SwiftUI

struct BlueprintLine:Codable,Identifiable {
    var id = UUID()
    var topic:UUID?
    var difficulty = "All"
    var kind = "All"
    var count = 1
    var points = 1
    var source:String?
    func matches(_ item:Item) -> Bool {
        (topic == nil || item.topic == topic) && (difficulty == "All" || item.level == difficulty) && (kind == "All" || item.kind == kind)
    }
    static func extract(_ page:SourcePage) -> [Self] {
        let pattern = #"(?i)\b([0-9]{1,3})\s+(multiple[ -]choice|short[ -]answer|free[ -]response|numerical|numeric|data analysis|passage|diagram)\b"#
        guard let regex = try? NSRegularExpression(pattern:pattern) else { return [] }
        let raw = page.text as NSString
        return regex.matches(in:page.text,range:NSRange(location:0,length:raw.length)).compactMap { match in
            guard let n = Int(raw.substring(with:match.range(at:1))),(1...100).contains(n) else { return nil }
            var type = raw.substring(with:match.range(at:2)).lowercased().replacingOccurrences(of:"-",with:" ")
            if type == "numerical" { type = "numeric" }
            return Self(kind:type.prefix(1).uppercased()+String(type.dropFirst()),count:n,source:page.citation+" · "+raw.substring(with:match.range))
        }
    }
    // Assign scarce matching questions first. Augmenting paths handle overlapping quotas.
    static func assemble(_ lines:[Self],from bank:[Item]) -> [Item]? {
        let slots = lines.flatMap{Array(repeating:$0,count:$0.count)}
        guard !slots.isEmpty,slots.count<=100,bank.count>=slots.count else { return nil }
        var owner:[Int:Int] = [:]
        let choices = slots.map { slot in bank.indices.filter{slot.matches(bank[$0])} }
        func place(_ i:Int,_ seen:inout Set<Int>) -> Bool {
            for j in choices[i] where seen.insert(j).inserted {
                if let current = owner[j],!place(current,&seen) { continue }
                owner[j] = i
                return true
            }
            return false
        }
        for i in slots.indices {
            var seen = Set<Int>()
            if !place(i,&seen) { return nil }
        }
        return owner.sorted{$0.value<$1.value}.map { j,i in
            var item = bank[j]; item.points = slots[i].points; return item
        }
    }
}
struct BlueprintEditor:View {
    @Environment(Study.self) var s
    @State var lines:[BlueprintLine] = []
    @State var error = ""
    let minutes:Int
    let kinds:[String],levels:[String]
    var body:some View {
        DisclosureGroup("Mixed exam blueprint") {
            Text("Uses the time setting above and the quotas below. Imported formats are suggestions. Check them before adding.")
            let suggestions = s.library.courses.flatMap{$0.pages ?? []}.flatMap(BlueprintLine.extract)
            if !suggestions.isEmpty {
                Menu("Review imported formats") {
                    ForEach(suggestions) { line in Button(line.source ?? line.kind) { lines.append(line) } }
                }
            }
            ForEach($lines) { $line in
                VStack {
                    Picker("Topic",selection:$line.topic) {
                        Text("All").tag(UUID?.none)
                        ForEach(s.library.topics){ Text($0.title).tag(Optional($0.id)) }
                    }
                    HStack {
                        Picker("Difficulty",selection:$line.difficulty) { ForEach(["All"]+levels,id:\.self){Text($0)} }
                        Picker("Format",selection:$line.kind) { ForEach(["All"]+kinds,id:\.self){Text($0)} }
                    }
                    HStack {
                        Stepper("\(line.count) questions",value:$line.count,in:1...100)
                        Stepper("\(line.points) points each",value:$line.points,in:1...100)
                        Button("Remove") { lines.removeAll{$0.id == line.id} }
                    }
                }
                Divider()
            }
            HStack {
                Button("Add quota") { lines.append(BlueprintLine()) }
                Button("Save blueprint") { s.library.blueprint = lines }
                Button("Start mixed exam") {
                    let pool = s.library.fresh(topic:nil,level:"All",kind:"All")
                    guard let items = BlueprintLine.assemble(lines,from:pool.shuffled()) else {
                        error = "Check the unused question pool and quotas. Maximum 100 questions."; return
                    }
                    s.exam = ResultSet(minutes:minutes,answers:items.shuffled().map{Answer(item:$0)})
                }.disabled(lines.isEmpty)
            }
            Text(error).foregroundStyle(Color.rose)
        }.onAppear { lines = s.library.blueprint ?? [] }
    }
}
struct Rubric:View {
    @Environment(Study.self) var s
    let answer:Answer
    let test:UUID
    var body:some View {
        if answer.item.kind == "Free response" {
            AutoRubric(answer:answer) { report in
                guard let i = s.library.results?.firstIndex(where:{$0.id == test}),
                      let j = s.library.results?[i].answers.firstIndex(where:{$0.id == answer.id}) else { return }
                s.library.results?[i].answers[j].awarded = report.points
                s.library.results?[i].answers[j].reviewRows = report.details
            }.id(answer.id)
            Text("Check the score against the rubric. These points stay separate from independently keyed accuracy.")
            Picker("Award points",selection:Binding(get:{answer.awarded},set:{ value in
                guard let i = s.library.results?.firstIndex(where:{$0.id == test}),
                      let j = s.library.results?[i].answers.firstIndex(where:{$0.id == answer.id}) else { return }
                s.library.results?[i].answers[j].awarded = value
                s.library.results?[i].answers[j].reviewRows = nil
            })) {
                Text("Pending").tag(Int?.none)
                ForEach(0...answer.item.points,id:\.self){ Text(String($0)).tag(Optional($0)) }
            }
        }
    }
}
