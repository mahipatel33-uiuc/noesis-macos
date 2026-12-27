import SwiftUI

extension FlowCheck {
    // Shortest simple directed paths. Retain predecessors rather than expanding cycles.
    static func routes(_ edges:[Edge],from:String,to:String)->[[String]] {
        guard from != to else { return [] }
        var queue = [from],distance = [from:0],prior:[String:[String]] = [:]
        var i = 0
        while i<queue.count {
            let current = queue[i]; i += 1
            let depth = (distance[current] ?? 0)+1
            for edge in edges where edge.from==current {
                if distance[edge.to]==nil { distance[edge.to] = depth; queue.append(edge.to) }
                if distance[edge.to]==depth { prior[edge.to,default:[]].append(current) }
            }
        }
        var result:[[String]] = []
        func visit(_ current:String,_ suffix:[String]) {
            guard result.count<6 else { return }
            if current==from { result.append([current]+suffix); return }
            for parent in prior[current] ?? [] { visit(parent,[current]+suffix) }
        }
        visit(to,[])
        return result
    }
}

struct FlowPreview:View {
    let figure:StudyFigure
    @Binding var question:String
    @Binding var choices:[String:CrossingChoice]
    @State private var diagram:FlowDiagram?
    @State private var finished = false
    @State private var start = ""
    @State private var end = ""
    var body:some View {
        VStack(alignment:.leading,spacing:6) {
            if let diagram {
                let edges = diagram.graph(choices)
                if !diagram.crossings.isEmpty {
                    CrossingReview(diagram:diagram,image:figure.selected,choices:$choices)
                }
                ForEach(diagram.warnings(choices),id:\.self) { text in
                    Text(text).font(.caption).foregroundStyle(Color.rose)
                }
                if edges.isEmpty {
                    Text("No clear arrows detected. Check that the labels, boxes and arrowheads fit inside the selection.").foregroundStyle(Color.rose)
                } else {
                    let names = Set(diagram.lines.flatMap{[$0.edge.from,$0.edge.to]}).sorted()
                    Text("Possible arrows · pixel check").bold()
                    Text(verbatim:edges.map(\.text).joined(separator:"   •   ")).textSelection(.enabled)
                    HStack {
                        Picker("Trace from",selection:$start) {
                            ForEach(names,id:\.self){ Text(verbatim:$0).tag($0) }
                        }
                        Picker("To",selection:$end) {
                            ForEach(names,id:\.self){ Text(verbatim:$0).tag($0) }
                        }
                        Button("Ask about route") { question = "Can "+start+" reach "+end+"?" }.disabled(start==end)
                        Button("Reverse") { (start,end) = (end,start) }
                    }
                    let routes = FlowCheck.routes(edges,from:start,to:end)
                    if routes.isEmpty {
                        Text(start==end ? "Choose two different boxes.":"No directed route in the detected arrows. Check for missing links.").foregroundStyle(Color.sea)
                    } else {
                        Text("Shortest routes · up to six shown").font(.caption)
                        Text(verbatim:routes.map{$0.joined(separator:" → ")}.joined(separator:"\n")).foregroundStyle(Color.bio).textSelection(.enabled)
                    }
                }
            } else if finished {
                Text("Select a larger area for arrow tracing.").foregroundStyle(Color.rose)
            } else {
                HStack { ProgressView().controlSize(.small); Text("Checking boxes and arrowheads…") }
            }
        }.task(id:figure.box) {
            diagram = nil; finished = false
            do {
                try await Task.sleep(for:.milliseconds(240))
                let region = figure.selected
                let result = await Task.detached {
                    let labels = FigureLabels.read(region)
                    return FlowCheck(region)?.diagram(labels.nodes)
                }.value
                try Task.checkCancellation()
                let found = result?.lines.map(\.edge) ?? []
                let sources = Set(found.map(\.from)),targets = Set(found.map(\.to))
                start = sources.subtracting(targets).sorted().first ?? found.first?.from ?? ""
                end = targets.subtracting(sources).sorted().first ?? found.first?.to ?? ""
                diagram = result; finished = true
            } catch { return }
        }
    }
}

struct CrossingReview:View {
    let diagram:FlowDiagram
    let image:CGImage
    @Binding var choices:[String:CrossingChoice]
    @State private var position = 0
    var body:some View {
        let index = min(position,diagram.crossings.count-1)
        let mark = diagram.crossings[index]
        let key = diagram.key(index)
        let point = mark.center
        let rect = CGRect(x:point.x-48,y:point.y-48,width:96,height:96).integral
        HStack(spacing:14) {
            if let crop = image.cropping(to:rect) {
                Image(decorative:crop,scale:1).resizable().interpolation(.none).scaledToFit()
                    .frame(width:132,height:132).background(Color.midnight,in:.rect(cornerRadius:8))
                    .accessibilityLabel("Magnified crossing")
            }
            VStack(alignment:.leading,spacing:6) {
                HStack {
                    Text("Crossing \(index+1) of \(diagram.crossings.count)").bold()
                    if diagram.crossings.count>1 {
                        Button("Previous") { position -= 1 }.disabled(index==0)
                        Button("Next") { position += 1 }.disabled(index+1==diagram.crossings.count)
                    }
                }
                Text(verbatim:diagram.crossingLines(index)).textSelection(.enabled)
                Text(mark.possibleDot ? "Possible dot. Check the legend before joining." : "Check the legend. A crossing alone does not establish a junction.").font(.caption)
                Picker("Connection",selection:Binding(get:{choices[key] ?? .unknown},set:{choices[key] = $0})) {
                    ForEach(CrossingChoice.allCases,id:\.self){Text($0.rawValue).tag($0)}
                }.pickerStyle(.segmented)
            }
        }
    }
}
