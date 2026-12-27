import AppKit
import Testing
@testable import Noesis

@Test func splitBounds() throws {
    let ctx = try #require(CGContext(data:nil,width:401,height:225,bitsPerComponent:8,bytesPerRow:0,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue))
    let image = try #require(ctx.makeImage())
    let columns = try FigureLayout.columns.panels(image)
    let rows = try FigureLayout.rows.panels(image)
    #expect(columns.map{$0.image.width} == [200,201])
    #expect(rows.map{$0.image.height} == [112,113])
    #expect(rows.allSatisfy{$0.image.width==401})
    #expect(columns.allSatisfy{$0.image.height==225})
    #expect(!FigureAnalysis.clean("<|im_start|><__media__>").contains("<|"))
}

@MainActor @Test func pairedCharts() async throws {
    guard ProcessInfo.processInfo.environment["NOESIS_VISION_TEST"]=="1",
          let path = ProcessInfo.processInfo.environment["NOESIS_FIGURE_TEST"] else { return }
    let raster = try #require(NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:1500,pixelsHigh:650,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0))
    let ctx = try #require(NSGraphicsContext(bitmapImageRep:raster))
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = ctx
    NSColor.white.setFill()
    NSBezierPath(rect:CGRect(x:0,y:0,width:1500,height:650)).fill()
    for side in 0...1 {
        let x = CGFloat(750*side+110)
        let style:[NSAttributedString.Key:Any] = [.font:NSFont.systemFont(ofSize:42),.foregroundColor:NSColor.black]
        ((side==0 ? "North station":"South station") as NSString).draw(at:CGPoint(x:x+135,y:550),withAttributes:style)
        ("Time" as NSString).draw(at:CGPoint(x:x+220,y:15),withAttributes:style)
        let axes = NSBezierPath()
        axes.move(to:CGPoint(x:x,y:510)); axes.line(to:CGPoint(x:x,y:90)); axes.line(to:CGPoint(x:x+550,y:90))
        NSColor.black.setStroke(); axes.lineWidth = 5; axes.stroke()
        let line = NSBezierPath()
        line.move(to:CGPoint(x:x+15,y:side==0 ? 125:470))
        line.line(to:CGPoint(x:x+520,y:side==0 ? 470:125))
        NSColor.blue.setStroke(); line.lineWidth = 12; line.stroke()
    }
    NSGraphicsContext.restoreGraphicsState()
    let diagram = StudyFigure(image:try #require(raster.cgImage),name:"Stations",layout:.columns)
    let question = TeachingRequest(question:"For each station, state whether the blue line increases or decreases over time. Name each station first.",method:.explain,level:"University",passages:[],context:"",grounding:false)
    let response = try await FigureAnalysis.analyze(diagram,request:question,root:URL(fileURLWithPath:path)){print($0)}
    print("Chart notes",response.observations,"Chart comparison",response.answer)
    let text = response.answer.lowercased()
    #expect(response.observations.lowercased().contains("top left · north"))
    #expect(response.observations.lowercased().contains("top right · south"))
    #expect(text.range(of:#"north[^.\n]{0,85}(increas|ris|upward)"#,options:.regularExpression) != nil)
    #expect(text.range(of:#"south[^.\n]{0,85}(decreas|fall|downward|declin)"#,options:.regularExpression) != nil)
}

@Test func trendChecks() {
    let notes = ["Left panel · North station rises.","Right panel · South station falls."]
    let labels = ["top right · South station","top left · North station"]
    func check(_ answer:String)->[String] { FigureAnalysis.trendConflicts(notes:notes,answer:answer,labels:labels) }
    #expect(check("North station increases. South station decreases.").isEmpty)
    #expect(check("North station decreases. South station increases.").count==2)
    #expect(check("North station does not decrease. South station is unclear.").isEmpty)
}

@Test func branchGeometry() throws {
    let url = try #require(Bundle.module.url(forResource:"Branch",withExtension:"png",subdirectory:"Fixtures"))
    let figure = try StudyFigure.read(url)
    let grid = try FigureLayout.grid.panels(figure.image,split:CGPoint(x:0.4,y:0.6))
    #expect(grid.map{$0.image.width}==[312,468,312,468])
    #expect(grid.map{$0.image.height}==[276,276,184,184])
    let checker = try #require(FlowCheck(figure.image))
    let fixtures = [("Source",100,230),("North",390,105),("South",390,355),("Sink",680,230)]
    let labels = fixtures.map{ name,x,y in FlowCheck.Label(name:name,bounds:CGRect(x:Double(x-32)/780,y:Double(y-12)/460,width:64.0/780,height:24.0/460)) }
    let expected:Set<String> = ["Source → North","Source → South","North → Sink","South → Sink"]
    let edges = checker.edges(labels)
    #expect(Set(edges.map(\.text))==expected)
    #expect(FlowCheck.reversed("North → Source and Sink -> South",edges:edges).count==2)
    #expect(FlowCheck.reversed("Source → North → Sink",edges:edges).isEmpty)
    if ProcessInfo.processInfo.environment["NOESIS_VISION_TEST"]=="1" {
        let recognized = FigureLabels.read(figure.image)
        let detected = checker.edges(recognized.nodes)
        print("Branch",recognized.display,detected.map(\.text))
        #expect(Set(detected.map(\.text))==expected)
    }
}

@Test func traceRoutes() {
    let edges = [("A","B"),("A","C"),("B","D"),("C","D"),("B","A"),("D","E")].map{FlowCheck.Edge(from:$0.0,to:$0.1)}
    #expect(FlowCheck.routes(edges,from:"A",to:"D")==[["A","B","D"],["A","C","D"]])
    #expect(FlowCheck.routes(edges,from:"D",to:"A").isEmpty)
    #expect(FlowCheck.routes(edges,from:"A",to:"E").count==2)
    #expect(FlowCheck.routes(edges+[FlowCheck.Edge(from:"A",to:"D")],from:"A",to:"D")==[["A","D"]])
}

@MainActor @Test func branchingInterpretation() async throws {
    guard ProcessInfo.processInfo.environment["NOESIS_VISION_TEST"]=="1",
          let path = ProcessInfo.processInfo.environment["NOESIS_FIGURE_TEST"] else { return }
    let url = try #require(Bundle.module.url(forResource:"Branch",withExtension:"png",subdirectory:"Fixtures"))
    var figure = try StudyFigure.read(url)
    figure.flow = true
    let request = TeachingRequest(question:"Which two boxes are directly reached from Source, and where do those two branches meet? Name the boxes.",method:.explain,level:"University",passages:[],context:"",grounding:false)
    let result = try await FigureAnalysis.analyze(figure,request:request,root:URL(fileURLWithPath:path)) {print($0)}
    print("Branch interpretation",result.answer,result.checks)
    #expect(result.observations.contains("Source → North") && result.observations.contains("Source → South"))
    #expect(["north","south","sink"].allSatisfy{result.answer.lowercased().contains($0)})
    #expect(!result.checks.contains{$0.contains("Check the direction")})
}

@Test func ambiguousConnectorsAndGridCoverage() throws {
    let ctx = try #require(CGContext(data:nil,width:401,height:225,bitsPerComponent:8,bytesPerRow:0,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue))
    ctx.setFillColor(CGColor(gray:1,alpha:1))
    ctx.fill(CGRect(x:0,y:0,width:401,height:225))
    ctx.setStrokeColor(CGColor(gray:0,alpha:1)); ctx.setLineWidth(4)
    ctx.move(to:CGPoint(x:40,y:112)); ctx.addLine(to:CGPoint(x:360,y:112)); ctx.strokePath()
    let image = try #require(ctx.makeImage())
    let check = try #require(FlowCheck(image))
    #expect(check.direction(SIMD2(40,112),SIMD2(360,112),scale:32)==0)
    let panels = try FigureLayout.grid.panels(image)
    #expect(panels.map{$0.name}==["Top left","Top right","Bottom left","Bottom right"])
    #expect(panels.reduce(0){$0+$1.image.width*$1.image.height}==401*225)
    let tiny = try #require(image.cropping(to:CGRect(x:0,y:0,width:44,height:40)))
    #expect(throws:Error.self) { try FigureLayout.grid.panels(tiny) }
}

@Test func crossedArrows() throws {
    for name in ["Crossing","Junction"] {
        let url = try #require(Bundle.module.url(forResource:name,withExtension:"png",subdirectory:"Fixtures"))
        var figure = try StudyFigure.read(url)
        let checker = try #require(FlowCheck(figure.image))
        let nodes = [("Amber",120,110),("Blue",120,370),("Lake",780,110),("Hill",780,370)]
        var labels = nodes.map{ text,x,y in FlowCheck.Label(name:text,bounds:CGRect(x:Double(x-30)/900,y:Double(y-12)/480,width:60.0/900,height:24.0/480)) }
        if ProcessInfo.processInfo.environment["NOESIS_VISION_TEST"]=="1" {
            let ocr = FigureLabels.read(figure.image)
            print(name,ocr.display)
            labels = ocr.nodes
        }
        let diagram = checker.diagram(labels)
        #expect(diagram.lines.map(\.edge.text)==["Amber → Hill","Blue → Lake"])
        let mark = try #require(diagram.crossings.first)
        #expect(diagram.crossings.count==1 && mark.possibleDot==(name=="Junction"))
        #expect(!diagram.warnings([:]).isEmpty)
        let separate = [diagram.key(0):CrossingChoice.separate]
        let joined = [diagram.key(0):CrossingChoice.joined]
        #expect(diagram.warnings(separate).isEmpty)
        #expect(FlowCheck.routes(diagram.graph(separate),from:"Amber",to:"Lake").isEmpty)
        #expect(FlowCheck.routes(diagram.graph(joined),from:"Amber",to:"Lake")==[["Amber","Junction 1","Lake"]])
        #expect(!diagram.unsupported("Amber → Lake",choices:separate).isEmpty)
        #expect(diagram.unsupported("Amber → Lake",choices:joined).isEmpty)
        figure.choices = joined
        figure.box = CGRect(x:0.1,y:0.1,width:0.8,height:0.8)
        #expect(figure.choices.isEmpty)
    }
}

@Test func intersectingPlots() throws {
    let url = try #require(Bundle.module.url(forResource:"Curves",withExtension:"png",subdirectory:"Fixtures"))
    let chart = CurveCheck(try StudyFigure.read(url).image)
    print(chart.summary)
    #expect(chart.traces.count==2)
    #expect(chart.traces.first{$0.name=="Red"}?.trend=="ends higher")
    #expect(chart.traces.first{$0.name=="Blue"}?.trend=="ends lower")
    #expect(chart.swaps.count==1)
    let swap = try #require(chart.swaps.first)
    #expect(abs(swap.x-0.5)<0.02)
    let other = try #require(Bundle.module.url(forResource:"Crossing",withExtension:"png",subdirectory:"Fixtures"))
    let flowchart = try StudyFigure.read(other)
    #expect(CurveCheck(flowchart.image).traces.isEmpty)
}

@Test func reviewedRouteAnswer() async throws {
    guard ProcessInfo.processInfo.environment["NOESIS_VISION_TEST"]=="1" else { return }
    let url = try #require(Bundle.module.url(forResource:"Crossing",withExtension:"png",subdirectory:"Fixtures"))
    var figure = try StudyFigure.read(url)
    figure.flow = true
    let flow = try #require(FlowCheck(figure.image)).diagram(FigureLabels.read(figure.image).nodes)
    let key = try #require(flow.crossings.indices.first.map{flow.key($0)})
    let question = TeachingRequest(question:"Can Amber reach Lake?",method:.explain,level:"University",passages:[],context:"",grounding:false)
    for mode in CrossingChoice.allCases {
        figure.choices = [key:mode]
        let result = try await FigureAnalysis.analyze(figure,request:question,root:FileManager.default.temporaryDirectory){_ in }
        #expect(result.direct)
        #expect(result.checks.isEmpty == (mode != .unknown))
        #expect(result.answer.contains("Amber → Junction 1 → Lake") == (mode == .joined))
        #expect(result.answer.contains("No directed route") == (mode != .joined))
    }
}
