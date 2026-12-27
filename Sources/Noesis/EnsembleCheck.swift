import SwiftUI
import simd

// A closed exercise on the 38 determinations of the same structure.
enum EnsembleCheck {
    static let distances:[[Double]] = TrpCage.models.map { sites in
        var row:[Double] = []
        for i in sites.indices {
            for j in (i+1)..<sites.count { row.append(simd_distance(sites[i],sites[j])) }
        }
        return row
    }
    static let errors:[[Double]] = distances.map { row in
        distances.map { other in
            var sum = 0.0
            for i in row.indices {
                let delta = row[i] - other[i]
                sum += delta*delta
            }
            return sqrt(sum/Double(row.count))
        }
    }
    struct Trial {
        let held:Int
        let choice:Int
        let baseline:Double
        var error:Double { errors[held][choice] }
    }
    static func representative(_ candidates:[Int],matrix:[[Double]])->Int {
        var best = candidates[0], minimum = Double.infinity
        for i in candidates {
            let sum = candidates.reduce(0.0){ $0+matrix[i][$1] }
            if sum < minimum { best = i; minimum = sum }
        }
        return best
    }
    static let trials:[Trial] = distances.indices.map { held in
        let remaining = distances.indices.filter{$0 != held}
        let choice = representative(remaining,matrix:errors)
        let baseline = remaining.reduce(0.0){$0+errors[held][$1]}/Double(remaining.count)
        return Trial(held:held,choice:choice,baseline:baseline)
    }
}

struct EnsembleView:View {
    @State private var number = 1
    @State private var reveal = false
    var body:some View {
        let trials = EnsembleCheck.trials
        let round = trials[number-1]
        VStack(alignment:.leading,spacing:10) {
            Text("Can the other 37 models stand in for a hidden one?").font(.headline)
            Text("This exercise uses 38 NMR models of the same Trp-cage structure. Hide one model. NOESIS selects the remaining model with the smallest average distance error to its peers. The hidden model has no vote.").fixedSize(horizontal:false,vertical:true)
            HStack {
                Stepper("Hidden model \(number)",value:$number,in:1...trials.count).onChange(of:number){ reveal = false }
                Spacer()
                Text("Selected model \(round.choice+1)").foregroundStyle(Color.bio)
                Button(reveal ? "Hide comparison":"Reveal comparison") { reveal.toggle() }
            }
            if reveal {
                Text("Distance error · selected \(round.error.labNumber) Å   /   random choice on average \(round.baseline.labNumber) Å").bold()
                let wins = trials.filter{$0.error<$0.baseline}.count
                Text("Across all 38 rounds, the selected model beats the random average in \(wins) rounds. Shorter bars mean smaller errors.")
                Canvas { context,size in
                    let width = size.width/Double(trials.count)
                    let limit = trials.map{max($0.error,$0.baseline)}.max() ?? 1
                    for t in trials {
                        let x = Double(t.held)*width
                        if t.held==round.held {
                            context.fill(Path(CGRect(x:x,y:0,width:width,height:size.height)),with:.color(Color.pearl.opacity(0.2)))
                        }
                        for k in 0..<2 {
                            let h = (k==0 ? t.error:t.baseline)/limit*Double(size.height)
                            let rect = CGRect(x:x+Double(k)*width/2,y:Double(size.height)-h,width:width*0.38,height:h)
                            context.fill(Path(rect),with:.color(k==0 ? Color.bio:Color.lilac))
                        }
                    }
                }.frame(height:88).accessibilityLabel("Distance errors for 38 hidden models")
                HStack {
                    Text("Selected").foregroundStyle(Color.bio)
                    Text("Random average").foregroundStyle(Color.lilac)
                    Spacer()
                    Text("Hidden model 1 → 38")
                }.font(.caption)
                FoldViewer(reference:Folding(model:number),points:TrpCage.models[round.choice],comparison:true).id(number)
            }
            Text("Error is the root mean square difference across 190 pair distances. The models share experimental data. This tests variation within one ensemble and cannot predict an unfamiliar protein from sequence.").font(.caption).fixedSize(horizontal:false,vertical:true)
        }.padding(.vertical,10)
    }
}
