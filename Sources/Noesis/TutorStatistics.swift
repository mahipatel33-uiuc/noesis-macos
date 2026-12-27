import Foundation

extension TutorCalculation {
    static func statistics(_ s:String)->String? {
        let kinds = ["mean","median","sample variance","population variance","sample standard deviation","population standard deviation"]
        guard let kind = kinds.first(where:{s.hasPrefix($0+" of ") || s.hasPrefix($0+": ")}) else { return nil }
        let values = s.dropFirst(kind.count+(s.hasPrefix(kind+":") ? 2:4)).split(separator:",",omittingEmptySubsequences:false)
        guard (2...40).contains(values.count) else { return nil }
        var numbers:[Double] = []
        for value in values {
            let text = value.trimmingCharacters(in:.whitespaces)
            guard text.range(of:#"^[+-]?(?:[0-9]+(?:\.[0-9]+)?|\.[0-9]+)$"#,options:.regularExpression) != nil,
                  let x = Double(text),abs(x)<=1e12 else { return nil }
            numbers.append(x)
        }
        let n = numbers.count
        if kind == "median" {
            let sorted = numbers.sorted()
            let left = sorted[(n-1)/2],right = sorted[n/2]
            let rule = n%2==0 ? "Average the middle two sorted values, "+number(left)+" and "+number(right)+"." : "Take the middle sorted value."
            return rule+"\nMedian ≈ "+number((left+right)/2)
        }
        // Compensated sums preserve small terms in lists of different magnitudes.
        func sum(_ terms:[Double])->Double {
            var total = 0.0, correction = 0.0
            for term in terms {
                let next = total+term
                correction += abs(total)>=abs(term) ? (total-next)+term : (term-next)+total
                total = next
            }
            return total+correction
        }
        let total = sum(numbers), mean = total/Double(n)
        let setup = "Mean ≈ "+number(total)+" ÷ "+String(n)+" ≈ "+number(mean)
        if kind == "mean" { return setup }
        let denominator = kind.hasPrefix("sample") ? n-1:n
        let ss = sum(numbers.map{($0-mean)*($0-mean)})
        let variance = ss/Double(denominator)
        let result = setup+"\nSum of squared deviations ≈ "+number(ss)+"\n"+(denominator==n ? "Population variance":"Sample variance")+" ≈ "+number(ss)+" ÷ "+String(denominator)+" ≈ "+number(variance)
        return kind.hasSuffix("deviation") ? result+"\nStandard deviation ≈ √"+number(variance)+" ≈ "+number(sqrt(variance)):result
    }

    static func significant(_ s:String)->String? {
        let re = try! NSRegularExpression(pattern:#"^round (-?)([0-9]*)(?:\.([0-9]+))?(?:e([+-]?[0-9]{1,3}))? to ([1-9]|1[0-5]) (?:significant figures?|sig figs?)$"#)
        let text = s as NSString
        guard let match = re.firstMatch(in:s,range:NSRange(location:0,length:text.length)) else { return nil }
        func field(_ i:Int)->String {
            match.range(at:i).location==NSNotFound ? "" : text.substring(with:match.range(at:i))
        }
        let raw = Array(field(2)+field(3))
        guard let start = raw.firstIndex(where:{$0 != "0"}),let count = Int(field(5)) else { return nil }
        var power = field(2).count-start-1+(Int(field(4)) ?? 0)
        let digits = Array(raw[start...])+Array(repeating:Character("0"),count:count+1)
        guard var value = Int(String(digits.prefix(count))) else { return nil }
        if digits[count]>="5" { value += 1 }
        if String(value).count>count { value /= 10; power += 1 }
        var mantissa = String(value)
        if count>1 { mantissa.insert(".",at:mantissa.index(after:mantissa.startIndex)) }
        return "Round once, with ties away from zero. Trailing zeros in the coefficient count.\n"+field(1)+mantissa+" × 10^"+String(power)
    }
}
