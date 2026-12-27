import Foundation

struct Mark: Equatable,Codable,Identifiable {
    var id = UUID()
    var name = ""
    var possible = 100.0
    var earned: Double?
    var bonus = false
    var replacement: UUID?
}
struct Category: Equatable,Codable,Identifiable {
    var id = UUID()
    var name = "Coursework"
    var weight = 100.0
    var drop = 0
    var marks:[Mark] = []
}
struct Policy: Equatable,Codable {
    var weighted = false
    var categories = [Category()]
    var credits = 3.0
    var target = 90.0
    var scale = "90=4,80=3,70=2,60=1,0=0"
    var all:[Mark] { categories.flatMap(\.marks) }
    var thresholds:[(Double,Double)] {
        scale.split(separator:",").compactMap { pair -> (Double,Double)? in
            let p = pair.split(separator:"=").compactMap { Double($0.trimmingCharacters(in:.whitespaces)) }
            guard p.count == 2, (0...100).contains(p[0]),(0...4).contains(p[1]) else { return nil }
            return (p[0],p[1])
        }.sorted { $0.0 > $1.0 }
    }
    var valid:Bool {
        let steps = thresholds
        guard steps.count == scale.components(separatedBy:",").count,steps.last?.0 == 0,
              zip(steps,steps.dropFirst()).allSatisfy({$0.0 > $1.0 && $0.1 >= $1.1}),
              credits > 0, credits.isFinite,(0...100).contains(target),
              !weighted || abs(categories.map(\.weight).reduce(0,+)-100)<0.000001 else { return false }
        return categories.allSatisfy { group in
            let regular = group.marks.filter { !$0.bonus }
            return group.weight > 0 && group.weight <= 1000000 && group.drop >= 0 && group.drop < regular.count &&
                group.marks.allSatisfy { mark in
                    (0.000001...1e9).contains(mark.possible) && (0...1e9).contains(mark.earned ?? 0) &&
                    (!mark.bonus || mark.earned != nil) &&
                    (mark.replacement == nil || all.contains { $0.id == mark.replacement && !$0.bonus && $0.id != mark.id })
                }
        }
    }
    func points(_ grade:Double) -> Double? { thresholds.first { grade >= $0.0 }?.1 }
    func grade(_ remaining:Double? = nil) -> Double? {
        guard valid else { return nil }
        func raw(_ m:Mark) -> Double? { m.earned ?? remaining.map { m.possible * $0 / 100 } }
        var numerator = 0.0, denominator = 0.0
        for g in categories {
            var scores:[(Double,Double)] = []
            var extra = 0.0
            for m in g.marks {
                guard var value = raw(m) else { continue }
                if m.bonus { extra += value; continue }
                if let other = all.first(where:{$0.id == m.replacement}), let r = raw(other) {
                    value = max(value,r/other.possible*m.possible)
                }
                scores.append((value,m.possible))
            }
            let kept = scores.sorted { $0.0/$0.1 < $1.0/$1.1 }.dropFirst(g.drop)
            let total = kept.reduce(0) { $0+$1.1 }
            if weighted && total == 0 { continue }
            let got = kept.reduce(extra) { $0+$1.0 }
            numerator += weighted ? got/total*g.weight : got
            denominator += weighted ? g.weight : total
        }
        return denominator > 0 ? 100*numerator/denominator : nil
    }
    func required() -> Double? {
        // Unequal drops can create jumps. Between the fixed percentages the score
        // is affine. Check ties separately, then search each open interval.
        if categories.contains(where:{$0.drop > 0 && Set($0.marks.map(\.possible)).count > 1}) {
            guard valid else { return nil }
            var cuts:Set<Int> = [0,10000]
            for m in all {
                if let value = m.earned {
                    let ratio = min(10000,value/m.possible*10000)
                    cuts.insert(Int(floor(ratio))); cuts.insert(Int(ceil(ratio)))
                }
            }
            var lower = 0
            for upper in cuts.sorted() {
                if lower < upper, (grade(Double(upper-1)/100) ?? 0) >= target {
                    var lo = lower, hi = upper-1
                    while lo < hi {
                        let mid = (lo+hi)/2
                        if (grade(Double(mid)/100) ?? 0) >= target { hi = mid } else { lo = mid+1 }
                    }
                    return Double(lo)/100
                }
                if (grade(Double(upper)/100) ?? 0) >= target { return Double(upper)/100 }
                lower = upper+1
            }
            return nil
        }
        guard let best = grade(100),best+1e-9 >= target else { return nil }
        if (grade(0) ?? 0) >= target { return 0 }
        var lo = 0.0, hi = 100.0
        for _ in 0..<48 {
            let mid = (lo+hi)/2
            if (grade(mid) ?? 0) < target { lo = mid } else { hi = mid }
        }
        return hi
    }
}
extension Library {
    func gpa(_ scenario:Double?,semester:String? = nil) -> Double? {
        let group = courses.filter { semester == nil || $0.semester == semester }
        var sum = 0.0, credits = 0.0
        for c in group {
            guard let p = c.policy,let grade = p.grade(scenario),let pts = p.points(grade) else { return nil }
            sum += pts*p.credits; credits += p.credits
        }
        return credits > 0 ? sum/credits : nil
    }
}
extension Double {
    var decimal:String { formatted(.number.precision(.fractionLength(0...2))) }
}
struct GradeSample:Identifiable,Codable {
    var id = UUID()
    var date = Date()
    let course:UUID
    let grade:Double
}
