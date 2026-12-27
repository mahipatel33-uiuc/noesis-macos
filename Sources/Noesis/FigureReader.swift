import SwiftUI
import PDFKit
import UniformTypeIdentifiers

struct StudyFigure {
    let image:CGImage
    let name:String
    var box:CGRect? { didSet { if oldValue != box { choices = [:] } } }
    var choices:[String:CrossingChoice] = [:]
    var layout = FigureLayout.single
    var split = CGPoint(x:0.5,y:0.5)
    var flow = false
    var curves = false
    let identity = UUID()
    var selected:CGImage {
        guard let box else { return image }
        let scaled = box.applying(CGAffineTransform(scaleX:CGFloat(image.width),y:CGFloat(image.height)))
        return image.cropping(to:scaled.integral) ?? image
    }
    var description:String {
        let detail = box.map { rect in
            [rect.minX,rect.minY,rect.width,rect.height].map{ String(Int(($0*100).rounded()))+"%" }.joined(separator:", ")
        }
        let column = layout.vertical ? " · x "+String(Int((split.x*100).rounded()))+"%" : ""
        let row = layout.horizontal ? " · y "+String(Int((split.y*100).rounded()))+"%" : ""
        let mode = layout.rawValue+column+row+(flow ? " · arrow check":"")
        return name+(detail.map{" · crop x, y, width, height from top left · "+$0} ?? " · full image")+" · "+mode+(curves ? " · curve check":"")
    }
    func png() throws -> Data {
        let region = selected
        let factor = min(1,1024/Double(max(region.width,region.height)))
        let w = Int(Double(region.width)*factor), h = Int(Double(region.height)*factor)
        guard min(w,h)>=28,let ctx = CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:0,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue) else { throw StorageIssue("Select a larger area of the figure.") }
        let rect = CGRect(x:0,y:0,width:w,height:h)
        ctx.setFillColor(CGColor(gray:1,alpha:1)); ctx.fill(rect); ctx.interpolationQuality = .high
        ctx.draw(region,in:rect)
        guard let result = ctx.makeImage(),let data = NSBitmapImageRep(cgImage:result).representation(using:.png,properties:[:]) else { throw StorageIssue("Cannot encode diagram.") }
        return data
    }
    static func read(_ url:URL,page:Int = 1) throws -> StudyFigure {
        if url.pathExtension.lowercased()=="pdf" {
            guard page>0,let pdf = PDFDocument(url:url),!pdf.isLocked,page<=pdf.pageCount,let source = pdf.page(at:page-1),
                  let cg = source.thumbnail(of:NSSize(width:2400,height:2400),for:.cropBox).cgImage(forProposedRect:nil,context:nil,hints:nil) else { throw StorageIssue("Cannot read the requested PDF page.") }
            return StudyFigure(image:cg,name:url.lastPathComponent+" · p. "+String(page))
        }
        let options:[CFString:Any] = [kCGImageSourceCreateThumbnailFromImageAlways:true,kCGImageSourceThumbnailMaxPixelSize:3000,kCGImageSourceCreateThumbnailWithTransform:true]
        guard let src = CGImageSourceCreateWithURL(url as CFURL,nil),let cg = CGImageSourceCreateThumbnailAtIndex(src,0,options as CFDictionary) else { throw StorageIssue("Choose a readable image or PDF.") }
        return StudyFigure(image:cg,name:url.lastPathComponent)
    }
}

