import Foundation
import Testing
@testable import Noesis

@Test func localAuthorAndMarker() async throws {
    guard let path = ProcessInfo.processInfo.environment["NOESIS_MODEL_TEST"] else { return }
    let root = URL(fileURLWithPath:path)
    let topic = UUID()
    let text = try await Guided.ask(Guided.algebra,"7",root:root)
    #expect(!Guided.equations(text,topic:topic).isEmpty)
    let source = "The acceleration of an object depends on its mass and the net force acting on it. Momentum is the product of mass and velocity."
    let terms = try await Guided.ask(Guided.terms,source,root:root)
    #expect(!Guided.cloze(terms,source:source,topic:topic).isEmpty)
    let item = Item(topic:topic,question:"Explain the motion.",key:"Mentions constant velocity\nGives the value of the mass",kind:"Free response",points:4)
    let answer = Answer(item:item,response:"The cart moves at constant velocity because the forces balance. The net force is zero.")
    let mark = try await Marking.grade(answer,root:root)
    #expect(mark.points == 2)
}

@Test func lectureRoundTrip() throws {
    guard let path = ProcessInfo.processInfo.environment["NOESIS_COURSE_TEST"] else { return }
    let root = URL(fileURLWithPath:path)
    let manifest = try String(contentsOf:root.appending(path:"queries.txt"),encoding:.utf8).split(whereSeparator:\.isNewline).map(String.init)
    #expect(manifest.count>=4)
    var pages = [SourcePage]()
    for i in manifest.indices {
        let imported = try SourcePage.read(root.appending(path:"\(i).txt"))
        #expect(imported.count == 1)
        pages += imported
    }
    let course = Course(name:"Lecture QA",pages:pages)
    let file = root.appending(path:"qa.sqlite")
    try Library(courses:[course]).save(to:file)
    let loaded = try #require(Library.load(from:file).courses.first)
    let saved = try #require(loaded.pages)
    #expect(saved.map(\.text) == pages.map(\.text))
    let drafts = OutlineEntry.extract(saved).map{$0.draft(course:course.id,topics:[])}
    #expect(drafts.count == saved.count)
    #expect(Set(drafts.map(\.title)).count == saved.count)
    #expect(drafts.allSatisfy{$0.title.filled && $0.origin != nil})
    let planning = Library(courses:[loaded],topics:drafts)
    #expect(planning.ranked(at:Date()).count == saved.count)
    for (page,term) in zip(saved,manifest) {
        let search = SourcePage.search(term,in:saved)
        #expect(search.contains{$0.id == page.id})
        let results = Passage.retrieve(term,courses:[loaded])
        #expect(results.first?.id == page.id)
        let pin = Passage.evidence(term,course:loaded,pinned:page.id)
        #expect(pin.first?.body.localizedCaseInsensitiveContains(term) == true)
        #expect(pin.allSatisfy{$0.id == page.id && $0.source.contains(page.citation)})
    }
    #expect(Passage.retrieve("xyzzyunmatched",courses:[loaded]).isEmpty)
    print("Lecture QA · \(saved.count) extracts · \(saved.reduce(0){$0+$1.text.count}) characters · \(OutlineEntry.extract(saved).count) labeled headings")
}

@Test func guidedChecks() {
    let id = UUID()
    let questions = Guided.equations("3*x + 5 = 26\n3x+5=26\n0x+2=2\n2x+3=4\n2x+1=3 x=7\n-2x-1=3",topic:id)
    #expect(questions.map(\.key) == ["7","-2"])
    let recall = Guided.cloze("ass\nvelocity\nMomentum",source:"Momentum is the product of mass and velocity.",topic:id)
    #expect(recall.map(\.key) == ["velocity"])
    let a = Answer(item:Item(topic:id,points:6),response:"The cart is moving at constant velocity.")
    #expect(Marking.check("1|YES|constant velocity\n2|NO|No mass",criteria:["speed","mass"],answer:a)?.points == 3)
    #expect(Marking.check("1|YES|accelerating",criteria:["motion"],answer:a) == nil)
    #expect(Marking.check("1|NO|no",criteria:["a","b"],answer:a) == nil)
}

