import Testing
@testable import Noesis

@Test func gridEnumeration() {
    let shapes = BeadSearch.shapes
    // A straight chain has six orientations, a planar turn has 24 and a 3D walk has 48.
    var total = 0
    for shape in shapes {
        let sites = shape.sites
        guard sites.count==9, Set(sites).count==9 else { Issue.record("Invalid grid occupancy"); return }
        total += sites.contains{$0.z != 0} ? 48 : (sites.contains{$0.y != 0} ? 24:6)
        var pairs:Set<Int> = []
        for i in 1..<sites.count {
            for j in 0..<i {
                let v = sites[i] &- sites[j]
                let d = v.x*v.x+v.y*v.y+v.z*v.z
                if i==j+1 && d != 1 { Issue.record("Broken chain"); return }
                if i>j+1 && d==1 { pairs.insert(1<<i | 1<<j) }
            }
        }
        guard pairs==Set(shape.contacts) else { Issue.record("Incorrect contact set"); return }
    }
    #expect(total==387966)
    print("Grid shapes",shapes.count)
}

@Test func gridScores() {
    let neutral = BeadSearch.Result(0)
    #expect(neutral.best==0 && neutral.winners.count==BeadSearch.shapes.count)
    let scored = BeadSearch.Result(0b110101011)
    #expect(scored.best>0 && scored.histogram[scored.best]==scored.winners.count)
    #expect(scored.histogram.values.reduce(0,+)==BeadSearch.shapes.count)
    #expect(BeadSearch.Result(3).best==0)
    #expect(BeadSearch.Result(9).best==1)
    print("Grid example",scored.best,scored.winners.count)
}
