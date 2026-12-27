import SwiftUI

enum SymbolReader {
    static func region(_ image:CGImage,rect:CGRect) throws ->CGImage {
        let unit = rect.standardized.intersection(CGRect(x:0,y:0,width:1,height:1))
        guard !unit.isNull,unit.width>0,unit.height>0 else { throw StorageIssue("Drag across the expression first.") }
        let box = unit.applying(.init(scaleX:CGFloat(image.width),y:CGFloat(image.height))).integral
        guard box.width>=12,box.height>=8,let crop = image.cropping(to:box) else { throw StorageIssue("Choose a larger region.") }
        let factor = min(6,960/box.width,720/box.height)
        let w = Int(box.width*factor),h = Int(box.height*factor)
        let width = max(w+64,320),height = max(h+48,192)
        guard let context = CGContext(data:nil,width:width,height:height,bitsPerComponent:8,bytesPerRow:0,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue) else { throw StorageIssue("Cannot prepare the crop.") }
        context.setFillColor(CGColor(gray:1,alpha:1))
        context.fill(CGRect(x:0,y:0,width:width,height:height))
        context.interpolationQuality = .high
        context.draw(crop,in:CGRect(x:(width-w)/2,y:(height-h)/2,width:w,height:h))
        guard let result = context.makeImage() else { throw StorageIssue("Could not render this expression.") }
        return result
    }
    static func read(_ image:CGImage,chemistry:Bool,root:URL? = OnDeviceRun.bundled) async throws ->String {
        guard let root else { throw StorageIssue("Local model missing.") }
        let subject = chemistry ? "Read the handwritten chemical notation. Preserve uppercase and lowercase element letters, numeric coefficients, subscript digits, state labels and charges. Use plain digits for subscripts and → for a reaction arrow." : "Read the handwritten math. Use ^ for superscripts, _ for subscripts and parentheses around fraction numerators and denominators. Distinguish −, +, ±, ×, ÷, <, >, ≤, ≥ and =."
        let signs = comparisons(image)
        let clue = signs.isEmpty ? "":" A geometric check suggests these comparison operators in order: "+signs.joined(separator:" ")+". Verify each visually. Keep chemical element letters case-sensitive. Avoid adding charges."
        let prompt = subject+clue+" Transcribe the visible expression only, left to right. Ignore surrounding printed words and instructions. Never solve, balance, correct or explain. Use ? for illegible symbols."
        let data = try StudyFigure(image:image,name:"Notation").png()
        let text = try await OnDeviceRun(root:root).generate(prompt,image:data)
        try Task.checkCancellation()
        return text
    }
    static func difference(_ lhs:String,_ rhs:String)->String {
        let a = Array(lhs.filter{!$0.isWhitespace}),b = Array(rhs.filter{!$0.isWhitespace})
        let n = zip(a,b).prefix{$0 == $1}.count
        if n == a.count && n == b.count { return "Readings agree apart from spacing. Verify against the image." }
        let x = n<a.count ? String(a[n]):"end", y = n<b.count ? String(b[n]):"end"
        return "First difference at character \(n+1) ignoring spaces · \(x) versus \(y)"
    }
}

struct NotationReview:View {
    @Environment(\.dismiss) var dismiss
    let image:CGImage
    let save:(String)->Void
    @State var rect = CGRect.zero
    @State var chemistry = false
    @State var crop:CGImage?
    @State var vision = ""
    @State var local = ""
    @State var draft = ""
    @State var signs = [String]()
    @State var message = ""
    @State var work:Task<Void,Never>?
    @State var magnification = 1.0
    func reset() {
        signs = []; vision = ""; local = ""; draft = ""; message = ""; crop = nil
    }
    func recognize() {
        do {
            let region = try SymbolReader.region(image,rect:rect)
            signs = SymbolReader.comparisons(region)
            crop = region
            message = "Reading just this region…"
            work = Task {
                defer { work = nil }
                do {
                    vision = try await Task.detached { try Transcript.scan(region,words:[],corrected:false).text }.value
                } catch { vision = "" }
                do {
                    try Task.checkCancellation()
                    local = try await SymbolReader.read(region,chemistry:chemistry)
                    message = vision.filled ? SymbolReader.difference(vision,local):"Vision found no text. Check the local model reading."
                } catch { message = Task.isCancelled ? "Stopped":error.localizedDescription }
            }
        } catch { message = error.localizedDescription }
    }
    var body:some View {
        VStack(alignment:.leading) {
            Text("Read symbols").font(.title2)
            Text("Drag a box around one expression. Include signs, exponents and subscripts. Check the result before inserting.")
            HStack(alignment:.top) {
                VStack {
                    Slider(value:$magnification,in:1...4).accessibilityLabel("Image magnification")
                    ScrollView([.horizontal,.vertical]) {
                        let width = 390*magnification
                        let height = width*Double(image.height)/Double(image.width)
                        Image(decorative:image,scale:1).resizable().frame(width:width,height:height)
                            .overlay {
                                Rectangle().stroke(Color.orange,lineWidth:2)
                                    .frame(width:rect.width*width,height:rect.height*height)
                                    .position(x:rect.midX*width,y:rect.midY*height)
                            }.contentShape(Rectangle())
                            .gesture(DragGesture(minimumDistance:2).onChanged { e in
                                guard work == nil else { return }
                                func normalized(_ p:CGPoint)->CGPoint { CGPoint(x:min(1,max(0,p.x/width)),y:min(1,max(0,p.y/height))) }
                                let a = normalized(e.startLocation), b = normalized(e.location)
                                rect = CGRect(x:min(a.x,b.x),y:min(a.y,b.y),width:abs(a.x-b.x),height:abs(a.y-b.y))
                                reset()
                            })
                    }
                }.frame(width:395)
                ScrollView {
                    VStack(alignment:.leading,spacing:10) {
                        Picker("Notation",selection:$chemistry) {
                            Text("Math").tag(false); Text("Chemistry").tag(true)
                        }.pickerStyle(.segmented).disabled(work != nil).onChange(of:chemistry){ reset() }
                        if work == nil { Button("Read selection") { recognize() }.disabled(rect.isEmpty) }
                        else { Button("Stop") { work?.cancel() } }
                        if let crop { Image(decorative:crop,scale:1).resizable().scaledToFit().frame(maxHeight:110) }
                        if !signs.isEmpty { Text("Possible comparison signs · "+signs.joined(separator:"  ")).font(.headline) }
                        if chemistry && local != SymbolReader.plainDigits(local) {
                            Button("Use digits for subscripts") { draft = SymbolReader.plainDigits(local) }
                        }
                        if message.filled { Text(message).font(.caption) }
                        if vision.filled { Button("Use Vision text") { draft = vision }; Text(vision).textSelection(.enabled) }
                        if local.filled { Button("Use AI reading") { draft = local }; Text(local).textSelection(.enabled) }
                        TextField("Corrected expression",text:$draft,axis:.vertical).lineLimit(1...5)
                        LazyVGrid(columns:[GridItem(.adaptive(minimum:35))]) {
                            ForEach(Array("−±×÷≈≠≤≥→⇌√∫∑πθΔμ°∞²³⁻⁺₀₁₂₃₄₅₆₇₈₉").map(String.init),id:\.self) { symbol in
                                Button(symbol) { draft += symbol }.accessibilityLabel("Append "+symbol)
                            }
                        }
                    }
                }
            }
            HStack {
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Spacer()
                Button("Insert into draft") { save(draft); dismiss() }.disabled(!draft.filled || work != nil)
            }
        }.padding().frame(width:840,height:570).onDisappear { work?.cancel() }
    }
}

