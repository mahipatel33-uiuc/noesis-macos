import Testing
import Foundation
@testable import Noesis

@Test func schedule() {
    let now = Date()
    let cal = Calendar.current
    let c = Course(name:"Biology")
    var t = Topic(course:c.id)
    #expect(t.due == nil)
    t.history.append(Attempt(date:now,recalled:false,confidence:0.6))
    #expect(t.due == cal.date(byAdding:.day,value:1,to:now))
    t.history.append(Attempt(date:now,recalled:true,confidence:0.6))
    #expect(t.due == cal.date(byAdding:.day,value:1,to:now))
    let library = Library(courses:[c],topics:[Topic(course:c.id),t])
    #expect(library.queue(at:now).count == 1)
    #expect(library.queue(at:t.due!).first?.id == t.id)
    #expect(library.days(at:now) == 1)
    #expect(library.days(at:cal.date(byAdding:.day,value:7,to:now)!) == 0)
}
@Test func storage() throws {
    let url = FileManager.default.temporaryDirectory.appending(path:UUID().uuidString)
    defer { try? FileManager.default.removeItem(at:url) }
    let c = Course(name:"Poetry")
    let t = Topic(course:c.id,draft:"verse")
    try Library(courses:[c],topics:[t]).save(to:url)
    let saved = try Library.load(from:url)
    #expect(saved.topics.first?.draft == "verse")
    #expect(saved.name(t.course) == "Poetry")
}
@Test func emptyAndDeadlines() {
    #expect(Library().attempts.isEmpty)
    let id = UUID()
    let library = Library(deadlines:[Deadline(course:id,date:.distantFuture),Deadline(course:id,date:.distantPast),Deadline(course:id,done:true)])
    #expect(library.events.map(\.date) == [.distantPast,.distantFuture])
}
