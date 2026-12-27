import SwiftUI

struct Composition {
    private var stream:ArraySlice<Character>
    init(_ formula:String) { stream = Array(formula)[...] }
    mutating func atoms(_ nested:Bool = false) -> [String:Int]? {
        var counts:[String:Int] = [:]
        while let first = stream.first {
            if first == ")" { break }
            stream.removeFirst()
            var part:[String:Int]
            if first == "(" {
                guard !nested,let sub = atoms(true),stream.first == ")" else { return nil }
                stream.removeFirst(); part = sub
            } else {
                guard first.isASCII && first.isUppercase else { return nil }
                var symbol = String(first)
                if let c = stream.first,c.isASCII && c.isLowercase { symbol.append(c); stream.removeFirst() }
                part = [symbol:1]
            }
            let digits = stream.prefix(while:{$0.isNumber})
            guard let n = Int(digits.isEmpty ? "1" : String(digits)),(1...999).contains(n) else { return nil }
            stream = stream.dropFirst(digits.count)
            for (element,number) in part { counts[element,default:0] += number*n }
        }
        return counts.isEmpty || (!nested && !stream.isEmpty) ? nil : counts
    }
    static func balance(_ input:String) -> String? {
        guard input.utf8.count < 250 else { return nil }
        let sides = input.replacingOccurrences(of:"→",with:"->").filter{!$0.isWhitespace}.components(separatedBy:"->")
        guard sides.count == 2 else { return nil }
        let left = sides[0].components(separatedBy:"+")
        let names = left+sides[1].components(separatedBy:"+")
        let n = names.count
        guard n <= 12 else { return nil }
        let formulae = names.compactMap { name -> [String:Int]? in var c = Composition(name); return c.atoms() }
        guard formulae.count == n else { return nil }
        let elements = Set(formulae.flatMap{$0.keys})
        let rows = elements.map { element in (0..<n).map { (formulae[$0][element] ?? 0)*($0 < left.count ? 1 : -1) } }
        var matrix = rows.map{$0.map(Double.init)}
        guard matrix.count >= n-1 else { return nil }
        for col in 0..<(n-1) {
            guard let j = (col..<matrix.count).max(by:{abs(matrix[$0][col])<abs(matrix[$1][col])}),
                  abs(matrix[j][col]) > 1e-10 else { return nil }
            matrix.swapAt(col,j)
            let pivot = matrix[col][col]
            matrix[col] = matrix[col].map{$0/pivot}
            for i in matrix.indices where i != col {
                let factor = matrix[i][col]
                for k in col..<n { matrix[i][k] -= factor*matrix[col][k] }
            }
        }
        let ratios = (0..<(n-1)).map{-matrix[$0][n-1]}+[1.0]
        guard ratios.allSatisfy({$0 > 0 && $0 < 1e6}) else { return nil }
        for d in 1...500 {
            let c = ratios.map{Int(($0*Double(d)).rounded())}
            guard c.allSatisfy({$0>0 && $0<=10000}),rows.allSatisfy({row in zip(row,c).reduce(0){$0+$1.0*$1.1} == 0}) else { continue }
            let labels = names.indices.map{ (c[$0] == 1 ? "" : String(c[$0]))+names[$0] }
            return labels.prefix(left.count).joined(separator:" + ")+" → "+labels.dropFirst(left.count).joined(separator:" + ")
        }
        return nil
    }
}
enum Dimensions {
    static let units:[String:[Int]] = [
        "1":[0,0,0,0,0,0],"kg":[1,0,0,0,0,0],"g":[1,0,0,0,0,0],
        "m":[0,1,0,0,0,0],"cm":[0,1,0,0,0,0],"s":[0,0,1,0,0,0],"A":[0,0,0,1,0,0],
        "K":[0,0,0,0,1,0],"mol":[0,0,0,0,0,1],"N":[1,1,-2,0,0,0],"J":[1,2,-2,0,0,0],
        "W":[1,2,-3,0,0,0],"V":[1,2,-3,-1,0,0],"Pa":[1,-1,-2,0,0,0],"Hz":[0,0,-1,0,0,0],
        "C":[0,0,1,1,0,0],"L":[0,3,0,0,0,0]
    ]
    static func vector(_ input:String) -> [Int]? {
        guard input.utf8.count <= 128 else { return nil }
        var total = Array(repeating:0,count:6),sign = 1,word = ""
        for ch in input.filter({!$0.isWhitespace})+"*" {
            if ch != "*" && ch != "/" { word.append(ch); continue }
            let parts = word.components(separatedBy:"^")
            guard parts.count <= 2,let base = units[parts[0]],let power = Int(parts.count == 1 ? "1" : parts[1]),(-12...12).contains(power) else { return nil }
            for i in total.indices { total[i] += base[i]*sign*power }
            word = ""; sign = ch == "/" ? -1 : 1
        }
        return total
    }
}
struct UnitLab:View {
    @State var equation = ""
    @State var lhs = ""
    @State var rhs = ""
    var body:some View {
        OceanGlassCard {
            Text("Chemical equation balancing").font(Design.serif(22))
            TextField("H2 + O2 -> H2O",text:$equation)
            Text("Neutral formulas without coefficients. Checks symbol counts only. Does not verify elements or reaction feasibility.").foregroundStyle(Color.muted)
            if equation.filled { Text(Composition.balance(equation) ?? "No unique balance verified within the supported limits.").foregroundStyle(Color.sea) }
            Divider()
            Text("Dimensional analysis").font(.headline)
            HStack { TextField("kg*m/s^2",text:$lhs); Text("vs"); TextField("N",text:$rhs) }
            Text("Use *, / and signed integer powers. Equal dimensions can have different scales.").foregroundStyle(Color.muted)
            if let left = Dimensions.vector(lhs),let right = Dimensions.vector(rhs) {
                Text(left == right ? "Dimensions match" : "Dimensions differ")
            } else { Text(Dimensions.units.keys.sorted().joined(separator:" · ")) }
        }.textFieldStyle(.roundedBorder)
    }
}
