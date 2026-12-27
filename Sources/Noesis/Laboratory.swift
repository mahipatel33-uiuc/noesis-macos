import SwiftUI
import UniformTypeIdentifiers

struct LabNote:Identifiable,Codable {
    var id = UUID()
    var date = Date()
    let experiment:Experiment
    let parameters:[Double]
    let channel:Int
    let frame:Int
    let prediction:String
    let conclusion:String
    let summary:String
    var reference:[Double]?
}
struct Laboratory:View {
    @State var subject = Simulation.calculus
    @State var advanced = 0
    @State var selection = 0
    var body:some View {
        let options = Experiment.menu(subject)
        HStack {
            Picker("Subject",selection:$subject) {
                ForEach(Simulation.allCases,id:\.self){Text($0.rawValue).tag($0)}
            }.onChange(of:subject){selection = 0; advanced = 0}
            Picker("Lab",selection:$advanced) {
                Text("Experiments").tag(0)
                Text("Concepts").tag(1)
                Text("Molecules").tag(2)
            }.pickerStyle(.segmented).labelsHidden().frame(maxWidth:350)
        }
        if advanced == 2 { MoleculeStudio() } else if advanced == 0 {
            if options.count>1 {
                Picker("Experiment",selection:$selection) {
                    ForEach(options.indices,id:\.self){Text(options[$0].rawValue).tag($0)}
                }.pickerStyle(.menu)
            }
            let lab = options[min(selection,options.count-1)]
            LaboratoryBench(lab:lab).id(lab)
        } else { Labs(model:subject).id(subject) }
    }
}
struct ExperimentRun {
    var settings:[Double]
    var trace:LabTrace
    func description(_ lab:Experiment) -> String {
        zip(lab.inputs,settings).map{$0.name+" = "+$1.labNumber}.joined(separator:", ")
    }
}
struct LaboratoryBench:View {
    @Environment(Study.self) var s
    @Environment(\.accessibilityReduceMotion) var reduced
    @AppStorage("reduce") var reduce = false
    let lab:Experiment
    @State var values:[Double]
    @State var run:ExperimentRun?
    @State var baseline:ExperimentRun?
    @State var cursor = 0
    @State var channel = 0
    @State var playing = false
    @State var busy = false
    @State var prediction = ""
    @State var conclusion = ""
    @State var message = ""
    @State var job:Task<Void,Never>?
    init(lab:Experiment) { self.lab = lab; _values = State(initialValue:lab.defaults) }
    var body:some View {
        OceanGlassCard {
            HStack {
                Text(lab.rawValue).font(Design.serif(25))
                Spacer()
                if busy { ProgressView().controlSize(.small) }
                Button("Reset") { values = lab.defaults; channel = 0; baseline = nil; simulate() }
                Button("Run experiment") { simulate() }.buttonStyle(GlowButton()).disabled(busy)
            }
            Text(lab.assumptions).foregroundStyle(Color.sea).fixedSize(horizontal:false,vertical:true)
            LazyVGrid(columns:[GridItem(.adaptive(minimum:250),spacing:25)],spacing:11) {
                ForEach(lab.inputs.indices,id:\.self) { i in
                    let param = lab.inputs[i]
                    VStack(spacing:3) {
                        HStack { Text(param.name); Spacer(); Text(values[i].labNumber).monospacedDigit().foregroundStyle(Color.tide) }
                        Slider(value:$values[i],in:param.range,step:param.step).accessibilityLabel(param.name)
                    }
                }
            }
            TextField("Prediction · what should change and why?",text:$prediction,axis:.vertical).textFieldStyle(.roundedBorder)
            if let run,run.settings != values { Text("Inputs changed. Run again to update the graph.").foregroundStyle(Color.rose) }
            if let run { results(run) }
            if message.filled { Text(message).foregroundStyle(Color.sea) }
        }.onAppear { if run == nil { simulate() } }
        .onDisappear { playing = false; job?.cancel() }
        .onChange(of:reduce || reduced){playing = false}
        .task(id:playing) {
            guard playing,let trace = run?.trace else { return }
            while !Task.isCancelled && cursor<trace.samples.count-1 {
                do { try await Task.sleep(for:.milliseconds(66)) } catch { return }
                cursor = min(trace.samples.count-1,cursor+max(1,trace.samples.count/160))
            }
            if !Task.isCancelled { playing = false }
        }
        let notes = (s.library.labNotes ?? []).filter{$0.experiment == lab}
        if !notes.isEmpty {
            OceanGlassCard {
                DisclosureGroup("Lab notebook · \(notes.count)") {
                    ForEach(notes.reversed()) { note in
                        VStack(alignment:.leading,spacing:6) {
                            Text(note.date.formatted()).bold()
                            Text(note.summary)
                            if note.prediction.filled { Text("Prediction · "+note.prediction) }
                            if note.conclusion.filled { Text("Reflection · "+note.conclusion) }
                            HStack {
                            Button("Remove",role:.destructive) { s.library.labNotes?.removeAll{$0.id == note.id} }
                            Button("Reproduce run") {
                                guard note.parameters.count == lab.inputs.count else { return }
                                values = note.parameters; channel = max(0,min(lab.series.count-1,note.channel))
                                prediction = note.prediction; conclusion = note.conclusion
                                baseline = nil
                                simulate(frame:note.frame,reference:note.reference)
                            }
                            }
                        }.frame(maxWidth:.infinity,alignment:.leading)
                        Divider()
                    }
                }
            }
        }
    }
    func simulate(frame:Int? = nil,reference:[Double]? = nil) {
        job?.cancel(); playing = false; busy = true; message = ""
        let input = values, experiment = lab
        job = Task {
            let trace = await Task.detached(priority:.userInitiated) { experiment.run(input) }.value
            if let reference {
                let prior = await Task.detached { experiment.run(reference) }.value
                if !Task.isCancelled && prior.finite { baseline = ExperimentRun(settings:reference,trace:prior) }
            }
            guard !Task.isCancelled else { return }
            busy = false
            guard trace.finite else { message = "No stable result for these inputs. Adjust parameters and rerun."; return }
            cursor = min(trace.samples.count-1,max(0,frame ?? (lab == .folding ? 0 : (lab == .substitution ? trace.samples.count/2 : trace.samples.count/3))))
            run = ExperimentRun(settings:input,trace:trace)
        }
    }
    @ViewBuilder func results(_ run:ExperimentRun) -> some View {
        let samples = run.trace.samples
        let index = min(cursor,samples.count-1), sample = samples[index]
        Divider()
        HStack {
            Picker("Plot",selection:$channel) {
                ForEach(lab.series.indices,id:\.self) { i in Text(lab.series[i]).tag(i) }
            }.frame(maxWidth:335)
            Spacer()
            Button(baseline == nil ? "Pin baseline" : "Clear baseline") { baseline = baseline == nil ? run : nil }
            Button("Export CSV") { export(run) }
        }
        Text(run.description(lab)).font(.caption).foregroundStyle(Color.bio)
        if let baseline {
            Text("Pink baseline · "+baseline.description(lab)).foregroundStyle(Color.rose).font(.caption)
        }
        HStack {
            TraceScope(lab:lab,current:run.trace,baseline:baseline?.trace,channel:channel,index:index) { value in
                playing = false
                cursor = samples.indices.min{abs(samples[$0].x-value)<abs(samples[$1].x-value)} ?? 0
            }
            if lab != .folding { ModelScene(lab:lab,sample:sample,frames:samples) }
        }.frame(height:245)
        if lab == .folding {
            DisclosureGroup("Test a hidden Trp-cage model") { EnsembleView() }
            DisclosureGroup("Explore folds without a target · bead puzzle") { BeadLab().padding(.vertical,10) }
            FoldViewer(reference:Folding(model:Int(run.settings[0])),points:sample.backbone)
        }
        HStack {
            if !reduced && !reduce {
                Button(playing ? "Pause" : "Play") {
                    if cursor>=samples.count-1 { cursor = 0 }; playing.toggle()
                }
            }
            Slider(value:Binding(get:{Double(index)},set:{playing = false; cursor = Int($0)}),in:0...Double(max(1,samples.count-1)),step:1).accessibilityLabel("Probe "+lab.axis)
            Text(lab.axis+" · "+sample.x.labNumber).monospacedDigit()
        }
        LazyVGrid(columns:[GridItem(.adaptive(minimum:144))],alignment:.leading) {
            ForEach(lab.series.indices,id:\.self) { i in
                Button { channel = i } label: {
                    VStack(alignment:.leading) {
                        Text((i == channel ? "✓ ":"")+"\(i+1) · "+lab.series[i]).font(.caption).foregroundStyle(Color.muted)
                        Text(sample.values[i].labNumber).font(.headline.monospacedDigit()).foregroundStyle(i==channel ? Color.tide : .pearl)
                    }.frame(maxWidth:.infinity,alignment:.leading).padding(8).background(Color.tide.opacity(i==channel ? 0.1 : 0),in:.rect(cornerRadius:9))
                }.buttonStyle(.plain).accessibilityAddTraits(i == channel ? .isSelected : [])
            }
        }
        if let baseline,let reference = baseline.trace.samples.first(where:{abs($0.x-sample.x)<1e-9}) {
            let y = reference.values[channel]
            Text("At this probe · baseline "+y.labNumber+" · current minus baseline "+(sample.values[channel]-y).labNumber).foregroundStyle(Color.rose).monospacedDigit()
        }
        Text(run.trace.summary).foregroundStyle(Color.sea)
        TextField("Reflection · how did this compare with your prediction?",text:$conclusion,axis:.vertical).textFieldStyle(.roundedBorder)
        HStack {
            Button("Save to notebook") {
                let note = LabNote(experiment:lab,parameters:run.settings,channel:channel,frame:index,prediction:prediction,conclusion:conclusion,summary:run.description(lab)+" · "+run.trace.summary,reference:baseline?.settings)
                s.library.labNotes = (s.library.labNotes ?? [])+[note]
                message = "Saved this run and its settings."
            }
            Button("Discuss with tutor") {
                var detail = lab.rawValue+" · "+run.description(lab)+"\n"+run.trace.summary
                detail += "\n"+lab.axis+" = "+sample.x.labNumber+" · "+lab.series[channel]+" = "+sample.values[channel].labNumber
                if let baseline { detail += "\nBaseline: "+baseline.description(lab)+" · "+baseline.trace.summary }
                detail += "\n"+lab.assumptions
                if prediction.filled { detail += "\nPrediction: "+prediction }
                if conclusion.filled { detail += "\nReflection: "+conclusion }
                s.explain(TutorSeed(title:lab.rawValue,details:detail))
            }
        }.disabled(busy || run.settings != values)
        Divider()
        SweepPanel(lab:lab,run:run,channel:channel) { input,value in
            values = run.settings; values[input] = value; simulate()
        }.id(run.settings+[Double(channel)]).disabled(busy || run.settings != values)
    }
    func export(_ run:ExperimentRun) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.commaSeparatedText]
        panel.nameFieldStringValue = lab.rawValue+".csv"
        guard panel.runModal() == .OK,let url = panel.url else { return }
        let headers = [lab.axis]+lab.series+lab.inputs.map(\.name)
        var rows = [headers.map(Analytics.csv).joined(separator:",")]
        for sample in run.trace.samples {
            rows.append(([sample.x]+sample.values+run.settings).map{String($0)}.joined(separator:","))
        }
        do { try rows.joined(separator:"\r\n").write(to:url,atomically:true,encoding:.utf8); message = "Exported \(rows.count-1) observations." }
        catch { message = error.localizedDescription }
    }
}

