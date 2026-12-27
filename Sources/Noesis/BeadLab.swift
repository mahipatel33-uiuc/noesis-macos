import SwiftUI
import simd

// Abstract geometry puzzle. Beads have no chemical or sequence interpretation.
enum BeadSearch {
    typealias Site = SIMD3<Int32>
    struct Shape {
        let sites:[Site]
        let contacts:[Int]
    }
    static let shapes:[Shape] = {
        var result:[Shape] = []
        var path:[Site] = [.zero]
        var links:[Int] = []
        func walk(_ axes:Int) {
            if path.count == 9 { result.append(Shape(sites:path,contacts:links)); return }
            // Introduce each axis once, positive first. This removes all signed axis permutations.
            for axis in 0..<min(3,axes+1) {
                for sign:Int32 in [1,-1] where axis<axes || sign==1 {
                    var next = path.last!
                    next[axis] += sign
                    if path.contains(next) { continue }
                    let old = links.count
                    for i in 0..<(path.count-1) {
                        let p = path[i]
                        if abs(p.x-next.x)+abs(p.y-next.y)+abs(p.z-next.z)==1 {
                            links.append((1<<i) | (1<<path.count))
                        }
                    }
                    path.append(next)
                    walk(max(axes,axis+1))
                    path.removeLast()
                    links.removeLast(links.count-old)
                }
            }
        }
        walk(0)
        return result
    }()
    struct Result {
        let mask:Int
        var histogram:[Int:Int] = [:]
        var best = -1
        var winners:[Int] = []
        init(_ mask:Int) {
            self.mask = mask
            for (index,shape) in shapes.enumerated() {
                let score = shape.contacts.reduce(0){$0 + (($1 & mask) == $1 ? 1:0)}
                histogram[score,default:0] += 1
                if score>best { best = score; winners.removeAll(keepingCapacity:true) }
                if score==best { winners.append(index) }
            }
        }
    }
}

struct BeadLab:View {
    @State private var mask = 0b110101011
    @State private var result:BeadSearch.Result?
    @State private var index = 0
    @State private var angles = CGSize(width:39,height:25)
    @GestureState private var drag = CGSize.zero
    var body:some View {
        VStack(alignment:.leading,spacing:12) {
            Text("Find a fold without a target").font(.title3.bold())
            Text("A geometry puzzle with nine beads. Toggle the beads that attract each other. Each pair of green beads on neighboring grid sites earns one point unless they are joined along the chain. Each grid site holds one bead. This model cannot predict a protein structure.")
                .fixedSize(horizontal:false,vertical:true)
            HStack {
                ForEach(0..<9,id:\.self) { i in
                    let active = mask & (1<<i) != 0
                    Button { mask ^= 1<<i } label: {
                        Text(String(i+1)).bold().foregroundStyle(Color.midnight).frame(width:29,height:29).background(active ? Color.bio : Color.lilac,in:Circle())
                    }.buttonStyle(.plain).accessibilityLabel("Bead \(i+1), "+(active ? "attractive":"neutral"))
                }
                Spacer()
                Button("Find best folds") { result = BeadSearch.Result(mask); index = 0 }.buttonStyle(.borderedProminent)
            }
            if let r = result, r.mask == mask {
                let shape = BeadSearch.shapes[r.winners[index]]
                Text("\(r.winners.count) of \(BeadSearch.shapes.count) shapes score the maximum of \(r.best) points.").bold().foregroundStyle(Color.bio)
                HStack {
                    plot(shape).frame(maxWidth:.infinity).frame(height:210).background(Color.midnight,in:.rect(cornerRadius:14))
                    VStack(alignment:.leading) {
                        Text("Points    Shapes").bold()
                        ForEach(0...r.best,id:\.self) { score in
                            let count = r.histogram[score,default:0]
                            HStack {
                                Text("\(score)").frame(width:22)
                                Capsule().fill(score==r.best ? Color.bio:Color.tide).frame(width:max(1,100*Double(count)/Double(r.histogram.values.max() ?? 1)),height:8)
                                Text("\(count)")
                            }
                        }
                    }.monospacedDigit().frame(width:200,alignment:.leading)
                }
                HStack {
                    Button("Previous fold") { index -= 1 }.disabled(index==0)
                    Text("\(index+1) of \(r.winners.count)").monospacedDigit()
                    Button("Next fold") { index += 1 }.disabled(index+1>=r.winners.count)
                    Spacer()
                    Button("Reset angle") { angles = CGSize(width:39,height:25) }
                }
                Text("Drag to rotate. Dotted lines mark scoring pairs. The search counts rotations and mirror images as one shape. Equal scores mean the rules cannot distinguish those shapes.").font(.caption).fixedSize(horizontal:false,vertical:true)
            }
        }.onChange(of:mask) { index = 0 }
    }

    func plot(_ shape:BeadSearch.Shape)->some View {
        let yaw = simd_quatd(angle:(angles.width+drag.width)/85,axis:SIMD3(0,1,0))
        let pitch = simd_quatd(angle:(angles.height+drag.height)/85,axis:SIMD3(-1,0,0))
        let sites = shape.sites.map{SIMD3<Double>($0)}
        let center = sites.reduce(.zero,+)/Double(sites.count)
        let p = sites.map{pitch.act(yaw.act($0-center))}
        return Canvas { ctx,size in
            let scale = min((Double(size.width)/2-20)/max(1,p.map{abs($0.x)}.max()!), (Double(size.height)/2-20)/max(1,p.map{abs($0.y)}.max()!))
            func point(_ i:Int)->CGPoint { CGPoint(x:Double(size.width)/2+scale*p[i].x,y:Double(size.height)/2+scale*p[i].y) }
            func line(_ i:Int,_ j:Int,_ link:Bool) {
                var path = Path(); path.move(to:point(i)); path.addLine(to:point(j))
                ctx.stroke(path,with:.color(link ? Color.bio:Color.sea),style:StrokeStyle(lineWidth:link ? 2:4,dash:link ? [4,4]:[]))
            }
            for bits in shape.contacts where bits & mask == bits { line(bits.trailingZeroBitCount,Int.bitWidth-1-bits.leadingZeroBitCount,true) }
            for i in 1..<9 { line(i-1,i,false) }
            for i in p.indices.sorted(by:{p[$0].z<p[$1].z}) {
                let a = point(i)
                let r = 12.0+max(-2,min(2,p[i].z))
                ctx.fill(Path(ellipseIn:CGRect(x:a.x-r,y:a.y-r,width:2*r,height:2*r)),with:.color(mask & (1<<i) != 0 ? Color.bio:Color.lilac))
                ctx.draw(Text(String(i+1)).font(.caption.bold()).foregroundColor(.midnight),at:a)
            }
        }.contentShape(Rectangle()).gesture(DragGesture().updating($drag){v,d,_ in d = v.translation}.onEnded{v in angles.width += v.translation.width; angles.height += v.translation.height})
    }
}
