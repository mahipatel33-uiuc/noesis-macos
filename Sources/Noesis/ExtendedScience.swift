import Foundation

extension Experiment {
    static func inversion(_ p:[Double]) -> LabTrace {
        let frames = (0...200).map { i -> Sample in
            let s = Double(i)/200
            // Two smooth halves meet at the specified barrier with zero slope.
            let u = i <= 100 ? 2*s : 2*(1-s)
            let base = i <= 100 ? 0 : p[1]
            let energy = base+(p[0]-base)*u*u*(3-2*u)
            let tilt = asin((1-2*s)/3)*180/Double.pi
            let rotation = p[2]*Double.pi/180
            let groups = (0...2).map { j -> SIMD2<Double> in
                let phi = rotation+Double(j)*2*Double.pi/3
                return SIMD2((2*s-1)/3,cos(phi)*sqrt(1-pow((2*s-1)/3,2)))
            }
            return Sample(s,[energy,s,1-s,tilt],groups)
        }
        return LabTrace(samples:frames,summary:"Forward barrier "+p[0].labNumber+" kJ/mol · reverse barrier "+(p[0]-p[1]).labNumber+" kJ/mol. The three spectator groups pass through a plane at 0.5.")
    }
    static func orbit(_ p:[Double]) -> LabTrace {
        let omega = p[0]*p[1],speed = p[2]
        func position(_ t:Double) -> SIMD2<Double> {
            if omega == 0 { return SIMD2(speed*t,0) }
            return SIMD2(speed*sin(omega*t)/omega,speed*(cos(omega*t)-1)/omega)
        }
        let path = (0...400).map{position(Double($0)/40)}
        let frames = path.enumerated().map { i,q -> Sample in
            let t = Double(i)/40
            let vx = speed*cos(omega*t),vy = -speed*sin(omega*t)
            return Sample(t,[q.x,q.y,vx,vy,hypot(vx,vy),0.5*(vx*vx+vy*vy)],[q])
        }
        let detail = omega == 0 ? "Straight path · zero magnetic force." : "Radius "+(speed/abs(omega)).labNumber+" m · period "+(2*Double.pi/abs(omega)).labNumber+" s."
        return LabTrace(samples:frames,summary:detail+" Magnetic force does no work.")
    }
    static func synapse(_ p:[Double]) -> LabTrace {
        var pool = 1.0, response = 0.0, samples:[Sample] = []
        let gap = Int(p[0]), events = Int(p[3])
        for i in 0...(gap*(events-1)+Int(p[1]*3)) {
            if i>0 {
                pool = 1-(1-pool)*exp(-1/p[1])
                response *= exp(-1/15)
            }
            let spike = i%gap == 0 && i/gap<events
            let release = spike ? pool*p[2] : 0
            pool -= release
            response += release
            samples.append(Sample(Double(i),[response,pool,release,spike ? 1:0]))
        }
        let ratio = samples[gap].values[2]/p[2]
        return LabTrace(samples:samples,summary:"Second / first release "+ratio.labNumber+" · pool at end "+pool.labNumber+". Compare recovery at different pulse spacings.")
    }
    static func coverage(_ p:[Double]) -> LabTrace {
        var rng = Repeatable(p[3]), hits = 0, rejections = 0
        let se = p[1]/sqrt(p[2]), width = 1.959963984540054*se
        var samples:[Sample] = []
        for i in 1...500 {
            let mean = p[0]+se*rng.normal()
            let low = mean-width, high = mean+width
            let hit = low<=p[0] && p[0]<=high
            if hit { hits += 1 }
            if low>0 || high<0 { rejections += 1 }
            samples.append(Sample(Double(i),[mean,low,high,p[0],Double(hits)/Double(i),Double(rejections)/Double(i),erfc(abs(mean)/(se*sqrt(2)))]))
        }
        return LabTrace(samples:samples,summary:"Intervals covering μ · \(hits)/500. Two-sided tests rejecting μ = 0 · \(rejections)/500. Rejections estimate "+(p[0] == 0 ? "type I error." : "power."))
    }
    static func quadrature(_ p:[Double]) -> LabTrace {
        let k = p[0], b = p[1]
        func f(_ x:Double)->Double { cos(k*x) }
        let exact = sin(k*b)/k
        var frames:[Sample] = []
        for n in stride(from:2,through:Int(p[2]),by:2) {
            let h = b/Double(n)
            var trapezoid = 0.0, simpson = 0.0, midpoint = 0.0
            var vertices:[SIMD2<Double>] = []
            for j in 0...n {
                let x = Double(j)*h, y = f(x)
                vertices.append(SIMD2(Double(j)/Double(n),y))
                let edge = j == 0 || j == n
                trapezoid += edge ? y/2 : y
                simpson += edge ? y : (j%2 == 0 ? 2*y : 4*y)
                if j<n { midpoint += f(x+h/2) }
            }
            let t = trapezoid*h, m = midpoint*h, s = simpson*h/3
            frames.append(Sample(Double(n),[abs(t-exact),abs(m-exact),abs(s-exact),t,m,s,exact],vertices))
        }
        return LabTrace(samples:frames,summary:"Analytic integral sin(kb)/k = "+exact.labNumber+". Coarse grids can miss oscillations. Compare absolute errors as the grid is refined.")
    }
}

