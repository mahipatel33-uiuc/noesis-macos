import Testing
import Foundation
import AppKit
import PDFKit
@testable import Noesis

@Test func powerPointTextInPresentationOrder() throws {
    let root = FileManager.default.temporaryDirectory.appending(path:UUID().uuidString)
    defer { try? FileManager.default.removeItem(at:root) }
    for path in ["ppt/slides","ppt/_rels"] {
        try FileManager.default.createDirectory(at:root.appending(path:path),withIntermediateDirectories:true)
    }
    let files = ["ppt/presentation.xml":"<p:presentation xmlns:p='p' xmlns:r='r'><p:sldId r:id='r2'/><p:sldId r:id='r1'/></p:presentation>",
                 "ppt/_rels/presentation.xml.rels":"<Relationships><Relationship Id='r1' Target='slides/slide1.xml'/><Relationship Id='r2' Target='slides/slide2.xml'/></Relationships>",
                 "ppt/slides/slide1.xml":"<a:p xmlns:a='a'><a:t>Second concept</a:t></a:p>",
                 "ppt/slides/slide2.xml":"<a:p xmlns:a='a'><a:t>First concept</a:t></a:p>"]
    for (name,body) in files { try body.write(to:root.appending(path:name),atomically:true,encoding:.utf8) }
    let p = Process()
    p.executableURL = URL(fileURLWithPath:"/usr/bin/zip")
    p.currentDirectoryURL = root
    p.arguments = ["-qr","slides.pptx","ppt"]
    try p.run(); p.waitUntilExit()
    let pages = try SourcePage.read(root.appending(path:"slides.pptx"))
    #expect(pages.map(\.text) == ["First concept\n","Second concept\n"])
}
@MainActor @Test func pdfText() throws {
    let url = FileManager.default.temporaryDirectory.appending(path:UUID().uuidString+".pdf")
    defer { try? FileManager.default.removeItem(at:url) }
    var box = CGRect(x:0,y:0,width:450,height:180)
    let context = try #require(CGContext(url as CFURL,mediaBox:&box,nil))
    for name in ["Chapter 1","Unit 2"] {
        context.beginPDFPage(nil)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext:context,flipped:false)
        (name as NSString).draw(at:CGPoint(x:10,y:30),withAttributes:[.font:NSFont.systemFont(ofSize:16)])
        NSGraphicsContext.restoreGraphicsState()
        context.endPDFPage()
    }
    context.closePDF()
    let result = try SourcePage.read(url)
    #expect(SourcePage.search("Unit",in:result).first?.number == 2)
}

@Test func outlineScopes() {
    let source = URL(fileURLWithPath:"/a.pdf")
    let pages = [SourcePage(source:source,number:1,text:"Unit 2\nChapter 3\nTopic: Motion\nObjective: Compare directions"),
                 SourcePage(source:source,number:2,text:"Subtopic: Velocity\nPrerequisite: Motion"),
                 SourcePage(source:URL(fileURLWithPath:"/b.pdf"),number:1,text:"Topic: Circuits")]
    let rows = OutlineEntry.extract(pages)
    #expect(rows.count == 3 && rows[0].objective.contains("directions"))
    #expect(rows[1].path == "Unit 2 › Chapter 3 › Motion")
    #expect(rows[2].path.isEmpty)
    let course = UUID(), prior = Topic(course:course,title:"Motion")
    #expect(rows[1].draft(course:course,topics:[prior]).prerequisites == [prior.id])
    #expect(rows[1].draft(course:UUID(),topics:[prior]).prerequisites == [])
}

@MainActor @Test func scanPrintedQuestion() throws {
    guard ProcessInfo.processInfo.environment["NOESIS_VISION_TEST"] == "1" else { return }
    let file = FileManager.default.temporaryDirectory.appending(path:UUID().uuidString+".png")
    defer { try? FileManager.default.removeItem(at:file) }
    let raster = try #require(NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:1100,pixelsHigh:240,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0))
    let ctx = try #require(NSGraphicsContext(bitmapImageRep:raster))
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = ctx
    NSColor.white.setFill()
    NSBezierPath(rect:NSRect(x:0,y:0,width:1100,height:240)).fill()
    ("Explain magnetic motion" as NSString).draw(at:CGPoint(x:55,y:80),withAttributes:[.font:NSFont.systemFont(ofSize:62),.foregroundColor:NSColor.black])
    NSGraphicsContext.restoreGraphicsState()
    let readings = try InkRecognition.read(#require(raster.cgImage))
    #expect(readings.contains{$0.localizedCaseInsensitiveContains("magnetic motion")})
    let bytes = try #require(raster.representation(using:.png,properties:[:]))
    try bytes.write(to:file)
    let scanned = try SourcePage.read(file)
    #expect(scanned.first?.text.localizedCaseInsensitiveContains("magnetic motion") == true)
}
