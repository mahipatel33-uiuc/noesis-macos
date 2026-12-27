import SwiftUI
import simd
import UniformTypeIdentifiers

struct GeometryPrediction:Decodable {
    struct Frame:Decodable {
        let points:[[Double]]
        let energy:Double
        let sdf:String
        func xyz(_ i:Int)->SIMD3<Double> { SIMD3(points[i][0],points[i][1],points[i][2]) }
        func measure(_ ids:[Int])->String {
            guard ids.count>=2 else { return "Select two atoms for distance or three for an angle." }
            let a = xyz(ids[0])-xyz(ids[1])
            if ids.count == 2 { return simd_length(a).labNumber+" Å" }
            let b = xyz(ids[2])-xyz(ids[1])
            let cosine = simd_dot(simd_normalize(a),simd_normalize(b))
            return (acos(min(1,max(-1,cosine)))*180/Double.pi).labNumber+"°"
        }
    }
    let smiles:String, formula:String, field:String
    let symbols:[String], bonds:[[Double]], frames:[Frame]
    let embedded:Int, converged:Int, unspecified:Int
    static func predict(_ smiles:String,count:Int,root:URL) throws -> Self {
        let script = root.appending(path:"conformers.py")
        guard FileManager.default.fileExists(atPath:script.path) else { throw StorageIssue("Chemistry libraries missing. See the local setup in README.") }
        let proc = Process(),input = Pipe(),output = Pipe()
        proc.executableURL = URL(fileURLWithPath:"/usr/bin/python3")
        proc.arguments = ["-I","-B",script.path]
        proc.environment = ["PATH":"/usr/bin:/bin","LANG":"en_US.UTF-8","OPENBLAS_NUM_THREADS":"1"]
        proc.standardInput = input; proc.standardOutput = output; proc.standardError = FileHandle.nullDevice
        let data = try JSONSerialization.data(withJSONObject:["smiles":smiles.trimmingCharacters(in:.whitespacesAndNewlines),"count":count])
        guard data.count<2048 else { throw StorageIssue("Shorten the molecule input.") }
        try proc.run()
        let timer = DispatchWorkItem { if proc.isRunning { proc.terminate() } }
        DispatchQueue.global().asyncAfter(deadline:.now()+90,execute:timer)
        defer { timer.cancel() }
        try input.fileHandleForWriting.write(contentsOf:data); try input.fileHandleForWriting.close()
        let bytes = try output.fileHandleForReading.readToEnd() ?? Data()
        proc.waitUntilExit()
        if let failure = try? JSONDecoder().decode([String:String].self,from:bytes),let error = failure["error"] { throw StorageIssue(error) }
        guard proc.terminationStatus == 0,let result = try? JSONDecoder().decode(Self.self,from:bytes),!result.frames.isEmpty else {
            throw StorageIssue("Local chemistry engine unavailable or timed out. Check Apple’s Command Line Tools and the bundled RDKit libraries.")
        }
        return result
    }
}

