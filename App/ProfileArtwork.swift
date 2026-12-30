import SwiftUI
import UIKit

// Individual alpha masks from the optional local pack. Each control has its
// own hit area, tint and accessibility label, even on the small display.
enum ProfileArtwork {
    static let pieces = Media.cut("ProfileSheet","webp",[
        CGRect(x:41,y:117,width:44,height:44),
        CGRect(x:624,y:117,width:44,height:44),
        CGRect(x:465,y:130,width:20,height:18),
        CGRect(x:408,y:233,width:25,height:25),
        CGRect(x:39,y:480,width:21,height:22),
        CGRect(x:49,y:725,width:44,height:44),
        CGRect(x:191,y:725,width:44,height:44),
        CGRect(x:332,y:725,width:44,height:44),
        CGRect(x:474,y:725,width:44,height:44),
        CGRect(x:616,y:725,width:44,height:44),
        CGRect(x:91,y:1428,width:44,height:44),
        CGRect(x:211,y:1428,width:44,height:44),
        CGRect(x:332,y:1428,width:44,height:44),
        CGRect(x:453,y:1428,width:44,height:44),
        CGRect(x:534,y:122,width:46,height:34),
        CGRect(x:0,y:1500,width:709,height:36)
    ])
    static let masks:[UIImage?] = pieces.prefix(14).enumerated().map { index,part in
        guard let source = part?.cgImage else { return nil }
        let w = source.width, h = source.height
        guard let ctx = CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:w*4,
                  space:CGColorSpaceCreateDeviceRGB(),
                  bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue),
              let data = ctx.data else { return nil }
        ctx.draw(source,in:CGRect(x:0,y:0,width:w,height:h))
        let rgba = data.assumingMemoryBound(to:UInt8.self)
        let gray = index == 3 || (6...9).contains(index)
        let range = gray ? 147 : 240
        for pos in stride(from:0,to:w*h*4,by:4) {
            // Use red to exclude the red notification dot over the send icon.
            let ink = 255 - Int(rgba[pos])
            let alpha = ink < 16 || (index == 12 && ink < 90) ? 0 : ink*255/range
            rgba[pos] = 0
            rgba[pos+1] = 0
            rgba[pos+2] = 0
            rgba[pos+3] = UInt8(clamping:alpha)
        }
        guard let mask = ctx.makeImage() else { return nil }
        return UIImage(cgImage:mask).withRenderingMode(.alwaysTemplate)
    }
    static func piece(_ index:Int) -> UIImage? {
        pieces.indices.contains(index) ? pieces[index] : nil
    }
}

struct ProfileGlyph:View {
    let index:Int
    let scale:CGFloat
    let fallback:String
    init(_ index:Int,_ scale:CGFloat,_ fallback:String) {
        self.index = index
        self.scale = scale
        self.fallback = fallback
    }
    var body:some View {
        Group {
            if ProfileArtwork.masks.indices.contains(index),let icon = ProfileArtwork.masks[index] {
                Image(uiImage:icon).renderingMode(.template).resizable().interpolation(.high)
                    .frame(width:icon.size.width*scale,height:icon.size.height*scale)
            } else {
                Image(systemName:fallback).font(.system(size:(index == 2 ? 16 : index == 3 || index == 4 ? 20 : 33)*scale,weight:.medium))
            }
        }.accessibilityHidden(true)
    }
}

struct ProfileSend:Shape {
    func path(in rect:CGRect) -> Path {
        var p = Path()
        p.move(to:CGPoint(x:7,y:7))
        p.addLine(to:CGPoint(x:37,y:7))
        p.addQuadCurve(to:CGPoint(x:39,y:12),control:CGPoint(x:42,y:7))
        p.addLine(to:CGPoint(x:22,y:36))
        p.addQuadCurve(to:CGPoint(x:16,y:35),control:CGPoint(x:18,y:41))
        p.addLine(to:CGPoint(x:14,y:23))
        p.addLine(to:CGPoint(x:6,y:13))
        p.addQuadCurve(to:CGPoint(x:7,y:7),control:CGPoint(x:2,y:7))
        p.move(to:CGPoint(x:14,y:23))
        p.addLine(to:CGPoint(x:29,y:15))
        return p.applying(CGAffineTransform(scaleX:rect.width/44,y:rect.height/44))
    }
}

struct ProfileViews:Shape {
    func path(in rect:CGRect) -> Path {
        var p = Path()
        p.move(to:CGPoint(x:1.5,y:10))
        p.addCurve(to:CGPoint(x:18.5,y:10),control1:CGPoint(x:4,y:1.5),control2:CGPoint(x:15,y:1.5))
        p.addLine(to:CGPoint(x:16,y:10))
        p.addCurve(to:CGPoint(x:3.5,y:10),control1:CGPoint(x:13,y:4.4),control2:CGPoint(x:7,y:4.4))
        p.closeSubpath()
        p.move(to:CGPoint(x:8,y:7))
        p.addCurve(to:CGPoint(x:14,y:13),control1:CGPoint(x:11,y:7),control2:CGPoint(x:11,y:11))
        p.addCurve(to:CGPoint(x:8,y:7),control1:CGPoint(x:11,y:20),control2:CGPoint(x:2,y:13))
        return p.applying(CGAffineTransform(scaleX:rect.width/20,y:rect.height/20))
    }
}
