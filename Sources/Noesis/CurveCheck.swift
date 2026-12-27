import SwiftUI

// Pixel positions only. No assumption about units, axis direction or scale.
struct CurveCheck {
    static let names = ["Red","Orange","Yellow","Green","Cyan","Blue","Purple","Magenta"]
    static let colors:[Color] = [.red,.orange,.yellow,.green,.cyan,.blue,.purple,.pink]
    struct Trace {
        let color:Int
        let y:[Double?]
        let change:Double
        var name:String { CurveCheck.names[color] }
        var trend:String { abs(change)<0.05 ? "ends near its starting height":(change>0 ? "ends higher":"ends lower") }
    }
    struct Swap {
        let pair:String
        let x:Double
    }
    var traces:[Trace] = []
    var swaps:[Swap] = []
    var summary:String {
        guard !traces.isEmpty else { return "No distinct continuous colored lines found. Crop to the plot and check the original." }
        let rows = traces.map{$0.name+" "+$0.trend+" from left to right."}
        let events = swaps.prefix(10).map{$0.pair+" switch vertical order near "+String(Int(($0.x*100).rounded()))+"% of the crop width."}
        return (rows+events).joined(separator:"\n")
    }
    static func bin(_ r:Int,_ g:Int,_ b:Int)->Int? {
        let high = max(r,g,b),low = min(r,g,b),span = high-low
        guard high>=80,span>=65,span*10>=high*4 else { return nil }
        var hue:Double
        if r==high { hue = Double(g-b)/Double(span) }
        else if g==high { hue = 2+Double(b-r)/Double(span) }
        else { hue = 4+Double(r-g)/Double(span) }
        if hue<0 { hue += 6 }
        switch hue*60 {
        case 15..<45: return 1
        case 45..<75: return 2
        case 75..<160: return 3
        case 160..<200: return 4
        case 200..<255: return 5
        case 255..<285: return 6
        case 285..<340: return 7
        default: return 0
        }
    }
    init(_ image:CGImage) {
        let ratio = min(1,1100/Double(max(image.width,image.height)))
        let w = Int(Double(image.width)*ratio),h = Int(Double(image.height)*ratio)
        guard w>=90,h>=60 else { return }
        var bytes = [UInt8](repeating:255,count:w*h*4)
        let ok = bytes.withUnsafeMutableBytes { raw -> Bool in
            guard let ctx = CGContext(data:raw.baseAddress,width:w,height:h,bitsPerComponent:8,bytesPerRow:w*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue|CGBitmapInfo.byteOrder32Big.rawValue) else { return false }
            ctx.draw(image,in:CGRect(x:0,y:0,width:w,height:h))
            return true
        }
        guard ok else { return }
        var series = Self.names.map{_ in [Double?](repeating:nil,count:w)}
        for x in 0..<w {
            var first = [Int](repeating:h,count:8), last = [Int](repeating:-1,count:8),counts = [Int](repeating:0,count:8)
            for y in 0..<h {
                let k = (y*w+x)*4
                guard let c = Self.bin(Int(bytes[k]),Int(bytes[k+1]),Int(bytes[k+2])) else { continue }
                first[c] = min(first[c],y); last[c] = y; counts[c] += 1
            }
            for c in first.indices where counts[c]>0 {
                let span = last[c]-first[c]+1
                if span<=max(5,h/13) && counts[c]>=span-1 {
                    series[c][x] = Double(first[c]+last[c])/(2*Double(h))
                }
            }
        }
        for (color,y) in series.enumerated() {
            let valid = y.indices.filter{y[$0] != nil}
            guard valid.count>w/2,let a = valid.first,let b = valid.last,valid.count*10>8*(b-a) else { continue }
            let steps = zip(valid,valid.dropFirst())
            guard steps.allSatisfy({ i,j in j-i<=max(12,w/12) && abs(y[i]!-y[j]!)<0.13 }) else { continue }
            let margin = max(3,valid.count/18)
            func median(_ samples:ArraySlice<Int>)->Double { samples.compactMap{y[$0]}.sorted()[margin/2] }
            traces.append(Trace(color:color,y:y,change:median(valid.prefix(margin))-median(valid.suffix(margin))))
        }
        for i in traces.indices {
            for j in (i+1)..<traces.count {
                let a = traces[i], b = traces[j]
                var sign = 0, last = 0, count = 0
                for x in 0..<w {
                    guard let p = a.y[x],let q = b.y[x],abs(p-q)>0.012 else { continue }
                    let side = p<q ? 1:-1
                    if sign != 0 && sign != side && count>=4 && x-last<=max(14,w/12) {
                        let end = min(w,x+max(5,w/60))
                        let support = (x..<end).filter{ k in
                            guard let u = a.y[k],let v = b.y[k] else { return false }
                            return Double(side)*(v-u)>0.012
                        }
                        if support.count>=4 {
                            swaps.append(Swap(pair:a.name+" and "+b.name,x:Double(last+x)/(2*Double(w))))
                        }
                    }
                    count = sign==side && x-last<=w/12 ? count+1:1
                    sign = side; last = x
                }
            }
        }
    }
}

struct CurvePreview:View {
    let figure:StudyFigure
    @State private var report:CurveCheck?
    @State private var isolate = -1
    var body:some View {
        VStack(alignment:.leading,spacing:8) {
            if let report {
                if !report.traces.isEmpty {
                    Picker("Isolate trace",selection:$isolate) {
                        Text("All").tag(-1)
                        ForEach(report.traces,id:\.color) { Text($0.name).tag($0.color) }
                    }.pickerStyle(.menu)
                    Canvas { ctx,size in
                        for trace in report.traces where isolate == -1 || isolate==trace.color {
                            var path = Path(),active = false
                            for (x,value) in trace.y.enumerated() {
                                guard let value else { active = false; continue }
                                let p = CGPoint(x:Double(x)/Double(trace.y.count)*Double(size.width),y:value*Double(size.height))
                                if active { path.addLine(to:p) } else { path.move(to:p) }
                                active = true
                            }
                            ctx.stroke(path,with:.color(CurveCheck.colors[trace.color]),lineWidth:2.5)
                        }
                    }.frame(height:150).background(Color.midnight,in:.rect(cornerRadius:10))
                }
                Text(verbatim:report.summary).textSelection(.enabled)
                Text("Positions refer to the crop. Gaps indicate missing or ambiguous pixels. Check axis direction and the legend before interpreting values.").font(.caption)
            } else { ProgressView("Separating colors…") }
        }.task(id:figure.box) {
            report = nil; isolate = -1
            do {
                try await Task.sleep(for:.milliseconds(240))
                let region = figure.selected
                let result = await Task.detached { CurveCheck(region) }.value
                try Task.checkCancellation()
                report = result
            } catch { return }
        }
    }
}
