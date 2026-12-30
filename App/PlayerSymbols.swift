import SwiftUI

// The two marks share one 42 x 24 canvas. The open circle leaves room
// for the speech bubble, even when the toolbar scales down.
struct PlayerShareMark: View {
    let scale: CGFloat
    var body: some View {
        Canvas { context, size in
            context.scaleBy(x:size.width/42, y:size.height/24)
            var outline = Path()
            outline.move(to: CGPoint(x:2,y:22))
            outline.addLine(to: CGPoint(x:3.4,y:17))
            outline.addArc(center:CGPoint(x:12,y:12),radius:10,
                           startAngle:.degrees(-210),endAngle:.degrees(118),clockwise:false)
            outline.closeSubpath()
            outline.move(to:CGPoint(x:24.5,y:3.65))
            outline.addArc(center:CGPoint(x:30,y:12),radius:10,
                           startAngle:.degrees(-123.4),endAngle:.degrees(123.4),clockwise:false)
            context.stroke(outline, with:.foreground, style:StrokeStyle(lineWidth:2,lineCap:.round,lineJoin:.round))

            var handset = Path()
            handset.move(to:CGPoint(x:7.2,y:7.6))
            handset.addQuadCurve(to:CGPoint(x:10,y:7.3),control:CGPoint(x:8.7,y:5.6))
            handset.addLine(to:CGPoint(x:11,y:9.6))
            handset.addLine(to:CGPoint(x:9.8,y:11.1))
            handset.addQuadCurve(to:CGPoint(x:13.3,y:14.1),control:CGPoint(x:11,y:13.2))
            handset.addLine(to:CGPoint(x:14.6,y:12.6))
            handset.addLine(to:CGPoint(x:17.4,y:14))
            handset.addCurve(to:CGPoint(x:14.3,y:17.1),control1:CGPoint(x:17.8,y:15.5),control2:CGPoint(x:16.6,y:17.5))
            handset.addCurve(to:CGPoint(x:7.2,y:7.6),control1:CGPoint(x:10.5,y:16.4),control2:CGPoint(x:4.7,y:10.5))
            context.fill(handset,with:.foreground)

            var f = Path()
            f.move(to:CGPoint(x:28.4,y:22))
            for point in [CGPoint(x:28.4,y:14),CGPoint(x:26,y:14),CGPoint(x:26,y:11),CGPoint(x:28.4,y:11),CGPoint(x:28.4,y:9)] { f.addLine(to:point) }
            f.addQuadCurve(to:CGPoint(x:34.3,y:6),control:CGPoint(x:28.4,y:4.9))
            f.addLine(to:CGPoint(x:34.3,y:8.6))
            f.addQuadCurve(to:CGPoint(x:31.7,y:10),control:CGPoint(x:31.7,y:8.3))
            for point in [CGPoint(x:31.7,y:11),CGPoint(x:34.2,y:11),CGPoint(x:33.8,y:14),CGPoint(x:31.7,y:14),CGPoint(x:31.7,y:22)] { f.addLine(to:point) }
            f.closeSubpath()
            context.fill(f,with:.foreground)
        }.frame(width:42*scale,height:24*scale)
    }
}

struct PlayerMentionMark: Shape {
    func path(in rect:CGRect) -> Path {
        var p = Path()
        func move(_ x:CGFloat,_ y:CGFloat) { p.move(to:CGPoint(x:x,y:y)) }
        func line(_ x:CGFloat,_ y:CGFloat) { p.addLine(to:CGPoint(x:x,y:y)) }
        func curve(_ x:CGFloat,_ y:CGFloat,_ a:CGFloat,_ b:CGFloat,_ c:CGFloat,_ d:CGFloat) {
            p.addCurve(to:CGPoint(x:x,y:y),control1:CGPoint(x:a,y:b),control2:CGPoint(x:c,y:d))
        }
        move(17.5,22)
        line(10,22)
        curve(4,16,5.6,22,4,20.5)
        line(4,8)
        curve(10,2,4,3.7,5.7,2)
        line(14,2)
        curve(20,8,18.3,2,20,3.6)
        line(20,14.5)
        curve(15,14.5,20,18,15,18)
        line(15,10)
        curve(9,9.3,15,6.2,9.8,6.2)
        move(15,12)
        curve(8.8,14.5,12.4,11.5,8.8,11.7)
        curve(15,14,8.8,18,14.8,17.6)
        return p.applying(CGAffineTransform(scaleX:rect.width/24,y:rect.height/24))
    }
}

extension Story {
    var playbackAge: String {
        let value = (age ?? "").trimmingCharacters(in:.whitespacesAndNewlines)
        guard !value.isEmpty else { return "agora" }
        let digits = value.prefix { $0.isNumber }
        let unit = String(value.dropFirst(digits.count))
        guard !digits.isEmpty, ["h","min","s","d"].contains(unit) else { return value }
        return String(digits) + " " + unit
    }
}
