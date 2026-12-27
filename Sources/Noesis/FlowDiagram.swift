import Foundation
import CoreGraphics
import simd

enum CrossingChoice:String,CaseIterable {
    case unknown = "Unsure"
    case separate = "Separate"
    case joined = "Joined"
}

struct FlowDiagram {
    typealias Point = FlowCheck.Point
    typealias Edge = FlowCheck.Edge
    struct Line {
        let edge:Edge
        let start:Point
        let end:Point
    }
    struct Crossing {
        let center:Point
        var members:Set<Int>
        let possibleDot:Bool
    }
    let lines:[Line]
    var crossings:[Crossing] = []
    let duplicates:[String]
    var crowded = false

    init(lines:[Line],pixels:FlowCheck,duplicates:[String] = []) {
        self.lines = lines
        self.duplicates = duplicates
        func cross(_ u:Point,_ v:Point)->Double { u.x*v.y-u.y*v.x }
        outer: for i in lines.indices {
            let a = lines[i], u = a.end-a.start
            for j in (i+1)..<lines.count {
                let b = lines[j], v = b.end-b.start
                let det = cross(u,v)
                guard abs(det)>0.0001 else { continue }
                let t = cross(b.start-a.start,v)/det, s = cross(b.start-a.start,u)/det
                // Exclude shared box ports and intersections inside arrowheads.
                guard min(t,1-t)*simd_length(u)>8,min(s,1-s)*simd_length(v)>8 else { continue }
                let center = a.start+t*u
                if let k = crossings.firstIndex(where:{simd_distance($0.center,center)<3}) {
                    crossings[k].members.formUnion([i,j])
                    continue
                }
                guard crossings.count<24 else { crowded = true; break outer }
                // Only suggest a dot when the intersection is thicker than both lines.
                let directions = [simd_normalize(u),simd_normalize(v)]
                var thickness = 0
                for d in directions {
                    let normal = Point(-d.y,d.x)
                    for side in [-1.0,1.0] {
                        let sample = center+side*16*d
                        var radius = 0
                        for offset in -10...10 where pixels.dark(sample+Double(offset)*normal) {
                            radius = max(radius,abs(offset))
                        }
                        thickness = max(thickness,radius)
                    }
                }
                let ring = Double(max(5,thickness+3))
                let solid = (0..<20).allSatisfy { index in
                    let angle = Double(index)*Double.pi/10
                    return pixels.dark(center+ring*Point(cos(angle),sin(angle)))
                }
                crossings.append(Crossing(center:center,members:[i,j],possibleDot:solid))
            }
        }
        crossings.sort{ $0.center.y == $1.center.y ? $0.center.x<$1.center.x : $0.center.y<$1.center.y }
    }
    func title(_ index:Int)->String {
        var name = "Junction "+String(index+1)
        while lines.contains(where:{$0.edge.from==name || $0.edge.to==name}) { name += "·" }
        return name
    }
    func key(_ index:Int)->String {
        let c = crossings[index]
        return "\(Int(c.center.x.rounded())),\(Int(c.center.y.rounded())) "+crossingLines(index)
    }
    func crossingLines(_ index:Int)->String {
        crossings[index].members.sorted().map{lines[$0].edge.text}.joined(separator:" / ")
    }
    func graph(_ choices:[String:CrossingChoice])->[Edge] {
        var seen = Set<Edge>()
        var links:[Edge] = []
        for (i,line) in lines.enumerated() {
            var order:[Int] = []
            for k in crossings.indices where crossings[k].members.contains(i) && choices[key(k)] == .joined {
                order.append(k)
            }
            order.sort{simd_distance_squared(crossings[$0].center,line.start)<simd_distance_squared(crossings[$1].center,line.start)}
            let names = [line.edge.from]+order.map(title)+[line.edge.to]
            for (from,to) in zip(names,names.dropFirst()) {
                let edge = Edge(from:from,to:to)
                if seen.insert(edge).inserted { links.append(edge) }
            }
        }
        return links
    }
    func warnings(_ choices:[String:CrossingChoice])->[String] {
        var checks:[String] = []
        let unresolved = crossings.indices.filter{(choices[key($0)] ?? .unknown) == .unknown}
        if !unresolved.isEmpty { checks.append("Unresolved crossings · "+unresolved.map{String($0+1)}.joined(separator:", ")+". Paths stay separate until you confirm a junction.") }
        if crowded { checks.append("Only 24 intersections can be reviewed at once. Crop a smaller area.") }
        if !duplicates.isEmpty { checks.append("Repeated labels excluded from tracing · "+duplicates.prefix(5).joined(separator:", ")) }
        return checks
    }
    func evidence(_ choices:[String:CrossingChoice])->String {
        let edges = graph(choices)
        guard !edges.isEmpty else { return "No clear boxed arrows detected. Inspect the image manually." }
        let summary = "Possible arrows from pixels · "+edges.prefix(24).map(\.text).joined(separator:", ")
        let notes = crossings.indices.prefix(12).map { i -> String in
            let mode = choices[key(i)] ?? .unknown
            let status = mode == .unknown ? "uncertain, do not assume a connection" : (mode == .joined ? "user confirmed "+title(i) : "user confirmed separate paths")
            return "Crossing \(i+1) · "+crossingLines(i)+" · "+status
        }
        return ([summary]+notes).joined(separator:"\n")
    }
}

