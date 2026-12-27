import AppKit
let directory = URL(fileURLWithPath:".build/NOESIS.iconset")
try FileManager.default.createDirectory(at:directory,withIntermediateDirectories:true)
for base in [16,32,128,256,512] {
    for factor in [1,2] {
        let pixels = base*factor
        let bitmap = NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:pixels,pixelsHigh:pixels,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
        NSGraphicsContext.saveGraphicsState()
        let gc = NSGraphicsContext(bitmapImageRep:bitmap)!
        NSGraphicsContext.current = gc
        let scale = Double(pixels)/1024
        gc.cgContext.scaleBy(x:scale,y:scale)
        let c = gc.cgContext
        func ink(_ rgb:Int,_ alpha:Double = 1)->NSColor {
            NSColor(srgbRed:Double(rgb>>16)/255,green:Double(rgb>>8&255)/255,blue:Double(rgb&255)/255,alpha:alpha)
        }
        func gradient(_ path:NSBezierPath,_ colors:[Int],_ angle:Double) {
            NSGradient(colors:colors.map{ink($0)})!.draw(in:path,angle:angle)
        }
        func outline(_ path:NSBezierPath,_ color:Int,_ width:Double,_ alpha:Double = 1) {
            path.lineCapStyle = .round; path.lineJoinStyle = .round; path.lineWidth = width
            ink(color,alpha).setStroke(); path.stroke()
        }
        func pt(_ x:Double,_ y:Double)->CGPoint { CGPoint(x:x,y:y) }
        let tile = NSBezierPath(roundedRect:NSRect(x:100,y:100,width:824,height:824),xRadius:185,yRadius:185)
        c.saveGState()
        c.setShadow(offset:CGSize(width:0,height:-10*scale),blur:18*scale,color:ink(0x00132B,0.36).cgColor)
        ink(0x031633).setFill(); tile.fill()
        c.restoreGState()
        gradient(tile,[0x071233,0x072B52,0x084969],90)
        c.saveGState(); tile.addClip()
        NSGradient(starting:ink(0x13DDDD,0.52),ending:ink(0x023B61,0))!.draw(fromCenter:pt(512,574),radius:0,toCenter:pt(512,574),radius:420,options:[])
        c.restoreGState()
        outline(tile,0x95F8FF,5,0.35)
        let count = pixels<48 ? 7:9
        let step = 3.48/Double(count)
        func rim(_ angle:Double,_ extra:Double = 0)->CGPoint {
            pt(512+(303+extra)*sin(angle),463+(289+extra)*cos(angle))
        }
        let shell = NSBezierPath()
        shell.move(to:pt(437,254))
        shell.curve(to:rim(-1.74),controlPoint1:pt(369,268),controlPoint2:pt(247,358))
        for i in 0..<count {
            let a = -1.74+step*Double(i)
            shell.curve(to:rim(a+step),controlPoint1:rim(a+step*0.19,52),controlPoint2:rim(a+step*0.81,52))
        }
        shell.curve(to:pt(587,254),controlPoint1:pt(777,358),controlPoint2:pt(655,268))
        shell.curve(to:pt(437,254),controlPoint1:pt(559,219),controlPoint2:pt(465,219))
        shell.close()
        c.saveGState()
        c.setShadow(offset:CGSize(width:0,height:-13*scale),blur:22*scale,color:ink(0x001534,0.75).cgColor)
        ink(0x13BDBE).setFill(); shell.fill()
        c.restoreGState()
        gradient(shell,[0x1477A9,0x11CECB,0xAFFFF3],90)
        c.saveGState(); shell.addClip()
        for i in 0..<count {
            let a = -1.74+step*Double(i)
            let sector = NSBezierPath()
            sector.move(to:pt(512,233)); sector.line(to:rim(a)); sector.line(to:rim(a,100))
            sector.line(to:rim(a+step,100)); sector.line(to:rim(a+step)); sector.close()
            let left = rim(a),right = rim(a+step)
            c.saveGState(); sector.addClip()
            NSGradient(colors:[ink(0x00649C,0.78),ink(0x00A7B2,0.34),ink(0xDBFFF2,0.44),ink(0x47F6DD,0.11),ink(0x006D98,0.53)])!.draw(from:left,to:right,options:[.drawsBeforeStartingLocation,.drawsAfterEndingLocation])
            c.restoreGState()
            if i>0 {
                let seam = NSBezierPath()
                seam.move(to:rim(a))
                seam.line(to:pt(512,233))
                outline(seam,0x004C75,pixels<64 ? 14:7,0.52)
            }
        }
        c.restoreGState()
        outline(shell,0x91FFEC,9,0.94)
        // Two mirrored leaves, with a raised cover and a recessed gutter.
        for side in [-1.0,1.0] {
            c.saveGState()
            c.translateBy(x:512,y:0); c.scaleBy(x:side,y:1)
            func leaf(_ top:Double,_ bottom:Double,_ edge:Double)->NSBezierPath {
                let page = NSBezierPath()
                page.move(to:pt(0,top))
                page.curve(to:pt(edge,top+62),controlPoint1:pt(62,top+51),controlPoint2:pt(132,top+69))
                page.line(to:pt(edge,bottom+64))
                page.curve(to:pt(0,bottom),controlPoint1:pt(131,bottom+71),controlPoint2:pt(49,bottom+37))
                page.close(); return page
            }
            let cover = leaf(490,287,231)
            c.saveGState()
            c.setShadow(offset:CGSize(width:0,height:-9*scale),blur:16*scale,color:ink(0x001535,0.68).cgColor)
            ink(0x092D55).setFill(); cover.fill()
            outline(cover,0x073354,22)
            c.restoreGState()
            if pixels>=48 { outline(cover,0xFFE6A0,6) }
            let stack = leaf(505,311,219)
            gradient(stack,[0x8FBCCC,0xDFFFF1],80)
            outline(stack,0x08436C,5)
            let page = leaf(535,342,202)
            gradient(page,[0xB8D9D8,0xFFF6DF,0xFFFFFA],0)
            outline(page,0x074267,pixels<64 ? 14:7)
            if pixels>=64 {
                for row in 0..<3 {
                    let y = 483-Double(row)*38
                    let rule = NSBezierPath()
                    rule.move(to:pt(43,y))
                    rule.curve(to:pt(row==2 ? 125:162,y+(row==2 ? 26:31)),controlPoint1:pt(80,y+19),controlPoint2:pt(111,y+28))
                    outline(rule,0x468999,8,0.60)
                }
            }
            c.restoreGState()
        }
        if pixels>=48 {
            let ribbon = NSBezierPath()
            ribbon.move(to:pt(638,403)); ribbon.line(to:pt(670,407)); ribbon.line(to:pt(670,313))
            ribbon.line(to:pt(654,328)); ribbon.line(to:pt(638,307)); ribbon.close()
            gradient(ribbon,[0xFF946D,0xFFCA83],90)
            outline(ribbon,0x8D514C,2,0.45)
        }
        NSGraphicsContext.restoreGraphicsState()
        try bitmap.representation(using:.png,properties:[:])!.write(to:directory.appendingPathComponent("icon_\(base)x\(base)"+(factor==2 ? "@2x" : "")+".png"))
    }
}

func chunk(_ name:String,_ bytes:Data) -> Data {
    var result = Data(name.utf8)
    var size = UInt32(bytes.count+8).bigEndian
    withUnsafeBytes(of:&size) { result.append(contentsOf:$0) }
    result.append(bytes)
    return result
}
var contents = Data()
for (base,normal,retina) in [(16,"icp4","ic11"),(32,"icp5","ic12"),(128,"ic07","ic13"),(256,"ic08","ic14"),(512,"ic09","ic10")] {
    for (type,suffix) in [(normal,""),(retina,"@2x")] {
        let path = directory.appendingPathComponent("icon_\(base)x\(base)"+suffix+".png")
        contents.append(chunk(type,try Data(contentsOf:path)))
    }
}
try chunk("icns",contents).write(to:URL(fileURLWithPath:".build/NOESIS.icns"))
