import SwiftUI

extension Color {
    init(hex: Int) {
        self.init(red: Double(hex >> 16)/255, green: Double(hex >> 8 & 255)/255, blue: Double(hex & 255)/255)
    }
    static func adaptive(_ night:Int,_ day:Int) -> Color {
        Color(nsColor:NSColor(name:nil) { traits in
            let hex = traits.bestMatch(from:[.darkAqua,.aqua]) == .darkAqua ? night : day
            return NSColor(srgbRed:CGFloat(hex >> 16)/255,green:CGFloat(hex >> 8 & 255)/255,blue:CGFloat(hex & 255)/255,alpha:1)
        })
    }
    static let midnight = Color.adaptive(0x050D1C,0xF0F7FC), navy = Color.adaptive(0x0B172B,0xE1EFF8), glass = Color.adaptive(0x10243B,0xFFFFFF)
    static let bio = Color.adaptive(0x38DFFF,0x00678D), tide = Color.adaptive(0x40E0D0,0x006B63), sea = Color.adaptive(0x91D5F5,0x25577B)
    static let pearl = Color.adaptive(0xEDF5FF,0x0B172B), rose = Color.adaptive(0xF2A7CF,0x963766), lilac = Color.adaptive(0xB8A9E8,0x5D4788), muted = Color.adaptive(0x91A9C2,0x455F74)
}
let accents: [Color] = [.tide,.sea,.rose,.lilac]
enum Design {
    static let gap: CGFloat = 16, radius: CGFloat = 18, glow: CGFloat = 9
    static func serif(_ size: CGFloat) -> Font { .system(size:size, design:.serif) }
}
struct OceanBackground: View {
    @AppStorage("minimal") var minimal = false
    @AppStorage("motion") var motion = false
    @AppStorage("reduce") var reduce = false
    @AppStorage("light") var light = 0.92
    @Environment(\.accessibilityReduceMotion) var systemReduce
    @Environment(\.controlActiveState) var active
    var animate = false
    #if SWIFT_PACKAGE
    static let photo = NSImage(contentsOf: Bundle.main.url(forResource:"shore",withExtension:"png") ?? Bundle.module.url(forResource:"shore",withExtension:"png")!)!
    #else
    static let photo = NSImage(contentsOf: Bundle.main.url(forResource:"shore",withExtension:"png")!)!
    #endif
    var body: some View {
        if !minimal {
            GeometryReader { g in
                let moving = animate && motion && !reduce && !systemReduce && active != .inactive
                TimelineView(.animation(minimumInterval:0.1,paused:!moving)) { time in
                    let t = moving ? time.date.timeIntervalSinceReferenceDate : 0
                    ZStack {
                        Image(nsImage:Self.photo).resizable().scaledToFill()
                            .frame(width:g.size.width,height:g.size.height)
                            .scaleEffect(moving ? 1.015+0.012*sin(t/9) : 1)
                        Canvas { ctx,s in
                            for i in 0..<48 {
                                let x = Double(i*157 % 101)/101*s.width
                                let y = (0.53+Double(i*73 % 41)/100)*s.height+4*sin(t/4+Double(i))
                                ctx.fill(Path(ellipseIn:CGRect(x:x,y:y,width:2,height:2)),with:.color(.bio.opacity(0.5+0.4*sin(t/3+Double(i)))))
                            }
                        }
                    }
                }.clipped().opacity(light)
            }.accessibilityHidden(true).allowsHitTesting(false)
        }
    }
}
struct OceanGlassCard<Content: View>: View {
    @Environment(\.colorSchemeContrast) var contrast
    @Environment(\.accessibilityReduceTransparency) var solid
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment:.leading, spacing:14) { content }
            .frame(maxWidth:.infinity,alignment:.leading).padding(20)
            .background(Color.glass.opacity(solid || contrast == .increased ? 1 : 0.68))
            .background(.ultraThinMaterial).clipShape(.rect(cornerRadius:Design.radius))
            .overlay(RoundedRectangle(cornerRadius:Design.radius).stroke(Color.sea.opacity(contrast == .increased ? 0.85 : 0.18)))
    }
}
struct GlowButton: ButtonStyle {
    @AppStorage("glow") var glow = 0.45
    @Environment(\.isEnabled) var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline).foregroundStyle(Color.midnight).padding(.horizontal,18).padding(.vertical,10)
            .background(Color.tide,in:.rect(cornerRadius:10)).shadow(color:.tide.opacity(glow*0.6),radius:Design.glow)
            .opacity(enabled ? (configuration.isPressed ? 0.75 : 1) : 0.4)
    }
}
enum Page: String,CaseIterable,Identifiable {
    case home = "Home", courses = "Courses", learn = "Learn", practice = "Practice", review = "Review", progress = "Progress"
    var id: Self { self }
    var icon: String {
        switch self {
        case .home: "house"
        case .courses: "books.vertical"
        case .learn: "book"
        case .practice: "pencil.and.outline"
        case .review: "rectangle.stack"
        case .progress: "chart.xyaxis.line"
        }
    }
}
struct BioluminescentSidebar: View {
    @Binding var page: Page
    @AppStorage("rail") var rail = false
    @AppStorage("glow") var glow = 0.45
    @AppStorage("reduce") var reduce = false
    @Environment(\.accessibilityReduceMotion) var systemReduce
    var settings: () -> Void
    var body: some View {
        VStack(spacing:7) {
            Image(nsImage:NSApplication.shared.applicationIconImage).resizable().scaledToFit().accessibilityLabel("NOESIS · open book inside a shell")
                .frame(width:rail ? 44 : 80,height:rail ? 44 : 80).shadow(color:.bio.opacity(glow),radius:6).padding(.top,28)
            if !rail {
                Text("NOESIS").font(Design.serif(23)).tracking(5)
                Text("The science of mastering knowledge.").font(.caption).foregroundStyle(Color.muted).multilineTextAlignment(.center)
            }
            Spacer().frame(height:22)
            ForEach(Array(Page.allCases.enumerated()),id:\.offset) { i,p in
                let chosen = page == p
                Button {
                    withAnimation(reduce || systemReduce ? nil : .easeOut(duration:0.18)) { page = p }
                } label: {
                    HStack(spacing:14) {
                        Image(systemName:p.icon).frame(width:20)
                        if !rail { Text(p.rawValue).lineLimit(1).fixedSize().fontWeight(chosen ? .semibold : .regular); Spacer() }
                    }.font(.system(size:15)).frame(maxWidth:.infinity).padding(.horizontal,rail ? 0 : 14).frame(height:42)
                        .foregroundStyle(chosen ? Color.tide : Color.pearl)
                        .background(Color.tide.opacity(chosen ? 0.12 : 0),in:.rect(cornerRadius:11))
                        .overlay(RoundedRectangle(cornerRadius:11).stroke(Color.tide.opacity(chosen ? 0.42 : 0)))
                        .shadow(color:.tide.opacity(chosen ? glow*0.45 : 0),radius:Design.glow).contentShape(Rectangle())
                }.help(p.rawValue).accessibilityLabel(p.rawValue).accessibilityAddTraits(chosen ? .isSelected : [])
                    .keyboardShortcut(KeyEquivalent(Character(String(i+1))))
            }
            Spacer()
            HStack {
                Button(action:settings) { Image(systemName:"gearshape").font(.title2) }.keyboardShortcut(",").help("Settings")
                if !rail { Spacer() }
                Button { rail.toggle() } label: { Image(systemName:rail ? "chevron.right" : "sidebar.left") }.help("Toggle icon rail")
            }.padding(.bottom,16).padding(.horizontal,rail ? 0 : 12)
        }.buttonStyle(.plain).padding(.horizontal,rail ? 8 : 16)
        .background(alignment:.bottom) {
            OceanBackground().frame(height:210).mask(LinearGradient(colors:[.clear,.white,.white.opacity(0.2)],startPoint:.top,endPoint:.bottom))
        }.background(Color.navy.ignoresSafeArea())
    }
}
