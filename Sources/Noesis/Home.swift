import SwiftUI
import Charts

struct Dashboard: View {
    @AppStorage("energy") var energy = 3
    @Environment(Study.self) var s
    @AppStorage("name") var name = ""
    @AppStorage("target") var target = 4.0
    let now: Date
    var greeting: String {
        switch Calendar.current.component(.hour,from:now) {
        case 5..<12: "Good morning"
        case 12..<18: "Good afternoon"
        default: "Good evening"
        }
    }
    var body: some View {
        let list = s.library.ranked(at:now,energy:energy)
        VStack(alignment:.leading,spacing:12) {
            Text(now.formatted(.dateTime.weekday(.wide).month(.wide).day()).uppercased()).tracking(2).font(.caption).foregroundStyle(Color.sea)
            (Text(greeting + (name.isEmpty ? "" : ", "+name)) + Text(" ♡").foregroundColor(.rose))
                .font(Design.serif(37)).lineLimit(2).minimumScaleFactor(0.7)
            Text("Attempt. Understand. Master.").font(Design.serif(18)).italic().foregroundStyle(Color.pearl)
        }.padding(26).frame(maxWidth:.infinity,minHeight:185,alignment:.leading)
            .background(LinearGradient(colors:[.midnight,.midnight.opacity(0.66),.clear,.clear],startPoint:.leading,endPoint:.trailing))
            .background(OceanBackground(animate:true)).clipShape(.rect(cornerRadius:20))
        Metrics(now:now,target:target)
        if !s.library.courses.isEmpty { Forecast() }
        HStack(alignment:.top,spacing:16) {
            VStack(spacing:16) {
                LearningSessionCard(next:list.first)
                AcademicProgressChart(attempts:s.library.attempts)
            }
            VStack(spacing:16) {
                Upcoming()
                FocusChecklist(now:now)
            }.frame(minWidth:235,idealWidth:290,maxWidth:320)
        }
    }
}
struct Metrics: View {
    @AppStorage("threshold") var threshold = 0.9
    @Environment(Study.self) var s
    let now: Date
    let target: Double
    var body: some View {
        let days = s.library.days(at:now)
        let rated = s.library.topics.filter { t in
            (s.library.results ?? []).contains { result in result.answers.contains{$0.keyed && $0.item.topic == t.id} }
        }
        let count = rated.filter{ Evidence($0,in:s.library).meetsTarget(threshold) }.count
        HStack(spacing:14) {
            Button { s.sheet = .settings } label: {
                AcademicMetricCard(title:"Target GPA",value:String(format:"%.2f",target),detail:"Edit goal  ↗",icon:"graduationcap",color:.rose)
            }.buttonStyle(.plain)
            AcademicMetricCard(title:"Concept Mastery",value:rated.isEmpty ? "—" : "\(count)/\(rated.count)",detail:"Meeting evidence goals",icon:"brain.head.profile",color:.bio)
            AcademicMetricCard(title:"Study Consistency",value:days == 0 ? "—" : "\(days)/7",detail:"Active days in last 7",icon:"calendar",color:.tide,fraction:Double(days)/7)
        }
    }
}
struct AcademicMetricCard: View {
    let title:String, value:String, detail:String, icon:String, color:Color
    var fraction:Double?
    var body: some View {
        OceanGlassCard {
            Label(title,systemImage:icon).font(.headline).foregroundStyle(color).lineLimit(1).minimumScaleFactor(0.75)
            HStack {
                Text(value).font(Design.serif(31))
                Spacer()
                if let fraction { MasteryProgressRing(value:fraction) }
            }
            Text(detail).font(.caption).foregroundStyle(Color.muted)
        }
    }
}
struct MasteryProgressRing: View {
    let value: Double
    var body: some View {
        Circle().stroke(Color.tide.opacity(0.15),lineWidth:4)
            .overlay(Circle().trim(from:0,to:value).stroke(Color.tide,lineWidth:4).rotationEffect(.degrees(-90)))
            .frame(width:29,height:29).accessibilityHidden(true)
    }
}
struct LearningSessionCard: View {
    @Environment(Study.self) var s
    @AppStorage("minimal") var minimal = false
    let next: Topic?
    var body: some View {
        OceanGlassCard {
            HStack {
                Text("Continue Learning").font(Design.serif(23))
                Spacer()
                if !minimal { OceanBackground().frame(width:86,height:44).clipShape(.capsule) }
            }
            if let t = next {
                Text(s.library.name(t.course)+"  ·  "+t.title).font(.headline)
                Text("\(t.method)  ·  \(t.minutes) min").foregroundStyle(Color.tide)
                Text(s.library.why(t,at:Date())).foregroundStyle(Color.sea)
                Button("Start Attempt") { s.start(t) }.buttonStyle(GlowButton())
            } else {
                let empty = s.library.courses.isEmpty
                Text(empty ? "Start with your first course" : "You’re caught up").font(.headline)
                Text(empty ? "Add a course now. You can bring in notes, challenges and deadlines whenever you’re ready." : "Add a new challenge or revisit a topic in Practice.").foregroundStyle(Color.sea).fixedSize(horizontal:false,vertical:true)
                Button { s.add() } label: { Label(empty ? "Add Course" : "Add Topic",systemImage:"plus") }.buttonStyle(GlowButton())
            }
        }
    }
}
struct Upcoming: View {
    @Environment(Study.self) var s
    var body: some View {
        OceanGlassCard {
            HStack {
                Text("Upcoming").font(Design.serif(22)); Spacer()
                if let id = s.library.courses.first?.id {
                    Button { s.sheet = .event(Deadline(course:id)) } label: { Image(systemName:"plus") }.help("Add deadline")
                }
            }
            if s.library.events.isEmpty {
                Text("Add a course deadline to see it here.").foregroundStyle(Color.muted)
            }
            ForEach(s.library.events.prefix(4)) { e in
                Button { s.sheet = .event(e) } label: {
                    HStack {
                        Circle().fill(Color.rose).frame(width:7,height:7)
                        VStack(alignment:.leading) {
                            Text(e.title).bold()
                            Text(s.library.name(e.course)+" · "+e.kind).font(.caption).foregroundStyle(Color.muted)
                        }
                        Spacer()
                        Text(e.date,format:.relative(presentation:.named)).font(.caption).foregroundStyle(Color.rose)
                    }
                }.buttonStyle(.plain)
            }
        }
    }
}
struct FocusChecklist: View {
    @AppStorage("energy") var energy = 3
    @Environment(Study.self) var s
    let now: Date
    var body: some View {
        let done = s.library.topics.filter { t in t.history.last.map { Calendar.current.isDate($0.date,inSameDayAs:now) } ?? false }
        let tasks = Array((s.library.ranked(at:now,energy:energy)+done).prefix(3))
        OceanGlassCard {
            Text("Today’s Focus").font(Design.serif(22))
            if tasks.isEmpty { Text("Your next study tasks will appear when you add topics.").foregroundStyle(Color.muted) }
            ForEach(tasks) { t in
                Button { s.start(t) } label: {
                    HStack {
                        Image(systemName:done.contains(where:{$0.id == t.id}) ? "checkmark.circle.fill" : "circle").foregroundStyle(Color.tide)
                        VStack(alignment:.leading) {
                            Text(t.title).bold()
                            Text("\(s.library.name(t.course)) · \(t.method) · \(t.minutes)m").font(.caption).foregroundStyle(Color.muted)
                        }
                    }
                }.buttonStyle(.plain)
            }
        }
    }
}
struct AcademicProgressChart: View {
    let attempts:[Attempt]
    var body: some View {
        OceanGlassCard {
            Text("Academic Progress").font(Design.serif(22))
            Text("Daily self-rated recall · Separate from course grades").font(.caption).foregroundStyle(Color.muted)
            if attempts.isEmpty {
                Label("Complete an attempt to start your chart.",systemImage:"chart.xyaxis.line").foregroundStyle(Color.sea).padding(.vertical,18)
            } else {
                let groups = Dictionary(grouping:attempts) { Calendar.current.startOfDay(for:$0.date) }
                Chart(groups.keys.sorted(),id:\.self) { day in
                    let group = groups[day]!
                    let y = Double(group.filter(\.recalled).count)*100/Double(group.count)
                    AreaMark(x:.value("Date",day),y:.value("Recall %",y)).foregroundStyle(Color.tide.opacity(0.1))
                    LineMark(x:.value("Date",day),y:.value("Recall %",y)).foregroundStyle(Color.bio)
                    PointMark(x:.value("Date",day),y:.value("Recall %",y)).foregroundStyle(Color.tide)
                }.chartYScale(domain:0...100).frame(height:135)
            }
        }
    }
}
