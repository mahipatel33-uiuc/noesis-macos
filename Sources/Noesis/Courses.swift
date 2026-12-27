import SwiftUI
import UniformTypeIdentifiers

struct Courses: View {
    @Environment(Study.self) var s
    @State var section = "Overview"
    var body: some View {
        if let c = s.library.courses.first(where:{$0.id == s.selected}) {
            HStack {
                Button("‹  All courses") { s.selected = nil; section = "Overview" }
                Text(c.name).font(Design.serif(29)); Spacer()
                Button("Edit course") { s.sheet = .course(c) }
            }
            Picker("Section",selection:$section) {
                ForEach(["Overview","Materials","Topics","Map","Grades","Assessments"],id:\.self) { Text($0) }
            }.pickerStyle(.segmented).labelsHidden()
            if section == "Overview" || section == "Grades" {
                CourseCard(course:c)
                OceanGlassCard {
                    Text("Notes & grading policy").font(.headline)
                    Text(c.notes.isEmpty ? "Use Edit course to add your notes." : c.notes).textSelection(.enabled)
                }
            }
            if section == "Map" { KnowledgeMap(course:c) }
            if section == "Materials" { Materials(course:c) }
            if section == "Grades" { GradeBook(course:c).id(c.id) }
            if section == "Topics" || section == "Overview" {
                Button("Add Topic") { s.add() }.buttonStyle(GlowButton())
                ForEach(s.library.topics.filter{$0.course == c.id}) { t in TopicRow(t:t) }
            }
            if section == "Assessments" {
                Button("Add deadline") { s.sheet = .event(Deadline(course:c.id)) }.buttonStyle(GlowButton())
                ForEach(s.library.deadlines.filter{$0.course == c.id}) { e in
                    DeadlineActions(event:e)
                }
            }
        } else {
            HStack {
                Text("Course library").font(Design.serif(32)); Spacer()
                Button("Add Course") { s.sheet = .course(Course()) }.buttonStyle(GlowButton())
            }
            if s.library.courses.isEmpty { Text("Give your first course a name. Everything else is optional.").foregroundStyle(Color.sea) }
            LazyVGrid(columns:[GridItem(.adaptive(minimum:280),spacing:16)],spacing:16) {
                ForEach(s.library.courses) { c in
                    Button { s.open(c.id) } label: { CourseCard(course:c) }.buttonStyle(.plain)
                }
            }
        }
    }
}
struct CourseCard: View {
    @Environment(Study.self) var s
    let course:Course
    var body: some View {
        let topics = s.library.topics.filter { $0.course == course.id }
        let next = s.library.events.first { $0.course == course.id }
        OceanGlassCard {
            Label(course.name,systemImage:"book.closed").font(Design.serif(23)).foregroundStyle(accents[course.color])
            if let semester = course.semester { Text(semester) }
            if let grade = course.policy?.grade() { Text("Calculated · "+grade.decimal+"%").foregroundStyle(Color.tide) }
            if !course.code.isEmpty { Text(course.code) }
            Text("Entered grade  \(course.grade.isEmpty ? "—" : course.grade)     Target  \(course.goal.isEmpty ? "—" : course.goal)")
            Text("\(topics.filter{!$0.history.isEmpty}.count) of \(topics.count) topics attempted").foregroundStyle(Color.sea)
            Text(next.map { $0.title+" · "+$0.date.formatted() } ?? "No upcoming deadline").foregroundStyle(Color.muted)
        }
    }
}
struct Editor<Content:View>: View {
    @Environment(Study.self) var s
    let title:String
    let valid:Bool
    let save:()->Void
    @ViewBuilder var fields:Content
    var body: some View {
        VStack(alignment:.leading,spacing:18) {
            Text(title).font(Design.serif(26))
            Form { fields }.textFieldStyle(.roundedBorder)
            HStack {
                Button("Cancel") { s.sheet = nil }.keyboardShortcut(.cancelAction)
                Spacer()
                Button("Save") { s.sheet = nil; save() }.buttonStyle(GlowButton()).disabled(!valid).keyboardShortcut(.defaultAction)
            }
        }
    }
}
extension Array where Element: Identifiable {
    mutating func put(_ value:Element) {
        if let i = firstIndex(where:{$0.id == value.id}) { self[i] = value } else { append(value) }
    }
}
extension String {
    var filled:Bool { !trimmingCharacters(in:.whitespacesAndNewlines).isEmpty }
}
struct CourseEditor: View {
    @Environment(Study.self) var s
    @State var course:Course
    var body: some View {
        Editor(title:"Course details",valid:course.name.filled,save:{
            s.library.courses.put(course); s.open(course.id)
        }) {
            TextField("Course name",text:$course.name)
            TextField("Semester",text:Binding(get:{course.semester ?? ""},set:{course.semester = $0}))
            TextField("Course code",text:$course.code)
            TextField("Current grade",text:$course.grade)
            TextField("Target grade",text:$course.goal)
            TextField("Notes & policy",text:$course.notes,axis:.vertical).lineLimit(3...7)
            Picker("Accent",selection:$course.color) {
                ForEach(0..<4) { i in Text(["Turquoise","Blue","Pink","Lavender"][i]).tag(i) }
            }
        }
    }
}
struct CoursePicker: View {
    @Environment(Study.self) var s
    @Binding var id:UUID
    var body:some View {
        Picker("Course",selection:$id) { ForEach(s.library.courses) { Text($0.name).tag($0.id) } }
    }
}
struct TopicEditor: View {
    @Environment(Study.self) var s
    @State var topic:Topic
    @State var showDiagram = false
    var body:some View {
        Editor(title:"Study topic",valid:topic.title.filled && topic.prompt.filled && topic.answer.filled,save:{
            s.library.topics.put(topic)
            if s.page == .courses { s.selected = topic.course }
        }) {
            CoursePicker(id:$topic.course)
            TextField("Topic",text:$topic.title)
            TextField("Unit or chapter",text:Binding(get:{topic.section ?? ""},set:{topic.section = $0}))
            if let source = topic.origin { Text(source).font(.caption).foregroundStyle(Color.sea) }
            TextField("Objective",text:Binding(get:{topic.objective ?? ""},set:{topic.objective = $0}))
            Picker("Format",selection:Binding(get:{topic.format ?? "Free recall"},set:{topic.format = $0})) {
                ForEach(["Free recall","Flashcard","Equation reconstruction","Process sequencing","Teach-back","Calculation","Short answer"],id:\.self) { Text($0) }
            }
            Menu("Prerequisites · \(topic.prerequisites?.count ?? 0)") {
                ForEach(s.library.topics.filter { candidate in
                    candidate.id != topic.id && !s.library.ancestors(of:candidate.id).contains{$0.id == topic.id}
                }) { node in
                    let linked = (topic.prerequisites ?? []).contains(node.id)
                    Button((linked ? "✓ " : "")+s.library.name(node.course)+" · "+node.title) {
                        topic.prerequisites = linked ? topic.prerequisites?.filter{$0 != node.id} : (topic.prerequisites ?? [])+[node.id]
                    }
                }
            }
            Button(topic.diagram == nil ? "Attach diagram or hide labels" : "Edit diagram") { showDiagram = true }
                .sheet(isPresented:$showDiagram) { DiagramEditor(diagram:$topic.diagram) }
            TextField("Challenge",text:$topic.prompt,axis:.vertical).lineLimit(2...4)
            TextField("Hint (optional)",text:$topic.hint,axis:.vertical).lineLimit(1...3)
            TextField("Model answer",text:$topic.answer,axis:.vertical).lineLimit(2...4)
            Stepper("\(topic.minutes) minutes",value:$topic.minutes,in:5...120,step:5)
        }
    }
}
struct EventEditor: View {
    @Environment(Study.self) var s
    @State var event:Deadline
    @State var confirmed = false
    var body:some View {
        Editor(title:"Deadline",valid:event.title.filled && (event.sourceNote == nil || confirmed),save:{ if s.library.deadlines.contains(where:{$0.id == event.id}) { DeadlineActions.cancel(event.id) }; s.library.deadlines.put(event) }) {
            CoursePicker(id:$event.course)
            TextField("Title",text:$event.title)
            Picker("Type",selection:$event.kind) {
                ForEach(["Exam","Quiz","Assignment","Other"],id:\.self) { Text($0) }
            }
            if let note = event.sourceNote {
                Text(note).foregroundStyle(Color.rose)
                Toggle("I checked this date and time",isOn:$confirmed)
            }
            DatePicker("Due",selection:$event.date)
            Toggle("Completed",isOn:$event.done)
        }
    }
}
struct Search: View {
    @Environment(Study.self) var s
    @State var q = ""
    func matches(_ text:String) -> Bool { q.isEmpty || text.localizedCaseInsensitiveContains(q) }
    var body: some View {
        VStack {
            TextField("Search courses, topics and deadlines",text:$q).textFieldStyle(.roundedBorder)
            List {
                ForEach(s.library.courses.filter{matches($0.name+" "+$0.code+" "+$0.notes)}) { c in Button(c.name) { s.open(c.id) } }
                ForEach(s.library.topics.filter{matches($0.title+" "+$0.prompt+" "+($0.section ?? "")+" "+($0.objective ?? ""))}) { t in Button(t.title) { s.start(t) } }
                ForEach(s.library.deadlines.filter{matches($0.title)}) { e in Button(e.title) { s.open(e.course) } }
            }.frame(height:240)
            Button("Close") { s.sheet = nil }.keyboardShortcut(.cancelAction)
        }
    }
}
