import SwiftUI
import Charts

struct Investigation:Identifiable {
    var id:String { name }
    let name:String, note:String
    let f:(Double,Double,Double)->Double
    init(_ name:String,_ note:String,_ f:@escaping(Double,Double,Double)->Double) { self.name = name; self.note = note; self.f = f }
    static func menu(_ subject:Simulation) -> [Self] {
        switch subject {
        case .physics: return [
            Self("Motion","Position in meters. Initial velocity a, constant acceleration b, initial position zero."){x,a,b in a*x+b*x*x/2},
            Self("Net force","F = ma. Mass a kg, acceleration x m/s². Opposing force b N."){x,a,b in a*x-b},
            Self("Energy","Kinetic energy in joules plus constant potential b J. Mass a kg, speed x m/s."){x,a,b in a*x*x/2+b},
            Self("Momentum","Signed total momentum of two equal masses a kg at velocities x and −b m/s."){x,a,b in a*(x-b)},
            Self("Oscillation","Undamped spring displacement. Amplitude a m, angular frequency b rad/s, time x s."){x,a,b in a*cos(b*x)},
            Self("Wave","Snapshot at time zero. Amplitude a, wavelength b m, position x m."){x,a,b in a*sin(2*Double.pi*x/b)},
            Self("Electricity","Current in amperes from voltage x V through series resistances a and b ohms."){x,a,b in x/(a+b)},
            Self("Magnetic force","Magnitude in newtons for a charge a C moving at x m/s perpendicular to b tesla."){x,a,b in a*b*x}
        ]
        case .calculus: return [
            Self("Limit","sin(ax)/(bx) with the removable discontinuity filled by its limit a/b at zero."){x,a,b in x==0 ? a/b : sin(a*x)/(b*x)},
            Self("Optimization","Concave function b−(x−a)². Maximum b at x = a."){x,a,b in b-(x-a)*(x-a)},
            Self("Related rates","dA/dt of a circle with initial radius a and constant radial speed b at time x."){x,a,b in 2*Double.pi*(a+b*x)*b},
            Self("Antiderivative","Integral of ax² with constant b. Differentiate the result to recover the integrand."){x,a,b in a*x*x*x/3+b},
            Self("Accumulation","Integral from 0 to x of a cos(bt). The slope of this curve equals the integrand at x."){x,a,b in a*sin(b*x)/b}
        ]
        case .chem: return [
            Self("Stoichiometry","Maximum product from a A + b B → P. x mol A and 1 mol B, complete reaction. Coefficients rounded to positive integers."){x,a,b in min(x/max(1,a.rounded()),1/max(1,b.rounded()))},
            Self("Equilibrium","Ideal A ⇌ B with equilibrium ratio a and total concentration x+b. Plotted B concentration."){x,a,b in (x+b)*a/(1+a)},
            Self("Acid–base","Ideal buffer pH with pKa a and log₁₀(base/acid) = (x−5)/b. Approximation loses validity at extreme ratios."){x,a,b in a+(x-5)/b},
            Self("Thermodynamics","ΔG in kJ/mol at T = 100x kelvin, ΔH = a kJ/mol and ΔS = b J/(mol K), assumed constant."){x,a,b in a-x*b/10},
            Self("Second-order decay","Single species with initial concentration a, rate constant b and time x in consistent units."){x,a,b in a/(1+a*b*x)}
        ]
        case .bio: return [
            Self("Signaling","Abstract receptor occupancy x/(b+x) scaled by response a. No cooperativity."){x,a,b in a*x/(b+x)},
            Self("Regulation","Idealized repression curve with maximum a and dimensionless half-response b. Fixed Hill exponent 2."){x,a,b in a/(1+pow(x/b,2))},
            Self("Protein states","Two-state equilibrium folded fraction with dimensionless energy difference (x−a)/b. No molecular structure prediction."){x,a,b in 1/(1+exp((x-a)/b))},
            Self("Pathway flux","Steady flux through two linear stages with resistances a and b, driving difference x. Abstract linear approximation."){x,a,b in x/(a+b)},
            Self("Cell cycle","Normalized DNA content of a single ideal cell. G1 duration a and S duration b. Ends before division."){x,a,b in 1+min(1,max(0,(x-a)/b))}
        ]
        case .neuro: return [
            Self("Channel gating","Illustrative open probability vs dimensionless input x with midpoint a and slope scale b."){x,a,b in 1/(1+exp((a-x)/b))},
            Self("Synaptic current","Alpha pulse peaks at time b with amplitude a. Single idealized input."){x,a,b in a*(x/b)*exp(1-x/b)},
            Self("Threshold firing","Passive integrate-and-fire voltage with drive a, time constant b and unit threshold. Instant reset, no refractory period."){x,a,b in
                let t = a>1 ? x.truncatingRemainder(dividingBy:-b*log(1-1/a)) : x
                return a*(1-exp(-t/b))
            },
            Self("Circuit inhibition","Rectified output from input x with excitatory gain a and constant inhibition b. No recurrent feedback."){x,a,b in max(0,a*x-b)},
            Self("Sensory tuning","Gaussian response to stimulus x. Preferred stimulus a, tuning width b."){x,a,b in exp(-0.5*pow((x-a)/b,2))},
            Self("Plasticity","Illustrative timing-dependent change. Relative spike time x−5, symmetric time constant b, amplitude a. No prediction of personal learning."){x,a,b in x == 5 ? 0 : (x>5 ? 1 : -1)*a*exp(-abs(x-5)/b)}
        ]
        case .stats: return [
            Self("Sampling error","Standard error of the mean for independent samples. SD a, sample size 1 + floor(bx)."){x,a,b in a/sqrt(1+floor(b*x))},
            Self("Confidence interval","95% normal interval half-width for known SD a. Sample size 1 + floor(bx)."){x,a,b in 1.96*a/sqrt(1+floor(b*x))},
            Self("Hypothesis test","Two-sided z-test p-value. Observed mean x, null mean a and known standard error b."){x,a,b in erfc(abs(x-a)/(b*sqrt(2)))},
            Self("Confounding","Illustrative unadjusted mean outcome vs x. True direct effect a per unit. Omitted factor has conditional mean x and effect b. Association alone cannot identify a."){x,a,b in (a+b)*x}
        ]
        }
    }
}
struct Investigations:View {
    let subject:Simulation
    @State var selected = 0
    @State var a = 2.0
    @State var b = 1.0
    @State var x = 1.0
    var body:some View {
        let options = Investigation.menu(subject)
        let active = options[min(selected,options.count-1)]
        OceanGlassCard {
            Picker("Explore",selection:$selected) {
                ForEach(options.indices,id:\.self){ Text(options[$0].name).tag($0) }
            }
            Text(active.note).foregroundStyle(Color.sea)
            Plot(lower:0,upper:10,f:{active.f($0,a,b)},tangent:nil)
            Slider(value:$a,in:0.1...10,step:0.1) { Text("a · "+a.decimal) }
            Slider(value:$b,in:0.1...5,step:0.1) { Text("b · "+b.decimal) }
            Slider(value:$x,in:0...10,step:0.01) { Text("x · "+x.decimal) }
            Text("Output · \(active.f(x,a,b),specifier:"%.6g")").font(.title2)
        }
        if subject == .stats { RegressionLab() }
        if subject == .calculus { Sums() }
        if subject == .chem { GeometryLab() }
    }
}
struct Sums:View {
    @State var n = 10
    @State var fraction = 0.5
    var body:some View {
        OceanGlassCard {
            Text("Riemann sums · x² on [0, 1]").font(.headline)
            let h = 1/Double(n)
            let values = (0..<n).map{pow((Double($0)+fraction)*h,2)}
            Chart(values.indices,id:\.self) { i in
                RectangleMark(xStart:.value("Left",Double(i)*h),xEnd:.value("Right",Double(i+1)*h),yStart:.value("Zero",0),yEnd:.value("Height",values[i])).foregroundStyle(Color.tide.opacity(0.5))
            }.frame(height:160)
            Stepper("Partitions · \(n)",value:$n,in:1...100)
            Picker("Sample",selection:$fraction) { Text("Left").tag(0.0); Text("Middle").tag(0.5); Text("Right").tag(1.0) }
            Text("Approximation \(values.reduce(0,+)*h,specifier:"%.6f") · Exact 1/3")
        }
    }
}
struct RegressionLab:View {
    @State var data = ""
    struct Point:Identifiable { var id = UUID(); let x:Double,y:Double }
    static func fit(_ p:[Point]) -> (Double,Double)? {
        guard p.count>=2 else { return nil }
        let x = p.map(\.x).reduce(0,+)/Double(p.count),y = p.map(\.y).reduce(0,+)/Double(p.count)
        var xx = 0.0,xy = 0.0
        for i in p { xx += pow(i.x-x,2); xy += (i.x-x)*(i.y-y) }
        guard xx>0,(xy/xx).isFinite,(y-x*xy/xx).isFinite else { return nil }
        return (xy/xx,y-x*xy/xx)
    }
    var body:some View {
        let rows = data.split(separator:"\n")
        let points = rows.compactMap{ row -> Point? in
            let cols = row.components(separatedBy:",").map{$0.trimmingCharacters(in:.whitespaces)}
            guard cols.count==2,let x=Double(cols[0]),let y=Double(cols[1]),abs(x)<1e12,abs(y)<1e12 else { return nil }
            return Point(x:x,y:y)
        }.sorted{$0.x<$1.x}
        OceanGlassCard {
            Text("Least squares regression").font(.headline)
            TextField("One x,y pair per line",text:$data,axis:.vertical).lineLimit(3...7)
            if points.count==rows.count,let (m,c) = Self.fit(points) {
                Chart(points) { p in
                    PointMark(x:.value("x",p.x),y:.value("y",p.y)).foregroundStyle(Color.bio)
                    LineMark(x:.value("x",p.x),y:.value("Fitted",m*p.x+c)).foregroundStyle(Color.tide)
                    RuleMark(x:.value("x",p.x),yStart:.value("Observed",p.y),yEnd:.value("Fitted",m*p.x+c)).foregroundStyle(Color.rose)
                }.frame(height:210)
                Text("Slope \(m.decimal) · intercept \(c.decimal) · pink segments show residuals.")
            } else { Text("Enter at least two valid rows with distinct x values.") }
        }
    }
}
struct GeometryLab:View {
    @State var angle = 0.0
    @State var mirror = false
    @State var number = 4
    var body:some View {
        OceanGlassCard {
            Text("Molecular geometry").font(.headline)
            Picker("Bond count",selection:$number) { Text("Linear").tag(2); Text("Trigonal planar").tag(3); Text("Tetrahedral").tag(4) }
            Canvas { ctx,size in
                let center = CGPoint(x:size.width/2,y:size.height/2)
                var points:[(CGPoint,Double,Int)] = []
                for i in 0..<number {
                    let phase = 2*Double.pi*Double(i)/Double(number == 4 ? 3 : number)
                    let y = number == 4 ? (i == 3 ? -1.0 : 1/3.0) : sin(phase)
                    let scale = number == 4 ? (i == 3 ? 0.0 : sqrt(8.0/9)) : 1
                    let x = scale*cos(phase)*(mirror ? -1 : 1),z = number == 4 ? scale*sin(phase) : 0
                    let u = x*cos(angle)+z*sin(angle),v = z*cos(angle)-x*sin(angle)
                    points.append((CGPoint(x:center.x+95*u,y:center.y+95*y),v,i))
                }
                for (p,z,i) in points.sorted(by:{$0.1<$1.1}) {
                    var line = Path(); line.move(to:center); line.addLine(to:p)
                    ctx.stroke(line,with:.color(.sea),style:StrokeStyle(lineWidth:3+z,dash:z < -0.01 ? [4,4] : []))
                    ctx.fill(Path(ellipseIn:CGRect(x:p.x-15,y:p.y-15,width:30,height:30)),with:.color(accents[i]))
                    ctx.draw(Text(String(i+1)).foregroundColor(.midnight),at:p)
                }
                ctx.fill(Path(ellipseIn:CGRect(x:center.x-18,y:center.y-18,width:36,height:36)),with:.color(.pearl))
            }.frame(height:250).accessibilityLabel("Ideal molecular geometry with \(number) distinct ligands")
            Slider(value:$angle,in:0...(2*Double.pi)) { Text("Rotate") }
            Toggle("Reflect labeled ligands",isOn:$mirror)
            Text("Idealized bond angles · "+(number==4 ? "109.47°" : number==3 ? "120°" : "180°")+". Dashed bonds extend behind the center. Compare mirror images with four distinct groups.")
        }
    }
}
