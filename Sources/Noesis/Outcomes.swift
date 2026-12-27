import Charts
import SwiftUI

struct Evidence {
    let groups:[[Answer]]
    let delayed:[Attempt]
    let timed:[Answer]
    let gaps:[Topic]
    let unresolved:Bool
    init(_ topic:Topic,in library:Library) {
        let tests = library.results ?? []
        groups = tests.map{$0.answers.filter{$0.keyed && $0.item.topic == topic.id}}.filter{!$0.isEmpty}
        timed = tests.filter{$0.minutes>0}.flatMap(\.answers).filter{$0.keyed && $0.item.topic == topic.id}
        delayed = topic.independent.filter{$0.delayed == true}
        gaps = library.ancestors(of:topic.id).filter(\.weak)
        unresolved = topic.recurring != nil
    }
    var answers:[Answer] { groups.flatMap{$0} }
    var transfer:[Answer] { answers.filter{$0.item.transfer} }
    static func rate(_ values:[Bool]) -> Double? { values.isEmpty ? nil : Double(values.filter{$0}.count)/Double(values.count) }
    var accuracy:Double? { Self.rate(answers.map(\.correct)) }
    var bias:Double? {
        guard let accuracy else { return nil }
        return answers.map(\.confidence).reduce(0,+)/Double(answers.count)-accuracy
    }
    var interval:String {
        guard let p = accuracy else { return "No keyed responses" }
        let n = Double(answers.count), z = 1.96
        let m = (p+z*z/(2*n))/(1+z*z/n)
        let d = z*sqrt(p*(1-p)/n+z*z/(4*n*n))/(1+z*z/n)
        return "Approx. 95% Wilson interval · "+max(0,m-d).formatted(.percent)+"–"+min(1,m+d).formatted(.percent)
    }
    func meetsTarget(_ target:Double) -> Bool {
        !unresolved && gaps.isEmpty && groups.count >= 2 && answers.count >= 5 &&
        delayed.count >= 2 && transfer.count >= 2 && !timed.isEmpty &&
        (accuracy ?? 0) >= target && (Self.rate(delayed.map(\.recalled)) ?? 0) >= target &&
        (Self.rate(transfer.map(\.correct)) ?? 0) >= target && (Self.rate(timed.map(\.correct)) ?? 0) >= target &&
        abs(bias ?? 1) <= 0.15
    }
    func next(_ target:Double) -> String {
        if let gap = gaps.first { return "Check prerequisite · "+gap.title }
        if unresolved { return "Revisit the repeated error in Review." }
        if groups.count < 2 || answers.count < 5 { return "Limited evidence. Complete at least two assessments and five fresh questions." }
        if (accuracy ?? 0)<target { return "Rework missed questions, then try new ones." }
        if delayed.count<2 || (Self.rate(delayed.map(\.recalled)) ?? 0)<target { return "Check recall unaided after a day on two occasions." }
        if transfer.count < 2 || (Self.rate(transfer.map(\.correct)) ?? 0)<target { return "Try unfamiliar applications of the principle." }
        if timed.isEmpty || (Self.rate(timed.map(\.correct)) ?? 0)<target { return "Check accuracy under time limits." }
        if abs(bias ?? 0)>0.15 { return "Review the gap between confidence and outcomes." }
        return "Observed targets met in this sample. Keep the next delayed review."
    }
}
struct Trend:Identifiable {
    var id = UUID()
    let date:Date
    let value:Double
    let label:String
}
extension Library {
    func rows(for courses:[Course]) -> [[String]] {
        var rows = [["Semester","Course","Topic","Date","Measure","Value","Confidence","Seconds","Method","Error","Points","Maximum","Transfer","Hint","Delayed","Effort","Focus","Energy"]]
        for c in courses {
            let base = [c.semester ?? "",c.name]
            for g in (grades ?? []).filter({$0.course == c.id}) {
                rows.append(base+["",g.date.ISO8601Format(),"Grade %",String(g.grade)])
            }
            for t in topics.filter({$0.course == c.id}) {
                for a in t.history {
                    var row = base+[t.title,a.date.ISO8601Format(),"Self recall",String(a.recalled),String(a.confidence)]
                    row += [a.seconds.map{String($0)} ?? "",a.strategy ?? "",a.errorType ?? "","","",""]
                    row += [a.hinted.map{String($0)} ?? "",a.delayed.map{String($0)} ?? ""]
                    row += [a.effort,a.focus,a.energy].map{$0.map{String($0)} ?? ""}
                    rows.append(row)
                }
                for test in results ?? [] {
                    for answer in test.answers where answer.item.topic == t.id {
                        var row = base+[t.title,test.date.ISO8601Format(),answer.keyed ? "Exam" : "Rubric",answer.keyed ? String(answer.correct) : "Self-scored",String(answer.confidence)]
                        row += [String(answer.seconds),test.minutes>0 ? "Timed" : "Untimed","",answer.points.map{String($0)} ?? "",String(answer.item.points),String(answer.item.transfer)]
                        rows.append(row)
                    }
                }
            }
        }
        return rows.map{$0+Array(repeating:"",count:18-$0.count)}
    }
}
struct Trends:View {
    @Environment(Study.self) var s
    @State var semester:String?
    @State var metric = "Grades"
    @State var feedback = ""
    let filter:UUID?
    var courses:[Course] { s.library.courses.filter{(semester == nil || $0.semester == semester) && (filter == nil || filter == $0.id)} }
    var points:[Trend] {
        var series:[Trend] = []
        for c in courses {
            let topics = s.library.topics.filter{$0.course == c.id}
            let label = c.name+" · "+(c.semester ?? c.code)
            if metric == "Grades" {
                for g in s.library.grades ?? [] where g.course == c.id { series.append(Trend(date:g.date,value:g.grade,label:label)) }
            } else if metric == "Exams" {
                for test in s.library.results ?? [] {
                    let answers = test.answers.filter{a in a.keyed && topics.contains{$0.id == a.item.topic}}
                    if let p = Evidence.rate(answers.map(\.correct)) { series.append(Trend(date:test.date,value:100*p,label:label)) }
                }
            } else {
                for t in topics {
                    var trace:[Bool] = []
                    for a in t.independent {
                        trace.append(a.recalled)
                        if let p = Memory.trace(trace) { series.append(Trend(date:a.date,value:100*p,label:label+" · "+t.title)) }
                    }
                }
            }
        }
        return series.sorted{$0.date<$1.date}
    }
    var body:some View {
        DisclosureGroup("Semester trends and efficiency") {
            Picker("Semester",selection:$semester) {
                Text("All").tag(String?.none)
                ForEach(Set(s.library.courses.compactMap(\.semester)).sorted(),id:\.self) { Text($0).tag(Optional($0)) }
            }
            Picker("Metric",selection:$metric) { ForEach(["Grades","Exams","Experimental trace"],id:\.self){Text($0)} }.pickerStyle(.segmented)
            let values = points
            if values.isEmpty { Text("Save gradebook marks, take a mock exam or record unaided recall to begin.") }
            else {
                Chart(values) { p in
                    LineMark(x:.value("Date",p.date),y:.value("Percent",p.value)).foregroundStyle(by:.value("Series",p.label))
                    PointMark(x:.value("Date",p.date),y:.value("Percent",p.value)).foregroundStyle(by:.value("Series",p.label))
                }.chartYScale(domain:0...max(100,values.map(\.value).max() ?? 100)).frame(height:230)
            }
            Text("Grades use saved policies. Exams use unweighted item accuracy. The experimental trace uses self-ratings and is uncalibrated.").foregroundStyle(Color.muted)
            ForEach(courses) { c in
                let events = s.library.topics.filter{$0.course == c.id}.flatMap(\.history).filter{$0.seconds != nil}
                let seconds = events.compactMap(\.seconds).reduce(0,+)
                if seconds > 0 {
                    let successes = events.filter{$0.recalled && $0.hinted == false}.count
                    Text(c.name+" · "+(Double(successes)*3600/seconds).decimal+" unaided recalls per logged hour · n="+String(events.count))
                }
            }
        }
    }
}
