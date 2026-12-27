import Foundation

enum AxonPair {
    // Voltages are absolute in mV. Current is outward positive.
    static func vtrap(_ x:Double) -> Double { abs(x)<1e-7 ? 10+x/2 : -x/expm1(-x/10) }
    static func rates(_ v:Double) -> (SIMD4<Double>,SIMD4<Double>) {
        let a = SIMD4(0,0.1*vtrap(v+40),0.07*exp(-(v+65)/20),0.01*vtrap(v+55))
        let b = SIMD4(0,4*exp(-(v+65)/18),1/(1+exp(-(v+35)/10)),0.125*exp(-(v+65)/80))
        return (a,b)
    }
    static func currents(_ y:SIMD4<Double>,_ sodium:Double) -> (Double,Double) {
        let na = 120*sodium*y.y*y.y*y.y*y.z*(y.x-50)
        let k = 36*y.w*y.w*y.w*y.w*(y.x+77)
        return (na,k)
    }
    static func derivative(_ y:SIMD4<Double>,_ input:Double,_ sodium:Double) -> SIMD4<Double> {
        let (a,b) = rates(y.x)
        var d = a-(a+b)*y
        let (na,k) = currents(y,sodium)
        d.x = input-na-k-0.3*(y.x+54.4)
        return d
    }
    static func simulate(_ p:[Double]) -> LabTrace {
        let (a,b) = rates(-65)
        var u = SIMD4(-65,a.y/(a.y+b.y),a.z/(a.z+b.z),a.w/(a.w+b.w))
        var v = u,gate = 0.0, first = 0,second = 0, samples:[Sample] = []
        let scale = p[2]/100
        for i in 0...4500 {
            let t = Double(i)/100
            if i%9 == 0 {
                let (na,k) = currents(u,scale)
                samples.append(Sample(t,[u.x,v.x,u.y,u.z,u.w,gate,na,k]))
            }
            if i == 4500 { break }
            let injection = t>=5 && t<5+p[1] ? p[0] : 0
            let next = step4(t,u,0.01){_,y in derivative(y,injection,scale)}
            // Midpoint drive, exact gate evolution for the frozen presynaptic voltage.
            let opening = 2/(1+exp(-((u.x+next.x)/2+15)/3))
            let equilibrium = opening/(opening+0.2)
            let decay = exp(-0.005*(opening+0.2))
            let midpoint = equilibrium+(gate-equilibrium)*decay
            let post = step4(t,v,0.01) { _,y in derivative(y,-p[3]*midpoint*y.x,1) }
            gate = equilibrium+(midpoint-equilibrium)*decay
            if u.x<0 && next.x>=0 { first += 1 }
            if v.x<0 && post.x>=0 { second += 1 }
            u = next; v = post
        }
        return LabTrace(samples:samples,summary:"Upward 0 mV crossings · A \(first) · B \(second). Change the coupling to test signal transmission.")
    }
}
struct Repeatable {
    private var state:UInt64
    init(_ seed:Double) { state = UInt64(seed) }
    mutating func next() -> Double {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return (Double(state >> 12)+0.5)/4503599627370496
    }
    mutating func normal() -> Double {
        let u = next(),v = next()
        return sqrt(-2*log(u))*cos(2*Double.pi*v)
    }
}
enum Ensemble {
    typealias Vector = SIMD2<Double>
    static func pair(_ r:Double) -> (energy:Double,force:Double) {
        let inverse = 1/r
        let q = pow(inverse,6)
        return (4*q*(q-1),24*inverse*q*(2*q-1))
    }
    static func forces(_ points:[Vector],_ width:Double) -> ([Vector],Double) {
        var forces = Array(repeating:Vector.zero,count:points.count), energy = 0.0
        let rc = 2.5,cut = pair(rc)
        for i in points.indices {
            for j in (i+1)..<points.count {
                var delta = points[i]-points[j]
                delta.x -= width*(delta.x/width).rounded()
                delta.y -= width*(delta.y/width).rounded()
                let r2 = (delta*delta).sum()
                guard r2<rc*rc else { continue }
                let r = sqrt(r2), value = pair(r)
                energy += value.energy-cut.energy+(r-rc)*cut.force
                let f = delta*((value.force-cut.force)/r)
                forces[i] += f; forces[j] -= f
            }
        }
        return (forces,energy)
    }
    static func simulate(_ p:[Double]) -> LabTrace {
        var random = Repeatable(p[2])
        let width = p[1],dt = 0.002
        var q:[Vector] = [], v:[Vector] = [], output:[Sample] = []
        for i in 0..<16 {
            q.append(Vector(Double(i%4)+0.5,Double(i/4)+0.5)*(width/4))
            v.append(Vector(random.normal(),random.normal()))
        }
        let mean = v.reduce(.zero,+)/16.0
        v = v.map{$0-mean}
        func kinetic(_ v:[Vector]) -> Double { v.reduce(0.0){$0+($1*$1).sum()/2} }
        let scale = sqrt(15*p[0]/kinetic(v))
        v = v.map{$0*scale}
        var (force,energy) = forces(q,width)
        let start = kinetic(v)+energy
        for i in 0...4000 {
            if i%10 == 0 {
                let k = kinetic(v)
                output.append(Sample(Double(i)*dt,[k/15,k,energy,k+energy,k+energy-start],q.map{$0/width}))
            }
            if i == 4000 { break }
            for j in q.indices {
                v[j] += force[j]*(dt/2)
                q[j] += v[j]*dt
                q[j].x -= width*floor(q[j].x/width)
                q[j].y -= width*floor(q[j].y/width)
            }
            (force,energy) = forces(q,width)
            for j in v.indices { v[j] += force[j]*(dt/2) }
        }
        let drift = output.map{abs($0.values[4])}.max()!
        return LabTrace(samples:output,summary:String(format:"Peak absolute energy drift %.4g reduced units · zero initial net momentum.",drift))
    }
}
enum CausalTrial {
    static func simulate(_ p:[Double]) -> LabTrace {
        var rng = Repeatable(p[4]),output:[Sample] = []
        for i in 1...200 {
            var n = [0,0,0,0],sum = [0.0,0,0,0], nr = [0,0],sr = [0.0,0.0]
            for _ in 0..<Int(p[3]) {
                let z = rng.next()<0.5 ? 0:1
                let exposed = rng.next() < 0.5+(z == 1 ? p[1] : -p[1]) ? 1:0
                let randomized = rng.next() < 0.5 ? 1:0
                let base = p[2]*Double(z)+rng.normal()
                n[z*2+exposed] += 1; sum[z*2+exposed] += base+p[0]*Double(exposed)
                nr[randomized] += 1; sr[randomized] += base+p[0]*Double(randomized)
            }
            guard !n.contains(0),!nr.contains(0) else { continue }
            let raw = (sum[1]+sum[3])/Double(n[1]+n[3])-(sum[0]+sum[2])/Double(n[0]+n[2])
            let means = zip(sum,n).map{$0/Double($1)}
            let adjusted = (means[1]-means[0]+means[3]-means[2])/2
            let randomized = sr[1]/Double(nr[1])-sr[0]/Double(nr[0])
            output.append(Sample(Double(i),[raw,adjusted,randomized,p[0]]))
        }
        func mean(_ index:Int) -> Double { output.reduce(0){$0+$1.values[index]}/Double(max(1,output.count)) }
        let summary = "\(output.count) eligible replicas · average crude \(mean(0).decimal), adjusted \(mean(1).decimal), randomized \(mean(2).decimal). True effect \(p[0].decimal)."
        return LabTrace(samples:output,summary:summary)
    }
}
