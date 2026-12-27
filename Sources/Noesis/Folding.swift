import Foundation
import simd

// Reference-based Cα elastic network with overdamped Langevin dynamics in reduced units.
struct Folding {
    typealias V = SIMD3<Double>
    struct Pair {
        let i:Int, j:Int
        let length:Double
        var contact:Bool { j-i>=4 && length<=8 }
    }
    let native:[V]
    let pairs:[Pair]
    let contacts:[Pair]
    init(model:Int) {
        let target = TrpCage.models[model-1]
        native = target
        var list:[Pair] = []
        for i in target.indices {
            for j in (i+1)..<target.count {
                list.append(Pair(i:i,j:j,length:simd_distance(target[i],target[j])))
            }
        }
        pairs = list
        contacts = list.filter(\.contact)
    }
    static func radius(_ points:[V])->Double {
        let n = Double(points.count), center = points.reduce(.zero,+)/n
        return sqrt(points.reduce(0){$0+simd_distance_squared($1,center)}/n)
    }
    func evaluate(_ q:[V],strength:Double,force:inout [V])->Double {
        var energy = 0.0
        for i in force.indices { force[i] = .zero }
        for pair in pairs {
            let i = pair.i, j = pair.j
            let d = q[j]-q[i], r = max(1e-10,simd_length(d))
            let delta = r-pair.length
            var slope = 0.0
            if j-i<=3 {
                let k:Double = j-i == 1 ? 32 : (j-i == 2 ? 5:1.5)
                energy += 0.5*k*delta*delta
                slope = k*delta
            } else {
                if pair.contact {
                    // Smooth restraints with diminishing force at large distances.
                    let scale = 1+delta*delta/25
                    energy += 12.5*strength*log(scale)
                    slope = strength*delta/scale
                }
                if r<3.5 {
                    energy += 6*(r-3.5)*(r-3.5)
                    slope += 12*(r-3.5)
                }
            }
            let f = d*(slope/r)
            force[i] += f; force[j] -= f
        }
        return energy
    }
    func metrics(_ q:[V])->[Double] {
        var squared = 0.0, formed = 0
        for pair in pairs {
            let r = simd_distance(q[pair.i],q[pair.j])
            let error = r-pair.length
            squared += error*error
            if pair.contact && abs(error)<=1.5 { formed += 1 }
        }
        return [Double(formed)/Double(contacts.count),Self.radius(q),sqrt(squared/Double(pairs.count)),simd_distance(q.first!,q.last!)]
    }
    func simulate(_ p:[Double])->LabTrace {
        var rng = Repeatable(p[4])
        let dt = 0.008, steps = 6000
        var q = native
        if p[5] == 0 {
            // Extended zig-zag with small random offsets to break planar symmetry.
            q = native.indices.map { i in
                V(3.1*Double(i),i%2 == 0 ? 0:2.2,0.25*rng.normal())
            }
        }
        var force = Array(repeating:V.zero,count:q.count)
        var frames:[Sample] = []
        for t in 0...steps {
            if t%100 == 0 && Task.isCancelled { return LabTrace(samples:[],summary:"Cancelled") }
            let heat = t<steps/3 ? p[1] : p[2]
            let energy = evaluate(q,strength:p[3],force:&force)
            if t%20 == 0 {
                let data = metrics(q)+[energy,heat]
                frames.append(Sample(Double(t)*dt,data,backbone:q))
            }
            if t == steps { break }
            let sigma = sqrt(2*dt*heat)
            for i in q.indices {
                let noise = V(rng.normal(),rng.normal(),rng.normal())*sigma
                q[i] += force[i]*dt+noise
            }
        }
        let first = frames[0].values,last = frames.last!.values
        let summary = "1L2Y · model "+String(Int(p[0]))+" · "+String(contacts.count)+" reference contacts. Contact fraction "+first[0].labNumber+" → "+last[0].labNumber+". Final distance RMS error "+last[2].labNumber+" Å. The energy includes reference restraints."
        return LabTrace(samples:frames,summary:summary)
    }
}
