import SwiftUI

struct Calibration:Codable {
    var scale = ""
    var discrimination = 1.0
    var difficulty = 0.0
    var usable:Bool {
        scale.filled && (0.05...5).contains(discrimination) && (-6...6).contains(difficulty)
    }
    func probability(_ theta:Double) -> Double { 1/(1+exp(-discrimination*(theta-difficulty))) }
    func information(_ theta:Double) -> Double {
        let p = probability(theta)
        return discrimination*discrimination*p*(1-p)
    }
}
struct Trace2PL {
    let theta:Double, error:Double
    let count:Int
    static func fit(_ answers:[Answer],scale:String) -> Self? {
        var seen = Set<String>()
        let data = answers.compactMap { response -> (Calibration,Bool)? in
            guard response.keyed,let item = response.item.calibration,item.usable,item.scale == scale,
                  seen.insert(response.item.normalized).inserted else { return nil }
            return (item,response.correct)
        }
        guard data.count>=20,data.contains(where:{$0.1}),data.contains(where:{!$0.1}) else { return nil }
        func slope(_ theta:Double) -> Double {
            data.reduce(0){$0+$1.0.discrimination*(($1.1 ? 1.0:0.0)-$1.0.probability(theta))}
        }
        guard let theta = MathLab.root(slope,-6,6) else { return nil }
        let info = data.reduce(0){$0+$1.0.information(theta)}
        guard info>=2 else { return nil }
        return Self(theta:theta,error:1/sqrt(info),count:data.count)
    }
}
struct CalibrationFields:View {
    @Binding var item:Item
    var body:some View {
        DisclosureGroup("External calibration · optional") {
            Text("Use only published or institution-supplied 2PL parameters with D = 1. Use one unique scale ID per calibrated domain. Leave disabled for your own questions.")
            Toggle("I have externally calibrated parameters",isOn:Binding(get:{item.calibration != nil},set:{item.calibration = $0 ? Calibration() : nil}))
            if let params = Binding($item.calibration) {
                TextField("Scale ID and source",text:params.scale)
                HStack {
                    Text("Discrimination"); TextField("a",value:params.discrimination,format:.number)
                    Text("Difficulty"); TextField("b",value:params.difficulty,format:.number)
                }
                if !params.wrappedValue.usable { Text("Enter a scale, a from 0.05 to 5 and b from −6 to 6.") }
            }
        }
    }
}
struct CalibrationReport:View {
    let answers:[Answer]
    var body:some View {
        let scales = Set(answers.compactMap{$0.item.calibration?.scale})
        if !scales.isEmpty {
            DisclosureGroup("Experimental 2PL estimates") {
                ForEach(scales.sorted(),id:\.self) { key in
                    if let fit = Trace2PL.fit(answers,scale:key) {
                        Text("\(key) · θ \(fit.theta.decimal) · approximate SE \(fit.error.decimal) · n=\(fit.count)")
                    } else { Text(key+" · Need ≥20 distinct keyed items, mixed outcomes and sufficient information.") }
                }
                Text("Assumes a single stable skill and independent items. Source parameters are user supplied. This scale cannot predict grades or measure intelligence.")
            }
        }
    }
}
extension Library {
    func adaptivePool(_ items:[Item],target:Double = 0.7) -> [Item] {
        let previous = (results ?? []).sorted{$0.date<$1.date}.flatMap(\.answers).filter(\.keyed)
        let byTopic = Dictionary(grouping:previous,by:{$0.item.topic})
        let scales = Set(items.compactMap{$0.calibration?.scale})
        var fits:[String:Trace2PL] = [:]
        for scale in scales { fits[scale] = Trace2PL.fit(previous,scale:scale) }
        let ordered = items.shuffled().map { item -> (Item,Double) in
            let prior = Array((byTopic[item.topic] ?? []).suffix(5))
            let rate = Evidence.rate(prior.map(\.correct)) ?? 0.65
            let baseline = prior.isEmpty ? 0.7 : (rate*Double(prior.count)+1.4)/Double(prior.count+2)
            let offset = item.level == "Foundational" ? 0.18 : item.level == "Advanced" ? -0.18 : 0
            let sample = (byTopic[item.topic] ?? []).filter{$0.item.level == item.level}.suffix(12)
            let expected = (Double(sample.filter(\.correct).count)+4*min(0.98,baseline+offset))/Double(sample.count+4)
            var score = 1-rate
            if let p = item.calibration,let estimate = fits[p.scale] {
                score += 1-abs(p.probability(estimate.theta)-target)+0.15*min(1,p.information(estimate.theta))
            } else { score += 1-abs(expected-target) }
            return (item,score)
        }.sorted{$0.1>$1.1}.map{$0.0}
        var rounds = [[Item]](),counts = [UUID:Int]()
        for item in ordered {
            let n = counts[item.topic,default:0]
            if n == rounds.count { rounds.append([]) }
            rounds[n].append(item)
            counts[item.topic] = n+1
        }
        return rounds.flatMap{$0}
    }
}
