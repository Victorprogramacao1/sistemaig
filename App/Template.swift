import SwiftUI
struct Dock: View {
    let s:CGFloat
    let page:Page
    let stream:Bool
    let action:(Int)->Void
    private let symbols = ["house","play.rectangle","paperplane","magnifyingglass","person.circle"]
    private let titles = ["Início","Reels","Mensagens","Pesquisar","Perfil"]
    var body: some View {
        HStack(spacing:0) {
            ForEach(0..<5,id:\.self) { i in
                Button { action(i) } label: {
                    ZStack {
                        if i == (stream ? 0 : 4) {
                            Capsule().fill(.black.opacity(0.09)).padding(6*s)
                        }
                        if i == 4 {
                            Photo(key:page.avatar,person:true).frame(width:44*s,height:44*s).clipShape(Circle())
                        } else {
                            Image(systemName:i == 0 && stream ? "house.fill" : symbols[i]).font(.system(size:36*s,weight:.medium))
                        }
                        if page.dots && (i == 2 || i == 4) {
                            Circle().fill(.red).frame(width:10*s,height:10*s).offset(x:20*s,y:14*s)
                        }
                    }.frame(maxWidth:.infinity,maxHeight:.infinity).contentShape(Rectangle())
                }.accessibilityLabel(Text(titles[i]))
            }
        }
        .padding(.horizontal,15*s).frame(width:637*s,height:98*s)
        .background(.white.opacity(0.64))
        .background(.ultraThinMaterial).clipShape(Capsule())
        .overlay(Capsule().stroke(.white.opacity(0.9),lineWidth:2*s))
        .shadow(color:.black.opacity(0.14),radius:9*s,y:3*s)
    }
}
