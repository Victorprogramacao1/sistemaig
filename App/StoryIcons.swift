import SwiftUI

// All coordinates use a 24-point square. Keep the same proportions at both sizes.
enum StorySymbol:Int,Shape {
    case audience, chart, camera, close, trash, highlight, trend, plane
    func path(in rect:CGRect) -> Path {
        var p = Path()
        func move(_ x:CGFloat,_ y:CGFloat) { p.move(to:CGPoint(x:x,y:y)) }
        func line(_ x:CGFloat,_ y:CGFloat) { p.addLine(to:CGPoint(x:x,y:y)) }
        func curve(_ x:CGFloat,_ y:CGFloat,_ a:CGFloat,_ b:CGFloat,_ c:CGFloat,_ d:CGFloat) {
            p.addCurve(to:CGPoint(x:x,y:y),control1:CGPoint(x:a,y:b),control2:CGPoint(x:c,y:d))
        }
        switch self {
        case .audience:
            p.addEllipse(in:CGRect(x:4.6,y:4,width:8,height:8))
            move(2,19.7)
            curve(16.5,19.7,5,13.8,13.5,13.8)
            curve(16.2,21.1,17,20.4,16.8,21)
            curve(2.3,21.1,12.2,22.3,6.2,22.3)
            curve(2,19.7,1.6,21,1.5,20.5)
            move(14.8,2)
            curve(17.9,7.7,17.6,2.4,19.1,5)
            move(16.4,12.3)
            curve(22,15.9,18.5,12.7,20.7,13.8)
        case .chart:
            move(2,22); line(2,13); line(8.5,13); line(8.5,2); line(15.5,2)
            line(15.5,8); line(22,8); line(22,22); p.closeSubpath()
            move(8.5,13); line(8.5,22); move(15.5,8); line(15.5,22)
        case .camera:
            move(12,22)
            curve(2,13,4.2,22,2,21.6)
            curve(7.7,4.2,2,7.3,2.8,4.6)
            curve(12,2,9.4,4.1,8.2,2)
            curve(16.3,4.2,15.8,2,14.6,4.1)
            curve(22,13,21.2,4.6,22,7.3)
            curve(12,22,22,21.6,19.8,22)
            p.addEllipse(in:CGRect(x:7.8,y:8.5,width:8.4,height:8.4))
        case .close:
            move(3,3); line(21,21); move(21,3); line(3,21)
        case .trash:
            move(2.8,5); line(21.2,5)
            move(9,5); line(9,3); curve(10,2,9,2.4,9.4,2); line(14,2)
            curve(15,3,14.6,2,15,2.4); line(15,5)
            move(4.5,5); line(6.4,20.5); curve(8,22,6.5,21.5,7,22)
            line(16,22); curve(17.6,20.5,17,22,17.5,21.5); line(19.5,5)
        case .highlight:
            move(6.8,2); line(17.2,2); curve(18.4,2.7,17.9,2,18.1,2.1)
            line(22.6,8.7); curve(22.6,10.5,23.1,9.4,23.1,9.8)
            line(13,21.5); curve(11,21.5,12.5,22.2,11.5,22.2)
            line(1.4,10.5); curve(1.4,8.7,0.9,9.8,0.9,9.4)
            line(5.6,2.7); curve(6.8,2,5.9,2.1,6.1,2)
        case .trend:
            move(2,18); line(8,12); line(12,16); line(22,6)
            move(15.7,6); line(22,6); line(22,12.3)
        case .plane:
            move(3.8,3)
            line(20,3); curve(21.6,6,21.9,3,22.6,4.6)
            line(12.1,21); curve(8.6,20.4,11.1,22.6,9.2,22.3)
            line(6.8,13); curve(6.2,11.7,6.7,12.5,6.6,12.1)
            line(2.1,6.2); curve(3.8,3,1,4.7,1.9,3)
            move(6.8,12.5); line(15.3,7.9)
        }
        return p.applying(CGAffineTransform(scaleX:rect.width/24,y:rect.height/24))
    }
    @ViewBuilder func icon(_ size:CGFloat,stroke:CGFloat = 2) -> some View {
        if rawValue <= 5 && stroke >= 1.5 && ActivityAssets.glyph(rawValue) != nil {
            ActivityGlyph(index:rawValue,size:size)
        } else {
            self.stroke(style:StrokeStyle(lineWidth:size*stroke/24,lineCap:.round,lineJoin:.round))
            .frame(width:size,height:size)
        }
    }
}

struct StoryGear:View {
    let s:CGFloat
    var body:some View {
        if ActivityAssets.glyph(6) != nil {
            ActivityGlyph(index:6,size:24*s)
        } else {
            ZStack {
            Circle().strokeBorder(lineWidth:2.5*s).frame(width:20*s,height:20*s)
            ForEach(0..<4,id:\.self) { i in
                VStack(spacing:14*s) {
                    RoundedRectangle(cornerRadius:1.4*s).frame(width:4.3*s,height:4*s)
                    RoundedRectangle(cornerRadius:1.4*s).frame(width:4.3*s,height:4*s)
                }.rotationEffect(.degrees(Double(i)*45))
            }
            }.frame(width:24*s,height:24*s)
        }
    }
}

struct StoryDots:View {
    let s:CGFloat
    var body:some View {
        HStack(spacing:3*s) {
            ForEach(0..<3,id:\.self) { _ in Circle().frame(width:3*s,height:3*s) }
        }
    }
}

// A single continuous edge below the carousel with a rounded notch at its center.
struct StoryEdge:Shape {
    func path(in rect:CGRect) -> Path {
        let x = rect.midX, y = rect.maxY, s = rect.height/12
        var p = Path()
        p.move(to:CGPoint(x:0,y:y))
        p.addLine(to:CGPoint(x:x-15*s,y:y))
        p.addCurve(to:CGPoint(x:x-10*s,y:y-2*s),control1:CGPoint(x:x-12*s,y:y),control2:CGPoint(x:x-11*s,y:y-s))
        p.addLine(to:CGPoint(x:x-2.5*s,y:y-9*s))
        p.addQuadCurve(to:CGPoint(x:x+2.5*s,y:y-9*s),control:CGPoint(x:x,y:y-11.5*s))
        p.addLine(to:CGPoint(x:x+10*s,y:y-2*s))
        p.addCurve(to:CGPoint(x:x+15*s,y:y),control1:CGPoint(x:x+11*s,y:y-s),control2:CGPoint(x:x+12*s,y:y))
        p.addLine(to:CGPoint(x:rect.maxX,y:y))
        return p
    }
}
