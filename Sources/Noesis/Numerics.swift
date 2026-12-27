import Foundation
import Accelerate

// Restricted expression grammar. No scripts, dynamic evaluation or arbitrary function calls.
struct Formula {
    var chars:ArraySlice<Character>
    let x:Double
    init(_ input:String,_ value:Double) {
        chars = Array(input.lowercased().filter{!$0.isWhitespace})[...]
        x = value
    }
    mutating func take(_ c:Character) -> Bool {
        if chars.first == c { chars.removeFirst(); return true }
        return false
    }
    mutating func sum() -> Double {
        var a = product()
        while true {
            if take("+") { a += product() }
            else if take("-") { a -= product() }
            else { return a }
        }
    }
    mutating func product() -> Double {
        var a = power()
        while true {
            if take("*") { a *= power() }
            else if take("/") { a /= power() }
            else { return a }
        }
    }
    mutating func power() -> Double {
        if take("-") { return -power() }
        if take("+") { return power() }
        let a = atom()
        guard a.isFinite else { return .nan }
        guard take("^") else { return a }
        let exponent = power()
        guard exponent.isFinite else { return .nan }
        return pow(a,exponent)
    }
    mutating func atom() -> Double {
        if take("x") { return x }
        if take("(") {
            let y = sum()
            return take(")") ? y : .nan
        }
        let name = chars.prefix(while:{$0.isLetter})
        if !name.isEmpty {
            chars = chars.dropFirst(name.count)
            if String(name) == "pi" { return .pi }
            guard take("(") else { return .nan }
            let y = sum()
            guard take(")") else { return .nan }
            switch String(name) {
            case "sin":return sin(y)
            case "cos":return cos(y)
            case "exp":return exp(y)
            case "ln":return log(y)
            case "sqrt":return sqrt(y)
            default:return .nan
            }
        }
        let digits = chars.prefix(while:{$0.isNumber || $0 == "."})
        chars = chars.dropFirst(digits.count)
        return Double(String(digits)) ?? .nan
    }
    static func value(_ input:String,_ x:Double) -> Double {
        guard input.utf8.count <= 160 else { return .nan }
        var f = Formula(input,x)
        let y = f.sum()
        return f.chars.isEmpty && y.isFinite ? y : .nan
    }
}
enum MathLab {
    static func derivative(_ f:(Double)->Double,_ x:Double) -> Double {
        let h = 1e-5*max(1,abs(x))
        return (f(x+h)-f(x-h))/(2*h)
    }
    static func integral(_ f:(Double)->Double,_ a:Double,_ b:Double) -> Double {
        let h = (b-a)/500
        var sum = f(a)+f(b)
        for i in 1..<500 { sum += (i%2 == 0 ? 2 : 4)*f(a+Double(i)*h) }
        return sum*h/3
    }
    static func root(_ f:(Double)->Double,_ a:Double,_ b:Double) -> Double? {
        var l = a,r = b
        guard f(l).isFinite,f(r).isFinite,f(l)*f(r) <= 0 else { return nil }
        if f(l) == 0 { return l }
        if f(r) == 0 { return r }
        for _ in 0..<60 {
            let m = (l+r)/2
            guard f(m).isFinite else { return nil }
            if abs(f(m)) < 1e-10 { return m }
            if f(m)*f(l) < 0 { r = m } else { l = m }
        }
        return nil
    }
    static func summary(_ data:[Double]) -> String? {
        guard data.count>1,data.allSatisfy(\.isFinite) else { return nil }
        let mean = vDSP.mean(data)
        let variance = data.map{pow($0-mean,2)}.reduce(0,+)/Double(data.count-1)
        return "n = \(data.count) · mean \(mean.decimal) · sample SD \(sqrt(variance).decimal)"
    }
}
enum Simulation:String,CaseIterable {
    case calculus = "Calculus",physics = "Physics",chem = "Chemistry",bio = "Molecular biology",neuro = "Neuroscience",stats = "Statistics"
    var assumption:String {
        switch self {
        case .calculus: "f(x) = ax² + b. Tangent at x = 1. Derivative 2a there. Integral from 0 to 2 = 8a/3 + 2b."
        case .physics: "Projectile height (m) vs time (s). Initial vertical speed a m/s and height b m. Constant gravity 9.81 m/s², no drag. Stops at ground."
        case .chem: "First-order decay. Concentration = a exp(−bt), initial concentration a mM, rate b per second, time in seconds. Closed, well mixed."
        case .bio: "Simplified single-substrate saturation. Rate = ax/(b+x). Maximum rate a, half-saturation b and substrate x in matching concentration units. Initial rates only."
        case .neuro: "Passive membrane response to a step. Change in voltage = a(1−exp(−t/b)) mV. Time constant b ms, t in ms. No active currents or spikes."
        case .stats: "Normal probability density with mean a and standard deviation b. Heights are densities, not probabilities."
        }
    }
    func value(_ x:Double,_ a:Double,_ b:Double) -> Double {
        switch self {
        case .calculus: a*x*x+b
        case .physics: max(0,b+a*x-4.905*x*x)
        case .chem: a*exp(-b*x)
        case .bio: a*x/(b+x)
        case .neuro: a*(1-exp(-x/b))
        case .stats: exp(-0.5*pow((x-a)/b,2))/(b*sqrt(2*Double.pi))
        }
    }
}