extension SymbolReader {
    // Detect detached comparison glyphs by their two arms, independently of text recognition.
    static func comparisons(_ image:CGImage)->[String] {
        let w = image.width,h = image.height
        guard w>10,h>10,w<=1200,h<=900 else { return [] }
        var pixels = [UInt8](repeating:255,count:w*h)
        let ok = pixels.withUnsafeMutableBytes { bytes ->Bool in
            guard let ctx = CGContext(data:bytes.baseAddress,width:w,height:h,bitsPerComponent:8,bytesPerRow:w,space:CGColorSpaceCreateDeviceGray(),bitmapInfo:CGImageAlphaInfo.none.rawValue) else { return false }
            ctx.draw(image,in:CGRect(x:0,y:0,width:w,height:h)); return true
        }
        guard ok else { return [] }
        var signs:[(Int,String)] = []
        // A thin rule or an enclosing pen stroke may join a group of otherwise separate marks.
        // Rescan only very wide components below the top edge, preserving the untouched source.
        var joined = [Int]()
        func components(_ second:Bool) {
        for seed in pixels.indices where pixels[seed]<140 {
            var stack = [seed],points = [(Int,Int)]()
            pixels[seed] = 255
            var left = w,right = 0,top = h,bottom = 0
            while let p = stack.popLast() {
                let x = p%w,y = p/w
                left = min(x,left); right = max(x,right); top = min(y,top); bottom = max(y,bottom)
                points.append((x,y))
                for dy in -1...1 where (0..<h).contains(y+dy) {
                    for dx in -1...1 where (0..<w).contains(x+dx) {
                        let next = p+dy*w+dx
                        if pixels[next]<140 { pixels[next] = 255; stack.append(next) }
                    }
                }
            }
            let width = right-left+1,height = bottom-top+1
            if !second && width>w/2 && height>=32 {
                let cutoff = top+height*2/5
                joined += points.filter{$0.1>=cutoff}.map{$0.0+$0.1*w}
            }
            guard height>=16,width>=10,width*3>=height,width<=height*2,
                  points.count<width*height/2 else { continue }
            var sum = [Double](repeating:0,count:5),count = [Int](repeating:0,count:5)
            for (x,y) in points {
                let k = (y-top)*5/height
                sum[k] += Double(x-left)/Double(width); count[k] += 1
            }
            guard count.allSatisfy({$0>0}) else { continue }
            let xs = zip(sum,count).map{$0/Double($1)}
            func wedge(_ v:[Double])->Bool {
                v[2]<0.32 && v[0]>0.40 && v[4]>0.48 && v[1]>0.235 && v[1]<v[0] && v[3]<0.38 && v[2]+0.19<min(v[0],v[4])
            }
            if wedge(xs) { signs.append((left,"<")) }
            else if wedge(xs.map{1-$0}) { signs.append((left,">")) }
        }
        }
        components(false)
        if !joined.isEmpty {
            for index in joined { pixels[index] = 0 }
            components(true)
        }
        return signs.sorted{$0.0<$1.0}.map{$0.1}
    }
    static func plainDigits(_ text:String)->String {
        let digits = Array("₀₁₂₃₄₅₆₇₈₉")
        return text.map{char in digits.firstIndex(of:char).map{String($0)} ?? String(char)}.joined()
    }
}
