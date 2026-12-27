import Foundation

struct LabParameter {
    let name:String, range:ClosedRange<Double>, step:Double, initial:Double
    init(_ name:String,_ range:ClosedRange<Double>,_ step:Double,_ initial:Double) {
        self.name = name; self.range = range; self.step = step; self.initial = initial
    }
}
struct Sample:Identifiable {
    var id:Double { x }
    let x:Double, values:[Double], positions:[SIMD2<Double>]
    let backbone:[SIMD3<Double>]
    init(_ x:Double,_ values:[Double],_ positions:[SIMD2<Double>] = [],backbone:[SIMD3<Double>] = []) {
        self.backbone = backbone
        self.x = x; self.values = values; self.positions = positions
    }
}
struct LabTrace {
    let samples:[Sample]
    let summary:String
    var finite:Bool { !samples.isEmpty && samples.allSatisfy{ $0.x.isFinite && $0.backbone.allSatisfy{$0.x.isFinite && $0.y.isFinite && $0.z.isFinite} && $0.values.allSatisfy(\.isFinite) && $0.positions.allSatisfy{$0.x.isFinite && $0.y.isFinite} } }
}
enum Experiment:String,CaseIterable,Codable {
    case membrane = "Membrane & synapse", fluid = "Molecular dynamics", buffer = "Weak acid titration"
    case pendulum = "Nonlinear pendulum", binding = "Cooperative binding", causal = "Causal inference", solver = "Numerical methods"
    case substitution = "SN2 inversion", orbit = "Magnetic orbit", depression = "Synaptic depression"
    case intervals = "Interval coverage", quadrature = "Quadrature", chain = "Polymer ensemble"
    case network = "Reaction network", diprotic = "Diprotic titration"
    case circuit = "RC circuit", spring = "Damped spring"
    case folding = "Protein folding"
    static func menu(_ subject:Simulation) -> [Experiment] {
        switch subject {
        case .chem: [.buffer,.diprotic,.network,.fluid,.substitution]
        case .physics: [.pendulum,.fluid,.orbit,.circuit,.spring]
        case .bio: [.folding,.binding,.chain]
        case .neuro: [.membrane,.depression]
        case .stats: [.causal,.intervals]
        case .calculus: [.solver,.quadrature]
        }
    }
    var inputs:[LabParameter] {
        switch self {
        case .circuit: [.init("Resistance · kΩ",1...100,1,10),.init("Capacitance · µF",1...500,1,100),.init("Supply · V",1...12,0.5,5),.init("Switch off · τ",1...6,0.5,3)]
        case .spring: [.init("Mass · kg",0.5...5,0.25,1),.init("Stiffness · N/m",1...30,1,9),.init("Damping · Ns/m",0...12,0.25,1),.init("Initial offset · m",0.1...1,0.1,0.8)]
        case .substitution: [.init("Barrier · kJ/mol",30...110,5,65),.init("Reaction ΔG · kJ/mol",-25...25,5,-10),.init("View angle · °",0...360,5,15)]
        case .orbit: [.init("Charge / mass · C/kg",-2...2,0.1,1),.init("Field · T",0...3,0.1,1),.init("Initial speed · m/s",0.5...6,0.25,2)]
        case .depression: [.init("Pulse interval · ms",10...200,5,50),.init("Recovery time · ms",20...500,10,150),.init("Release fraction",0.05...1,0.05,0.4),.init("Pulse count",2...20,1,8)]
        case .intervals: [.init("True mean",-2...2,0.1,0.2),.init("Known SD",0.2...4,0.1,1),.init("Sample size",5...200,5,30),.init("Seed",1...99,1,13)]
        case .quadrature: [.init("Frequency k",0.5...20,0.5,4),.init("Upper bound b",0.5...6,0.1,2),.init("Max panels",20...200,2,100)]
        case .folding: [.init("NMR model · 1L2Y",1...38,1,1),.init("Initial noise · kT",0...4,0.1,0.8),.init("Final noise · kT",0...4,0.1,0.1),.init("Contact strength",0...2,0.1,0.8),.init("Seed",1...99,1,17),.init("Start · 0 extended / 1 folded",0...1,1,0)]
        case .chain: [.init("Beads",4...10,1,8),.init("Attraction ε",0...2,0.1,1)]
        case .membrane: [.init("Pulse · µA/cm²",0...35,0.5,12),.init("Duration · ms",1...32,1,23),.init("Na conductance · %",0...125,5,100),.init("Synapse · mS/cm²",0...2,0.05,0.8)]
        case .fluid: [.init("Initial temperature · reduced",0.1...2.5,0.1,0.8),.init("Box length · σ",5.5...10,0.25,6.5),.init("Seed",1...99,1,17)]
        case .network: [.init("A initial · mM",0.5...5,0.25,2),.init("B initial · mM",0.5...5,0.25,1.5),.init("Temperature · K",275...335,1,298),.init("kf · mM⁻¹ s⁻¹",0.1...2,0.1,0.8),.init("kr · s⁻¹",0.05...1,0.05,0.25),.init("kp · s⁻¹",0...1,0.05,0.15)]
        case .diprotic: [.init("First pKa",1...5,0.1,3),.init("pKa separation",0.5...6,0.1,4),.init("Acid · mol/L",0.02...0.2,0.01,0.1),.init("Base · mol/L",0.02...0.2,0.01,0.1)]
        case .buffer: [.init("Acid pKa",2...9,0.1,4.8),.init("Acid · mol/L",0.02...0.2,0.01,0.1),.init("Base · mol/L",0.02...0.2,0.01,0.1)]
        case .pendulum: [.init("Release angle · °",5...175,5,85),.init("Length · m",0.25...3,0.05,1.2),.init("Damping · s⁻¹",0...1,0.01,0.05),.init("Drive · rad/s²",0...6,0.1,0)]
        case .binding: [.init("On rate · µM⁻¹ s⁻¹",0.1...3,0.1,1),.init("Off rate · s⁻¹",0.1...3,0.1,0.8),.init("Cooperativity factor",0.1...5,0.1,2),.init("Ligand pulse · µM",0.1...4,0.1,1)]
        case .causal: [.init("Effect",(-3)...3,0.1,1),.init("Baseline imbalance",0...0.45,0.05,0.35),.init("Confounder effect",0...6,0.1,3),.init("Sample size",100...2000,100,500),.init("Seed",1...99,1,19)]
        case .solver: [.init("Growth rate",0.1...4,0.1,2),.init("Initial fraction",0.05...0.9,0.05,0.1),.init("Steps",12...180,2,20)]
        }
    }
    var axis:String {
        switch self {
        case .spring,.circuit: "Time (s)"
        case .substitution: "Reaction coordinate"
        case .depression: "Time (ms)"
        case .folding: "Reduced time"
        case .chain: "Reduced temperature"
        case .intervals: "Trial"
        case .quadrature: "Panels"
        case .membrane: "Time (ms)"
        case .fluid: "Time (reduced)"
        case .buffer,.diprotic: "Base added (mL)"
        case .causal: "Replica"
        case .solver: "Time (arbitrary units)"
        default: "Time (s)"
        }
    }
    var series:[String] {
        switch self {
        case .circuit: ["Capacitor · V","Current · mA","Stored energy · µJ","Supply · V","Charge fraction"]
        case .spring: ["Position · m","Velocity · m/s","Kinetic · J","Potential · J","Total · J"]
        case .substitution: ["ΔG · kJ/mol","Joining fraction","Leaving bond fraction","Signed tilt · °"]
        case .orbit: ["X · m","Y · m","Vx · m/s","Vy · m/s","Speed · m/s","Energy · J/kg"]
        case .depression: ["Response","Available fraction","Released fraction","Impulse"]
        case .intervals: ["Sample mean","Lower limit","Upper limit","True mean","Coverage so far","Reject rate","Two-sided p"]
        case .quadrature: ["Trapezoid error","Midpoint error","Simpson error","Trapezoid","Midpoint","Simpson","Exact"]
        case .folding: ["Contact fraction Q","Gyration radius · Å","Distance RMS error · Å","End distance · Å","Potential · reduced","Noise · kT"]
        case .chain: ["Mean contacts","RMS span","Mean energy","Heat capacity / kB"]
        case .membrane: ["Cell A · mV","Cell B · mV","Na activation","Na availability","K activation","Synaptic gate","Na current · µA/cm²","K current · µA/cm²"]
        case .fluid: ["Temperature","Kinetic energy","Potential energy","Total energy","Energy drift"]
        case .network: ["A · mM","B · mM","C · mM","D · mM","Net A+B → C · mM/s","D rate · mM/s","Balance error · mM"]
        case .diprotic: ["pH","H₂A · mM","HA⁻ · mM","A²⁻ · mM","Base equivalents"]
        case .buffer: ["pH","HA · mM","A⁻ · mM","Base equivalents"]
        case .pendulum: ["Angle · °","Speed · rad/s","Energy · J","Linear angle · °","Angle error · °"]
        case .binding: ["Unbound fraction","Single fraction","Double fraction","Site occupancy","Ligand · µM"]
        case .causal: ["Crude effect","Adjusted effect","Randomized effect","True effect"]
        case .solver: ["Exact","Euler","RK4","Euler absolute error","RK4 absolute error"]
        }
    }
    var assumptions:String {
        switch self {
        case .circuit: "An empty capacitor charges through a resistor. The supply steps to zero at the selected multiple of τ = RC. Current is positive into the capacitor."
        case .spring: "Horizontal spring released from rest. Exact solution of m x″ + b x′ + k x = 0 for underdamped, critical and overdamped motion. No dry friction."
        case .substitution: "Backside substitution at a tetrahedral center. Two cubic segments interpolate a chosen energy barrier. Bond fractions and geometry illustrate concerted inversion. Coordinate is progress, not time. No quantum calculation or absolute configuration assignment."
        case .orbit: "Exact nonrelativistic trajectory in a uniform field out of the screen, starting at the origin along +x. No electric field or drag. The view fits each orbit independently."
        case .depression: "A single normalized synaptic resource recovers exponentially. Each impulse releases a constant fraction of what remains. Response decays with a 15 ms time constant. Samples taken every millisecond just after any impulse."
        case .intervals: "500 independent normal sample means drawn directly with standard error σ/√n. Known σ, two-sided 95% z intervals and 5% tests of μ = 0. A single interval either covers the fixed mean or misses it."
        case .quadrature: "Integrate cos(kx) from 0 to b, in radians, with composite midpoint, trapezoid and Simpson rules on even grids. Lines in the drawing connect trapezoid samples."
        case .folding: "Trp-cage · PDB 1L2Y. Simulate the 20 Cα sites with a known NMR structure as the target. Overdamped dynamics with elastic restraints, excluded volume and a noise change at t = 16. Time and energy are in model units. This illustrates folding and does not predict an unknown structure."
        case .chain: "Exact enumeration of a self-avoiding square-lattice chain with identical beads. Each nonbonded neighbor contact contributes −ε. Boltzmann weights with kB = 1. Abstract equilibrium model, no protein structure prediction."
        case .membrane: "Two space-clamped Hodgkin–Huxley cells with classic squid parameters. A receives a pulse at 5 ms. B receives a one-way excitatory current with a 0 mV reversal potential. Fourth-order Runge–Kutta (RK4), 0.01 ms. Illustrative, not a brain recording."
        case .fluid: "16 equal particles in a periodic 2D box. Lennard–Jones 12–6 potential with shifted force at 2.5σ. Reduced units, velocity Verlet, Δt = 0.002. Isolated after initialization. No solvent or chemical bonds."
        case .network: "A + B ⇌ C → D in a closed, well-mixed isothermal batch. Rates entered at 298 K. Arrhenius activation energies 32, 48 and 40 kJ/mol respectively. Mass action, RK4 every 0.002 s. Set kp to zero to study equilibrium. Parameters are illustrative."
        case .diprotic: "25 mL of H₂A plus a strong monovalent base at 25 °C. Second pKa equals the first plus the separation. Solve electroneutrality including both dissociations, dilution and water. Uses ideal concentrations."
        case .buffer: "25 mL monoprotic weak acid plus strong base at 25 °C. Ideal solution. Bisection solves charge balance including dilution and water autoionization. Activities are approximated by concentrations."
        case .pendulum: "1 kg point mass, massless rod, gravity 9.81 m/s². Sinusoidal drive at 2 rad/s. Compare sin θ with the small-angle approximation. RK4, Δt = 0.005 s."
        case .binding: "An abstract two-site receptor, identical sites and fixed free ligand during a pulse from 1 to 6 seconds. The second binding rate scales with cooperativity. A three-state probability model, not a measured protein."
        case .causal: "200 synthetic trials. A binary covariate affects assignment and outcome. Compare crude differences, stratified adjustment and randomized assignment on the same population. Independent unit-normal noise. Replicas without overlap are excluded."
        case .solver: "Logistic growth y′ = ry(1−y) over four time units. Compare Euler and fourth-order Runge–Kutta with the analytical solution. The step count controls discretization error."
        }
    }
    var defaults:[Double] { inputs.map(\.initial) }
    func run(_ p:[Double]) -> LabTrace {
        guard p.count == inputs.count,zip(p,inputs).allSatisfy({$1.range.contains($0)}) else { return LabTrace(samples:[],summary:"Parameters outside model bounds.") }
        switch self {
        case .circuit:
            let tau = p[0]*p[1]/1000
            let samples = (0...500).map { i -> Sample in
                let u = Double(i)/50
                let source = u<p[3] ? p[2]:0
                let f = (1-exp(-min(u,p[3])))*exp(-max(0,u-p[3]))
                let v = p[2]*f
                return Sample(u*tau,[v,(source-v)/p[0],0.5*p[1]*v*v,source,f])
            }
            return LabTrace(samples:samples,summary:"τ = \(tau.labNumber) s · Peak voltage \((p[2]*(1-exp(-p[3]))).labNumber) V")
        case .spring:
            let gamma = p[2]/(2*p[0]), omega2 = p[1]/p[0]
            let d = omega2-gamma*gamma, r = sqrt(abs(d))
            let samples = (0...600).map { i -> Sample in
                let t = Double(i)/60, scale = p[3]*exp(-gamma*t)
                let c = d>=0 ? cos(r*t):cosh(r*t)
                let s = r<1e-8 ? t:(d>0 ? sin(r*t):sinh(r*t))/r
                let x = scale*(c+gamma*s),v = -scale*omega2*s
                let ke = p[0]*v*v/2, pe = p[1]*x*x/2
                return Sample(t,[x,v,ke,pe,ke+pe])
            }
            let regime = abs(d)<1e-10 ? "Critical damping":d>0 ? "Underdamped":"Overdamped"
            return LabTrace(samples:samples,summary:regime+" · Critical damping coefficient "+(2*sqrt(p[0]*p[1])).labNumber+" Ns/m")
        case .substitution: return Self.inversion(p)
        case .orbit: return Self.orbit(p)
        case .depression: return Self.synapse(p)
        case .intervals: return Self.coverage(p)
        case .quadrature: return Self.quadrature(p)
        case .folding: return Folding(model:Int(p[0])).simulate(p)
        case .chain: return LatticeChain.run(p)
        case .membrane: return AxonPair.simulate(p)
        case .fluid: return Ensemble.simulate(p)
        case .causal: return CausalTrial.simulate(p)
        case .network: return Self.reactionTrace(p)
        case .diprotic: return Self.diproticTrace(p)
        case .buffer: return titrate(p)
        case .binding: return bind(p)
        case .pendulum: return swing(p)
        case .solver: return solve(p)
        }
    }
    private func titrate(_ p:[Double]) -> LabTrace {
        let ka = pow(10,-p[0]),equivalence = 25*p[1]/p[2]
        var samples:[Sample] = []
        for i in 0...400 {
            let volume = equivalence*Double(i)/200
            let acid = p[1]*25/(25+volume), sodium = p[2]*volume/(25+volume)
            var low = 0.0,high = 14.0
            for _ in 0..<52 {
                let mid = (low+high)/2,h = pow(10,-mid)
                if h+sodium-acid*ka/(ka+h)-1e-14/h > 0 { low = mid } else { high = mid }
            }
            let ph = (low+high)/2, anion = acid*ka/(ka+pow(10,-ph))
            let values:[Double] = [ph,1000.0*(acid-anion),1000.0*anion,volume/equivalence]
            samples.append(Sample(volume,values))
        }
        return LabTrace(samples:samples,summary:"Equivalence at \(equivalence.decimal) mL · pH \(samples[200].values[0].decimal). Half-equivalence pH \(samples[100].values[0].decimal).")
    }
    private func swing(_ p:[Double]) -> LabTrace {
        let initial = p[0]*Double.pi/180
        var y = SIMD4(initial,0,initial,0)
        var output:[Sample] = []
        func rhs(_ time:Double,_ y:SIMD4<Double>) -> SIMD4<Double> {
            let g = 9.81/p[1], drive = p[3]*cos(2*time)
            return SIMD4(y.y,drive-g*sin(y.x)-p[2]*y.y,y.w,drive-g*y.z-p[2]*y.w)
        }
        for i in 0...2400 {
            let t = Double(i)*0.005
            if i%6 == 0 {
                let e = 0.5*pow(p[1]*y.y,2)+9.81*p[1]*(1-cos(y.x))
                output.append(Sample(t,[y.x*180/Double.pi,y.y,e,y.z*180/Double.pi,(y.x-y.z)*180/Double.pi]))
            }
            y = step4(t,y,0.005,rhs)
        }
        let period = 2*Double.pi*sqrt(p[1]/9.81)
        return LabTrace(samples:output,summary:"Small-angle undriven period \(period.decimal) s · final mechanical energy \(output.last!.values[2].decimal) J.")
    }
    private func bind(_ p:[Double]) -> LabTrace {
        var y = SIMD4<Double>(1,0,0,0), samples:[Sample] = []
        for i in 0...2400 {
            let ligand = (200..<1200).contains(i) ? p[3] : 0
            if i%6 == 0 { samples.append(Sample(Double(i)*0.005,[y.x,y.y,y.z,y.y/2+y.z,ligand])) }
            y = step4(0,y,0.005) { _,v in
                let f = 2*p[0]*ligand*v.x-p[1]*v.y
                let g = p[0]*ligand*p[2]*v.y-2*p[1]*v.z
                return SIMD4(-f,f-g,g,0)
            }
        }
        let peak = samples.map{$0.values[3]}.max()!
        return LabTrace(samples:samples,summary:"Peak occupancy \(peak.formatted(.percent)) · free ligand removed at 6 s.")
    }
    private func solve(_ p:[Double]) -> LabTrace {
        let n = Int(p[2]),h = 4/Double(n)
        var a = p[1], b = a, samples:[Sample] = []
        func f(_ y:Double) -> Double { p[0]*y*(1-y) }
        for i in 0...n {
            let t = Double(i)*h, exact = 1/(1+(1/p[1]-1)*exp(-p[0]*t))
            samples.append(Sample(t,[exact,a,b,abs(a-exact),abs(b-exact)]))
            a += h*f(a)
            let k1 = f(b), k2 = f(b+h*k1/2), k3 = f(b+h*k2/2), k4 = f(b+h*k3)
            b += h*(k1+2*k2+2*k3+k4)/6
        }
        let errors = samples.last!.values
        return LabTrace(samples:samples,summary:String(format:"At t = 4 · Euler error %.4g · RK4 error %.4g",errors[3],errors[4]))
    }
}
func step4(_ t:Double,_ y:SIMD4<Double>,_ h:Double,_ f:(Double,SIMD4<Double>)->SIMD4<Double>) -> SIMD4<Double> {
    let a = f(t,y), b = f(t+h/2,y+a*(h/2)), c = f(t+h/2,y+b*(h/2)), d = f(t+h,y+c*h)
    let delta = a+d+(b+c)*2
    return y+delta*(h/6)
}

