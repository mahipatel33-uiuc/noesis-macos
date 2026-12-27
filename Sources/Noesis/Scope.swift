import SwiftUI

extension Double {
    var labNumber:String { String(format:"%.5g",self) }
}
struct TraceScope:View {
    let lab:Experiment
    let current:LabTrace
    let baseline:LabTrace?
    let channel:Int
    let index:Int
    let scrub:(Double)->Void
    var body:some View {
        let other = baseline?.samples ?? []
        let points = current.samples+other
        let ys = points.map{$0.values[channel]}
        let lo = ys.min() ?? 0, hi = ys.max() ?? 1
        let padding = max((hi-lo)*0.09,abs(hi)*0.001,1e-10)
        let lower = lo-padding, upper = hi+padding
        let start = points.map(\.x).min() ?? 0, stop = points.map(\.x).max() ?? 1
        let span = max(stop-start,1e-12)
        let probe = current.samples[index]
        Canvas { context,size in
            let w = max(10,size.width-90), h = size.height-44
            func x(_ value:Double) -> Double { 68+w*(value-start)/span }
            func y(_ value:Double) -> Double { 12+h*(upper-value)/(upper-lower) }
            for step in 0...4 {
                let t = Double(step)/4
                let v = lower+(upper-lower)*t, time = start+span*t
                var grid = Path()
                grid.move(to:CGPoint(x:68,y:y(v))); grid.addLine(to:CGPoint(x:w+68,y:y(v)))
                context.stroke(grid,with:.color(.sea.opacity(0.15)),lineWidth:1)
                context.draw(Text(String(format:"%.3g",v)).font(.caption2).foregroundColor(.muted),at:CGPoint(x:60,y:y(v)),anchor:.trailing)
                context.draw(Text(String(format:"%.3g",time)).font(.caption2).foregroundColor(.muted),at:CGPoint(x:x(time),y:h+26))
            }
            func curve(_ data:[Sample],_ color:Color,_ dashed:Bool) {
                var path = Path()
                for (i,sample) in data.enumerated() {
                    let location = CGPoint(x:x(sample.x),y:y(sample.values[channel]))
                    if ((lab == .causal || lab == .intervals) && channel < 3) {
                        path.addEllipse(in:CGRect(x:location.x-1.8,y:location.y-1.8,width:3.6,height:3.6))
                    } else if i==0 { path.move(to:location) } else { path.addLine(to:location) }
                }
                if ((lab == .causal || lab == .intervals) && channel < 3) { context.fill(path,with:.color(color.opacity(0.8))) }
                else { context.stroke(path,with:.color(color),style:StrokeStyle(lineWidth:2,lineJoin:.round,dash:dashed ? [5,4] : [])) }
            }
            curve(other,.rose,true)
            curve(current.samples,.bio,false)
            let px = x(probe.x), py = y(probe.values[channel])
            var marker = Path()
            marker.move(to:CGPoint(x:px,y:12)); marker.addLine(to:CGPoint(x:px,y:h+12))
            context.stroke(marker,with:.color(.pearl.opacity(0.5)),lineWidth:1)
            context.fill(Path(ellipseIn:CGRect(x:px-4,y:py-4,width:8,height:8)),with:.color(.pearl))
        }.frame(height:245).overlay {
            GeometryReader { proxy in
                Color.clear.contentShape(Rectangle()).gesture(DragGesture(minimumDistance:0).onChanged { gesture in
                    let value = start+span*(gesture.location.x-68)/max(10,proxy.size.width-90)
                    scrub(value)
                })
            }
        }.accessibilityElement().accessibilityLabel(lab.series[channel]).accessibilityValue("\(probe.values[channel].labNumber) at \(probe.x.labNumber) \(lab.axis)")
    }
}