struct FigureReader:View {
    @Binding var figure:StudyFigure?
    @Binding var question:String
    let pinnedPage:SourcePage?
    @State private var error = ""
    @State private var page = 1
    @State private var document:URL?
    @State private var pages = 1
    var body:some View {
        HStack {
            Button("Attach diagram or PDF") {
                let panel = NSOpenPanel(); panel.allowedContentTypes = [.image,.pdf]; panel.allowsMultipleSelection = false
                guard panel.runModal() == .OK,let url = panel.url else { return }
                load(url,1)
            }
            if let pinnedPage,pinnedPage.source.pathExtension.lowercased()=="pdf" {
                Button("View pinned PDF page") { load(pinnedPage.source,pinnedPage.number) }
            }
            if pages>1,let document {
                Stepper("Page \(page) of \(pages)",value:Binding(get:{page},set:{load(document,$0)}),in:1...pages)
            }
            Spacer()
            if figure != nil { Button("Remove image") { figure = nil; document = nil; pages = 1; error = "" } }
        }
        if error.filled { Text(error).foregroundStyle(Color.rose) }
        if let f = figure {
            Picker("Diagram layout",selection:Binding(get:{ f.layout },set:{figure?.layout = $0})) {
                ForEach(FigureLayout.allCases,id:\.self) { Text($0.rawValue).tag($0) }
            }.pickerStyle(.segmented)
            if f.layout.vertical { splitSlider("Left width",axis:\.x) }
            if f.layout.horizontal { splitSlider("Top height",axis:\.y) }
            if f.layout != .single {
                HStack {
                    Text("\(f.layout.names.count+1) local passes. Align the dashed lines with the panel boundaries.").font(.caption)
                    Button("Center dividers") { figure?.split = CGPoint(x:0.5,y:0.5) }
                }
            }
            Toggle("Separate overlapping colored lines",isOn:Binding(get:{ f.curves },set:{figure?.curves = $0}))
            Toggle("Check straight arrows between labeled boxes",isOn:Binding(get:{ f.flow },set:{figure?.flow = $0}))
            if f.flow {
                Text("Uses dark lines and filled arrowheads. Review crossings below. Curves and open tips can be missed. Check the suggested directions against the image.").font(.caption)
            }
            Text(f.description).font(.caption).foregroundStyle(Color.tide)
            Image(decorative:f.image,scale:1).resizable().scaledToFit()
                .overlay {
                    GeometryReader { proxy in
                        let size = proxy.size
                        if let b = f.box {
                            Rectangle().fill(Color.tide.opacity(0.12)).border(Color.tide,width:2)
                                .frame(width:b.width*size.width,height:b.height*size.height)
                                .offset(x:b.minX*size.width,y:b.minY*size.height)
                        }
                        if f.layout != .single {
                            let r = f.box ?? CGRect(x:0,y:0,width:1,height:1)
                            Path { p in
                                if f.layout.vertical {
                                    let x = (r.minX+f.split.x*r.width)*size.width
                                    p.move(to:CGPoint(x:x,y:r.minY*size.height))
                                    p.addLine(to:CGPoint(x:x,y:r.maxY*size.height))
                                }
                                if f.layout.horizontal {
                                    let y = (r.minY+f.split.y*r.height)*size.height
                                    p.move(to:CGPoint(x:r.minX*size.width,y:y))
                                    p.addLine(to:CGPoint(x:r.maxX*size.width,y:y))
                                }
                            }.stroke(Color.rose,style:StrokeStyle(lineWidth:2,dash:[6,4]))
                        }
                        Color.clear.contentShape(Rectangle()).gesture(DragGesture(minimumDistance:3).onChanged { v in
                            let area = CGRect(x:v.startLocation.x/size.width,y:v.startLocation.y/size.height,width:v.translation.width/size.width,height:v.translation.height/size.height).standardized.intersection(CGRect(x:0,y:0,width:1,height:1))
                            if area.width>0.02 && area.height>0.02 { figure?.box = area }
                        })
                    }
                }
                .frame(maxHeight:320)
            if f.curves { CurvePreview(figure:f).id(f.identity) }
            if f.flow { FlowPreview(figure:f,question:$question,choices:Binding(get:{figure?.choices ?? [:]},set:{figure?.choices = $0})).id(f.identity) }
            if f.box != nil {
                DisclosureGroup("Preview selected image") {
                    Image(decorative:f.selected,scale:1).resizable().scaledToFit().frame(maxHeight:240)
                }
            }
            HStack {
                Button("Whole figure") { figure?.box = nil }
                Menu("Ask about…") {
                    Button("Flow and dependencies") { figure?.flow = true; question = "Trace each arrow from source to destination. Flag uncertain directions and missing connections." }
                    Button("Compare colored traces") { figure?.curves = true; question = "Compare colored traces" }
                    Button("Axes and trends") { question = "Read the axis labels, units and legend. Compare the trends without inventing values." }
                    Button("Compare panels") { question = "Compare the labeled panels. Separate direct observations from possible explanations." }
                    Button("Chemical drawing") { question = "Describe visible atoms, bond symbols and stereochemical marks. Identify ambiguous details." }
                }
                Text("Drag over a region to isolate it. Check small labels and arrowheads.").font(.caption).foregroundStyle(Color.sea)
            }
        }
    }
    func splitSlider(_ title:String,axis:WritableKeyPath<CGPoint,CGFloat>)->some View {
        let value = Binding<Double>(get:{ Double(figure?.split[keyPath:axis] ?? 0.5) },set:{figure?.split[keyPath:axis] = CGFloat($0)})
        return HStack {
            Slider(value:value,in:0.15...0.85,step:0.01) { Text(title) }
            Text(value.wrappedValue,format:.percent.precision(.fractionLength(0))).monospacedDigit()
        }
    }
    func load(_ url:URL,_ number:Int) {
        do {
            let new = try StudyFigure.read(url,page:number)
            page = number; document = url
            pages = url.pathExtension.lowercased()=="pdf" ? (PDFDocument(url:url)?.pageCount ?? 1):1
            figure = new; error = ""
            if !question.filled { question = "Describe this figure, its labels and relationships. What is unclear?" }
        } catch { self.error = error.localizedDescription }
    }
}
