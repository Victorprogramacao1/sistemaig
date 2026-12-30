import SwiftUI
import UIKit

// The optional private pack supplies individual glyph outlines. No labels, counts,
// backgrounds or hit targets come from the reference sheet.
enum ActivityAssets {
    static let sheet = Media.cut("ActivityStyle","png",[
        CGRect(x:168,y:759,width:72,height:72),
        CGRect(x:48,y:759,width:72,height:72),
        CGRect(x:1173,y:438,width:72,height:72),
        CGRect(x:1182,y:213,width:72,height:72),
        CGRect(x:1170,y:759,width:72,height:72),
        CGRect(x:1050,y:759,width:72,height:72),
        CGRect(x:36,y:213,width:72,height:72),
        CGRect(x:386,y:921,width:48,height:48),
        CGRect(x:537,y:282,width:216,height:337),
        CGRect(x:765,y:325,width:168,height:251),
        CGRect(x:945,y:325,width:168,height:251)
    ])
    static let controls = Media.cut("ReactionsSheet","webp",[
        CGRect(x:46,y:516,width:40,height:40),
        CGRect(x:643,y:945,width:40,height:40)
    ])
    static let masks:[UIImage?] = (Array(sheet.prefix(8)) + controls).enumerated().map { index,photo in
        guard let source = photo?.cgImage else { return nil }
        let w = source.width, h = source.height
        guard let context = CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:w*4,
            space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue),
              let data = context.data else { return nil }
        context.draw(source,in:CGRect(x:0,y:0,width:w,height:h))
        let pixels = data.assumingMemoryBound(to:UInt8.self)
        let background = index == 2 ? 0 : Int(pixels[0])
        let foreground = index == 2 ? 255 : (index == 1 ? 65 : 12)
        for i in stride(from:0,to:w*h*4,by:4) {
            let alpha = ((Int(pixels[i])-background)*255)/(foreground-background)
            pixels[i] = 0
            pixels[i+1] = 0
            pixels[i+2] = 0
            pixels[i+3] = UInt8(clamping:index >= 8 && alpha < 12 ? 0 : alpha)
        }
        guard let image = context.makeImage() else { return nil }
        return UIImage(cgImage:image,scale:3,orientation:.up).withRenderingMode(.alwaysTemplate)
    }
    static func glyph(_ index:Int) -> UIImage? {
        masks.indices.contains(index) ? masks[index] : nil
    }
    static let portraits = Media.cut("PeopleSheet","webp",[717,816,914,1013,1112,1211,1310,1409,1508].map {
        CGRect(x:27,y:$0-36,width:72,height:$0 == 1508 ? 64 : 72)
    }) + Media.cut("ReactionsSheet","webp",[
        CGRect(x:27,y:930,width:72,height:72),CGRect(x:27,y:1029,width:72,height:72)
    ])
    static let covers:[UIImage?] = sheet.dropFirst(8).enumerated().map { index,photo in
        guard let photo,let source = photo.cgImage else { return nil }
        let width = CGFloat(source.width), height = width*16/9
        let size = CGSize(width:width,height:height)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size:size,format:format).image { renderer in
            UIColor.white.setFill()
            renderer.fill(CGRect(origin:.zero,size:size))
            let h = CGFloat(source.height)
            if let bottom = source.cropping(to:CGRect(x:0,y:h-1,width:width,height:1)) {
                UIImage(cgImage:bottom).draw(in:CGRect(x:0,y:h,width:width,height:index == 0 ? 19 : height-h))
            }
            photo.draw(in:CGRect(x:0,y:0,width:width,height:h))
        }
    }
}

struct ActivityGlyph:View {
    let index:Int
    let size:CGFloat
    var body:some View {
        if let image = ActivityAssets.glyph(index) {
            Image(uiImage:image).renderingMode(.template).resizable().interpolation(.high)
                .frame(width:size,height:size).accessibilityHidden(true)
        }
    }
}