struct SweepResult:Identifiable {
    let id:Double
    let minimum:Double, maximum:Double, average:Double, last:Double
    var line:String { [id,minimum,maximum,average,last].map(\.labNumber).joined(separator:" | ") }
}
extension Experiment {
    func sweep(_ settings:[Double],input:Int,channel:Int) -> [SweepResult] {
        guard inputs.indices.contains(input),series.indices.contains(channel),settings.count == inputs.count else { return [] }
        let param = inputs[input]
        let steps = ((param.range.upperBound-param.range.lowerBound)/param.step).rounded()
        var rows:[SweepResult] = []
        for i in 0...6 {
            if Task.isCancelled { return [] }
            var p = settings
            let value = min(param.range.upperBound,param.range.lowerBound+(steps*Double(i)/6).rounded()*param.step)
            p[input] = value
            let trace = run(p)
            guard trace.finite else { return [] }
            let y = trace.samples.map{$0.values[channel]}
            rows.append(SweepResult(id:value,minimum:y.min()!,maximum:y.max()!,average:y.reduce(0,+)/Double(y.count),last:y.last!))
        }
        return rows
    }
}

extension SweepResult {
    static func comparison(_ rows:[SweepResult],input:String,output:String) -> String {
        guard let first = rows.first,let last = rows.last,rows.count>1 else { return "Insufficient observations." }
        func trend(_ label:String,_ key:KeyPath<SweepResult,Double>) -> String {
            let values = rows.map{$0[keyPath:key]}
            let pairs = zip(values,values.dropFirst())
            let rising = pairs.contains{$0<$1}, falling = pairs.contains{$0>$1}
            let pattern = rising ? (falling ? "mixed" : "nondecreasing") : (falling ? "nonincreasing" : "constant")
            return label+" · "+pattern+" · "+values.first!.labNumber+" → "+values.last!.labNumber
        }
        return [
            output+" as "+input+" goes from "+first.id.labNumber+" to "+last.id.labNumber,
            trend("Minimum",\.minimum),trend("Maximum",\.maximum),
            trend("Sample mean",\.average),trend("Last observation",\.last),
            "Arrows compare endpoints. Trends use every run at full precision."
        ].joined(separator:"\n")
    }
}
