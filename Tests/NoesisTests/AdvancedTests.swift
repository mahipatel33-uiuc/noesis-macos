import Testing
import Foundation
import AppKit
@testable import Noesis

@Test func predictionEngine() throws {
    guard let path = ProcessInfo.processInfo.environment["NOESIS_CHEM_TEST"] else { return }
    let root = URL(fileURLWithPath:path)
    let butane = try GeometryPrediction.predict("CCCC",count:16,root:root)
    #expect(butane.formula == "C4H10" && butane.symbols.count == 14)
    #expect(butane.frames.count>1)
    #expect(butane.frames.map(\.energy).sorted() == butane.frames.map(\.energy))
    let first = try #require(butane.frames.first)
    #expect(first.sdf.contains("$$$$"))
    let bond = try #require(Double(first.measure([0,1]).components(separatedBy:" ")[0]))
    #expect((1.4...1.65).contains(bond))
    let stereo = try GeometryPrediction.predict("CC(O)CC",count:4,root:root)
    #expect(stereo.unspecified == 1)
    #expect(throws:Error.self) { try GeometryPrediction.predict("C1C",count:2,root:root) }
}

@Test func sourceAudit() {
    let page = Passage(id:UUID(),course:UUID(),source:"Physics",body:"The mass is 7 kg.")
    let req = TeachingRequest(question:"What is the mass?",method:.explain,level:"University",passages:[page],context:"",grounding:true)
    #expect(req.audit("“The mass is 7 kg.” [1]").isEmpty)
    let warnings = req.audit("“The mass is 19 kg.” [1]")
    #expect(warnings.contains { $0.contains("quotation") })
    #expect(warnings.contains { $0.contains("numbers") && $0.contains("19") })
    #expect(warnings.contains { $0.contains("Quantity") && $0.contains("19 kg") })
}

@MainActor @Test func localFigure() async throws {
    guard let path = ProcessInfo.processInfo.environment["NOESIS_FIGURE_TEST"] else { return }
    let raster = try #require(NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:640,pixelsHigh:320,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0))
    let context = try #require(NSGraphicsContext(bitmapImageRep:raster))
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = context
    NSColor.white.setFill(); NSBezierPath(rect:NSRect(x:0,y:0,width:640,height:320)).fill()
    for (i,text) in ["A","B","C"].enumerated() {
        let x = CGFloat(100+220*i)
        let box = NSBezierPath(rect:CGRect(x:x-55,y:115,width:110,height:90))
        NSColor.black.setStroke(); box.lineWidth = 4; box.stroke()
        (text as NSString).draw(at:CGPoint(x:x-12,y:141),withAttributes:[.font:NSFont.systemFont(ofSize:32),.foregroundColor:NSColor.black])
        if i<2 {
            let arrow = NSBezierPath()
            arrow.move(to:CGPoint(x:x+55,y:160)); arrow.line(to:CGPoint(x:x+160,y:160))
            arrow.line(to:CGPoint(x:x+140,y:148)); arrow.move(to:CGPoint(x:x+160,y:160));arrow.line(to:CGPoint(x:x+140,y:172))
            arrow.lineWidth = 5; arrow.stroke()
        }
    }
    NSGraphicsContext.restoreGraphicsState()
    var figure = StudyFigure(image:try #require(raster.cgImage),name:"Test diagram")
    let data = try figure.png()
    figure.box = CGRect(x:0.25,y:0,width:0.5,height:1)
    #expect(figure.selected.width == 320)
    let request = TeachingRequest(question:"Read each box. List the arrows in order and identify the middle box.",method:.explain,level:"University",passages:[],context:"",grounding:false)
    let result = try await OnDeviceRun(root:URL(fileURLWithPath:path)).generate(request.visionPrompt,image:data)
    print("Synthetic image answer",result.prefix(450))
    #expect(result.range(of:#"\bB\b"#,options:.regularExpression) != nil)
    #expect(result.range(of:#"\bA\b"#,options:.regularExpression) != nil && result.range(of:#"\bC\b"#,options:.regularExpression) != nil)
}

@Test func massActionAndDiprotic() {
    let batch = Experiment.network.run([2,1.5,298,0.8,0.25,0])
    #expect(batch.samples.allSatisfy{$0.values[6]<1e-11 && $0.values[3]==0})
    let end = batch.samples.last!.values
    #expect(abs(end[2]/(end[0]*end[1])-3.2)<1e-6)
    let hot = Experiment.network.run([5,5,335,2,1,1])
    #expect(hot.samples.allSatisfy{$0.values[6]<1e-11 && $0.values.prefix(4).allSatisfy{$0 >= 0}})
    let curve = Experiment.diprotic.run(Experiment.diprotic.defaults).samples
    #expect(curve[200].x == 25 && curve[400].x == 50)
    #expect(abs(curve[200].values[0]-5)<0.02)
    for s in curve {
        let v = s.values,h = pow(10,-v[0])
        #expect(abs(v[1]+v[2]+v[3]-2500/(25+s.x))<1e-8)
        #expect(abs(h+0.1*s.x/(25+s.x)-1e-14/h-(v[2]+2*v[3])/1000)<1e-10)
    }
}
