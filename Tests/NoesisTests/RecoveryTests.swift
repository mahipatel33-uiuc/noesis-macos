import Testing
import CryptoKit
import Foundation
@testable import Noesis

@Test func encryptedSnapshot() throws {
    let key = SymmetricKey(size:.bits256)
    let bytes = Data("study notes".utf8)
    let sealed = try Vault.protect(bytes,key:key)
    #expect(try Vault.open(sealed,key:key) == bytes)
    #expect(throws:(any Error).self) { try Vault.open(sealed,key:SymmetricKey(size:.bits256)) }
}
@Test func examRecovery() throws {
    let url = FileManager.default.temporaryDirectory.appending(path:UUID().uuidString)
    defer { try? FileManager.default.removeItem(at:url) }
    let a = Answer(item:Item(topic:UUID(),question:"q",key:"A"),response:"A")
    let exam = ResultSet(position:0,minutes:20,answers:[a])
    try Library(activeExam:exam).save(to:url)
    let recovered = try Library.load(from:url)
    #expect(recovered.activeExam?.answers.first?.correct == true)
    #expect(recovered.activeExam?.date == exam.date)
}
@Test func policyDraftsAndDrops() throws {
    let xml = try OfficeXML.parse(Data("<root xmlns:a='a'><a:p><a:t>Exam 30%</a:t></a:p></root>".utf8))
    let page = SourcePage(source:URL(fileURLWithPath:"/test"),number:1,text:xml.text)
    #expect(Intake.weights([page]).first?.weight == 30)
    #expect(throws:StorageIssue.self) { try OfficeXML.parse(Data("<!DOCTYPE foo><foo/>".utf8)) }
    let group = Category(drop:1,marks:[Mark(possible:10,earned:1),Mark(earned:95),Mark()])
    let policy = Policy(categories:[group])
    #expect(policy.grade(90) == 92.5)
    #expect(policy.required() == 85)
}

@Test func planningWindowsAndExport() {
    let c = Course(name:"Study")
    let t = Topic(course:c.id,title:"Topic",minutes:15)
    let blocked = Dictionary(uniqueKeysWithValues:(1...7).map{($0,Availability(length:0))})
    let l = Library(courses:[c],topics:[t],grades:[GradeSample(course:c.id,grade:92)],availability:blocked)
    #expect(l.slots(date:Date(),minutes:80,energy:2,rest:5).flatMap{$0}.isEmpty)
    #expect(l.rows(for:[c]).count == 2)
    #expect(l.rows(for:[]).count == 1)
    #expect(Evidence(t,in:l).accuracy == nil)
}

@MainActor @Test func realCoordinatorAndBulkStorage() throws {
    let url = FileManager.default.temporaryDirectory.appending(path:UUID().uuidString)
    defer { try? FileManager.default.removeItem(at:url) }
    let s = Study(storeURL:url)
    let c = Course(name:"Test")
    let topics = (0..<400).map { n in
        Topic(course:c.id,title:"Topic \(n)",history:(0..<10).map{_ in Attempt(recalled:true,confidence:0.9)})
    }
    s.library = Library(courses:[c],topics:topics)
    s.start(topics[0])
    s.library.topics[0].draft = "partial response"
    s.session = nil
    let restored = Study(storeURL:url)
    #expect(restored.library.attempts.count == 4000)
    #expect(restored.library.topics.first?.draft == "partial response")
    restored.exam = ResultSet(minutes:10,answers:[Answer(item:Item(topic:topics[0].id,key:"42"))])
    restored.exam?.answers[0].response = "42"
    restored.flush()
    let resumed = Study(storeURL:url)
    #expect(resumed.exam?.answers.first?.correct == true)
    #expect(resumed.page == .practice)
}
@Test func invalidStorageDoesNotOverwrite() throws {
    let url = FileManager.default.temporaryDirectory.appending(path:UUID().uuidString)
    defer { try? FileManager.default.removeItem(at:url) }
    let bytes = Data("invalid snapshot".utf8)
    try bytes.write(to:url)
    let s = Study(storeURL:url)
    #expect(s.blocked)
    s.library = Library()
    #expect(try Data(contentsOf:url) == bytes)
}
