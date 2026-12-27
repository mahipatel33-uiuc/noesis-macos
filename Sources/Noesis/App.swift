import SwiftUI

@main struct NoesisApp: App {
    @AppStorage("day") var day = false
    @State private var state = Study()
    var body: some Scene {
        Window("NOESIS",id:"main") {
            Root().environment(state).preferredColorScheme(day ? .light : .dark).tint(Color.tide)
                .frame(minWidth:900,minHeight:635)
                .onReceive(NotificationCenter.default.publisher(for:NSApplication.willTerminateNotification)) { _ in state.flush() }
                .onReceive(NotificationCenter.default.publisher(for:NSApplication.didResignActiveNotification)) { _ in state.flush() }
                .onOpenURL { url in
                    guard url.scheme == "noesis-study",state.session == nil,state.exam == nil,state.sheet == nil,
                          let target = Page.allCases.first(where:{$0.rawValue.lowercased()==url.host}) else { return }
                    state.page = target
                }
                .onAppear { NSApp.setActivationPolicy(.regular); NSApp.activate(ignoringOtherApps:true) }
        }.defaultSize(width:1220,height:830).windowStyle(.hiddenTitleBar)
    }
}
enum FormSheet: Identifiable {
    case settings, course(Course), topic(Topic), event(Deadline), search, alerts
    var id: String {
        switch self {
        case .settings: "settings"
        case .course(let c): c.id.uuidString
        case .topic(let t): t.id.uuidString
        case .event(let e): e.id.uuidString
        case .search: "search"
        case .alerts: "alerts"
        }
    }
}
@Observable final class Study {
    #if DEBUG
    static let testing = Bundle.main.bundleIdentifier == "local.noesis.sandboxcheck"
    #else
    static let testing = false
    #endif
    var page = Page.home
    var sheet: FormSheet?
    var selected: UUID?
    var session: UUID? { didSet { if session == nil { flush() } } }
    var method = "Recall"
    var tutorSeed:TutorSeed?
    func explain(_ seed:TutorSeed) { tutorSeed = seed; page = .learn }
    var trial:UUID?
    var exam:ResultSet? {
        get { library.activeExam }
        set { library.activeExam = newValue }
    }
    var lastExam = false
    var error = ""
    var blocked = false
    @ObservationIgnored private let storeURL:URL
    @ObservationIgnored private var pending:DispatchWorkItem?
    func flush() {
        guard pending != nil && !blocked && !Self.testing else { return }
        pending?.cancel()
        do { try library.save(to:storeURL); pending = nil }
        catch { self.error = error.localizedDescription }
    }
    var library = Library() {
        didSet {
            guard !blocked && !Self.testing else { return }
            pending?.cancel()
            let work = DispatchWorkItem { [weak self] in self?.flush() }
            pending = work
            if session != nil || (library.activeExam != nil && oldValue.activeExam != nil) {
                DispatchQueue.main.asyncAfter(deadline:.now()+0.25,execute:work)
            } else { flush() }
        }
    }
    init(storeURL:URL = Library.file) {
        self.storeURL = storeURL
        #if DEBUG
        if Self.testing {
            let page = SourcePage(source:URL(fileURLWithPath:"/QA-example.txt"),number:1,text:"Unit 1\nChapter 2\nTopic: Balancing equations\nObjective: Preserve equality.\nPrerequisite: Linear equations\nAdding the same amount to both sides preserves equality.")
            let c = Course(name:"QA · Algebra",code:"DEMO",semester:"Test term",pages:[page])
            let t = Topic(course:c.id,title:"Linear equations",prompt:"Solve 2x = 8",answer:"4")
            library = Library(courses:[c],topics:[t],bank:[Item(topic:t.id,question:"Solve x + 3 = 9",key:"6",kind:"Numeric")])
            return
        }
        #endif
        do {
            library = try Library.load(from:storeURL)
            if library.activeExam != nil { page = .practice }
        }
        catch { blocked = true; self.error = error.localizedDescription }
    }
    func open(_ id: UUID) {
        selected = id; page = .courses; sheet = nil
    }
    func start(_ topic: Topic,method:String? = nil,trial:UUID? = nil) {
        self.method = method ?? library.intervention(topic); self.trial = trial
        sheet = nil; session = topic.id
    }
    func add() {
        if let id = selected ?? library.courses.first?.id { sheet = .topic(Topic(course:id)) }
        else { sheet = .course(Course()) }
    }
}
struct Root: View {
    @Environment(Study.self) var study
    @AppStorage("rail") var rail = false
    @AppStorage("name") var name = ""
    @AppStorage("day") var day = false
    @AppStorage("large") var large = false
    var detail:some View {
        let s = study
        return VStack(spacing:0) {
            HStack(spacing:18) {
                Text(s.page.rawValue).font(.headline).foregroundStyle(Color.sea)
                Spacer()
                Button { s.sheet = .search } label: {
                    HStack { Image(systemName:"magnifyingglass"); Text("Search library"); Spacer(); Text("⌘K") }
                        .foregroundStyle(Color.muted).padding(8).frame(width:225)
                        .background(Color.glass,in:.capsule)
                }.keyboardShortcut("k")
                Button { s.sheet = .alerts } label: { Image(systemName:"bell").font(.title3) }.help("Upcoming deadlines")
                Button { s.sheet = .settings } label: {
                    Text(name.isEmpty ? "N" : String(name.prefix(1)).uppercased()).bold().foregroundStyle(Color.rose)
                        .frame(width:32,height:32).background(Color.rose.opacity(0.14),in:.circle)
                }.help("Profile and settings")
            }.buttonStyle(.plain).padding(.horizontal,28).padding(.vertical,12)
            TimelineView(.periodic(from:.now,by:60)) { clock in
                ScrollView {
                    VStack(alignment:.leading,spacing:Design.gap) {
                        switch s.page {
                        case .home: Dashboard(now:clock.date)
                        case .courses: Courses()
                        case .learn,.practice,.review: Queue(now:clock.date)
                        case .progress: Progress(now:clock.date)
                        }
                    }.padding(.horizontal,28).padding(.bottom,28).frame(maxWidth:1300)
                }.id(s.page)
            }
        }.background(Color.midnight.ignoresSafeArea())
    }
    var body: some View {
        @Bindable var s = study
        Group {
            if s.blocked {
                ContentUnavailableView("Couldn’t load your library",systemImage:"externaldrive",description:Text(s.error))
            } else if let exam = s.exam { ExamRoom(test:exam) } else if let id = s.session, let i = s.library.topics.firstIndex(where:{$0.id == id}) {
                Session(topic:$s.library.topics[i],strategy:s.method).padding(26)
            } else {
                if rail {
                    HStack(spacing:0) {
                        BioluminescentSidebar(page:$s.page) { s.sheet = .settings }.frame(width:76)
                        detail
                    }
                } else {
                    NavigationSplitView {
                        BioluminescentSidebar(page:$s.page) { s.sheet = .settings }
                            .frame(width:220).navigationSplitViewColumnWidth(220)
                            .toolbar(removing:.sidebarToggle)
                    } detail: { detail }
                    .navigationSplitViewStyle(.balanced)
                }
            }
        }.foregroundStyle(Color.pearl).background(Color.midnight.ignoresSafeArea())
        .font(large ? .system(size:17) : .body)
        .sheet(item:$s.sheet) { item in
            Group {
                switch item {
                case .settings: Preferences()
                case .course(let c): CourseEditor(course:c)
                case .topic(let t): TopicEditor(topic:t)
                case .event(let e): EventEditor(event:e)
                case .search: Search()
                case .alerts: VStack { Upcoming(); Button("Close") { s.sheet = nil } }
                }
            }.padding(24).frame(width:500).background(Color.navy).preferredColorScheme(day ? .light : .dark).tint(Color.tide)
        }
        .alert("Couldn’t save changes",isPresented:Binding(get:{ !s.blocked && !s.error.isEmpty },set:{ _ in s.error = "" })) { Button("OK") {} } message: { Text(s.error) }
    }
}
struct Preferences: View {
    @Environment(Study.self) var s
    @AppStorage("name") var name = ""
    @AppStorage("target") var target = 4.0
    @AppStorage("minimal") var minimal = false
    @AppStorage("motion") var motion = false
    @AppStorage("reduce") var reduce = false
    @AppStorage("light") var light = 0.92
    @AppStorage("glow") var glow = 0.45
    @AppStorage("day") var day = false
    @AppStorage("large") var large = false
    var body: some View {
        VStack(spacing:20) {
            Text("Profile & appearance").font(Design.serif(26))
            Form {
                TextField("First name",text:$name)
                Stepper("Target GPA  \(target, specifier:"%.2f")",value:$target,in:0...4,step:0.01)
                Toggle("Light appearance",isOn:$day)
                Toggle("Animate ocean",isOn:$motion)
                Toggle("Minimal distractions",isOn:$minimal)
                Toggle("Reduce motion",isOn:$reduce)
                Toggle("Larger body text",isOn:$large)
                Slider(value:$light) { Text("Background brightness") }
                Slider(value:$glow) { Text("Glow intensity") }
            }
            if !Study.testing { Privacy() }
            Button("Done") { s.sheet = nil }.buttonStyle(GlowButton()).keyboardShortcut(.defaultAction)
        }
    }
}
