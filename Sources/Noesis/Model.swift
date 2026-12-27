import Foundation

struct Course: Codable, Identifiable {
    var id = UUID()
    var name = "", code = "", grade = "", goal = "", notes = ""
    var color = 0
    var materials: [URL] = []
    var policy: Policy?
    var semester: String?
    var pages: [SourcePage]?
}
struct Deadline: Identifiable, Codable {
    var id = UUID()
    var course: UUID
    var title = "", kind = "Exam"
    var date = Date()
    var done = false
    var sourceNote:String?
}
struct Attempt: Codable, Identifiable {
    var id = UUID()
    var date = Date()
    var recalled: Bool
    var confidence: Double
    var hinted:Bool?
    var seconds:Double?
    var errorType:String?
    var strategy:String?
    var energy:Int?
    var focus:Int?
    var delayed:Bool?
    var response:String?
    var rationale:String?
    var effort:Int?
    var sketch:[[CGPoint]]?
    var trial:UUID?
}
struct Topic: Codable, Identifiable {
    var id = UUID()
    var course: UUID
    var title = "", prompt = "", answer = "", hint = "", draft = ""
    var minutes = 15
    var history: [Attempt] = []
    var prerequisites:[UUID]?
    var objective:String?
    var format:String?
    var assisted:Bool?
    var diagram:Diagram?
    var strokes:[[CGPoint]]?
    var section:String?
    var origin:String?
    var due: Date? {
        guard let last = history.last else { return nil }
        return Calendar.current.date(byAdding:.day,value:Memory.interval(history),to:last.date)
    }
    var method: String {
        guard let last = history.last else { return "Productive Failure" }
        return last.recalled ? "Active recall" : "Guided recall"
    }
    var reason: String {
        guard let last = history.last else { return "New topic. Try the challenge before reading the explanation." }
        return last.recalled ? "You recalled this last time. Test your memory again without notes." : "You marked this for more practice. Try again with an optional hint."
    }
}
struct Library: Codable {
    var courses: [Course] = []
    var topics: [Topic] = []
    var deadlines: [Deadline] = []
    var results:[ResultSet]?
    var bank:[Item]?
    var protected:Bool?
    var activeExam:ResultSet?
    var grades:[GradeSample]?
    var blueprint:[BlueprintLine]?
    var trials:[Trial]?
    var conversations:[TutorTurn]?
    var labNotes:[LabNote]?
    var availability:[Int:Availability]?
    var periods:[Int:[Availability]]?
    func name(_ id: UUID) -> String { courses.first { $0.id == id }?.name ?? "" }
    var events: [Deadline] { deadlines.filter { !$0.done }.sorted { $0.date < $1.date } }
    func queue(at now: Date) -> [Topic] {
        ranked(at:now)
    }
    var attempts: [Attempt] { topics.flatMap(\.history).sorted { $0.date < $1.date } }
    func days(at now: Date) -> Int {
        let cal = Calendar.current
        let start = cal.date(byAdding: .day, value: -6, to: cal.startOfDay(for: now))!
        return Set(attempts.filter { $0.date >= start && $0.date <= now }.map { cal.startOfDay(for: $0.date) }).count
    }
}
