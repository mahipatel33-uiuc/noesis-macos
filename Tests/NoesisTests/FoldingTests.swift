import Foundation
import Testing
import simd
@testable import Noesis

@Test func structureReference() {
    #expect(TrpCage.models.count == 38)
    for n in 1...38 {
        let f = Folding(model:n)
        #expect(f.native.count == 20 && !f.contacts.isEmpty)
        let m = f.metrics(f.native)
        #expect(m[0] == 1 && m[2] == 0)
        #expect((5...10).contains(m[1]))
        #expect(f.metrics(f.native.map{$0+SIMD3(10,2,-4)})[2]<1e-12)
    }
}
@Test func forceGradient() {
    let f = Folding(model:1)
    var q = f.native, force = Array(repeating:SIMD3<Double>.zero,count:20)
    q[5].x += 0.4
    _ = f.evaluate(q,strength:0.7,force:&force)
    let actual = force[5].x
    #expect(simd_length(force.reduce(.zero,+))<1e-10)
    q[5].x += 1e-5
    let above = f.evaluate(q,strength:0.7,force:&force)
    q[5].x -= 2e-5
    let below = f.evaluate(q,strength:0.7,force:&force)
    #expect(abs(actual+(above-below)/2e-5)<1e-6)
}
@Test func foldingTrajectory() {
    let lab = Experiment.folding
    let trace = lab.run(lab.defaults)
    let end = trace.samples.last!.values
    print(trace.summary)
    #expect(trace.finite && trace.samples.count == 301)
    #expect(end[0]>0.65 && end[2]<trace.samples.first!.values[2])
    #expect(trace.samples[100].values[5] == 0.1)
    #expect(lab.run(lab.defaults).samples.last!.values == end)
}

@Test func withheldEnsemble() {
    let trials = EnsembleCheck.trials
    #expect(trials.count == 38)
    for trial in trials {
        let held = trial.held
        #expect(trial.choice != held && trial.baseline>0)
        var matrix = EnsembleCheck.errors
        for i in matrix.indices { matrix[i][held] = .nan; matrix[held][i] = .nan }
        #expect(EnsembleCheck.representative(matrix.indices.filter{$0 != held},matrix:matrix)==trial.choice)
        let reference = Folding(model:held+1)
        #expect(abs(reference.metrics(TrpCage.models[trial.choice])[2]-trial.error)<1e-10)
    }
    print("Ensemble",trials[0].choice+1,trials[0].error,trials[0].baseline,trials.filter{$0.error<$0.baseline}.count)
}
