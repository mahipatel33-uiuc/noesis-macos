import SwiftUI

struct Trial:Identifiable,Codable {
    var id = UUID()
    var date = Date()
    let first:UUID
    let second:UUID
    let a:String
    let b:String
    func method(_ id:UUID) -> String? { id == first ? a : id == second ? b : nil }
    func observation(_ t:Topic) -> Attempt? { t.history.first{$0.trial == id} }
    func followup(_ t:Topic) -> Attempt? {
        guard let recorded = observation(t) else { return nil }
        return t.independent.first{$0.date.timeIntervalSince(recorded.date)>=86400}
    }
}
extension Library {
    func match(_ topic:Topic) -> Topic? {
        let options = topics.filter{ t in
            t.id != topic.id && t.course == topic.course && abs(t.minutes-topic.minutes)<=5 &&
            abs((t.estimate ?? 0.5)-(topic.estimate ?? 0.5))<=0.2 && !ancestors(of:t.id).contains(where:{$0.weak}) &&
            !(trials ?? []).contains(where:{$0.method(t.id) != nil})
        }
        return options.min{abs($0.minutes-topic.minutes)<abs($1.minutes-topic.minutes)}
    }
    func preferred(_ id:UUID) -> String? {
        var wins:[String:Int] = [:]
        for trial in trials ?? [] {
            guard let a = topics.first(where:{$0.id == trial.first && $0.course == id}),
                  let b = topics.first(where:{$0.id == trial.second && $0.course == id}),
                  let left = trial.followup(a),let right = trial.followup(b),
                  left.recalled != right.recalled else { continue }
            wins[left.recalled ? trial.a : trial.b,default:0] += 1
        }
        let sorted = wins.sorted{$0.value>$1.value}
        guard let best = sorted.first,best.value>=3,best.value>(sorted.dropFirst().first?.value ?? 0) else { return nil }
        return best.key
    }
    func intervention(_ t:Topic) -> String {
        if let label = t.recurring {
            if ["Procedure","Algebra","Units","Formula"].contains(label) { return "Reconstruct" }
            return "Teach back"
        }
        if t.history.suffix(2).filter({!$0.recalled}).count==2 { return "Worked example" }
        if t.history.last?.hinted == true { return "Recall" }
        if let better = preferred(t.course) { return better }
        if t.format == "Teach-back" { return "Teach back" }
        if t.format == "Equation reconstruction" || t.format == "Process sequencing" { return "Reconstruct" }
        return t.history.last?.recalled == false ? "Explain why" : "Recall"
    }
}
struct Experiments:View {
    @Environment(Study.self) var s
    @State var selected:UUID?
    @State var a = "Recall"
    @State var b = "Worked example"
    let options = ["Recall","Worked example","Teach back","Explain why","Predict","Reconstruct"]
    var body:some View {
        OceanGlassCard {
            DisclosureGroup("Compare two study strategies") {
                Text("Choose a topic. NOESIS suggests a second in the same course with similar study time and prior estimates. Methods are randomly assigned once. Use the same time budget and test unaided after 24 hours.").foregroundStyle(Color.sea)
                Picker("Topic",selection:$selected) {
                    Text("Select").tag(UUID?.none)
                    ForEach(s.library.topics.filter{ t in !(s.library.trials ?? []).contains{$0.method(t.id) != nil} }) { Text($0.title).tag(Optional($0.id)) }
                }
                if let first = s.library.topics.first(where:{$0.id == selected}) {
                    if let other = s.library.match(first) {
                        Text("Suggested match · "+other.title)
                        Picker("A",selection:$a) { ForEach(options,id:\.self){Text($0)} }
                        Picker("B",selection:$b) { ForEach(options,id:\.self){Text($0)} }
                        Button("Assign strategies") {
                            let swap = Bool.random()
                            let pair = Trial(first:swap ? other.id:first.id,second:swap ? first.id:other.id,a:a,b:b)
                            s.library.trials = (s.library.trials ?? [])+[pair]
                            selected = nil
                        }.disabled(a == b)
                    } else { Text("No unused match. Add another topic of similar length and difficulty.") }
                }
                Text("Pairs · \(s.library.trials?.count ?? 0). Small personal samples cannot establish cause or effectiveness.")
                ForEach(s.library.trials ?? []) { pair in
                    Divider()
                    ForEach(s.library.topics.filter{pair.method($0.id) != nil}) { t in
                        let method = pair.method(t.id) ?? ""
                        Text(t.title+" · "+method).bold()
                        if let observation = pair.observation(t) {
                            Text("Initial · \(observation.recalled ? "Recalled" : "Revisit") · \(Int(observation.seconds ?? 0))s · Effort \(observation.effort ?? 0)/5")
                            if let check = pair.followup(t) {
                                Text(check.recalled ? "Delayed · Recalled" : "Delayed · Revisit")
                            } else if Date().timeIntervalSince(observation.date)>=86400 {
                                Button("Check unaided") { s.start(t,method:"Recall") }
                            } else { Text("Check after "+observation.date.addingTimeInterval(86400).formatted()) }
                            let transfer = (s.library.results ?? []).filter{$0.date>observation.date}.flatMap(\.answers).filter{$0.keyed && $0.item.topic == t.id && $0.item.transfer}
                            Text("Transfer · \(transfer.filter(\.correct).count)/\(transfer.count) items")
                        } else {
                            Button("Begin assigned practice") { s.start(t,method:method,trial:pair.id) }
                        }
                    }
                }
            }
        }
    }
}
