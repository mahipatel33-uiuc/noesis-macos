import SwiftUI

struct GradeBook: View {
    @Environment(Study.self) var s
    let course:Course
    @State var p:Policy
    @State var saved = false
    @State var scenario = 85.0
    init(course:Course) { self.course = course; _p = State(initialValue:course.policy ?? Policy()) }
    var body:some View {
        OceanGlassCard {
            let candidates = Intake.weights(course.pages ?? [])
            if !candidates.isEmpty {
                DisclosureGroup("Review suggested syllabus weights") {
                    ForEach(candidates) { item in
                        HStack {
                            Text(item.name+" · "+item.weight.decimal+"%")
                            Button("Add to draft") {
                                if p.categories.count == 1 && p.categories[0].marks.isEmpty && p.categories[0].name == "Coursework" { p.categories = [] }
                                p.weighted = true
                                p.categories.append(item)
                            }.disabled(p.categories.contains{$0.name == item.name})
                        }
                    }
                    Text("Verify suggestions against the syllabus. Add individual assessments, then save to confirm.")
                }
            }
            Text("Grade policy").font(Design.serif(24))
            HStack {
                Toggle("Weighted categories",isOn:$p.weighted)
                Text("Credits"); TextField("Credits",value:$p.credits,format:.number).frame(width:55)
                Text("Target %"); TextField("Goal",value:$p.target,format:.number).frame(width:55)
            }
            Text("GPA scale · minimum percentage = points, including zero")
            TextField("Scale",text:$p.scale)
            Text("Leave pending scores blank. A replacement uses the higher raw percentage. Bonus points add to the numerator. Drops remove the lowest percentages. Ties follow entry order.").foregroundStyle(Color.sea)
            ForEach($p.categories) { $g in
                Divider()
                HStack {
                    TextField("Category",text:$g.name)
                    if p.weighted { Text("Weight %"); TextField("Weight",value:$g.weight,format:.number).frame(width:52) }
                    Stepper("Drop \(g.drop)",value:$g.drop,in:0...100)
                    Button("Remove") { p.categories.removeAll{$0.id == g.id} }.disabled(p.categories.count == 1)
                }
                ForEach($g.marks) { $mark in
                    MarkRow(mark:$mark,all:p.all) { g.marks.removeAll{$0.id == mark.id} }
                }
                Button("Add assessment") { g.marks.append(Mark()) }
            }
            Button("Add category") { p.categories.append(Category(name:"")) }
            if p.valid {
                Text("Calculated so far · "+(p.grade().map{$0.decimal+"%"} ?? "No graded work"))
                Text("At 100% remaining · \(p.grade(100)!.decimal)% · Conservative at 70% remaining: \(p.grade(70)!.decimal)%")
                Slider(value:$scenario,in:0...100) { Text("Remaining \(scenario.decimal)% → \(p.grade(scenario)!.decimal)%") }
                if let need = p.required() {
                    Text("Uniform score needed on pending items · \((ceil(need*100-1e-8)/100).decimal)%").foregroundStyle(Color.tide)
                } else { Text("Target not met at any uniform remaining score in 0.01% steps.").foregroundStyle(Color.rose) }
            } else {
                Text("Check credits, scale, target and replacements. Each group needs positive points after drops. Enter all bonuses. Weighted groups must total 100%.").foregroundStyle(Color.rose)
            }
            Button("Save policy & marks") {
                if let i = s.library.courses.firstIndex(where:{$0.id == course.id}) { var updated = s.library
                    updated.courses[i].policy = p
                    if let grade = p.grade() {
                        updated.grades = (updated.grades ?? [])+[GradeSample(course:course.id,grade:grade)]
                    }
                    s.library = updated
                    saved = s.error.isEmpty
                }
            }.buttonStyle(GlowButton()).disabled(!p.valid)
            if saved { Text("Grade policy saved").foregroundStyle(Color.tide) }
        }.textFieldStyle(.roundedBorder).onChange(of:p) { saved = false }
    }
}
struct MarkRow:View {
    @Binding var mark:Mark
    let all:[Mark]
    let remove:()->Void
    var body:some View {
        HStack {
            TextField("Name",text:$mark.name)
            TextField("Score",value:$mark.earned,format:.number).frame(width:60)
            Text("/")
            TextField("Max",value:$mark.possible,format:.number).frame(width:60)
            Toggle("Bonus",isOn:$mark.bonus)
            Picker("Replace with",selection:$mark.replacement) {
                Text("None").tag(UUID?.none)
                ForEach(all.filter{!$0.bonus && $0.id != mark.id}) { m in Text(m.name).tag(Optional(m.id)) }
            }.frame(maxWidth:210).disabled(mark.bonus)
            Button(action:remove) { Image(systemName:"minus.circle") }.help("Remove assessment")
        }
    }
}
