import SwiftUI
import Charts

struct Plot:View {
    var lower:Double
    var upper:Double
    var f:(Double)->Double
    var tangent:Double?
    var body:some View {
        let grid = (0...200).map{ lower+(upper-lower)*Double($0)/200 }
        Chart {
            ForEach(0..<201,id:\.self) { i in
                let x = grid[i]
                let y = f(x)
                if y.isFinite && abs(y)<1e12 {
                    PointMark(x:.value("x",x),y:.value("y",y)).symbolSize(10).foregroundStyle(Color.bio)
                }
                if let m = tangent {
                    LineMark(x:.value("x",x),y:.value("Tangent",f(1)+m*(x-1))).foregroundStyle(Color.rose)
                }
            }
        }.frame(height:240)
    }
}
struct Labs:View {
    let model:Simulation
    @State var a = 5.0
    @State var b = 1.0
    @State var x = 1.0
    var body:some View {
        OceanGlassCard {
            Text(model.assumption).foregroundStyle(Color.sea)
            Plot(lower:model == .calculus ? -2 : 0,upper:model == .calculus ? 3 : 10,f:{model.value($0,a,b)},tangent:model == .calculus ? 2*a : nil)
            Slider(value:$a,in:0.1...10,step:0.1) { Text("a · "+a.decimal) }
            Slider(value:$b,in:0.1...5,step:0.1) { Text("b · "+b.decimal) }
            Slider(value:$x,in:0...3,step:0.01) { Text("Probe · "+x.decimal) }
            Text("At \(x.decimal) → \(model.value(x,a,b),specifier:"%.5g")").font(.title2)
        }
        Investigations(subject:model).id(model)
        ProcessLab(subject:model).id(model)
    }
}
struct Calculator:View {
    @State var input = "x^2 - 4"
    @State var x = 2.0
    @State var lo = -1.0
    @State var hi = 3.0
    @State var data = ""
    @State var other = ""
    @State var unit = "m → cm"
    @State var digits = 4
    let factors = ["m → cm":100.0,"cm → m":0.01,"kg → g":1000.0,"mL → L":0.001,"h → s":3600.0,"km/h → m/s":1/3.6]
    func display(_ n:Double) -> String { n.isFinite ? String(format:"%.*g",digits,n) : "Undefined" }
    var body:some View {
        let f:(Double)->Double = { Formula.value(input,$0) }
        OceanGlassCard {
            Text("Numerical checks").font(Design.serif(25))
            Text("Use x, pi, + − * / ^, sin, cos, sqrt, exp and ln. Use explicit multiplication and radians. Numerical estimates assume a smooth finite function.").foregroundStyle(Color.muted)
            TextField("Expression",text:$input)
            HStack {
                Text("x"); TextField("At",value:$x,format:.number)
                Text("From"); TextField("From",value:$lo,format:.number)
                Text("To"); TextField("To",value:$hi,format:.number)
                Stepper("\(digits) significant digits",value:$digits,in:1...12)
            }
            if hi > lo && hi < 1e8 && lo > -1e8 {
                Plot(lower:lo,upper:hi,f:f,tangent:nil)
                Text("f(x) ≈ "+display(f(x))+"    f′(x) ≈ "+display(MathLab.derivative(f,x)))
                Text("Simpson integral ≈ "+display(MathLab.integral(f,lo,hi)))
                Text("Bracketed zero · "+(MathLab.root(f,lo,hi).map(display) ?? "None verified"))
                TextField("Compare with another expression",text:$other)
                if other.filled,let p = Polynomial.coefficients(input),let q = Polynomial.coefficients(other) {
                    Text(p == q ? "Verified polynomial identity · exact integer coefficients" : "Distinct polynomials · coefficients differ")
                } else if other.filled {
                    let match = (0...20).allSatisfy { i in
                        let at = lo+(hi-lo)*Double(i)/20
                        return abs(f(at)-Formula.value(other,at))<1e-8
                    }
                    Text(match ? "Agrees at 21 sample points. This does not prove identity." : "Mismatch or undefined value at a sample point.")
                }
            }
            Divider()
            Picker("Convert x",selection:$unit) { ForEach(factors.keys.sorted(),id:\.self) { Text($0) } }
            Text("Converted · "+display(x*(factors[unit] ?? 1)))
            TextField("Comma-separated measurements",text:$data)
            let parts = data.components(separatedBy:",")
            let values = parts.compactMap{Double($0.trimmingCharacters(in:.whitespaces))}
            if parts.count == values.count,let stats = MathLab.summary(values) { Text(stats) }
            else { Text("Enter at least two numbers for sample statistics.") }
        }.textFieldStyle(.roundedBorder)
    }
}
