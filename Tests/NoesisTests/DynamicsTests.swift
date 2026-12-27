import Foundation
import Testing
@testable import Noesis

@Test func membraneAndTransmission() {
    let lab = Experiment.membrane
    #expect(AxonPair.vtrap(0) == 10)
    let silent = lab.run([0,20,100,0])
    #expect(silent.samples.allSatisfy{ abs($0.values[0]+65)<0.1 })
    let active = lab.run([12,23,100,0])
    #expect(active.samples.map{$0.values[0]}.max()!>25)
    #expect(active.samples.map{$0.values[1]}.max()! < -60)
    #expect(lab.run(lab.defaults).samples.map{$0.values[1]}.max()! > 0)
}
@Test func periodicMolecules() {
    let force = Ensemble.forces([SIMD2(0.2,0),SIMD2(5,0)],6)
    #expect(force.0[0]+force.0[1] == .zero)
    #expect(abs(Ensemble.pair(pow(2,1.0/6)).force)<1e-8)
    let trace = Experiment.fluid.run(Experiment.fluid.defaults)
    #expect(trace.finite)
    #expect(trace.samples.allSatisfy{abs($0.values[4])<0.05})
    #expect(trace.samples.allSatisfy{$0.positions.allSatisfy{ (0...1).contains($0.x) && (0...1).contains($0.y) }})
}
@Test func chemicalEquilibriumAndMass() {
    let curve = Experiment.buffer.run([4.8,0.1,0.1]).samples
    #expect(abs(curve[100].values[0]-4.8)<0.002)
    #expect(curve[200].x == 25)
    #expect(curve[200].values[0]>8)
    #expect(zip(curve,curve.dropFirst()).allSatisfy{$0.values[0]<$1.values[0]})
    let receptor = Experiment.binding.run([1,1,1,1])
    #expect(receptor.samples.allSatisfy{abs($0.values.prefix(3).reduce(0,+)-1)<1e-9})
    #expect(abs(receptor.samples[200].values[3]-0.5)<0.001)
}
@Test func controlledExperiments() {
    let motion = Experiment.pendulum.run([120,1,0,0])
    let initial = motion.samples[0].values[2]
    #expect(motion.samples.allSatisfy{abs($0.values[2]-initial)<1e-6})
    let method = Experiment.solver.run([2,0.1,40]).samples.last!
    #expect(method.values[4]<method.values[3])
    let data = Experiment.causal.run([1,0.35,3,500,19])
    let means = (0...2).map { j in data.samples.map{$0.values[j]}.reduce(0,+)/Double(data.samples.count) }
    #expect(means[0]>2.9 && means[0]<3.3)
    #expect(abs(means[1]-1)<0.08 && abs(means[2]-1)<0.08)
}

@Test func experimentBounds() {
    for lab in Experiment.allCases {
        for inputs in [lab.inputs.map{$0.range.lowerBound},lab.inputs.map{$0.range.upperBound},lab.defaults] {
            let trace = lab.run(inputs)
            #expect(trace.finite)
            #expect(trace.samples.allSatisfy{$0.values.count == lab.series.count})
            #expect(zip(trace.samples,trace.samples.dropFirst()).allSatisfy{$0.x < $1.x})
        }
        #expect(!lab.run([]).finite)
    }
}

@Test func sweepReproducible() {
    let lab = Experiment.solver
    let result = lab.sweep(lab.defaults,input:2,channel:3)
    #expect(result.count == 7)
    #expect(result.first?.id == 12 && result.last?.id == 180)
    #expect(result.last!.maximum < result.first!.maximum)
    for row in result {
        let samples = lab.run([2,0.1,row.id]).samples
        #expect(row.last == samples.last!.values[3])
    }
}

@Test func separatePeakFromEndpoint() {
    let lab = Experiment.solver
    let rows = lab.sweep(lab.defaults,input:0,channel:3)
    let comparison = SweepResult.comparison(rows,input:"Growth rate",output:"Euler absolute error")
    #expect(comparison.contains("Growth rate goes from 0.1 to 4"))
    #expect(comparison.contains("Maximum · nondecreasing"))
    #expect(comparison.contains("Last observation · mixed"))
    #expect(comparison.contains("Minimum · constant"))
}

@Test func organicAndOrbit() {
    let reaction = Experiment.substitution.run([70,-20,15]).samples
    #expect(reaction.first!.values[0] == 0 && reaction.last!.values[0] == -20)
    #expect(reaction[100].values[0] == 70 && reaction[100].values[3] == 0)
    #expect(reaction.allSatisfy{abs($0.values[1]+$0.values[2]-1)<1e-12})
    let plus = Experiment.orbit.run([1,2,3]).samples
    let minus = Experiment.orbit.run([-1,2,3]).samples
    #expect(zip(plus,minus).allSatisfy{abs($0.values[1]+$1.values[1])<1e-10})
    #expect(plus.allSatisfy{abs($0.values[5]-4.5)<1e-10})
    #expect(Experiment.orbit.run([1,0,3]).samples.last!.values[0] == 30)
}

@Test func chainEnumerationAndRecovery() {
    let four = LatticeChain.shapes(4)
    #expect(four.count == 9 && four.filter{$0.contacts==1}.count == 2)
    #expect(LatticeChain.shapes(6).count == 71)
    let free = Experiment.chain.run([4,0]).samples
    #expect(free.allSatisfy{abs($0.values[0]-2.0/9)<1e-10 && $0.values[3]==0})
    let trace = Experiment.depression.run([40,80,0.5,5]).samples
    #expect(abs(trace[40].values[2]-0.5*(1-0.5*exp(-0.5)))<1e-10)
    #expect(trace.allSatisfy{ (0...1).contains($0.values[1]) })
}

@Test func intervalsAndIntegration() {
    let trials = Experiment.intervals.run([0,1,30,13]).samples
    #expect(trials.allSatisfy{ ($0.values[6]<0.05) == ($0.values[1]>0 || $0.values[2]<0) })
    #expect(abs(trials.last!.values[4]-0.95)<0.04)
    let fine = Experiment.quadrature.run([1,1,100]).samples.last!
    #expect(abs(fine.values[5]-sin(1))<1e-9)
    #expect(fine.values[2]<fine.values[1] && fine.values[1]<fine.values[0])
}