extension FlowDiagram {
    // Verify explicit route claims across distinct crossing branches.
    func unsupported(_ answer:String,choices:[String:CrossingChoice])->[String] {
        guard !crossings.isEmpty else { return [] }
        let links = graph(choices)
        let text = answer.replacingOccurrences(of:"->",with:"→").replacingOccurrences(of:"**",with:"")
        var result = Set<String>()
        for c in crossings {
            for i in c.members {
                for j in c.members where i != j {
                    let source = lines[i].edge.from,target = lines[j].edge.to
                    guard source != target else { continue }
                    let pattern = #"(?i)(?<!\w)"#+NSRegularExpression.escapedPattern(for:source)+#"\s*(?:→|points to|leads to|flows to|reaches|connects to)\s*"#+NSRegularExpression.escapedPattern(for:target)+#"(?!\w)"#
                    if text.range(of:pattern,options:.regularExpression) != nil && FlowCheck.routes(links,from:source,to:target).isEmpty {
                        result.insert("The reviewed arrows do not show a route from "+source+" to "+target+". Check the crossing.")
                    }
                }
            }
        }
        return Array(result.sorted().prefix(4))
    }
}

extension FlowDiagram {
    func trace(_ question:String,choices:[String:CrossingChoice])->String? {
        let q = question.trimmingCharacters(in:.whitespacesAndNewlines).lowercased()
        let expression = try! NSRegularExpression(pattern:#"^(?:trace (?:from )?(.+?) to (.+?)|can (.+?) reach (.+?))\??$"#)
        let ns = q as NSString
        guard let match = expression.firstMatch(in:q,range:NSRange(location:0,length:ns.length)) else { return nil }
        let offset = match.range(at:1).location==NSNotFound ? 3:1
        let names = Set(lines.flatMap{[$0.edge.from,$0.edge.to]})
        func unique(_ group:Int)->String? {
            let matches = names.filter{$0.lowercased()==ns.substring(with:match.range(at:group))}
            return matches.count==1 ? matches.first:nil
        }
        guard let start = unique(offset),let end = unique(offset+1),start != end else { return nil }
        let paths = FlowCheck.routes(graph(choices),from:start,to:end)
        let uncertain = crossings.indices.contains{ (choices[key($0)] ?? .unknown) == .unknown }
        let prefix = uncertain ? "Unconfirmed crossings are treated as separate.\n":""
        if paths.isEmpty {
            return prefix+"No directed route from "+start+" to "+end+" was found in the detected arrows. Check for missed connections."
        }
        return prefix+"Shortest detected routes · up to six shown\n"+paths.map{$0.joined(separator:" → ")}.joined(separator:"\n")
    }
}
