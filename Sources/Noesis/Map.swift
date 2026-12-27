import SwiftUI

struct KnowledgeMap:View {
    @Environment(Study.self) var s
    let course:Course
    @State var selected:UUID?
    var body:some View {
        let nodes = s.library.topics.filter{$0.course == course.id}
        let current = s.library.topics.first{$0.id == selected} ?? nodes.first
        OceanGlassCard {
            Text("Knowledge map").font(Design.serif(24))
            if let t = current {
                ScrollView(.horizontal) {
                    HStack {
                        ForEach(nodes) { node in Button(node.title) { selected = node.id } }
                    }
                }
                HStack {
                    column("Prerequisites",s.library.topics.filter{(t.prerequisites ?? []).contains($0.id)})
                    Image(systemName:"arrow.right")
                    VStack {
                        Text(t.title).font(.headline).foregroundStyle(Color.tide)
                        Text(s.library.name(t.course))
                        Button("Test recall") { s.start(t) }
                    }.frame(maxWidth:.infinity)
                    Image(systemName:"arrow.right")
                    column("Supports",s.library.topics.filter{($0.prerequisites ?? []).contains(t.id)})
                }
                Text(t.objective ?? t.prompt)
                if let estimate = t.estimate {
                    Text("Experimental knowledge trace \(estimate,format:.percent) · \(t.independent.count) unassisted self-ratings · Uncalibrated")
                } else { Text("Try without a hint to see an estimate.") }
                if let date = t.independent.last(where:{$0.recalled})?.date { Text("Last unaided recall · "+date.formatted()) }
                Text(s.library.why(t,at:Date())).foregroundStyle(Color.sea)
                Foundations(current:t)
                Button("Edit links") { s.sheet = .topic(t) }
            } else { Text("Add topics and connect them in the topic editor.") }
        }
    }
    func column(_ title:String,_ nodes:[Topic]) -> some View {
        VStack {
            Text(title).foregroundStyle(Color.muted)
            if nodes.isEmpty { Text("—") }
            ForEach(nodes) { n in Button(n.title) { selected = n.id } }
        }.frame(maxWidth:.infinity)
    }
}
struct Plan:View {
    @Environment(Study.self) var s
    @AppStorage("energy") var energy = 3
    @AppStorage("budget") var minutes = 60
    @AppStorage("break") var rest = 5
    let now:Date
    var body:some View {
        OceanGlassCard {
            Text("Study plan").font(Design.serif(24))
            Text("Only budget time left after sleep, meals and commitments. Each topic appears once. Revisit after each attempt to update priorities.")
            Stepper("Available minutes per day · \(minutes)",value:$minutes,in:0...360,step:5)
            Stepper("Break between tasks · \(rest) min",value:$rest,in:1...30)
            Stepper("Energy · \(energy)/5",value:$energy,in:1...5)
            Windows(minutes:minutes)
            let days = s.library.slots(date:now,minutes:minutes,energy:energy,rest:rest)
            ForEach(0..<7,id:\.self) { i in
                Divider()
                HStack {
                    Text(Calendar.current.date(byAdding:.day,value:i,to:now)!,format:.dateTime.weekday(.wide)).frame(width:110,alignment:.leading)
                    VStack(alignment:.leading) {
                        if days[i].isEmpty { Text("Open").foregroundStyle(Color.muted) }
                        ForEach(days[i]) { slot in
                            let t = slot.topic
                            Button("\(slot.time.formatted(date:.omitted,time:.shortened)) · \(s.library.name(t.course)) · \(t.title) · \(t.minutes) min") { s.start(t) }
                        }
                    }
                }
            }
        }
    }
}

extension Library {
    func suggestions(for topic:Topic)->[Topic] {
        func phrase(_ text:String)->String {
            " "+text.lowercased().split{!$0.isLetter && !$0.isNumber}.joined(separator:" ")+" "
        }
        let body = phrase([topic.prompt,topic.objective ?? "",topic.hint,topic.answer].joined(separator:" "))
        let existing = Set(ancestors(of:topic.id).map(\.id)+[topic.id])
        return topics.filter { other in
            let key = phrase(other.title)
            return !existing.contains(other.id) && key.count>=5 && ![" intro "," review "," test "," practice "," exam "].contains(key)
                && body.contains(key) && !ancestors(of:other.id).contains{$0.id == topic.id}
        }
    }
    func gapEvidence(for topic:Topic)->String? {
        let recall = topic.independent.last
        for result in (results ?? []).sorted(by:{$0.date>$1.date}) where result.date > (recall?.date ?? .distantPast) {
            let answers = result.answers.filter{$0.keyed && $0.item.topic == topic.id}
            if !answers.isEmpty { return answers.allSatisfy(\.correct) ? nil:"Missed a keyed question" }
        }
        guard let recall else { return "Untested without hints" }
        return recall.recalled ? nil:"Missed unaided recall"
    }
}
struct Foundations:View {
    @Environment(Study.self) var s
    let current:Topic
    var body:some View {
        let candidates = s.library.suggestions(for:current)
        ForEach(s.library.ancestors(of:current.id)+[current]) { t in
            if let reason = s.library.gapEvidence(for:t) {
                HStack {
                    Text(t.title+" · "+reason)
                    Button("Review now") { s.start(t) }.accessibilityLabel("Review "+t.title)
                }
            }
        }
        if !candidates.isEmpty {
            Text("Possible prerequisites · mentioned in this topic").font(.headline)
            ForEach(candidates) { t in
                HStack {
                    Text(t.title+" · "+s.library.name(t.course))
                    if let gap = s.library.gapEvidence(for:t) { Text(gap) }
                    Button("Link prerequisite") {
                        guard let i = s.library.topics.firstIndex(where:{$0.id == current.id}),
                              s.library.suggestions(for:s.library.topics[i]).contains(where:{$0.id == t.id}) else { return }
                        s.library.topics[i].prerequisites = (current.prerequisites ?? [])+[t.id]
                    }.accessibilityLabel("Link prerequisite "+t.title)
                }
            }
        }
    }
}
