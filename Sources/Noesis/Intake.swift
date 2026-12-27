import Foundation

// Only named, non-executable XML parts are streamed. No archive member is written to disk.
final class OfficeXML:NSObject,XMLParserDelegate {
    var text = "", reading = false
    var feedbackMode = false, insertionDepth = 0
    var paragraphs:[String] = [], anchors:[String:Int] = [:], comments:[(String,String,String)] = []
    var commentID = "", reviewer = "", fragment = ""
    var order:[String] = [], paths:[String:String] = [:]
    func parser(_ parser:XMLParser,didStartElement name:String,namespaceURI:String?,qualifiedName:String?,attributes attrs:[String:String] = [:]) {
        if feedbackMode {
            if name == "w:ins" { insertionDepth += 1 }
            if name == "w:comment" { commentID = attrs["w:id"] ?? ""; reviewer = attrs["w:author"] ?? "Unknown"; fragment = "" }
            if name == "w:commentRangeStart",let id = attrs["w:id"] { anchors[id] = paragraphs.count }
            if name == "w:commentReference",let id = attrs["w:id"],anchors[id] == nil { anchors[id] = paragraphs.count }
            if name == "w:t" || name == "w:delText" { reading = insertionDepth == 0 }
            return
        }
        if ["a:t","w:t"].contains(name) { reading = true }
        if name == "p:sldId",let id = attrs["r:id"] { order.append(id) }
        if name == "Relationship",let id = attrs["Id"],let path = attrs["Target"],
           path.range(of:"^slides/slide[0-9]+[.]xml$",options:.regularExpression) != nil { paths[id] = path }
    }
    func parser(_ parser:XMLParser,foundCharacters string:String) { if reading { if feedbackMode { fragment += string } else { text += string } } }
    func parser(_ parser:XMLParser,didEndElement name:String,namespaceURI:String?,qualifiedName:String?) {
        if feedbackMode {
            if name == "w:ins" { insertionDepth = max(0,insertionDepth-1) }
            if name == "w:t" || name == "w:delText" { reading = false }
            if name == "w:p" {
                if commentID.isEmpty { paragraphs.append(fragment); fragment = "" }
                else { fragment += "\n" }
            }
            if name == "w:comment" {
                if !commentID.isEmpty && fragment.filled { comments.append((commentID,reviewer,fragment.trimmingCharacters(in:.whitespacesAndNewlines))) }
                fragment = ""; commentID = ""
            }
            return
        }
        if ["a:t","w:t"].contains(name) { reading = false }
        if ["a:p","w:p"].contains(name) { text += "\n" }
    }
    static func parse(_ data:Data,feedback:Bool = false) throws -> OfficeXML {
        guard let raw = String(data:data,encoding:.utf8),!raw.contains("<!DOCTYPE"),!raw.contains("<!ENTITY") else { throw StorageIssue("Unsupported XML document.") }
        let delegate = OfficeXML(); delegate.feedbackMode = feedback
        let parser = XMLParser(data:data)
        parser.shouldResolveExternalEntities = false
        parser.delegate = delegate
        guard parser.parse() else { throw StorageIssue("Invalid document structure.") }
        return delegate
    }
    private static func readPart(_ url:URL,_ path:String,budget:inout Int,feedback:Bool = false) throws ->OfficeXML {
            let p = Process(),pipe = Pipe()
            p.executableURL = URL(fileURLWithPath:"/usr/bin/unzip")
            p.arguments = ["-p",url.path,path]
            p.standardOutput = pipe; p.standardError = FileHandle.nullDevice; p.standardInput = FileHandle.nullDevice
            try p.run()
            var data = Data()
            while let next = try pipe.fileHandleForReading.read(upToCount:65536),!next.isEmpty {
                budget -= next.count
                guard budget >= 0 else { p.terminate(); throw StorageIssue("The extracted text is too large. Split the file first.") }
                data.append(next)
            }
            p.waitUntilExit()
            guard p.terminationStatus == 0 else { throw StorageIssue("Cannot open this Office document. Try a PDF export.") }
            return try parse(data,feedback:feedback)
    }
    static func feedback(_ url:URL) throws ->[InstructorNote] {
        var budget = 32*1024*1024
        let document = try readPart(url,"word/document.xml",budget:&budget,feedback:true)
        let notes = try readPart(url,"word/comments.xml",budget:&budget,feedback:true)
        return notes.comments.compactMap { id,author,note in
            guard let i = document.anchors[id],document.paragraphs.indices.contains(i) else { return nil }
            return InstructorNote(id:id,author:author,paragraph:i+1,original:document.paragraphs[i],comment:note)
        }
    }
    static func pages(_ url:URL) throws -> [SourcePage] {
        var budget = 32*1024*1024
        func part(_ path:String) throws -> OfficeXML { try readPart(url,path,budget:&budget) }
        if url.pathExtension.lowercased() == "docx" {
            return [SourcePage(source:url,number:1,text:try part("word/document.xml").text)]
        }
        let order = try part("ppt/presentation.xml").order
        let paths = try part("ppt/_rels/presentation.xml.rels").paths
        guard order.count <= 500 else { throw StorageIssue("Split the presentation into decks of at most 500 slides.") }
        return try order.enumerated().map { i,id in
            guard let path = paths[id] else { throw StorageIssue("Missing slide. Try a PDF export.") }
            return SourcePage(source:url,number:i+1,text:try part("ppt/"+path).text)
        }
    }
}
struct Intake {
    static func weights(_ pages:[SourcePage]) -> [Category] {
        let regex = try! NSRegularExpression(pattern:#"^\s*([\p{L}][\p{L}0-9 &/().-]{1,60}?)\s*[:–—-]?\s*(\d{1,3}(?:\.\d+)?)\s*%\s*$"#)
        return pages.flatMap(\.candidates).compactMap { line in
            let ns = line as NSString
            guard let match = regex.firstMatch(in:line,range:NSRange(location:0,length:ns.length)),
                  let weight = Double(ns.substring(with:match.range(at:2))),weight > 0,weight <= 100 else { return nil }
            let name = ns.substring(with:match.range(at:1))
            guard !name.lowercased().contains("total") else { return nil }
            return Category(name:name,weight:weight)
        }
    }
}
