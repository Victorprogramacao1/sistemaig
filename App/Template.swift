import SwiftUI
struct Dock: View {
    let s:CGFloat
    let page:Page
    let stream:Bool
    var inbox = false
    let action:(Int)->Void
    private let symbols = ["house","play.rectangle","paperplane","magnifyingglass","person.circle"]
    private let titles = ["Início","Reels","Mensagens","Pesquisar","Perfil"]
    var body: some View {
        HStack(spacing:0) {
            ForEach(0..<5,id:\.self) { i in
                Button { action(i) } label: {
                    ZStack {
                        if i == (inbox ? 2 : (stream ? 0 : 4)) {
                            Capsule().fill(.black.opacity(inbox ? 0.06 : 0.11))
                                .frame(width:136*s,height:82*s)
                        }
                        if i == 4 {
                            Photo(key:page.avatar,person:true).frame(width:44*s,height:44*s).clipShape(Circle())
                        } else if i == 2 {
                            if inbox { ProfileSend().fill().frame(width:44*s,height:44*s) }
                            ProfileSend().stroke(style:StrokeStyle(lineWidth:3.5*s,lineCap:.round,lineJoin:.round))
                                .frame(width:44*s,height:44*s)
                        } else if i == 0 && stream {
                            Image(systemName:"house.fill").font(.system(size:35*s))
                        } else {
                            ProfileGlyph(10+i,s,symbols[i])
                        }
                        if page.dots && i == 2 && page.messageCount > 0 {
                            Text(page.messageCount > 99 ? "99+" : String(page.messageCount))
                                .font(.system(size:19*s,weight:.semibold)).foregroundStyle(.white)
                                .padding(.horizontal,6*s).frame(minWidth:30*s,minHeight:30*s)
                                .background(Color(red:1,green:0,blue:0.18),in:Capsule())
                                .offset(x:17*s,y:13*s)
                        }
                        if page.dots && i == 4 {
                            Circle().fill(Color(red:1,green:0,blue:0.18))
                                .frame(width:10*s,height:10*s).offset(x:18*s,y:15*s)
                        }
                    }.frame(width:120.5*s,height:98*s).contentShape(Rectangle())
                }.accessibilityLabel(Text(titles[i]))
            }
        }.frame(width:637*s,height:98*s).foregroundStyle(Color(red:0.04,green:0.055,blue:0.07))
            .background(.white.opacity(0.46)).background(.ultraThinMaterial)
            .clipShape(Capsule()).overlay(Capsule().strokeBorder(.white.opacity(0.92),lineWidth:2*s))
            .shadow(color:.black.opacity(0.09),radius:7*s,y:2*s)
    }
}
