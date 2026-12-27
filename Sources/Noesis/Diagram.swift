import SwiftUI
import Vision
import UniformTypeIdentifiers

struct Diagram:Codable,Identifiable {
    var id = UUID()
    var png:Data
    var covers:[CGRect] = []
    @MainActor static func choose() throws -> Diagram? {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        guard panel.runModal() == .OK,let url = panel.url else { return nil }
        let options:[CFString:Any] = [kCGImageSourceCreateThumbnailFromImageAlways:true,kCGImageSourceCreateThumbnailWithTransform:true,kCGImageSourceThumbnailMaxPixelSize:1400]
        guard let source = CGImageSourceCreateWithURL(url as CFURL,nil),let image = CGImageSourceCreateThumbnailAtIndex(source,0,options as CFDictionary),
              let data = NSBitmapImageRep(cgImage:image).representation(using:.png,properties:[:]) else { throw StorageIssue("Unable to read this image.") }
        return Diagram(png:data)
    }
}
struct DiagramView:View {
    let diagram:Diagram
    var reveal = false
    var cover:((CGRect)->Void)?
    @State var preview:CGRect?
    var body:some View {
        if let image = NSImage(data:diagram.png) {
            Image(nsImage:image).resizable().scaledToFit().overlay {
                GeometryReader { geo in
                    let w = max(1,geo.size.width),h = max(1,geo.size.height)
                    ZStack(alignment:.topLeading) {
                        Color.clear
                        if !reveal {
                            ForEach(Array((diagram.covers+[preview].compactMap{$0}).enumerated()),id:\.offset) { i,r in
                                Rectangle().fill(Color.navy).overlay(Text("\(i+1)").foregroundStyle(Color.tide).font(.caption))
                                    .frame(width:r.width*w,height:r.height*h).clipped().offset(x:r.minX*w,y:r.minY*h)
                            }
                        }
                    }.contentShape(Rectangle()).gesture(DragGesture().onChanged { d in
                        guard cover != nil else { return }
                        preview = CGRect(x:d.startLocation.x/w,y:d.startLocation.y/h,width:d.translation.width/w,height:d.translation.height/h).standardized.intersection(CGRect(x:0,y:0,width:1,height:1))
                    }.onEnded { _ in
                        if let preview,preview.width>0.01,preview.height>0.01 { cover?(preview) }
                        preview = nil
                    })
                }
            }.accessibilityLabel("Study diagram with \(reveal ? 0 : diagram.covers.count) concealed labels")
        }
    }
}
struct DiagramEditor:View {
    @Binding var diagram:Diagram?
    @Environment(\.dismiss) var dismiss
    @State var error = ""
    var body:some View {
        VStack {
            Text("Drag over each label to hide it until submission.")
            if let diagram {
                DiagramView(diagram:diagram) { rect in self.diagram?.covers.append(rect) }
            }
            HStack {
                Button("Choose image") {
                    do { if let image = try Diagram.choose() { diagram = image } }
                    catch { self.error = error.localizedDescription }
                }
                Button("Undo mask") { _ = diagram?.covers.popLast() }.disabled(diagram?.covers.isEmpty != false)
                Button("Detach") { diagram = nil }.disabled(diagram == nil)
                Spacer()
                Button("Done") { dismiss() }
            }
            Text(error)
        }.padding(20).frame(width:600,height:460)
    }
}
struct Ink:View {
    let lines:[[CGPoint]]
    var body:some View {
        Canvas { ctx,size in
            for line in lines {
                var path = Path()
                path.addLines(line.map{CGPoint(x:$0.x*size.width,y:$0.y*size.height)})
                ctx.stroke(path,with:.color(.black),style:StrokeStyle(lineWidth:2,lineCap:.round,lineJoin:.round))
            }
        }.background(.white)
    }
}
enum InkRecognition {
    static func crop(_ strokes:[[CGPoint]],size:CGSize)->(lines:[[CGPoint]],frame:CGSize)? {
        let points = strokes.joined()
        guard size.width>0,size.height>0,let first = points.first else { return nil }
        var box = CGRect(origin:first,size:.zero)
        for p in points { box = box.union(CGRect(origin:p,size:.zero)) }
        let w = box.width*size.width+32,h = box.height*size.height+32
        let scale = min(4,2300/max(w,h))
        return (strokes.map{line in line.map{p in
            CGPoint(x:((p.x-box.minX)*size.width+16)/w,y:((p.y-box.minY)*size.height+16)/h)
        }},CGSize(width:w*scale,height:h*scale))
    }
    static func read(_ image:CGImage) throws ->[String] {
        let scan = try Transcript.review(image,words:[])
        return scan.text.filled ? [scan.text]:[]
    }
}
struct InkEditor:View {
    @Binding var strokes:[[CGPoint]]?
    @Binding var text:String
    @State var line:[CGPoint] = []
    @State var status = ""
    @State var size = CGSize.zero
    var vocabulary = ""
    @State var scan:Transcript?
    @State var source:CGImage?
    @State var reviewing = false
    @State var busy = false
    var body:some View {
        VStack {
            GeometryReader { geo in
                Ink(lines:(strokes ?? [])+[line]).gesture(DragGesture(minimumDistance:1).onChanged { event in
                    line.append(CGPoint(x:event.location.x/max(1,geo.size.width),y:event.location.y/max(1,geo.size.height)))
                }.onEnded { _ in strokes = (strokes ?? [])+[line]; line = [] })
                .onChange(of:geo.size,initial:true) { _,new in size = new }
                .accessibilityLabel("Handwriting area. Switch to typing for keyboard input.")
            }.clipped().allowsHitTesting(!busy)
            HStack {
                Button("Undo stroke") { _ = strokes?.popLast() }
                Button("Read writing") {
                    guard let crop = InkRecognition.crop(strokes ?? [],size:size) else { return }
                    let render = ImageRenderer(content:Ink(lines:crop.lines).frame(width:crop.frame.width,height:crop.frame.height))
                    render.scale = 1
                    guard let image = render.cgImage else { status = "Could not render handwriting."; return }
                    busy = true; status = "Reading…"
                    Task {
                        defer { busy = false }
                        do {
                            let words = Transcript.vocabulary(vocabulary)
                            scan = try await Task.detached { try Transcript.review(image,words:words) }.value
                            source = image
                            reviewing = true
                            status = scan?.lines.isEmpty == true ? "No text recognized. Type a correction or try larger letters.":""
                        } catch { status = error.localizedDescription }
                    }
                }
            }.disabled(busy || strokes?.isEmpty != false)
            Text(status).font(.caption)
        }.sheet(isPresented:$reviewing,onDismiss:{scan = nil; source = nil}) {
            if let scan,let source {
                CompareWriting(image:source,scan:scan,action:"Insert text") { value in
                    text += (text.filled ? "\n":"")+value
                }
            }
        }
    }
}