struct ModelScene:View {
    let lab:Experiment
    let sample:Sample
    let frames:[Sample]
    var body:some View {
        Canvas { ctx,size in
            let w = size.width,h = size.height,v = sample.values
            func point(_ x:Double,_ y:Double) -> CGPoint { CGPoint(x:x*w,y:y*h) }
            func line(_ a:CGPoint,_ b:CGPoint,_ color:Color,_ width:Double = 2) {
                var path = Path(); path.move(to:a); path.addLine(to:b)
                ctx.stroke(path,with:.color(color),style:StrokeStyle(lineWidth:width,lineCap:.round))
            }
            func circle(_ center:CGPoint,_ radius:Double,_ color:Color) {
                let rect = CGRect(x:center.x-radius,y:center.y-radius,width:2*radius,height:2*radius)
                ctx.fill(Path(ellipseIn:rect),with:.color(color))
            }
            func label(_ value:String,_ x:Double,_ y:Double) {
                ctx.draw(Text(value).font(.caption).foregroundColor(.pearl),at:point(x,y))
            }
            switch lab {
            case .spring:
                let x = 0.55+0.33*v[0]
                var last = point(0.06,0.5)
                line(point(0.06,0.25),point(0.06,0.75),.sea,4)
                for j in 1...18 {
                    let next = point(0.06+(x-0.06)*Double(j)/18,j == 18 ? 0.5:j%2 == 0 ? 0.44:0.56)
                    line(last,next,.tide); last = next
                }
                circle(last,14,.rose)
                label("x = \(v[0].labNumber) m",0.5,0.82)
            case .circuit:
                for y in [0.43,0.57] { line(point(0.24,y),point(0.76,y),.sea,4) }
                line(point(0.5,0.22),point(0.5,0.43),.sea)
                line(point(0.5,0.57),point(0.5,0.78),.sea)
                for i in 0..<Int((v[4]*10).rounded()) {
                    let x = 0.27+Double(i)*0.05
                    circle(point(x,0.39),3,.rose); circle(point(x,0.61),3,.tide)
                }
                label(v[3]>0 ? "Charging":"Discharging",0.5,0.12)
                label("\(v[0].labNumber) V",0.5,0.88)
            case .orbit,.chain:
                let path = lab == .chain ? sample.positions : frames.map{$0.positions[0]}
                let xs = path.map{$0.x}, ys = path.map{$0.y}
                let left = xs.min()!,right = xs.max()!,bottom = ys.min()!,top = ys.max()!
                let scale = min((w-46)/max(0.001,right-left),(h-70)/max(0.001,top-bottom))
                func location(_ q:SIMD2<Double>)->CGPoint {
                    CGPoint(x:w/2+(q.x-(left+right)/2)*scale,y:h/2-(q.y-(bottom+top)/2)*scale)
                }
                for i in path.indices {
                    let at = location(path[i])
                    if i>0 { line(location(path[i-1]),at,lab == .chain ? .sea : .tide.opacity(frames[i].x<=sample.x ? 1:0.22)) }
                    if lab == .chain {
                        for j in 0..<max(0,i-1) {
                            let d = path[i]-path[j]
                            if (d*d).sum() == 1 { line(location(path[j]),at,.rose,1) }
                        }
                        circle(at,5,i == 0 ? .rose : .bio)
                    }
                }
                if lab == .orbit {
                    let at = location(sample.positions[0])
                    circle(at,6,.tide)
                    line(at,CGPoint(x:at.x+18*v[2]/v[4],y:at.y-18*v[3]/v[4]),.rose,3)
                    label("Velocity in pink",0.5,0.94)
                } else { label("Pink links · contacts",0.5,0.94) }
            case .substitution:
                let c = point(0.5,0.5),nu = point(0.09+0.13*sample.x,0.5),lg = point(0.78+0.13*sample.x,0.5)
                line(nu,c,.bio,0.4+4*v[1]); line(c,lg,.rose,0.4+4*v[2])
                for (i,q) in sample.positions.enumerated() {
                    let end = point(0.5+0.45*q.x,0.5+0.34*q.y)
                    line(c,end,accents[i],2)
                    circle(end,8,accents[i]); label(String(i+1),0.5+0.45*q.x,0.5+0.34*q.y)
                }
                circle(c,10,.midnight); label("C",0.5,0.5)
                label("Nu",nu.x/w,0.41); label("LG",lg.x/w,0.41)
                label("Nu → C    C–LG → LG",0.5,0.07)
                label(sample.x == 0.5 ? "Transition state" : (sample.x<0.5 ? "Approach" : "Inversion"),0.5,0.94)
            case .quadrature:
                line(point(0.08,0.5),point(0.92,0.5),.sea)
                var prior:CGPoint?
                for q in sample.positions {
                    let at = point(0.08+0.84*q.x,0.5-0.32*q.y)
                    line(CGPoint(x:at.x,y:h/2),at,.tide.opacity(0.3),1)
                    if let prior { line(prior,at,.bio) }
                    prior = at
                }
                label("0",0.08,0.91); label("b",0.92,0.91)
            case .intervals:
                let lower = frames.map{$0.values[1]}.min()!, upper = frames.map{$0.values[2]}.max()!
                func ypos(_ y:Double)->Double { 0.84-0.7*(y-lower)/(upper-lower) }
                let shown = frames.prefix(Int(sample.x)).suffix(18)
                for (j,f) in shown.enumerated() {
                    let x = 0.08+Double(j)*0.049, a = f.values
                    let hit = a[1]<=a[3] && a[3]<=a[2]
                    line(point(x,ypos(a[1])),point(x,ypos(a[2])),hit ? .tide:.rose,1.5)
                    circle(point(x,ypos(a[0])),2.2,hit ? .tide:.rose)
                }
                line(point(0.04,ypos(v[3])),point(0.96,ypos(v[3])),.pearl,1)
                label("μ line · pink misses",0.5,0.93)
            case .depression:
                label("Available resources",0.5,0.12)
                for i in 0..<100 {
                    let at = point(0.14+Double(i%10)*0.08,0.23+Double(i/10)*0.06)
                    circle(at,4,Double(i)<(v[1]*100).rounded() ? .bio:.sea.opacity(0.2))
                }
                label(v[1].formatted(.percent.precision(.fractionLength(1))),0.5,0.9)
            case .fluid:
                let side = min(w,h)-10, origin = point(0.5,0.5)
                let box = CGRect(x:origin.x-side/2,y:origin.y-side/2,width:side,height:side)
                ctx.stroke(Path(box),with:.color(.sea.opacity(0.5)),lineWidth:1)
                for (i,p) in sample.positions.enumerated() {
                    let center = CGPoint(x:box.minX+side*p.x,y:box.minY+side*p.y)
                    let color = i==0 ? Color.rose : Color.tide
                    circle(center,8,color.opacity(0.25)); circle(center,4.8,color)
                }
            case .pendulum:
                let origin = point(0.5,0.5), length = min(w,h)*0.38
                for i in [3,0] {
                    let angle = v[i]*Double.pi/180
                    let bob = CGPoint(x:origin.x+length*sin(angle),y:origin.y+length*cos(angle))
                    let color = i==0 ? Color.bio : Color.rose.opacity(0.55)
                    line(origin,bob,color); circle(bob,9,color)
                }
                circle(origin,4,.pearl)
            case .membrane:
                line(point(0.22,0.48),point(0.78,0.48),.tide.opacity(0.3+0.7*v[5]),2+6*v[5])
                for i in 0...1 {
                    let x = i == 0 ? 0.22:0.78
                    let center = point(x,0.48)
                    let activation = min(1,max(0,(v[i]+80)/115))
                    circle(center,30+10*activation,.bio.opacity(0.1+activation*0.3))
                    circle(center,19,.tide.opacity(0.4+0.6*activation))
                    label(i==0 ? "A":"B",x,0.15)
                    label(v[i].decimal+" mV",x,0.81)
                }
                label("gate "+v[5].decimal,0.5,0.68)
            case .network:
                let peak = max(frames[0].values[0],frames[0].values[1])
                for i in 0...3 {
                    let x = 0.17+Double(i)*0.22
                    line(point(x,0.8),point(x,0.8-0.6*v[i]/peak),accents[i],16)
                    label(["A","B","C","D"][i],x,0.9)
                }
                label("A + B ⇌ C → D",0.5,0.08)
            case .diprotic:
                let total = v[1]+v[2]+v[3]
                for i in 0..<100 {
                    let q = (Double(i)+0.5)*total/100
                    let color:Color = q<v[1] ? .rose : (q<v[1]+v[2] ? .tide:.lilac)
                    circle(point(0.14+0.08*Double(i%10),0.22+0.06*Double(i/10)),4,color)
                }
                label("H₂A  /  HA⁻  /  A²⁻",0.5,0.1)
                label("pH "+v[0].labNumber,0.5,0.9)
            case .buffer:
                let fraction = v[2]/max(1e-10,v[1]+v[2])
                for i in 0..<60 {
                    let p = point(0.18+0.07*Double(i%10),0.29+0.08*Double(i/10))
                    circle(p,4,Double(i)<fraction*60 ? .tide:.rose)
                }
                label("HA  /  A⁻",0.5,0.12)
                label("A⁻ fraction "+fraction.formatted(.percent),0.5,0.88)
            default:
                let n = min(v.count,4)
                let extent = max(0.000001,v.prefix(n).map{abs($0)}.max() ?? 1)
                for i in 0..<n {
                    let pos = 0.18+Double(i)*0.21
                    let base = lab == .causal ? 0.5 : 0.75
                    let top = base-v[i]/extent*(lab == .causal ? 0.31 : 0.5)
                    line(point(pos,base),point(pos,top),accents[i],13)
                    label(String(i+1),pos,0.91)
                }
                label("Relative magnitude",0.5,0.08)
            }
        }.frame(minWidth:165,idealWidth:230,maxWidth:270).background(Color.midnight.opacity(0.68),in:.rect(cornerRadius:14))
            .accessibilityElement().accessibilityLabel(lab.rawValue).accessibilityValue(zip(lab.series,sample.values).map{$0.0+" "+$0.1.labNumber}.joined(separator:", "))
    }
}
