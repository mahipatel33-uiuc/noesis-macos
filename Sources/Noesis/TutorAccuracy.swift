import Foundation

enum TutorCalculation {
    static func number(_ x:Double)->String { String(format:"%.12g",x) }
    static func percent(_ text:String)->String? {
        let pattern = #"^(what percent(?:age)? is |how much is )?([0-9]+(?:\.[0-9]+)?)\s*(% of|percent of|as a percentage of|out of|of)\s*([0-9]+(?:\.[0-9]+)?)$"#
        let re = try! NSRegularExpression(pattern:pattern)
        let ns = text as NSString
        guard let match = re.firstMatch(in:text,range:NSRange(location:0,length:ns.length)),
              let a = Double(ns.substring(with:match.range(at:2))),let b = Double(ns.substring(with:match.range(at:4))) else { return nil }
        let op = ns.substring(with:match.range(at:3))
        if op == "% of" || op == "percent of" {
            guard (a/100*b).isFinite else { return nil }
            return number(a)+" ÷ 100 × "+number(b)+" ≈ "+number(a/100*b)
        }
        guard b>0,(a/b*100).isFinite,op != "of" || text.hasPrefix("what percent") else { return nil }
        return number(a)+" ÷ "+number(b)+" × 100 ≈ "+number(a/b*100)+"%"
    }
    // The spelling of a unit is case sensitive even when the question is not.
    static let scales:[String:(String,Double)] = [
        "kg":("g",1000),"g":("g",1),"mg":("g",0.001),"µg":("g",1e-6),"μg":("g",1e-6),
        "km":("m",1000),"m":("m",1),"cm":("m",0.01),"mm":("m",0.001),"µm":("m",1e-6),
        "L":("L",1),"l":("L",1),"mL":("L",0.001),"ml":("L",0.001),"µL":("L",1e-6),
        "s":("s",1),"ms":("s",0.001),"min":("s",60),"h":("s",3600),
        "kJ":("J",1000),"J":("J",1),"mJ":("J",0.001),"mol":("mol",1),"mmol":("mol",0.001),
        "M":("M",1),"mM":("M",0.001),"µM":("M",1e-6)
    ]
    static func measurement(_ input:String)->String? {
        let text = input.replacingOccurrences(of:#"\?$"#,with:"",options:.regularExpression)
        let ns = text as NSString
        func match(_ pattern:String)->[String]? {
            let regex = try! NSRegularExpression(pattern:pattern)
            guard let hit = regex.firstMatch(in:text,range:NSRange(location:0,length:ns.length)) else { return nil }
            return (1..<hit.numberOfRanges).map{ns.substring(with:hit.range(at:$0))}
        }
        if let fields = match(#"^(?i:(?:what is (?:the )?|calculate (?:the )?)?percent(?:age)? change from )([0-9]*\.?[0-9]+)(?i: to )([0-9]*\.?[0-9]+)$"#),
           let start = Double(fields[0]),let end = Double(fields[1]),start>0 {
            let diff = (end-start)/start*100
            guard diff.isFinite else { return nil }
            return "Use the starting value as the denominator.\n("+fields[1]+" − "+fields[0]+") ÷ "+fields[0]+" × 100 ≈ "+number(diff)+"%"
        }
        let conversion = match(#"^(?i:convert |what is )?(-?[0-9]*\.?[0-9]+)\s*([a-zA-Zµμ]+) (?i:to|in) ([a-zA-Zµμ]+)$"#)
        let ratio = match(#"^(?i:what percent(?:age)? is )([0-9]*\.?[0-9]+)\s*([a-zA-Zµμ]+) (?i:of) ([0-9]*\.?[0-9]+)\s*([a-zA-Zµμ]+)$"#)
        guard let fields = conversion ?? ratio,let value = Double(fields[0]),let target = fields.last,
              let from = scales[fields[1]],let to = scales[target],from.0 == to.0 else { return nil }
        let factor = from.1/to.1, adjusted = value*factor
        guard adjusted.isFinite else { return nil }
        let detail = fields[0]+" "+fields[1]+" × "+number(factor)+" "+target+"/"+fields[1]+" ≈ "+number(adjusted)+" "+target
        if conversion != nil { return detail }
        guard let total = Double(fields[2]),total>0,(adjusted/total*100).isFinite else { return nil }
        let prefix = fields[1]==target ? "" : detail+"\n"
        return prefix+number(adjusted)+" ÷ "+fields[2]+" × 100 ≈ "+number(adjusted/total*100)+"%"
    }
    static func answer(_ request:String)->String? {
        let cleaned = request.trimmingCharacters(in:.whitespacesAndNewlines)
        guard cleaned.count<=190,!cleaned.contains("\n"),cleaned.range(of:#"\d\s+\d"#,options:.regularExpression)==nil else { return nil }
        if let result = measurement(cleaned) { return result }
        var s = cleaned.lowercased().replacingOccurrences(of:"−",with:"-").replacingOccurrences(of:"×",with:"*").replacingOccurrences(of:"÷",with:"/").replacingOccurrences(of:"²",with:"^2").replacingOccurrences(of:"³",with:"^3")
        if s.hasSuffix("?") { s.removeLast() }
        for prefix in ["what is ","calculate ","evaluate ","solve for x: ","solve ","compute "] where s.hasPrefix(prefix) {
            s.removeFirst(prefix.count); break
        }
        if let answer = significant(s) ?? statistics(s) { return answer }
        let matchedUnits = #"^((?:what percent(?:age)? is )?[0-9]+(?:\.[0-9]+)?)\s*(mg|kg|g|ml|mm|cm|km|m|l)\s+(of|out of|as a percentage of)\s+([0-9]+(?:\.[0-9]+)?)\s*\2$"#
        if s.range(of:matchedUnits,options:.regularExpression) != nil {
            // For the shorter forms, require an exact unit match.
            let raw = cleaned.replacingOccurrences(of:"?",with:"")
            let pattern = try! NSRegularExpression(pattern:#"(?<=[0-9])\s*([a-zA-Z]+)\b"#)
            let ns = raw as NSString
            let units = pattern.matches(in:raw,range:NSRange(location:0,length:ns.length)).map{ns.substring(with:$0.range(at:1))}
            guard units.count==2,units[0]==units[1],scales[units[0]] != nil else { return nil }
            s = s.replacingOccurrences(of:matchedUnits,with:"$1 $3 $4",options:.regularExpression)
        }
        if let percentage = percent(s) { return percentage }
        s = s.replacingOccurrences(of:#"(?<=[0-9])x"#,with:"*x",options:.regularExpression)
        if s.contains("="),s.contains("x"),let a = EquationReview.normalized(s) {
            if a.count == 1 { return a[0]==0 ? "Both sides simplify to the same polynomial. Every real x works." : "The variable terms cancel, leaving unequal constants. There is no solution." }
            if a.count == 2 {
                let top = -a[0], bottom = a[1]
                let answer = bottom==1 ? String(top):"\(top)/\(bottom)"
                return "Collect terms and remove common factors.\n\(bottom)·x = \(top)\nDivide both sides by \(bottom).\nx = "+answer+"\nSubstitution makes the difference between the two sides zero."
            }
            guard a.count==3,a.allSatisfy({abs($0)<10000000}) else { return nil }
            let c = Double(a[0]), b = Double(a[1]), leading = Double(a[2])
            let d = b*b-4*leading*c
            let heading = "After collecting terms and removing common factors, a = \(a[2]), b = \(a[1]), c = \(a[0]).\nb² − 4ac = "+number(d)+"\n"
            if d<0 { return heading+"The discriminant is negative. No real roots." }
            if d==0 { return heading+"Repeated real root x = −b/(2a) ≈ "+number(-b/(2*leading)) }
            let q = -0.5*(b+copysign(sqrt(d),b))
            let roots = [q/leading,c/q].sorted()
            guard roots.allSatisfy({x in abs((leading*x+b)*x+c)<=1e-10*max(1,abs(leading*x*x)+abs(b*x)+abs(c))}) else { return nil }
            return heading+"Using (−b ± √D)/(2a), the real roots are approximately "+roots.map{number($0==0 ? 0:$0)}.joined(separator:" and ")+". Both pass numerical substitution."
        }
        for prefix in ["differentiate ","derivative of ","the derivative of ","d/dx "] where s.hasPrefix(prefix) {
            guard let terms = Polynomial.coefficients(String(s.dropFirst(prefix.count))) else { return nil }
            var result = ""
            for i in terms.indices.reversed() where i>0 && terms[i] != 0 {
                let value = i*terms[i]
                if value<0 { result += result.isEmpty ? "−":" − " } else if !result.isEmpty { result += " + " }
                if abs(value) != 1 || i == 1 { result += String(abs(value)) }
                if i>1 { result += i==2 ? "x":"x^"+String(i-1) }
            }
            return "Apply d(xⁿ)/dx = n·xⁿ⁻¹ to each term. Constants drop out.\nf′(x) = "+(result.isEmpty ? "0":result)
        }
        guard s.range(of:#"\bx\b|\d\s*\(|[a-z]\s+[a-z]|[0-9]\s+\."#,options:.regularExpression)==nil,
              !s.replacingOccurrences(of:"exp",with:"").contains("x"),
              s.contains(where:{$0.isNumber}), s.contains(where:{"+-*/^(".contains($0)}) else { return nil }
        let value = Formula.value(s,0)
        guard value.isFinite else { return nil }
        return s+" ≈ "+number(value)+"\nEvaluated directly with double precision. Trigonometric inputs use radians."
    }
}

enum AnswerChecks {
    static let label = try! NSRegularExpression(pattern:#"\b(?i:cart|sample|trial|group|object|box|solution|tank|point|case|figure|experiment)\s+(?:[A-Z]|[0-9]+)\b"#)
    static func labels(in text:String)->Set<String> {
        let ns = text as NSString
        return Set(label.matches(in:text,range:NSRange(location:0,length:ns.length)).map{ns.substring(with:$0.range).lowercased()})
    }
    static func evaluate(_ answer:String,passages:[Passage])->[String] {
        var warnings = Set<String>()
        let references = try! NSRegularExpression(pattern:#"\[([0-9]{1,4})\]"#)
        let units = try! NSRegularExpression(pattern:#"(?<![\w.])([-+−]?[0-9]+(?:\.[0-9]+)?(?:[eE][-+]?[0-9]+)?)\s*(kg|mg|g|µg|km|cm|mm|mL|mM|mV|ms|Hz|kJ|mol|m|s|L|J|V|N|K|M|Pa|kPa|W|°C|%)(?!\w)"#)
        let equality = try! NSRegularExpression(pattern:#"^\s*([0-9().+*/^ \-]+)\s*=\s*([0-9().+*/^ \-]+)\s*$"#)
        // Separate successive trailing citations, keeping adjacent [1] [2] together.
        let lines = answer.replacingOccurrences(of:#"(\[\d+\])(?=\s*[,.;:!?]?\s+[^\s\[])"#,with:"$1\n",options:.regularExpression).replacingOccurrences(of:"**",with:"").replacingOccurrences(of:"−",with:"-").components(separatedBy:.newlines)
        for line in lines where line.filled {
            let ns = line as NSString, range = NSRange(location:0,length:ns.length)
            let indices = references.matches(in:line,range:range).compactMap{Int(ns.substring(with:$0.range(at:1)))}
            let cited = indices.filter{$0>0 && $0<=passages.count}
            if indices.count != cited.count { warnings.insert("A citation refers to a passage that was not supplied.") }
            let body = references.stringByReplacingMatches(in:line,range:range,withTemplate:"")
            let value = body as NSString, span = NSRange(location:0,length:value.length)
            if let match = equality.firstMatch(in:body,range:span) {
                let sides = [1,2].map { value.substring(with:match.range(at:$0)) }
                let a = Formula.value(sides[0],0), b = Formula.value(sides[1],0)
                if a.isFinite && b.isFinite && abs(a-b)>1e-9*max(1,abs(a),abs(b)) {
                    warnings.insert("Arithmetic mismatch · "+String(body.prefix(90))+" gives "+TutorCalculation.number(a)+" on the left and "+TutorCalculation.number(b)+" on the right.")
                }
            }
            guard !cited.isEmpty else { continue }
            var support = cited.map{passages[$0-1].body}.joined(separator:"\n")
            let quoted = try! NSRegularExpression(pattern:#"["“]([^"”\n]{8,})["”]"#)
            for quote in quoted.matches(in:body,range:span) {
                let words = value.substring(with:quote.range(at:1))
                if !cited.contains(where:{passages[$0-1].body.contains(words)}) {
                    warnings.insert("Check the quotation against its specific citation · "+String(words.prefix(65)))
                }
            }
            let pieces = CourseFact.split(body)
            if pieces.count>1 && Set(pieces.flatMap{Self.labels(in:$0)}).count>1 {
                for piece in pieces where !Self.labels(in:piece).isEmpty {
                    let refs = cited.map{"[\($0)]"}.joined()
                    warnings.formUnion(evaluate(piece+" "+refs,passages:passages))
                }
            }
            let labels = label.matches(in:body,range:span).map{value.substring(with:$0.range)}
            if labels.count == 1,let entity = labels.first {
                let sentences = CourseFact.split(support)
                let related = sentences.filter { sentence in
                    let src = sentence as NSString
                    return label.matches(in:sentence,range:NSRange(location:0,length:src.length)).contains{src.substring(with:$0.range).lowercased()==entity.lowercased()}
                }
                if related.isEmpty { warnings.insert("Check the label · "+entity+" is absent from its citation.") }
                else { support = related.joined(separator:"\n") }
            }
            support = support.replacingOccurrences(of:"−",with:"-")
            let source = support as NSString
            let quantities = Set(units.matches(in:support,range:NSRange(location:0,length:source.length)).map{ source.substring(with:$0.range(at:1))+" "+source.substring(with:$0.range(at:2)) })
            for match in units.matches(in:body,range:span) {
                let quantity = value.substring(with:match.range(at:1))+" "+value.substring(with:match.range(at:2))
                if !quantities.contains(quantity) { warnings.insert("Quantity missing from the cited passage · "+quantity) }
            }
            let words = Set(Passage.tokens(body))
            if words.count>=4 && words.isDisjoint(with:Set(Passage.tokens(support))) {
                warnings.insert("A cited statement shares no key terms with its source. Check the attribution.")
            }
        }
        return Array(warnings.sorted().prefix(5))
    }
}
