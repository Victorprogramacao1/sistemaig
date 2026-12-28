import SwiftUI
import ImageIO

// Optional local profile pack. Public builds ship only the demo.
struct Template: Decodable {
    let handle, name, bio, note: String
    let posts, followers, following, views: Int
    static let shared: Template = {
        if let url = Bundle.main.url(forResource:"ProfilePack",withExtension:"json"),
           let data = try? Data(contentsOf:url),
           let value = try? JSONDecoder().decode(Template.self,from:data) { return value }
        return Template(handle:"diario.demo", name:"Diário de Viagem", bio:"Fotos e histórias pelo caminho 🌎",
                        note:"Próxima viagem...", posts:6, followers:25000, following:120, views:100000)
    }()
    static let sheet: CGImage? = {
        guard let url = Bundle.main.url(forResource:"ProfileSheet",withExtension:"webp"),
              let src = CGImageSourceCreateWithURL(url as CFURL,nil),
              let image = CGImageSourceCreateImageAtIndex(src,0,nil),
              image.width == 709, image.height == 1536 else { return nil }
        return image
    }()
    static let prefix = sheet == nil ? "" : "pack2."
    static func crop(_ x:Int,_ y:Int,_ w:Int,_ h:Int) -> UIImage? {
        guard let cg = sheet?.cropping(to:CGRect(x:x,y:y,width:w,height:h)) else { return nil }
        return UIImage(cgImage:cg)
    }
    static let artwork: [UIImage?] = [
        crop(573,1427,44,44), crop(0,784,235,314), crop(237,784,235,314),
        crop(474,784,235,314), crop(0,1100,235,313), crop(237,1100,235,313),
        crop(474,1100,235,313)
    ]
    static let strip = crop(0,1500,709,36)
}

// Every element has its own hit target. When edited, text replaces the original artwork.
struct Region<Content: View>: View {
    let x,y,w,h: Int
    let useArt: Bool
    let label: String
    let fallback: Content
    @Environment(\.profileScale) private var s
    init(_ x:Int,_ y:Int,_ w:Int,_ h:Int,_ label:String, original:Bool = true,
         @ViewBuilder fallback:()->Content) {
        self.x=x; self.y=y; self.w=w; self.h=h; self.label=label
        self.useArt=original; self.fallback=fallback()
    }
    var body: some View {
        Group {
            if useArt, let image = Template.crop(x,y,w,h) {
                Image(uiImage:image).resizable()
            } else { fallback }
        }
        .frame(width:CGFloat(w)*s,height:CGFloat(h)*s)
        .contentShape(Rectangle())
        .accessibilityElement(children:.ignore).accessibilityLabel(Text(label))
    }
}
private struct ProfileScaleKey: EnvironmentKey { static let defaultValue: CGFloat = 1 }
extension EnvironmentValues {
    var profileScale: CGFloat {
        get { self[ProfileScaleKey.self] }
        set { self[ProfileScaleKey.self] = newValue }
    }
}

struct Dock: View {
    let s:CGFloat
    let pictures:Pictures
    let action:(Int)->Void
    private let symbols = ["house","play.rectangle","paperplane","magnifyingglass","person.circle"]
    private let titles = ["Início","Reels","Mensagens","Pesquisar","Perfil"]
    var body: some View {
        HStack(spacing:0) {
            ForEach(0..<5,id:\.self) { i in
                Button { action(i) } label: {
                    ZStack {
                        if i == 4 {
                            Capsule().fill(.black.opacity(0.09)).padding(6*s)
                            pictures.image(0).resizable().scaledToFill().frame(width:44*s,height:44*s).clipShape(Circle())
                        } else {
                            Image(systemName:symbols[i]).font(.system(size:36*s,weight:.medium))
                        }
                        if i == 2 || i == 4 {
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
