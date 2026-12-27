import Testing
import Foundation
@testable import Noesis

@Test func graph() {
    let id = UUID()
    let base = Topic(course:id,title:"Base")
    let top = Topic(course:id,title:"Top",prerequisites:[base.id])
    var l = Library(topics:[top,base])
    #expect(l.ancestors(of:top.id).map(\.id) == [base.id])
    #expect(l.queue(at:Date()).first?.id == base.id)
    l.topics[1].history = [Attempt(recalled:true,confidence:0.9,hinted:false)]
    #expect(l.queue(at:Date()).first?.id == top.id)
    #expect(l.plan(at:Date(),minutes:10,energy:3,breakTime:5).flatMap{$0}.isEmpty)
}
@Test func memory() {
    let good = Attempt(recalled:true,confidence:1,hinted:false)
    #expect(Memory.trace([]) == nil)
    #expect(Memory.trace([true])! > Memory.trace([false])!)
    #expect(Memory.interval([good,good,good]) == 15)
    let miss = Attempt(recalled:false,confidence:1,errorType:"Units")
    #expect(Memory.interval([good,good,miss]) == 1)
    #expect(Topic(course:UUID(),history:[miss,miss]).recurring == "Units")
}

@Test func freshExam() {
    let id = UUID()
    let item = Item(topic:id,question:"1 + 2",key:"3",kind:"Numeric")
    let response = Answer(item:item,response:"3.0000")
    let result = ResultSet(minutes:10,answers:[response])
    var l = Library(bank:[item,item])
    #expect(l.fresh(topic:nil,level:"All",kind:"All").count == 1)
    #expect(result.fraction == 1)
    #expect(!item.check("nan"))
    l.results = [result]
    #expect(l.fresh(topic:nil,level:"All",kind:"All").isEmpty)
}

@Test func interventions() {
    let id = UUID()
    let a = Topic(course:id,title:"first"), b = Topic(course:id,title:"second")
    var library = Library(topics:[a,b])
    #expect(library.match(a)?.id == b.id)
    let exam = ResultSet(minutes:20,answers:[Answer(item:Item(topic:b.id,key:"A"),response:"B")])
    library.results = [exam]
    #expect(library.ranked(at:Date()).first?.id == b.id)
    #expect(Evidence(b,in:library).accuracy == 0)
    #expect(Evidence(b,in:library).next(0.9).contains("Limited"))
    let missed = Attempt(recalled:false,confidence:0.8,errorType:"Units")
    #expect(library.intervention(Topic(course:id,history:[missed,missed])) == "Reconstruct")
}
@Test func overlappingQuotasAndManualScores() {
    let id = UUID()
    let first = Item(topic:id,kind:"Numeric")
    let other = Item(topic:id,kind:"Free response")
    let plan = [BlueprintLine(),BlueprintLine(kind:"Numeric",points:3)]
    let pool = BlueprintLine.assemble(plan,from:[first,other])
    #expect(pool?.first?.id == other.id)
    #expect(pool?.last?.points == 3)
    #expect(BlueprintLine.assemble(plan,from:[first]) == nil)
    let test = ResultSet(minutes:5,answers:[Answer(item:other,awarded:1)])
    #expect(test.fraction == 1)
    #expect(Evidence(Topic(id:id,course:UUID()),in:Library(results:[test])).answers.isEmpty)
}
@Test func noPrematureMastery() {
    let t = Topic(course:UUID(),history:[Attempt(recalled:true,confidence:1,hinted:false,delayed:true)])
    let item = Item(topic:t.id,question:"Test",key:"A",transfer:true)
    let test = ResultSet(minutes:5,answers:[Answer(item:item,response:"A",confidence:1)])
    #expect(!Evidence(t,in:Library(results:[test])).meetsTarget(0.9))
}

@Test func scaleIsolationAndCalibration() {
    let topic = UUID()
    let data = (0..<20).map { i -> Answer in
        let item = Item(topic:topic,question:String(i),key:"A",calibration:Calibration(scale:"controlled"))
        return Answer(item:item,response:i%2 == 0 ? "A" : "B")
    }
    #expect(Trace2PL.fit(data,scale:"controlled")?.theta == 0)
    #expect(Trace2PL.fit(data,scale:"unknown") == nil)
    #expect(Trace2PL.fit(Array(data.dropFirst()),scale:"controlled") == nil)
    #expect(Trace2PL.fit(Array(repeating:data[0],count:30),scale:"controlled") == nil)
    let previous = ResultSet(minutes:0,answers:[data[1]])
    let items = ["Advanced","Foundational"].map{Item(topic:topic,level:$0)}
    #expect(Library(results:[previous]).adaptivePool(items).first?.level == "Foundational")
}
