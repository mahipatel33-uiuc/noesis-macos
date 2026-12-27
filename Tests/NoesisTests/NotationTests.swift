import Foundation
import Testing
@testable import Noesis

@Test func notationSamples() async throws {
    guard let path = ProcessInfo.processInfo.environment["NOESIS_SYMBOL_SAMPLES"],
          let model = ProcessInfo.processInfo.environment["NOESIS_FIGURE_TEST"] else { return }
    let data = try String(contentsOfFile:path,encoding:.utf8).split(whereSeparator:\.isNewline).map(String.init)
    let file = URL(fileURLWithPath:data[0])
    for row in data.dropFirst() {
        let fields = row.components(separatedBy:"|")
        let p = fields[0].split(separator:" ").compactMap{Double($0)}
        let page = try Transcript.render(file,number:Int(p[0]),large:true)
        let scale = Double(page.height)/Double(page.width)
        let box = CGRect(x:p[1]*scale/620,y:p[2]/620,width:p[3]*scale/620,height:p[4]/620)
        let crop = try SymbolReader.region(page,rect:box)
        let scan = try Transcript.scan(crop,words:[],corrected:false)
        let ai = try await SymbolReader.read(crop,chemistry:true,root:URL(fileURLWithPath:model))
        func normalized(_ text:String)->String { SymbolReader.plainDigits(text).filter{!$0.isWhitespace} }
        print("Notation sample",p[0],SymbolReader.comparisons(crop),normalized(scan.text)==fields[1],normalized(ai)==fields[1],ai.prefix(95))
        #expect(!ai.isEmpty)
    }
}

@Test func instructorReviewTrial() async throws {
    guard let path = ProcessInfo.processInfo.environment["NOESIS_REVIEW_FILE"],let model = ProcessInfo.processInfo.environment["NOESIS_MARKING_TEST"] else { return }
    let values = try String(contentsOfFile:path,encoding:.utf8).split(whereSeparator:\.isNewline).map(String.init)
    try #require(values.count>=4)
    let notes = try OfficeXML.feedback(URL(fileURLWithPath:values[0]))
    let remix = try OfficeXML.feedback(URL(fileURLWithPath:values[1]))
    let selected = notes.filter{$0.author == values[2]}
    print("Matched reviewer counts",selected.count,remix.filter{$0.author == values[2]}.count)
    #expect(!selected.isEmpty && remix.contains{$0.author == values[2]})
    let report = try TestReport.parse(try SourcePage.read(URL(fileURLWithPath:values[3])).map(\.text).joined(separator:"\n"))
    #expect(!report.rows.isEmpty)
    print("Verified missed-item rows",report.rows.count)
    for record in values.dropFirst(4) {
        let parts = record.components(separatedBy:"|")
        let note = try #require(selected.first{$0.id == parts[0]})
        let a = Answer(item:Item(topic:UUID(),question:"Evaluate the submitted paragraph against the criteria. Credit only explicit evidence.",key:parts.dropFirst().joined(separator:"\n"),kind:"Free response",points:2),response:note.original)
        #expect(!note.original.contains(note.comment))
        let grade = try await Marking.grade(a,root:URL(fileURLWithPath:model))
        print("Blind paragraph assessment",note.paragraph,grade.details.map{$0.met.map{$0 ? "yes":"no"} ?? "check"})
        #expect(grade.details.count == parts.count-1)
    }
}
@Test func reportBoundaries() throws {
    let heading = "SUMMARY OF THE 2 ITEM(S) YOU MISSED\n"
    let result = try TestReport.parse(heading+"1. A D   7. B E")
    #expect(result.rows.map(\.id) == [1,7])
    for row in ["1. A D","1. A D  1. C A","1. B B  2. A B"] {
        #expect(throws:StorageIssue.self){try TestReport.parse(heading+row)}
    }
}

@Test func evidenceAnchors() {
    let response = "The cart travels for ten seconds. It moves north."
    let a = Answer(item:Item(topic:UUID(),kind:"Free response",points:4),response:response)
    let lines = Marking.sentences(response)
    #expect(lines.count == 2)
    let result = Marking.anchored("1|S2\n2|0\n3|S9\n4|S1\n4|S2",sentences:lines,criteria:["Direction","Mass","Time","Speed"],answer:a)
    #expect(result.details.map(\.met) == [true,false,nil,nil])
    #expect(result.details[0].evidence.contains("moves north"))
    #expect(!result.complete)
}
@Test func feedbackIsolation() throws {
    let xml = #"<w:document xmlns:w="urn:test"><w:p><w:commentRangeStart w:id="4"/><w:r><w:t>Original </w:t></w:r><w:del><w:delText>word</w:delText></w:del><w:ins><w:t>replacement</w:t></w:ins></w:p></w:document>"#
    let doc = try OfficeXML.parse(Data(xml.utf8),feedback:true)
    #expect(doc.paragraphs == ["Original word"])
    #expect(doc.anchors["4"] == 0)
    #expect(try OfficeXML.parse(Data(xml.utf8)).text.contains("replacement"))
    #expect(SymbolReader.plainDigits("x² + H₂O") == "x² + H2O")
    #expect(SymbolReader.difference("3<4","3>4").contains("character 2"))
}
