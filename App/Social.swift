import SwiftUI

@main struct SocialApp: App {
    var body: some Scene { WindowGroup { Profile() } }
}
func number(_ n:Int) -> String { n.formatted(.number.locale(Locale(identifier:"pt_BR"))) }

enum Screen:Identifiable {
    case settings(Panel),live,story,post(UUID),entry(UUID)
    var id:String {
        switch self {
        case .settings(let section): return section.rawValue
        case .live: return "live"
        case .story: return "story"
        case .post(let id): return "post"+id.uuidString
        case .entry(let id): return "edit"+id.uuidString
        }
    }
}
struct Profile:View {
    @StateObject var store = Store()
    var p:Page { store.page }
    @State var screen:Screen?
    @State var tab = 0
    @State var create = false
    @State var menu = false
    @State var notice = false
    @State var search = false
    @State var query = ""
    let symbols = ["square.grid.3x3.fill","crown","play.rectangle","arrow.2.squarepath","person.crop.square"]
    let titles = ["Publicações","Assinatura","Reels","Republicações","Marcações"]
    func edit(_ panel:Panel) { screen = .settings(panel) }
    func addEntry() {
        let entry = Entry()
        store.page.items.insert(entry,at:0)
        tab = 0
        screen = .entry(entry.id)
    }
    func tabs(_ s:CGFloat) -> some View {
        HStack(spacing:0) {
            ForEach(0..<5,id:\.self) { i in
                Button { tab = i } label: {
                    Image(systemName:symbols[i]).font(.system(size:34*s,weight:.medium))
                        .foregroundStyle(i == tab ? Color.black : Color.gray)
                        .frame(maxWidth:.infinity,minHeight:79*s)
                        .overlay(alignment:.bottom) {
                            if tab == i { Rectangle().frame(width:105*s,height:3*s) }
                        }.contentShape(Rectangle())
                }.accessibilityLabel(titles[i]).accessibilityAddTraits(tab == i ? .isSelected : [])
            }
        }
    }
    @ViewBuilder func feed(_ s:CGFloat) -> some View {
        let items = p.items.filter { $0.inTab(tab) }
        if items.isEmpty {
            ContentUnavailableView {
                Label(titles[tab],systemImage:symbols[tab])
            } description: { Text("Nenhum conteúdo nesta seção.") } actions: { Button("Editar publicações") { edit(.grid) } }
        } else {
            LazyVGrid(columns:Array(repeating:GridItem(.fixed(235*s),spacing:2*s),count:3),spacing:2*s) {
                ForEach(items) { item in
                    Button { screen = .post(item.id) } label: {
                        Cover(item:item,s:s,views:p.formatted(item.views))
                    }.contextMenu {
                        Button("Editar publicação") { screen = .entry(item.id) }
                        Button("Organizar grade") { edit(.grid) }
                    }
                }
            }
        }
    }
    func home(_ s:CGFloat) -> some View {
        ScrollViewReader { proxy in
            ZStack(alignment:.bottom) {
                ScrollView(showsIndicators:false) {
                    VStack(spacing:0) {
                        top(s).id("start")
                        identity(s)
                        details(s)
                        tabs(s).id("tabs")
                        feed(s)
                    }.padding(.bottom,145*s)
                }
                Dock(s:s,page:p) { index in
                    switch index {
                    case 1: tab = 2; proxy.scrollTo("tabs",anchor:.top)
                    case 2: notice = true
                    case 3: search = true
                    default: tab = 0; proxy.scrollTo("start",anchor:.top)
                    }
                }.padding(.bottom,37*s)
            }
        }.buttonStyle(.plain).tint(.black).foregroundStyle(.black)
    }
    var body: some View {
        GeometryReader { geo in home(geo.size.width/709) }
            .ignoresSafeArea(.container,edges:.bottom)
            .background(Color.white.ignoresSafeArea()).preferredColorScheme(.light)
            .confirmationDialog("Criar na simulação",isPresented:$create,titleVisibility:.visible) {
                Button("Nova publicação") { addEntry() }
                Button("Story") { screen = .story }
                Button("Ao vivo") { screen = .live }
                Button("Organizar publicações") { edit(.grid) }
            }
            .confirmationDialog("Simulação local",isPresented:$menu,titleVisibility:.visible) {
                ForEach(Panel.allCases) { section in
                    Button("Editar • "+section.rawValue) { edit(section) }
                }
                Button("Iniciar live simulada") { screen = .live }
            }
            .alert("Mensagens",isPresented:$notice) { Button("OK") {} }
                message: { Text("Nenhuma conversa nesta simulação local.") }
            .alert("Não foi possível salvar as alterações no aparelho",isPresented:$store.failed) { Button("OK") {} }
            .sheet(isPresented:$search) {
                NavigationStack {
                    List {
                        if query.isEmpty || (p.username+" "+p.name).localizedCaseInsensitiveContains(query) {
                            Button { search = false; tab = 0 } label: { Label("@"+p.username,systemImage:"person.circle") }
                        } else { Text("Nenhum perfil encontrado") }
                    }.searchable(text:$query,prompt:"Buscar no aparelho").navigationTitle("Pesquisar")
                        .toolbar { Button("Fechar") { search = false } }
                }
            }
            .fullScreenCover(item:$screen) { page in
                switch page {
                case .settings(let panel): Editor(p:$store.page,panel:panel)
                case .entry(let id): PostEditor(p:$store.page,id:id)
                case .live: Live(start:p.start,peak:p.peak,seconds:p.seconds,comments:p.messages)
                case .story: Viewer(p:$store.page,id:nil)
                case .post(let id): Viewer(p:$store.page,id:id)
                }
            }
    }
}
