import SwiftUI

// Conceptual diagrams only. Positions and distances are schematic.
struct ProcessLab:View {
    let subject:Simulation
    @State var stage = 0
    @State var choice = 0
    var titles:[String] {
        switch subject {
        case .bio: ["DNA replication","Transcription","Translation"]
        case .chem: ["Electron movement","Substitution","Proton transfer"]
        case .neuro: ["Action potential","Synaptic transmission","Circuit integration"]
        default: []
        }
    }
    var explanations:[[String]] {
        switch subject {
        case .bio: [
            ["Two complementary strands form one duplex.","The strands separate. Each serves as a template.","Each daughter duplex contains one parental strand and one newly synthesized strand."],
            ["The DNA template carries information.","An RNA strand forms complementary to the template.","RNA separates from the template. The DNA duplex remains."],
            ["A ribosome reads a messenger RNA.","Transfer RNAs pair with codons and bring amino acids.","The completed polypeptide is released at termination."]
        ]
        case .chem: [
            ["An electron pair is localized on a donor.","The arrow begins at the pair and points toward an acceptor.","A new bond shares the pair between atoms. Formal charges must be checked separately."],
            ["In an idealized SN2 substitution a nucleophile approaches opposite the leaving group.","Bond formation and cleavage occur together. The center passes through a transition state.","The central geometry inverts as the leaving group departs. This is a single concerted step."],
            ["A base offers an electron pair to an acidic hydrogen.","One pair forms the new bond while the old bond pair returns to the original donor atom.","Conjugate acid and conjugate base remain. Relative acidity determines equilibrium."]
        ]
        case .neuro: [
            ["The cell starts near resting potential.","Rapid inward current depolarizes the membrane.","Inactivation and delayed outward current bring the voltage back toward rest."],
            ["A presynaptic voltage change triggers transmitter release.","Transmitter crosses the cleft and binds receptors.","The postsynaptic response depends on receptor type and ionic gradients."],
            ["Multiple inputs reach a neuron.","Excitatory and inhibitory effects combine across time and space.","If threshold is reached a spike can propagate. This schematic omits timing and channel detail."]
        ]
        default: []
        }
    }
    var body:some View {
        if !titles.isEmpty {
            OceanGlassCard {
                Picker("Concept sequence",selection:$choice) {
                    ForEach(titles.indices,id:\.self){ Text(titles[$0]).tag($0) }
                }.onChange(of:choice){stage = 0}
                Text("Schematic · select a stage to inspect the change").font(.caption).foregroundStyle(Color.muted)
                Picker("Stage",selection:$stage) {
                    Text("1 · Initial").tag(0); Text("2 · Transition").tag(1); Text("3 · Outcome").tag(2)
                }.pickerStyle(.segmented)
                if subject == .bio { biology }
                if subject == .chem { chemistry }
                if subject == .neuro { neuron }
                Text(explanations[choice][stage]).foregroundStyle(Color.sea)
            }
        }
    }
    func strand(_ name:String,_ color:Color,_ length:Int) -> some View {
        HStack {
            Text(name).frame(width:125,alignment:.leading)
            ForEach(0..<length,id:\.self) { _ in Capsule().fill(color).frame(width:17,height:10) }
        }
    }
    var biology:some View {
        VStack(alignment:.leading,spacing:8) {
            if choice == 2 {
                strand("Messenger RNA",.lilac,12)
                if stage<2 { Text("Ribosome").padding(8).background(Color.rose.opacity(0.2),in:.capsule).offset(x:stage == 0 ? 120 : 210) }
                if stage>0 { strand("Polypeptide",.rose,stage == 1 ? 2 : 4) }
            } else {
                strand("Parental DNA",.bio,12)
                if choice == 0 && stage>0 {
                    strand("New DNA",.tide,stage == 1 ? 5 : 12)
                    Divider()
                    strand("New DNA",.tide,stage == 1 ? 5 : 12)
                }
                strand("Parental DNA",.bio,12)
                if choice == 1 && stage>0 { strand("RNA transcript",.lilac,stage == 1 ? 6 : 12) }
            }
        }
    }
    var chemistry:some View {
        let samples = [
            ["D:     A","D:  ↷  A","D — A"],
            ["Nu:⁻     C — X","[ Nu ··· C ··· X ]‡","Nu — C     X⁻"],
            ["B:     H — A","B:  ↷  H — A  ↷","[B — H]⁺     A⁻"]
        ]
        return Text(samples[choice][stage]).font(.system(size:25,design:.serif)).foregroundStyle(Color.bio).frame(maxWidth:.infinity).padding()
    }
    var neuron:some View {
        let labels = [["Rest","Depolarize","Repolarize"],["Release","Cleft","Receptors"],["Inputs","Integration","Output"]]
        return HStack {
            ForEach(0..<3,id:\.self){ i in
                if i>0 { Image(systemName:"arrow.right") }
                Text(labels[choice][i]).padding().background((i == stage ? Color.tide : Color.sea).opacity(i == stage ? 0.25 : 0.05),in:.capsule)
            }
        }
    }
}
