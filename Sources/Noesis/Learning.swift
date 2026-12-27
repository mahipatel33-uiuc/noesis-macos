import Foundation

enum Memory {
    // SM-2 adaptation. Two outcomes plus assistance map to quality 2, 3 or 4.
    static func interval(_ attempts:[Attempt]) -> Int {
        var ease = 2.5, streak = 0, days = 1
        for a in attempts {
            let quality = a.recalled ? (a.hinted == true ? 3.0 : 4.0) : 2.0
            streak = quality < 3 ? 0 : streak+1
            days = streak < 2 ? 1 : streak == 2 ? 6 : min(3650,Int(ceil(Double(days)*ease)))
            let d = 5-quality
            ease = max(1.3,ease+0.1-d*(0.08+d*0.02))
        }
        return days
    }
    static func trace(_ observations:[Bool]) -> Double? {
        guard !observations.isEmpty else { return nil }
        return observations.reduce(0.2) { prior,correct in
            let known = prior*(correct ? 0.9 : 0.1)
            let unknown = (1-prior)*(correct ? 0.2 : 0.8)
            let posterior = known/(known+unknown)
            return posterior+(1-posterior)*0.1
        }
    }
}
enum Errors {
    static let labels = ["Unclassified","Concept","Prerequisite","Procedure","Algebra","Arithmetic","Units","Formula","Interpretation","Recall","Misreading","Time","Hint dependence","Confidence"]
    static func action(_ label:String) -> String {
        switch label {
        case "Prerequisite": "Test a prerequisite before returning."
        case "Algebra","Arithmetic","Procedure": "Reconstruct each step and check it in reverse."
        case "Formula","Units": "Write the units on both sides before substituting."
        case "Misreading","Interpretation": "Restate the question and underline its constraints."
        case "Time": "Break the challenge into three timed steps."
        case "Confidence","Hint dependence": "Try again without a cue and predict your result."
        default: "Explain the concept from memory, then compare with your notes."
        }
    }
}
extension Topic {
    var independent:[Attempt] { history.filter{$0.hinted == false} }
    var estimate:Double? { Memory.trace(independent.map(\.recalled)) }
    var weak:Bool { independent.last?.recalled != true }
    var recurring:String? {
        let misses = history.suffix(5).compactMap(\.errorType)
        guard history.last?.recalled == false, let label = misses.last, label != "Unclassified",
              misses.filter({$0 == label}).count >= 2 else { return nil }
        return label
    }
}
extension Library {
    func ancestors(of id:UUID) -> [Topic] {
        let index = Dictionary(topics.map{($0.id,$0)},uniquingKeysWith:{a,_ in a})
        return ancestors(of:id,index:index)
    }
    private func ancestors(of id:UUID,index:[UUID:Topic]) -> [Topic] {
        var seen:Set<UUID> = [id]
        var result:[Topic] = []
        func walk(_ node:UUID) {
            for p in index[node]?.prerequisites ?? [] {
                if seen.insert(p).inserted,let t = index[p] {
                    walk(p); result.append(t)
                }
            }
        }
        walk(id)
        return result
    }
    func urgency(_ t:Topic,at date:Date) -> Double {
        guard let event = events.first(where:{$0.course == t.course && $0.date >= date}) else { return 0 }
        return max(0,14-event.date.timeIntervalSince(date)/86400)
    }
    func why(_ t:Topic,at date:Date) -> String {
        var reasons = [t.reason]
        if let due = t.due,due <= date { reasons.append("Review due after \(Memory.interval(t.history)) days.") }
        if urgency(t,at:date)>0 { reasons.append("Deadline within two weeks.") }
        if let label = t.recurring { reasons.append(Errors.action(label)) }
        if topics.contains(where:{($0.prerequisites ?? []).contains(t.id)}) && t.weak { reasons.append("Foundation for another topic.") }
        if let last = (results ?? []).flatMap(\.answers).last(where:{$0.keyed && $0.item.topic == t.id}),!last.correct {
            reasons.append("Latest keyed question missed.")
        }
        reasons.append("Suggested method · "+intervention(t))
        return reasons.joined(separator:" ")
    }
    func ranked(at now:Date,energy:Int = 3) -> [Topic] {
        let risk = Set(courses.filter { c in
            guard let p = c.policy,let grade = p.grade() else { return false }
            return grade < p.target
        }.map(\.id))
        var missed = Set<UUID>()
        for test in results ?? [] {
            for a in test.answers where a.keyed {
                if a.correct { missed.remove(a.item.topic) }
                else { missed.insert(a.item.topic) }
            }
        }
        let index = Dictionary(topics.map{($0.id,$0)},uniquingKeysWith:{a,_ in a})
        let dates = Dictionary(grouping:events.filter{$0.date>=now},by:{$0.course}).compactMapValues{$0.first?.date}
        func points(_ t:Topic) -> Double {
            let due = t.due.map { 20+min(10,now.timeIntervalSince($0)/86400) } ?? 0
            let need = 8*(1-(t.estimate ?? 0.5))
            let load = energy <= 2 ? Double(t.minutes)/4 : 0
            let urgency = dates[t.course].map{max(0,14-$0.timeIntervalSince(now)/86400)} ?? 0
            return (missed.contains(t.id) ? 12 : 0)+due+urgency+need+(risk.contains(t.course) ? 6 : 0)-load
        }
        let available = topics.filter { ($0.due ?? .distantPast) <= now || missed.contains($0.id) }
        let scores = index.mapValues(points)
        func score(_ t:Topic)->Double { scores[t.id] ?? 0 }
        var eligible = available.map{($0,score($0))}.sorted{$0.1>$1.1}.map{$0.0}
        // Interleave similar-priority formats within a course without displacing a prerequisite.
        let varied = Set(eligible.map(\.format)).count > 1
        for i in eligible.indices.dropFirst() where varied {
            let previous = eligible[i-1]
            if previous.format == eligible[i].format,let j = eligible.indices.dropFirst(i+1).prefix(64).first(where:{ k in
                eligible[k].course == previous.course && eligible[k].format != previous.format &&
                score(eligible[i])-score(eligible[k])<=2 && !ancestors(of:eligible[k].id,index:index).contains(where:{$0.weak})
            }) { eligible.swapAt(i,j) }
        }
        var seen = Set<UUID>()
        return eligible.compactMap { t in
            let gaps = ancestors(of:t.id,index:index).filter{$0.weak || missed.contains($0.id)}
            let chosen = gaps.first ?? t
            guard (chosen.due ?? .distantPast) <= now || missed.contains(chosen.id),seen.insert(chosen.id).inserted else { return nil }
            return chosen
        }
    }
    func plan(at date:Date,minutes:Int,energy:Int,breakTime:Int) -> [[Topic]] {
        var seen = Set<UUID>()
        return (0..<7).map { day in
            var left = minutes
            let when = Calendar.current.date(byAdding:.day,value:day,to:date)!
            return ranked(at:when,energy:energy).filter { t in
                guard t.minutes <= left, seen.insert(t.id).inserted else { return false }
                left -= t.minutes+breakTime
                return true
            }
        }
    }
}