struct MoleculeStudio:View {
    @Environment(Study.self) var study
    @State private var input = "CCCC"
    @State private var count = 16
    @State private var molecule:GeometryPrediction?
    @State private var frame = 0
    @State private var busy = false
    @State private var message = ""
    @State private var hydrogen = true
    @State private var picked:[Int] = []
    @State private var zoom = 1.0
    var body:some View {
        OceanGlassCard {
            Text("3D molecular structure").font(Design.serif(26))
            Text("Enter one small molecule in SMILES notation. RDKit samples 3D conformers with ETKDGv3, then minimizes and ranks converged geometries. The lowest sampled energy is an estimate. Solvent, temperature and quantum effects are omitted.").foregroundStyle(Color.sea)
            HStack {
                Menu("Examples") {
                    ForEach(["Butane|CCCC","Cyclohexane|C1CCCCC1","Ethanol|CCO","Benzene|c1ccccc1","Acetone|CC(=O)C","Caffeine|Cn1c(=O)c2c(ncn2C)n(C)c1=O"],id:\.self) { item in
                        let pair = item.components(separatedBy:"|")
                        Button(pair[0]) { input = pair[1] }
                    }
                }
                TextField("SMILES",text:$input).font(.body.monospaced()).textFieldStyle(.roundedBorder)
                Picker("Samples",selection:$count) { ForEach([4,8,16,32],id:\.self){Text(String($0))} }.frame(width:130)
                Button("Predict 3D") { predict() }.buttonStyle(GlowButton()).disabled(!input.filled || input.count>180)
            }.disabled(busy).onChange(of:input){ molecule = nil; message = "" }
            if busy { ProgressView("Optimizing conformers on this Mac…") }
            if message.filled { Text(message).foregroundStyle(Color.rose) }
            if let molecule { display(molecule) }
        }
    }
    func predict() {
        guard let root = Bundle.main.resourceURL?.appending(path:"Chemistry") else { return }
        busy = true; message = ""; molecule = nil; picked = []; frame = 0; zoom = 1
        let smiles = input, samples = count
        Task {
            defer { busy = false }
            do { molecule = try await Task.detached { try GeometryPrediction.predict(smiles,count:samples,root:root) }.value }
            catch { message = error.localizedDescription }
        }
    }
    @ViewBuilder func display(_ mol:GeometryPrediction)->some View {
        let current = mol.frames[frame]
        let delta = current.energy-mol.frames[0].energy
        HStack {
            Text(mol.formula).font(.title2.bold())
            Text(mol.smiles).textSelection(.enabled)
            Spacer()
            Text("\(mol.embedded) embedded · \(mol.converged) converged · \(mol.frames.count) distinct")
        }
        if mol.unspecified>0 { Text("Unspecified stereochemistry at \(mol.unspecified) sites. Specify the intended isomer before comparing energies.").foregroundStyle(Color.rose) }
        HStack {
            Picker("Conformer",selection:$frame) {
                ForEach(mol.frames.indices,id:\.self) { i in Text("\(i+1) · ΔE "+(mol.frames[i].energy-mol.frames[0].energy).labNumber+" kcal/mol").tag(i) }
            }
            Toggle("Hydrogens",isOn:$hydrogen).onChange(of:hydrogen){picked = []}
            Slider(value:$zoom,in:0.65...2.6).frame(width:110).accessibilityLabel("Zoom")
        }
        MoleculeCanvas(mol:mol,frame:frame,hydrogen:hydrogen,zoom:zoom,picked:$picked)
            .frame(height:330).background(Color.midnight,in:.rect(cornerRadius:16)).clipped()
        Text("Drag to rotate. Select atom centers in order. The middle atom is the angle vertex.").font(.caption)
        HStack {
            Text(picked.map{mol.symbols[$0]+String($0+1)}.joined(separator:" – ")).bold()
            Text(current.measure(picked)).foregroundStyle(Color.tide)
            Button("Clear") { picked = [] }
            Spacer()
            Text(mol.field+" · "+current.energy.labNumber+" kcal/mol")
        }
        DisclosureGroup("Atom coordinates · Å") {
            ForEach(mol.symbols.indices,id:\.self) { i in
                if hydrogen || mol.symbols[i] != "H" {
                    Button(mol.symbols[i]+String(i+1)+"     "+current.points[i].map(\.labNumber).joined(separator:"     ")) {
                        picked = picked.count>=3 || picked.contains(i) ? [i]:picked+[i]
                    }.font(.body.monospaced())
                }
            }
        }
        HStack {
            Button("Export conformers · SDF") {
                let panel = NSSavePanel(); panel.nameFieldStringValue = "conformers.sdf"
                if panel.runModal() == .OK,let url = panel.url {
                    do { try mol.frames.map(\.sdf).joined().write(to:url,atomically:true,encoding:.utf8) }
                    catch { message = error.localizedDescription }
                }
            }
            Button("Discuss geometry") {
                var detail = mol.formula+" · "+mol.smiles+" · "+mol.field+" · ΔE from sampled minimum "+delta.labNumber+" kcal/mol."
                if picked.count>=2 { detail += " Measured "+picked.map{mol.symbols[$0]+String($0+1)}.joined(separator:"–")+" = "+current.measure(picked) }
                detail += " Local force-field estimates. No solvent model. Unspecified stereo sites: "+String(mol.unspecified)
                study.explain(TutorSeed(title:"Molecular geometry",details:detail,question:"What can I infer from this geometry, and what are the limits of this estimate?"))
            }
        }
    }
}

