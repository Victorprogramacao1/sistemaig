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
    @State var inbox = false
    @State var search = false
    @State var timeline = false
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
                    ProfileGlyph(5+i,s,symbols[i]).offset(y:3*s)
                        .foregroundStyle(i == tab ? profileInk : profileGray)
                        .frame(maxWidth:.infinity,minHeight:79*s)
                        .overlay(alignment:.bottom) {
                            if tab == i { Rectangle().frame(width:105*s,height:3*s) }
                        }.contentShape(Rectangle())
                }.accessibilityLabel(titles[i]).accessibilityAddTraits(tab == i ? .isSelected : [])
            }
        }.overlay(alignment:.bottom) { Divider().opacity(0.3) }.padding(.bottom,s)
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
                if inbox { InboxView(page:$store.page,s:s).ignoresSafeArea(.container,edges:.top) } else {
                ScrollView(showsIndicators:false) {
                    if timeline { stream(s) } else {
                    VStack(spacing:0) {
                        top(s).id("start")
                        identity(s)
                        details(s)
                        tabs(s).id("tabs")
                        feed(s)
                        if tab == 0,p.items.count == 6,p.items.last?.image == "sample:6",
                           let fragment = ProfileArtwork.piece(15) {
                            // Only the visible edge of the next row is available in the local pack.
                            Image(uiImage:fragment).resizable().frame(width:709*s,height:36*s)
                                .background(alignment:.bottom) {
                                    Image(uiImage:fragment).resizable().frame(width:709*s,height:121*s)
                                        .blur(radius:6*s).clipped()
                                }.padding(.top,87*s).accessibilityHidden(true).allowsHitTesting(false)
                        }
                    }.padding(.bottom,145*s)
                    }
                }.id(timeline)
                }
                Dock(s:(inbox || timeline) ? 0.84*s : s,page:p,stream:timeline && !inbox,inbox:inbox) { index in
                    switch index {
                    case 0:
                        if timeline && !inbox { withAnimation { proxy.scrollTo("home-top",anchor:.top) } }
                        inbox = false; timeline = true
                    case 1: inbox = false; timeline = false; tab = 2; DispatchQueue.main.async { proxy.scrollTo("tabs",anchor:.top) }
                    case 2: inbox = true
                    case 3: search = true
                    default: inbox = false; timeline = false; tab = 0; DispatchQueue.main.async { proxy.scrollTo("start",anchor:.top) }
                    }
                }.padding(.bottom,((inbox || timeline) ? 45 : 37)*s)
            }
        }.buttonStyle(.plain).tint(.black).foregroundStyle(.black)
    }
    var body: some View {
        GeometryReader { geo in home(geo.size.width/709) }
            .ignoresSafeArea(.container,edges:.bottom)
            .background(Color.white.ignoresSafeArea()).preferredColorScheme(.light)
            .confirmationDialog("Criar na simulação",isPresented:$create,titleVisibility:.visible) {
                Button("Nova publicação") { addEntry() }
                Button("Story") { edit(.story) }
                Button("Ao vivo") { screen = .live }
                Button("Organizar publicações") { edit(.grid) }
            }
            .confirmationDialog("Simulação local",isPresented:$menu,titleVisibility:.visible) {
                ForEach(Panel.allCases) { section in
                    Button("Editar • "+section.rawValue) { edit(section) }
                }
                Button("Iniciar Live") { screen = .live }
            }
            .alert("Não foi possível salvar as alterações no aparelho",isPresented:$store.failed) { Button("OK") {} }
            .sheet(isPresented:$search) {
                NavigationStack {
                    List {
                        if query.isEmpty || (p.username+" "+p.name).localizedCaseInsensitiveContains(query) {
                            Button { search = false; inbox = false; timeline = false; tab = 0 } label: { Label("@"+p.username,systemImage:"person.circle") }
                        } else { Text("Nenhum perfil encontrado") }
                    }.searchable(text:$query,prompt:"Buscar no aparelho").navigationTitle("Pesquisar")
                        .toolbar { Button("Fechar") { search = false } }
                }
            }
            .fullScreenCover(item:$screen) { page in
                switch page {
                case .settings(let panel): Editor(p:$store.page,panel:panel)
                case .entry(let id): PostEditor(p:$store.page,id:id)
                case .live: Live(page:$store.page)
                case .story: StoryHub(p:$store.page.storyPage)
                case .post(let id): Viewer(p:$store.page,id:id)
                }
            }
    }
}

extension Profile {
    func stream(_ s:CGFloat) -> some View {
        LazyVStack(spacing:0) {
            HStack {
                Button { create = true } label: { Image(systemName:"plus") }
                Spacer()
                if let title = Media.load("feed:title") {
                    Image(uiImage:title).resizable().frame(width:201*s,height:49*s).accessibilityLabel("Início")
                } else { Text("Social Sim").font(.system(size:37*s,weight:.bold,design:.serif)).italic() }
                Spacer()
                Button { screen = .story } label: { Image(systemName:"heart") }
            }.padding(.horizontal,44*s).frame(height:82*s).font(.system(size:35*s)).id("home-top")
            ScrollView(.horizontal,showsIndicators:false) {
                HStack(spacing:0) {
                    bubble("Seu story",p.avatar,true,s) { screen = .story }
                    ForEach(p.scrollingFeed.people) { guest in
                        bubble(guest.name,guest.avatar,false,s) { screen = .story }
                    }
                    if let first = p.activeStories.first {
                        ForEach(0..<min(first.reach,10),id:\.self) { i in
                            let guest = first.person(i)
                            bubble(guest.handle,guest.avatar,false,s) { screen = .story }
                        }
                    }
                }
            }.frame(height:209*s)
            HomePosts(page:$store.page,s:s)
            ForEach(p.items) { post in
                HStack {
                    Button { timeline = false } label: {
                        Photo(key:p.avatar,person:true).frame(width:54*s,height:54*s).clipShape(Circle())
                        Text(p.username).font(.system(size:24*s,weight:.semibold))
                    }
                    Spacer()
                    Button { screen = .entry(post.id) } label: { Image(systemName:"ellipsis") }
                }.padding(18*s)
                Button { screen = .post(post.id) } label: {
                    Cover(item:post,s:s*3,views:p.formatted(post.views))
                }.clipped()
                if !post.caption.isEmpty { Text(post.caption).frame(maxWidth:.infinity,alignment:.leading).padding() }
            }
        }.padding(.bottom,148*s)
    }
    func bubble(_ name:String,_ key:String,_ own:Bool,_ s:CGFloat,_ action:@escaping ()->Void) -> some View {
        Button(action:action) {
            VStack(spacing:7*s) {
                Photo(key:key,person:true).frame(width:131*s,height:131*s).clipShape(Circle())
                    .frame(width:153*s,height:153*s)
                    .overlay { if !own { FeedRing(weight:6*s) } }
                    .overlay(alignment:.bottomTrailing) {
                        if own {
                            Image(systemName:"plus.circle.fill").font(.system(size:41*s))
                                .foregroundStyle(.white,Color(white:0.13))
                                .background(Circle().fill(.white).padding(-3*s))
                                .padding(10*s)
                        }
                    }
                Text(name).font(.system(size:20*s)).lineLimit(1).minimumScaleFactor(0.85)
            }.frame(width:172.5*s)
        }
    }
}
