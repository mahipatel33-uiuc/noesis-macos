import Foundation
import Testing
@testable import Noesis

@Test func numerical() {
    let f:(Double)->Double = { Formula.value("x^2-4",$0) }
    #expect(f(3) == 5)
    #expect(abs(MathLab.derivative(f,3)-6)<1e-6)
    #expect(abs(MathLab.integral(f,0,3)+3)<1e-6)
    #expect(abs(MathLab.root(f,0,3)!-2)<1e-6)
    #expect(Formula.value("exec()",1).isNaN)
    #expect(Formula.value("1/0",1).isNaN)
    #expect(Formula.value("-2^2",0) == -4)
    #expect(MathLab.summary([1,2,3]) != nil)
}
@Test func referenceCases() {
    #expect(Simulation.physics.value(1,10,0) == 5.095)
    #expect(Simulation.calculus.value(2,1,1) == 5)
    #expect(Simulation.bio.value(2,10,2) == 5)
    #expect(abs(Simulation.chem.value(log(2),10,1)-5)<1e-6)
    #expect(Simulation.neuro.value(0,1,1) == 0)
    #expect(abs(Simulation.stats.value(0,0,1)-0.39894228)<1e-6)
}

@Test func privacy() throws {
    #expect(try LocalTutor.endpoint(11434).host == "127.0.0.1")
    #expect(throws:StorageIssue.self) { try LocalTutor.endpoint(-1) }
    #expect(throws:StorageIssue.self) { try LocalTutor.decode(Data("invalid".utf8)) }
    #expect(Analytics.csv("=A1").contains("'="))
}

@Test func generatedKeys() {
    for g in Generator.allCases {
        for a in [2,11,40] {
            let item = g.make(topic:UUID(),a:a,b:50)
            #expect(item != nil)
            #expect(item?.check(item?.key ?? "") == true)
        }
    }
}

@Test func balancingAndDimensions() {
    #expect(Composition.balance("Fe + O2 -> Fe2O3") == "4Fe + 3O2 → 2Fe2O3")
    #expect(Composition.balance("Ca(OH)2 + HCl -> CaCl2 + H2O") == "Ca(OH)2 + 2HCl → CaCl2 + 2H2O")
    #expect(Composition.balance("H2 -> O2") == nil)
    #expect(Dimensions.vector("kg*m/s^2") == Dimensions.vector("N"))
    #expect(Dimensions.vector("N*m") == Dimensions.vector("J"))
    #expect(Dimensions.vector("N") != Dimensions.vector("J"))
}

@Test func additionalModels() {
    for model in Simulation.allCases {
        for lab in Investigation.menu(model) {
            for x in [0.0,1,5,10] { #expect(lab.f(x,2,1).isFinite) }
        }
    }
    #expect(Investigation.menu(.physics).first?.f(1,2,2) == 3)
    #expect(Investigation.menu(.calculus).first?.f(0,2,1) == 2)
    #expect(Investigation.menu(.stats)[2].f(1,1,1) == 1)
}
@MainActor @Test func regression() {
    let fit = RegressionLab.fit([.init(x:1,y:3),.init(x:2,y:5),.init(x:3,y:7)])
    #expect(fit?.0 == 2)
    #expect(fit?.1 == 1)
}

@Test func limitsAndHostIsolation() throws {
    #expect(!Reservation(budget:0,used:0,price:1).permitted)
    #expect(!Reservation(budget:100,used:99,price:2).permitted)
    #expect(Reservation(budget:100,used:99,price:1).permitted)
    #expect(!Reservation(budget:Int.max,used:Int.max,price:Int.max).permitted)
    #expect(try RemoteKey.url("study.example.org").scheme == "https")
    #expect(throws:StorageIssue.self) { try RemoteKey.url("http://example.org") }
    #expect(throws:StorageIssue.self) { try RemoteKey.url("example.org@other.test") }
}
@Test func identities() {
    #expect(Polynomial.coefficients("(x+2)^2") == [4,4,1])
    #expect(Polynomial.coefficients("x*x+4*x+4") == Polynomial.coefficients("(x+2)^2"))
    #expect(Polynomial.coefficients("1000000000^8") == nil)
    #expect(Polynomial.coefficients("x^99") == nil)
    #expect(Polynomial.coefficients("1/x") == nil)
}
