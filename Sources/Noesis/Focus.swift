import SwiftUI
import AVFoundation

struct FocusLab:View {
    @AppStorage("focusTask") var task = ""
    @AppStorage("intention") var intention = ""
    @AppStorage("block") var block = 25
    @AppStorage("break") var rest = 5
    @AppStorage("until") var until = 0.0
    @AppStorage("remaining") var remaining = 0.0
    @AppStorage("resting") var resting = false
    @AppStorage("duration") var duration = 0.0
    @State var player:AVAudioPlayer?
    @State var issue = ""
    func start(_ pause:Bool) {
        resting = pause
        duration = Double(pause ? rest : block)*60
        until = Date().timeIntervalSince1970+duration
        remaining = 0
    }
    var body:some View {
        OceanGlassCard {
            Text("Focus laboratory").font(Design.serif(25))
            TextField("When I sit down, I will…",text:$intention)
            TextField("Small next steps, one per line",text:$task,axis:.vertical).lineLimit(3...6)
            HStack {
                Stepper("Work · \(block) min",value:$block,in:5...120,step:5)
                Stepper("Break · \(rest) min",value:$rest,in:1...30)
            }
            TimelineView(.periodic(from:.now,by:1)) { clock in
                let left = until > 0 ? max(0,until-clock.date.timeIntervalSince1970) : remaining
                VStack(alignment:.leading,spacing:15) {
                    if duration > 0 {
                        Text((resting ? "Break" : "Focus")+" · "+String(format:"%02d:%02d",Int(left)/60,Int(left)%60)).font(.largeTitle.monospacedDigit())
                        ProgressView(value:min(1,max(0,1-left/duration)))
                    }
                    if left > 0 {
                        Text(resting ? "Step away and return when ready." : "Return to the first unfinished step. Leave the others for later.")
                        HStack {
                            Button(until > 0 ? "Pause" : "Resume") {
                                if until > 0 { remaining = left; until = 0 }
                                else { until = Date().timeIntervalSince1970+remaining; remaining = 0 }
                            }
                            Button("End block") { duration = 0; until = 0; remaining = 0 }
                        }
                    } else {
                        HStack {
                            Button("Start work") { start(false) }.buttonStyle(GlowButton())
                            Button("Take a break") { start(true) }
                        }
                    }
                }
            }
            Button(player == nil ? "Play local ambient audio" : "Stop audio") {
                if let player { player.stop(); self.player = nil }
                else {
                    let panel = NSOpenPanel()
                    panel.allowedContentTypes = [.audio]
                    if panel.runModal() == .OK,let url = panel.url {
                        do {
                            let sound = try AVAudioPlayer(contentsOf:url)
                            sound.numberOfLoops = -1
                            sound.volume = 0.2
                            if sound.play() { player = sound } else { issue = "Unable to play this file." }
                        } catch { issue = error.localizedDescription }
                    }
                }
            }
            Text(issue)
        }.textFieldStyle(.roundedBorder).onDisappear { player?.stop(); player = nil }
    }
}
struct Privacy:View {
    @Environment(Study.self) var s
    @State var erase = false
    @State var change = false
    @State var message = ""
    var body:some View {
        HStack {
            Button(s.library.protected == true ? "Disable encryption" : "Encrypt library") { change = true }
                .alert("Change library protection?",isPresented:$change) {
                    Button("Cancel",role:.cancel) {}
                    Button("Continue") {
                        do {
                            var updated = s.library
                            if updated.protected != true { _ = try Vault.key(create:true) }
                            updated.protected = updated.protected != true
                            try updated.save()
                            s.library = updated
                        } catch { message = error.localizedDescription }
                    }
                } message: {
                    Text("Encryption needs this Mac’s login Keychain to reopen the database. Export a safe backup first. Turning it off saves plain text. Existing exports, old JSON files, focus settings and original documents are outside the database.")
                }
            Button("Export plain JSON") {
                let panel = NSSavePanel()
                panel.nameFieldStringValue = "Noesis-library.json"
                guard panel.runModal() == .OK,let url = panel.url else { return }
                do { try JSONEncoder().encode(s.library).write(to:url,options:.atomic); message = "Saved" }
                catch { message = error.localizedDescription }
            }
            Button("Delete library",role:.destructive) { erase = true }
            Text(message)
        }.alert("Permanently clear courses, indexed text, study history and exams?",isPresented:$erase) {
            Button("Cancel",role:.cancel) {}
            Button("Clear local data",role:.destructive) {
                do {
                    if FileManager.default.fileExists(atPath:Library.legacy.path) { try FileManager.default.removeItem(at:Library.legacy) }
                    try Library(protected:s.library.protected).save()
                    for e in s.library.deadlines { DeadlineActions.cancel(e.id) }
                    s.library = Library(protected:s.library.protected); s.selected = nil; s.page = .home
                    for key in ["focusTask","intention","until","remaining","duration"] { UserDefaults.standard.removeObject(forKey:key) }
                    s.sheet = nil
                } catch { message = error.localizedDescription }
            }
        } message: { Text("Original materials, exported files and appearance preferences stay on this Mac. This cannot be undone.") }
    }
}