struct MoleculeCanvas:View {
    let mol:GeometryPrediction
    let frame:Int
    let hydrogen:Bool
    let zoom:Double
    @Binding var picked:[Int]
    @State private var rotation = CGSize(width:15,height:-20)
    @GestureState private var drag = CGSize.zero
    func color(_ s:String)->Color {
        switch s {
        case "O": .rose
        case "N": .blue
        case "H": .white
        case "C": Color(red:0.45,green:0.62,blue:0.78)
        case "F","Cl": .green
        default: .orange
        }
    }
    func projected(_ size:CGSize)->[SIMD3<Double>] {
        let f = mol.frames[frame]
        let center = mol.symbols.indices.map{f.xyz($0)}.reduce(.zero,+)/Double(mol.symbols.count)
        let yaw = simd_quatd(angle:Double(rotation.width+drag.width)/90,axis:SIMD3(0,1,0))
        let pitch = simd_quatd(angle:Double(rotation.height+drag.height)/90,axis:SIMD3(-1,0,0))
        let vectors = mol.symbols.indices.map{pitch.act(yaw.act(f.xyz($0)-center))}
        let radius:Double = vectors.map{simd_length($0)}.max() ?? 1
        let scale:Double = zoom*(Double(min(size.width,size.height))/2-26)/max(1.0,radius)
        return vectors.map{$0*scale+SIMD3<Double>(Double(size.width)/2,Double(size.height)/2,0)}
    }
    var body:some View {
        GeometryReader { proxy in
            let points = projected(proxy.size)
            let visible = points.indices.filter{hydrogen || mol.symbols[$0] != "H"}.sorted{points[$0].z<points[$1].z}
            Canvas { ctx,size in
                func xy(_ i:Int)->CGPoint { CGPoint(x:points[i].x,y:points[i].y) }
                for bond in mol.bonds {
                    let i = Int(bond[0]), j = Int(bond[1])
                    guard visible.contains(i),visible.contains(j) else { continue }
                    let a = xy(i), b = xy(j), length = max(1,hypot(b.x-a.x,b.y-a.y))
                    let order = Int(bond[2].rounded(.up))
                    for k in 0..<order {
                        let shift = (Double(k)-Double(order-1)/2)*6/length
                        let dx = (b.y-a.y)*shift, dy = (a.x-b.x)*shift
                        var line = Path(); line.move(to:CGPoint(x:a.x+dx,y:a.y+dy)); line.addLine(to:CGPoint(x:b.x+dx,y:b.y+dy))
                        ctx.stroke(line,with:.color(.sea.opacity(0.8)),style:StrokeStyle(lineWidth:3,dash:bond[2]==1.5 && k==1 ? [4,4]:[]))
                    }
                }
                for i in visible {
                    let p = xy(i), r:Double = mol.symbols[i]=="H" ? 9:16
                    let disc = Path(ellipseIn:CGRect(x:p.x-r,y:p.y-r,width:r*2,height:r*2))
                    let base = color(mol.symbols[i])
                    ctx.fill(disc,with:.radialGradient(Gradient(colors:[.white,base,base.opacity(0.5)]),center:CGPoint(x:p.x-r/3,y:p.y-r/3),startRadius:0,endRadius:r*1.55))
                    if picked.contains(i) { ctx.stroke(disc,with:.color(.tide),lineWidth:3) }
                    ctx.draw(Text(mol.symbols[i]).font(.caption.bold()).foregroundColor(.black),at:p)
                }
            }.contentShape(Rectangle()).gesture(DragGesture(minimumDistance:3).updating($drag){v,d,_ in d = v.translation}.onEnded{v in rotation.width += v.translation.width; rotation.height += v.translation.height})
            .simultaneousGesture(SpatialTapGesture().onEnded { value in
                if let i = visible.reversed().first(where:{hypot(points[$0].x-value.location.x,points[$0].y-value.location.y)<=17}) {
                    picked = picked.count>=3 || picked.contains(i) ? [i]:picked+[i]
                }
            })
        }
    }
}