enum LatticeChain {
    struct Shape {
        let contacts:Int
        let spanSquared:Double
        let points:[SIMD2<Double>]
    }
    static func shapes(_ n:Int)->[Shape] {
        var chain:[SIMD2<Double>] = [.zero,SIMD2(1,0)]
        var result:[Shape] = []
        func visit(_ count:Int) {
            let end = chain.last!
            if chain.count == n {
                result.append(Shape(contacts:count,spanSquared:(end*end).sum(),points:chain))
                return
            }
            for step in [SIMD2<Double>(1,0),SIMD2(-1,0),SIMD2(0,1),SIMD2(0,-1)] {
                let next = end+step
                if chain.contains(next) { continue }
                let additional = chain.dropLast().filter{let d = next-$0; return (d*d).sum() == 1}.count
                chain.append(next)
                visit(count+additional)
                chain.removeLast()
            }
        }
        visit(0)
        return result
    }
    static func run(_ p:[Double]) -> LabTrace {
        let shapes = shapes(Int(p[0]))
        let groups = Dictionary(grouping:shapes,by:{$0.contacts})
        let bins = groups.keys.sorted().map { k in
            let members = groups[k]!
            return (Double(k),Double(members.count),members.reduce(0.0){$0+$1.spanSquared},members[0].points)
        }
        var samples:[Sample] = []
        for i in 0...180 {
            let t = 0.2+Double(i)*0.02
            var z = 0.0, mean = 0.0, span = 0.0, second = 0.0, peak = 0.0, points:[SIMD2<Double>] = []
            for (k,n,sum,example) in bins {
                let w = exp(k*p[1]/t)
                z += n*w; mean += k*n*w; second += k*k*n*w; span += sum*w
                if n*w>peak { peak = n*w; points = example }
            }
            mean /= z
            let heat = max(0,second/z-mean*mean)*pow(p[1]/t,2)
            samples.append(Sample(t,[mean,sqrt(span/z),-p[1]*mean,heat],points))
        }
        return LabTrace(samples:samples,summary:"\(shapes.count) walks with first bond fixed. The drawing shows one example from the most probable contact count. Curves average all walks.")
    }
}

extension Experiment {
    static func diproticTrace(_ p:[Double])->LabTrace {
        let k1 = pow(10,-p[0]),k2 = pow(10,-p[0]-p[1])
        let v1 = 25*p[2]/p[3]
        var samples:[Sample] = []
        for i in 0...500 {
            let volume = Double(i)*v1/200
            let total = 25*p[2]/(25+volume), na = volume*p[3]/(25+volume)
            func state(_ ph:Double)->(Double,Double,Double,Double) {
                let h = pow(10,-ph), denom = h*h+k1*h+k1*k2
                let a = total*h*h/denom, b = total*k1*h/denom, c = total*k1*k2/denom
                return (a,b,c,h+na-1e-14/h-b-2*c)
            }
            var low = -1.0,high = 15.0
            for _ in 0..<56 {
                let mid = (low+high)/2
                if state(mid).3>0 { low = mid } else { high = mid }
            }
            let ph = (low+high)/2
            let (a,b,c,_) = state(ph)
            samples.append(Sample(volume,[ph,1000*a,1000*b,1000*c,volume/v1]))
        }
        let first = samples[200], second = samples[400]
        return LabTrace(samples:samples,summary:"First equivalence · "+first.x.labNumber+" mL at pH "+first.values[0].labNumber+"  /  Second · "+second.x.labNumber+" mL at pH "+second.values[0].labNumber+". Closely spaced pKa values can merge the visible steps.")
    }

    static func reactionTrace(_ p:[Double])->LabTrace {
        // A + B ⇌ C → D. Reference rates use 298 K, concentrations in mM.
        let temperature = p[2]
        func adjust(_ energy:Double)->Double { exp(energy/0.008314462618*(1.0/298-1/temperature)) }
        let kf = p[3]*adjust(32),kr = p[4]*adjust(48),kp = p[5]*adjust(40)
        func flux(_ y:SIMD4<Double>)->Double { kf*y.x*y.y-kr*y.z }
        func rhs(_ t:Double,_ y:SIMD4<Double>)->SIMD4<Double> {
            let net = flux(y),product = kp*y.z
            return SIMD4(-net,-net,net-product,product)
        }
        var y = SIMD4(p[0],p[1],0.0,0.0)
        var samples:[Sample] = []
        for i in 0...10000 {
            let t = Double(i)*0.002
            if i%20 == 0 {
                let residual = max(abs(y.x+y.z+y.w-p[0]),abs(y.y+y.z+y.w-p[1]))
                samples.append(Sample(t,[y.x,y.y,y.z,y.w,flux(y),kp*y.z,residual]))
            }
            if i<10000 { y = step4(t,y,0.002,rhs) }
        }
        let peak = samples.max{$0.values[2]<$1.values[2]}!
        let rates = [kf,kr,kp].map(\.labNumber).joined(separator:" / ")
        return LabTrace(samples:samples,summary:"Adjusted rates kf / kr / kp · "+rates+". Peak sampled C · "+peak.values[2].labNumber+" mM at "+peak.x.labNumber+" s. D yield at 20 s · "+(100*y.w/min(p[0],p[1])).labNumber+"%.")
    }
}