@Test func gapsAndWindows() throws {
    let id = UUID()
    var base = Topic(course:id,title:"Net force")
    let advanced = Topic(course:id,title:"Motion",prompt:"Calculate net force.")
    let cycle = Topic(course:id,title:"Calculate",prerequisites:[advanced.id])
    let partial = Topic(course:id,title:"Cal")
    var lib = Library(topics:[base,advanced,cycle,partial])
    #expect(lib.suggestions(for:advanced).map(\.id) == [base.id])
    #expect(lib.gapEvidence(for:base) == "Untested without hints")
    base.history = [Attempt(recalled:true,confidence:0.9,hinted:false)]
    #expect(lib.gapEvidence(for:base) == nil)
    lib.results = [ResultSet(date:Date().addingTimeInterval(10),minutes:3,answers:[Answer(item:Item(topic:base.id,key:"7"),response:"6")])]
    #expect(lib.gapEvidence(for:base) == "Missed a keyed question")
    let day = Calendar.current.startOfDay(for:Date())
    let key = Calendar.current.component(.weekday,from:day)
    lib.periods = [key:[Availability(start:960,length:15),Availability(start:480,length:10),Availability(start:485,length:10)]]
    let restored = try JSONDecoder().decode(Library.self,from:JSONEncoder().encode(lib))
    let slots = restored.slots(date:day,minutes:30,energy:3,rest:5)[0]
    #expect(slots.map{Calendar.current.component(.hour,from:$0.time)} == [8,16])
    lib.periods?[key] = []
    #expect(lib.slots(date:day,minutes:30,energy:3,rest:5)[0].isEmpty)
}

@Test func targetAndBreadth() {
    let a = UUID(),b = UUID()
    let items = [Item(topic:a,level:"Foundational"),Item(topic:a,level:"Advanced"),Item(topic:b)]
    let hard = Library().adaptivePool(items,target:0.5)
    #expect(hard.first?.level == "Advanced")
    #expect(hard[1].topic == b)
    #expect(Library().adaptivePool(items,target:0.9).first?.level == "Foundational")
}

@Test func assignmentChecks() {
    #expect(AssignmentReview.inspect("def f():\n  pass",lab:false).contains("L2"))
    let fit = AssignmentReview.inspect("t (s),x (m)\n0,1\n1,3\n2,5",lab:true)
    #expect(fit.contains("slope 2, intercept 1, R² 1, RMSE 0"))
    for data in ["1,2\n1,3","1,2\n2,NaN\n3,4","1,2\n3,\n4,2"] {
        #expect(AssignmentReview.inspect(data,lab:true).contains("withheld"))
    }
}

@Test func circuitSpringAndInk() throws {
    let rc = Experiment.circuit.run([10,100,5,3]).samples
    #expect(abs(rc[50].values[0]-5*(1-exp(-1.0))) < 1e-10)
    #expect(rc[150].values[1]<0)
    let elastic = Experiment.spring.run([1,9,0,1]).samples
    #expect(elastic.allSatisfy{abs($0.values[4]-4.5)<1e-9})
    let critical = Experiment.spring.run([1,9,6,1]).samples
    #expect(abs(critical[60].values[0]-4*exp(-3.0))<1e-9)
    let ink = try #require(InkRecognition.crop([[CGPoint(x:0.1,y:0.1),CGPoint(x:0.3,y:0.3)]],size:CGSize(width:600,height:300)))
    #expect(ink.lines[0].allSatisfy{$0.x>0 && $0.x<1 && $0.y>0 && $0.y<1})
    #expect(abs(ink.frame.width/ink.frame.height-152.0/92)<1e-7)
}

@Test func localAssignmentInterpretation() async throws {
    guard let path = ProcessInfo.processInfo.environment["NOESIS_MODEL_TEST"] else { return }
    let root = URL(fileURLWithPath:path)
    let code = try await AssignmentReview.review("Return the sum of two integers.",input:"def add(a,b):\n    return a-b",lab:false,root:root)
    #expect(code.lowercased().contains("subtract") || code.contains("a + b") || code.contains("a+b"))
    let lab = try await AssignmentReview.review("Report the slope of distance against time.",input:"time (s),distance (m)\n0,0\n1,3\n2,6",lab:true,root:root)
    #expect(lab.contains("3") && lab.lowercased().contains("slope"))
}

@Test func lectureTitles() {
    let page = SourcePage(source:URL(fileURLWithPath:"/sample.pdf"),number:1,text:"Survey of physics\r\nMomentum and\r\nCollisions\r\nHandouts for Lectures 7–8")
    let topics = OutlineEntry.extract([page])
    #expect(topics.map(\.title) == ["Momentum and Collisions"])
}

@Test func recentMissOverridesFutureReview() {
    let now = Date()
    let base = Topic(course:UUID(),title:"Momentum",history:[Attempt(date:now,recalled:true,confidence:0.8,hinted:false)])
    let child = Topic(course:base.course,title:"Collision",prerequisites:[base.id])
    let miss = Answer(item:Item(topic:base.id,key:"5"),response:"0")
    let test = ResultSet(date:now.addingTimeInterval(2),minutes:0,answers:[miss])
    let library = Library(topics:[base,child],results:[test])
    #expect(library.ranked(at:now.addingTimeInterval(5)).first?.id == base.id)
}

@Test func largeTopicQueue() {
    let id = UUID()
    let topics = (0..<3000).map{Topic(course:id,title:"Practice \($0)")}
    let library = Library(topics:topics)
    let queue = library.ranked(at:Date())
    #expect(Set(queue.map(\.id)).count == topics.count)
}
