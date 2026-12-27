import Foundation

// Exact coefficient comparison for bounded univariate integer polynomials.
struct Polynomial {
    enum Problem:Error { case unsupported }
    private var text:ArraySlice<Character>
    private init(_ s:String) { text = Array(s.filter{!$0.isWhitespace})[...] }
    private mutating func take(_ ch:Character) -> Bool {
        guard text.first == ch else { return false }
        text.removeFirst(); return true
    }
    private mutating func integer() throws -> Int {
        let prefix = text.prefix(while:{$0.isNumber})
        guard let n = Int(String(prefix)),n<=1000000000 else { throw Problem.unsupported }
        text = text.dropFirst(prefix.count); return n
    }
    private func reduced(_ terms:[Int]) throws -> [Int] {
        guard terms.count<=33,terms.allSatisfy({abs($0)<=1000000000}) else { throw Problem.unsupported }
        var terms = terms
        while terms.count>1 && terms.last == 0 { terms.removeLast() }
        return terms
    }
    private func times(_ left:[Int],_ right:[Int]) throws -> [Int] {
        var result = Array(repeating:0,count:left.count+right.count-1)
        for i in left.indices {
            for j in right.indices {
                let value = result[i+j]+left[i]*right[j]
                guard abs(value)<=1000000000 else { throw Problem.unsupported }
                result[i+j] = value
            }
        }
        return try reduced(result)
    }
    private mutating func sum() throws -> [Int] {
        var result = try product()
        while text.first == "+" || text.first == "-" {
            let sign = text.removeFirst() == "+" ? 1 : -1
            let other = try product()
            while result.count<other.count { result.append(0) }
            for i in other.indices { result[i] += sign*other[i] }
            result = try reduced(result)
        }
        return result
    }
    private mutating func product() throws -> [Int] {
        var result = try term()
        while take("*") { let next = try term(); result = try times(result,next) }
        return result
    }
    private mutating func term() throws -> [Int] {
        let sign = take("-") ? -1 : 1
        var value:[Int]
        if take("(") {
            value = try sum()
            guard take(")") else { throw Problem.unsupported }
        } else if take("x") { value = [0,1] }
        else { value = [try integer()] }
        if take("^") {
            let n = try integer()
            guard n <= 32,text.first != "^" else { throw Problem.unsupported }
            let base = value
            value = [1]
            for _ in 0..<n { value = try times(value,base) }
        }
        return value.map{$0*sign}
    }
    static func coefficients(_ input:String) -> [Int]? {
        guard input.utf8.count<=160 else { return nil }
        var parser = Polynomial(input)
        guard let parsed = try? parser.sum(),parser.text.isEmpty else { return nil }
        return parsed
    }
}
