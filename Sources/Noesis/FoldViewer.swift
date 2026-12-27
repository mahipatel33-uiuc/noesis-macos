import SwiftUI
import simd

struct FoldViewer:View {
    let reference:Folding
    let points:[SIMD3<Double>]
    var comparison = false
    @State private var angles = CGSize(width:26,height:15)
    @GestureState private var drag = CGSize.zero
    @State private var pair = [0,19]
    @State private var showReference = false
    @State private var showContacts = true
    var measurements:String {
        let actual = simd_distance(points[pair[0]],points[pair[1]])
        let target = simd_distance(reference.native[pair[0]],reference.native[pair[1]])
        let title = comparison ? "Selected":"Simulation"
        return "\(title) \(actual.labNumber) Å   ·   Reference \(target.labNumber) Å   ·   Difference \((actual-target).labNumber) Å"
    }
    var body:some View {
        VStack(alignment:.leading,spacing:10) {
            HStack {
                Picker("Backbone",selection:$showReference) {
                    Text(comparison ? "Selected model":"Simulation").tag(false)
                    Text(comparison ? "Hidden model":"NMR reference").tag(true)
                }.pickerStyle(.segmented).frame(maxWidth:330)
                Toggle("Contact links",isOn:$showContacts)
                Spacer()
                Link("PDB 1L2Y",destination:URL(string:"https://www.rcsb.org/structure/1L2Y")!)
            }
            HStack(spacing:16) {
                backbone.frame(maxWidth:.infinity).background(Color.midnight,in:.rect(cornerRadius:14))
                map.frame(width:208,height:208)
            }.frame(height:218)
            Text("Drag to rotate. Select a square to inspect a residue pair.").font(.caption)
            HStack {
                Label("Matched",systemImage:"square.fill").foregroundStyle(Color.bio)
                Label("Missing",systemImage:"square.fill").foregroundStyle(Color.rose)
                Label("Other proximity",systemImage:"square.fill").foregroundStyle(Color.lilac)
                Spacer()
                Text("Pair \(pair[0]+1)–\(pair[1]+1)").bold()
            }
            Text(verbatim:measurements).monospacedDigit()
            DisclosureGroup("How to read the contact map") {
                Text("Each row and column is a Cα site, 1–20 from the top left. Pairs four or more positions apart and within 8 Å in the reference are target contacts. Green means the displayed candidate distance is within 1.5 Å of that target. Pink marks the remaining targets. Purple marks other pairs within 8 Å. Q is the fraction of targets matched. Distance error uses all 190 pair distances. A mirror reflection has the same distances.").fixedSize(horizontal:false,vertical:true)
            }
        }
    }
    var map:some View {
        Canvas { ctx,size in
            let d = size.width/20
            for link in reference.pairs {
                let i = link.i,j = link.j
                let distance = simd_distance(points[i],points[j])
                var color = Color.sea.opacity(0.13)
                if link.contact { color = abs(distance-link.length)<=1.5 ? .bio:.rose }
                else if j-i>=4 && distance<=8 { color = .lilac }
                for (x,y) in [(i,j),(j,i)] {
                    let tile = Path(CGRect(x:Double(x)*d,y:Double(y)*d,width:d-1,height:d-1))
                    ctx.fill(tile,with:.color(color))
                    if i == pair[0] && j == pair[1] { ctx.stroke(tile,with:.color(.pearl),lineWidth:2) }
                }
            }
        }.contentShape(Rectangle()).gesture(SpatialTapGesture().onEnded { tap in
            let x = min(19,max(0,Int(tap.location.x*20/208)))
            let y = min(19,max(0,Int(tap.location.y*20/208)))
            if x != y { pair = [min(x,y),max(x,y)] }
        }).accessibilityLabel("Simulated versus reference contact map")
    }
    var backbone:some View {
        let source = showReference ? reference.native : points
        let yaw = simd_quatd(angle:Double(angles.width+drag.width)/85,axis:SIMD3(0,1,0))
        let pitch = simd_quatd(angle:Double(angles.height+drag.height)/85,axis:SIMD3(-1,0,0))
        let center = source.reduce(.zero,+)/Double(source.count)
        let rotated = source.map { pitch.act(yaw.act($0-center)) }
        return Canvas { ctx,size in
            let width = Double(size.width), height = Double(size.height)
            let rx = rotated.map{abs($0.x)}.max() ?? 1
            let ry = rotated.map{abs($0.y)}.max() ?? 1
            let scale = min((width/2-24)/max(1,rx),(height/2-22)/max(1,ry))
            func at(_ i:Int)->CGPoint { CGPoint(x:width/2+rotated[i].x*scale,y:height/2+rotated[i].y*scale) }
            func bond(_ a:Int,_ b:Int,_ color:Color,_ thickness:Double) {
                var path = Path(); path.move(to:at(a)); path.addLine(to:at(b))
                ctx.stroke(path,with:.color(color),style:StrokeStyle(lineWidth:thickness,lineCap:.round))
            }
            if showContacts {
                for link in reference.contacts where abs(simd_distance(source[link.i],source[link.j])-link.length)<=1.5 {
                    bond(link.i,link.j,.bio.opacity(0.32),1)
                }
            }
            bond(pair[0],pair[1],.rose.opacity(0.8),1.4)
            let order = rotated.indices.sorted{rotated[$0].z<rotated[$1].z}
            for i in order {
                let color = i<7 ? Color.tide : (i<14 ? Color.bio : Color.lilac)
                if i>0 { bond(i-1,i,color,3.5) }
                let p = at(i), r = pair.contains(i) ? 8.0:5.0
                let disc = Path(ellipseIn:CGRect(x:p.x-r,y:p.y-r,width:r*2,height:r*2))
                ctx.fill(disc,with:.radialGradient(Gradient(colors:[.white,color,color.opacity(0.6)]),center:CGPoint(x:p.x-2,y:p.y-2),startRadius:0,endRadius:r*1.45))
                if pair.contains(i) {
                    ctx.stroke(disc,with:.color(.rose),lineWidth:2)
                    ctx.draw(Text(String(i+1)).font(.caption2.bold()).foregroundColor(.white),at:CGPoint(x:p.x,y:p.y-14))
                }
            }
        }.contentShape(Rectangle()).gesture(DragGesture().updating($drag){v,d,_ in d = v.translation}.onEnded{v in angles.width += v.translation.width; angles.height += v.translation.height})
    }
}
