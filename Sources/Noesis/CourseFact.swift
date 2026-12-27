import Foundation

// Match explicit measurements in indexed text, preserving the clauses used.
struct CourseFact {
    let response:String
    let checks:[String]
    var evidence:[String] = []
    struct Reading {
        let value:Decimal
        let unit:String
        let citation:String
        let clause:String
    }
    static let comparison = try! NSRegularExpression(pattern:"^(?:compare (?:the )?|what is the (?:absolute )?difference in (?:the )?)("+properties+")(?:es|s)? (?:of|between) ("+entity+") (?:and|with|vs\\.?) ("+entity+")\\??$",options:.caseInsensitive)
    static func request(_ question:String)->(String,[String])? {
        let q = question.trimmingCharacters(in:.whitespacesAndNewlines) as NSString
        let range = NSRange(location:0,length:q.length)
        for pattern in [query,comparison] {
            if let match = pattern.firstMatch(in:q as String,range:range) {
                return (q.substring(with:match.range(at:1)).lowercased(),(2..<match.numberOfRanges).map{q.substring(with:match.range(at:$0))})
            }
        }
        return nil
    }
    static func canonical(_ number:String,_ unit:String)->(Decimal,String)? {
        let raw = number.replacingOccurrences(of:"−",with:"-")
        guard raw.count<=28,let d = Double(raw),d.isFinite,abs(d)<=1e18,(d==0 || abs(d)>=1e-12),
              let value = Decimal(string:raw,locale:Locale(identifier:"en_US_POSIX")),NSDecimalNumber(decimal:value).doubleValue==d else { return nil }
        let more:[String:(String,Double)] = ["kPa":("Pa",1000),"mV":("V",0.001),"mA":("A",0.001),"kHz":("Hz",1000)]
        if let (base,scale) = TutorCalculation.scales[unit] ?? more[unit] {
            return (value*Decimal(scale),base)
        }
        return (value,unit)
    }
    static let properties = "(?:mass|temperature|volume|length|height|distance|duration|pressure|speed|velocity|energy|voltage|current|frequency)"
    static let entity = #"(?:cart|sample|trial|group|object|box|solution|tank|point|case|figure|experiment)\s+(?:[A-Z]|[0-9]+)"#
    static let query = try! NSRegularExpression(pattern:"^(?:what (?:is|was)|give|find) (?:the )?("+properties+") of ("+entity+")\\??$",options:.caseInsensitive)
    static let clauses = try! NSRegularExpression(pattern:#"(?i)(?:[.!?;]\s+|(?:\band\b|\bwhile\b|\bwhereas\b|,)\s+(?="#+entity+#"\b))"#)

    static func split(_ text:String)->[String] {
        let ns = text as NSString
        return clauses.stringByReplacingMatches(in:text,range:NSRange(location:0,length:ns.length),withTemplate:"\n").components(separatedBy:.newlines)
    }

    static func reader(_ property:String,_ label:String)->(String,String)->Reading? {
        let name = NSRegularExpression.escapedPattern(for:label)
        let patterns = [
            name+#"\s+(?:has|had)\s+(?:a\s+)?"#+property+#"(?:\s+of)?"#,
            name+#"(?:['’]s)?\s+"#+property+#"(?:\s+(?:is|was))?"#,
            #"(?:the\s+)?"#+property+#"\s+of\s+"#+name+#"\s+(?:is|was)"#
        ]+(property=="mass" ? [name+#"\s+(?:weighs|weighed)"#] : [])
        let regex = try! NSRegularExpression(pattern:#"^\s*(?i:"#+patterns.joined(separator:"|")+#")\s*[:=]?\s*([-+−]?[0-9]+(?:\.[0-9]+)?(?:[eE][-+]?[0-9]+)?)\s*([a-zA-Zµμ°/]+)\.?\s*$"#)
        let units:[String:Set<String>] = [
            "mass":["kg","g","mg","µg"],"temperature":["K","°C","°F"],"volume":["L","mL","µL"],
            "duration":["h","min","s","ms"],"pressure":["Pa","kPa","atm"],"speed":["m/s","km/h"],
            "velocity":["m/s","km/h"],"energy":["J","kJ"],"voltage":["V","mV"],"current":["A","mA"],"frequency":["Hz","kHz"]
        ]
        let allowed = units[property] ?? ["mm","cm","m","km"]
        return { line,citation in
            let ns = line as NSString
            guard let found = regex.firstMatch(in:line,range:NSRange(location:0,length:ns.length)) else { return nil }
            let unit = ns.substring(with:found.range(at:2))
            guard allowed.contains(unit),let (value,base) = canonical(ns.substring(with:found.range(at:1)),unit) else { return nil }
            return Reading(value:value,unit:base,citation:citation,clause:line.trimmingCharacters(in:.whitespaces))
        }
    }

    static func find(_ question:String,course:Course,pinned:UUID?) -> CourseFact? {
        guard request(question) != nil else { return nil }
        var docs = (course.pages ?? []).filter{pinned==nil || pinned==$0.id}.map {
            Passage(id:$0.id,course:course.id,source:course.name+" · "+$0.citation,body:$0.text)
        }
        if pinned==nil && course.notes.filled {
            docs.append(Passage(id:course.id,course:course.id,source:course.name+" · Course notes",body:course.notes))
        }
        return find(question,passages:docs)
    }

    static func find(_ question:String,passages:[Passage])->CourseFact? {
        guard let (property,labels) = request(question) else { return nil }
        let readers = labels.map{reader(property,$0)}
        var readings = Array(repeating:[Reading](),count:labels.count)
        for passage in passages {
            if Task.isCancelled { return nil }
            for line in split(passage.body) where line.utf8.count<512 {
                for i in readers.indices where readings[i].count<3 {
                    guard let item = readers[i](line,passage.source) else { continue }
                    if !readings[i].contains(where:{$0.value==item.value && $0.unit==item.unit}) {
                        readings[i].append(item)
                    }
                }
            }
        }
        var excerpts:[String] = [], lines:[String] = [], issues:[String] = []
        for i in labels.indices {
            if readings[i].isEmpty { issues.append("No explicit "+property+" found for "+labels[i]+". Check the label or source page.") }
            if readings[i].count>1 { issues.append("Different readings for "+labels[i]+". Check units and conditions before choosing a value.") }
            for item in readings[i] {
                excerpts.append(item.citation+"\n"+item.clause)
                lines.append(item.clause+" [\(excerpts.count)]")
            }
        }
        if issues.isEmpty && labels.count==2 {
            let a = readings[0][0], b = readings[1][0]
            if a.unit==b.unit {
                let difference = max(a.value,b.value)-min(a.value,b.value)
                let relation = a.value==b.value ? "Equal values" : (a.value>b.value ? labels[0]:labels[1])+" has the larger value"
                lines.append("In "+a.unit+" · "+labels[0]+" = "+String(describing:a.value)+", "+labels[1]+" = "+String(describing:b.value))
                lines.append(relation+". Absolute difference ≈ "+String(describing:difference)+" "+a.unit)
            } else { issues.append("These units require a conversion outside this lookup. No difference was calculated.") }
        }
        if lines.isEmpty { lines.append("Try a page with an explicit label, measurement and unit.") }
        return CourseFact(response:lines.joined(separator:"\n"),checks:issues,evidence:excerpts)
    }
}
