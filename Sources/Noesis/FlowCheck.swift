import CoreGraphics
import Foundation
import simd

// Independent pixel check for straight, dark connectors between boxed labels.
struct FlowCheck {
    struct Label {
        let name:String
        let bounds:CGRect // normalized, top-left origin
    }
    struct Edge:Hashable {
        let from:String
        let to:String
        var text:String { from+" → "+to }
    }
    typealias Point = SIMD2<Double>
    let pixels:[UInt8]
    let width:Int
    let height:Int
    init?(_ image:CGImage) {
        let w = image.width, h = image.height
        guard w<=3200,h<=3200,w>=56,h>=56 else { return nil }
        var data = [UInt8](repeating:255,count:w*h)
        let ok = data.withUnsafeMutableBytes { buffer -> Bool in
            guard let ctx = CGContext(data:buffer.baseAddress,width:w,height:h,bitsPerComponent:8,bytesPerRow:w,space:CGColorSpaceCreateDeviceGray(),bitmapInfo:CGImageAlphaInfo.none.rawValue) else { return false }
            ctx.draw(image,in:CGRect(x:0,y:0,width:w,height:h))
            return true
        }
        guard ok else { return nil }
        pixels = data; width = w; height = h
    }
    func dark(_ p:Point)->Bool {
        let x = Int(p.x.rounded()),y = Int(p.y.rounded())
        return x>=0 && y>=0 && x<width && y<height && pixels[y*width+x]<115
    }
    func box(_ label:Label)->CGRect? {
        let rect = label.bounds.applying(CGAffineTransform(scaleX:CGFloat(width),y:CGFloat(height)))
        let mid = Point(rect.midX,rect.midY)
        let radius = max(7,min(28,Int(rect.height*0.45)))
        func wall(_ axis:Int,_ sign:Double)->Double? {
            let extent = axis==0 ? rect.width:rect.height
            for offset in max(1,Int(extent/2)+2)...max(2,Int(extent/2+rect.height*4)) {
                var p = mid
                p[axis] += sign*Double(offset)
                if !dark(p) { continue }
                var hits = 0
                for t in -radius...radius {
                    p[1-axis] = mid[1-axis]+Double(t)
                    if dark(p) { hits += 1 }
                }
                if hits>=2*radius { return p[axis] }
            }
            return nil
        }
        guard let left = wall(0,-1),let right = wall(0,1),let top = wall(1,-1),let bottom = wall(1,1),
              right-left>rect.width+4,bottom-top>rect.height+4 else { return nil }
        return CGRect(x:left,y:top,width:right-left,height:bottom-top)
    }
    func direction(_ a:Point,_ b:Point,scale:Double)->Int {
        let length = simd_distance(a,b)
        guard length>max(28,scale) else { return 0 }
        let u = (b-a)/length, v = Point(-u.y,u.x)
        let tolerance = max(2,min(6,Int(scale/9)))
        var hits = 0
        for t in 1...39 {
            let center = a+u*(Double(t)*length/40)
            if (-tolerance...tolerance).contains(where:{dark(center+v*Double($0))}) { hits += 1 }
        }
        guard hits>=37 else { return 0 }
        // Require both flanks of a filled triangular tip, followed by a narrow shaft.
        func head(_ tip:Point,_ sign:Double)->Bool {
            let inward = sign*u
            let maxDepth = min(Int(length*0.38),Int(scale*1.2),60)
            guard maxDepth>=10 else { return false }
            for depth in 10...maxDepth {
                let d = Double(depth)
                let center = tip+inward*d
                let wing = max(4.0,d*0.26)
                let behind = tip+inward*(d*1.8)
                if dark(center+v*wing) && dark(center-v*wing) && dark(center)
                   && dark(center+v*(wing*0.6)) && dark(center-v*(wing*0.6))
                   && !dark(behind+v*wing) && !dark(behind-v*wing) { return true }
            }
            return false
        }
        let left = head(a,1),right = head(b,-1)
        return left == right ? 0 : (right ? 1:-1)
    }
    func edges(_ labels:[Label])->[Edge] { diagram(labels).lines.map(\.edge) }
    func diagram(_ labels:[Label])->FlowDiagram {
        let nodes = labels.prefix(40).compactMap { label -> (String,CGRect)? in
            guard label.name.count<=38,labels.filter({$0.name==label.name}).count==1,let rect = box(label) else { return nil }
            return (label.name,rect)
        }
        var result:[FlowDiagram.Line] = []
        for i in nodes.indices {
            for j in (i+1)..<nodes.count {
                let (first,a) = nodes[i],(second,b) = nodes[j]
                guard !a.intersects(b) else { continue }
                var suggestions:[FlowDiagram.Line] = []
                func check(_ p:Point,_ q:Point) {
                    let sign = direction(p,q,scale:min(a.height,b.height)/2)
                    guard sign != 0 else { return }
                    let edge = Edge(from:sign>0 ? first:second,to:sign>0 ? second:first)
                    suggestions.append(.init(edge:edge,start:sign>0 ? p:q,end:sign>0 ? q:p))
                }
                if a.maxX<b.minX || b.maxX<a.minX {
                    let p = Point(a.midX<b.midX ? a.maxX:a.minX,a.midY)
                    let q = Point(a.midX<b.midX ? b.minX:b.maxX,b.midY)
                    check(p,q)
                }
                if a.maxY<b.minY || b.maxY<a.minY {
                    let p = Point(a.midX,a.midY<b.midY ? a.maxY:a.minY)
                    let q = Point(b.midX,a.midY<b.midY ? b.minY:b.maxY)
                    check(p,q)
                }
                if suggestions.count==1 { result.append(suggestions[0]) }
            }
        }
        let duplicates = Set(labels.map(\.name).filter { name in labels.filter{$0.name==name}.count>1 })
        return FlowDiagram(lines:result.sorted{$0.edge.text<$1.edge.text},pixels:self,duplicates:duplicates.sorted())
    }
    static func reversed(_ answer:String,edges:[Edge])->[String] {
        let normalized = answer.replacingOccurrences(of:"->",with:"→").replacingOccurrences(of:"**",with:"")
        return edges.compactMap { edge in
            let pattern = #"(?i)(?<!\w)"#+NSRegularExpression.escapedPattern(for:edge.to)+#"\s*(?:→|points to|leads to|flows to)\s*"#+NSRegularExpression.escapedPattern(for:edge.from)+#"(?!\w)"#
            return normalized.range(of:pattern,options:.regularExpression) == nil ? nil : "Check the direction. The pixel check suggests "+edge.text+"."
        }
    }
}