struct SweepPanel:View {
    @Environment(Study.self) var s
    let lab:Experiment
    let run:ExperimentRun
    let channel:Int
    let restore:(Int,Double)->Void
    @State private var input = 0
    @State private var rows:[SweepResult] = []
    @State private var running = false
    @State private var failed = false
    var body:some View {
        DisclosureGroup("Parameter sweep · "+lab.series[channel]) {
            VStack(alignment:.leading,spacing:10) {
                HStack {
                    Picker("Vary",selection:$input) {
                        ForEach(lab.inputs.indices.filter{lab.inputs[$0].range.upperBound-lab.inputs[$0].range.lowerBound>=6*lab.inputs[$0].step},id:\.self){Text(lab.inputs[$0].name).tag($0)}
                    }.disabled(running).onChange(of:input){ rows = []; failed = false }
                    Button(running ? "Stop" : "Compare 7 runs") { running.toggle() }
                    if running { ProgressView().controlSize(.small) }
                }
                Text("Holds all other run settings fixed. Statistics use the displayed samples. Select an input value to load that run.").font(.caption)
                if failed { Text("One or more runs could not be computed.").foregroundStyle(Color.rose) }
                if !rows.isEmpty {
                    Grid(alignment:.trailing,horizontalSpacing:24) {
                        GridRow {
                            Text("Input"); Text("Min"); Text("Max"); Text("Mean"); Text("Last")
                        }.foregroundStyle(Color.tide)
                        ForEach(rows) { row in
                            GridRow {
                                Button(row.id.labNumber) { restore(input,row.id) }
                                Text(row.minimum.labNumber); Text(row.maximum.labNumber)
                                Text(row.average.labNumber); Text(row.last.labNumber)
                            }
                        }
                    }.monospacedDigit()
                    let comparison = SweepResult.comparison(rows,input:lab.inputs[input].name,output:lab.series[channel])
                    Text(comparison).foregroundStyle(Color.sea).textSelection(.enabled)
                    Button("Discuss sweep with tutor") {
                        let fixed = lab.inputs.indices.filter{$0 != input}.map { lab.inputs[$0].name+" = "+run.settings[$0].labNumber }.joined(separator:", ")
                        let detail = "Fixed settings: "+fixed+"\n"+lab.assumptions
                        s.explain(TutorSeed(title:lab.rawValue,details:lab.rawValue+"\n"+detail,question:"Suggest one follow-up experiment. Which input should I change, and what should I hold fixed?",comparison:comparison))
                    }
                }
            }.frame(maxWidth:.infinity,alignment:.leading).padding(.vertical,8)
        }.task(id:running) {
            guard running else { return }
            rows = []; failed = false
            let experiment = lab, settings = run.settings, variable = input, output = channel
            let worker = Task.detached(priority:.userInitiated){ experiment.sweep(settings,input:variable,channel:output) }
            let result = await withTaskCancellationHandler(operation:{ await worker.value },onCancel:{ worker.cancel() })
            guard !Task.isCancelled else { return }
            rows = result; failed = result.isEmpty; running = false
        }.onDisappear { running = false }
    }
}
