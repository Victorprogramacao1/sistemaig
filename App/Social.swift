import SwiftUI
import PhotosUI
import AVFoundation

@main struct SocialApp: App {
    var body: some Scene { WindowGroup { Profile() } }
}

func number(_ n: Int) -> String {
    n.formatted(.number.locale(Locale(identifier: "pt_BR")))
}
func short(_ n: Int) -> String {
    if n < 10000 { return number(n) }
    let million = n >= 1000000
    let v = Double(n) / (million ? 1000000 : 1000)
    return v.formatted(.number.precision(.fractionLength(0...1)).locale(Locale(identifier:"pt_BR"))) + (million ? " mi" : " mil")
}
enum Screen: Int, Identifiable {
    case settings, live, story, post
    var id: Int { rawValue }
}
struct Profile: View {
    @State var pictures = Pictures()
    @AppStorage(Template.prefix + "handle") var handle = Template.shared.handle
    @AppStorage(Template.prefix + "name") var name = Template.shared.name
    @AppStorage(Template.prefix + "bio") var bio = Template.shared.bio
    @AppStorage(Template.prefix + "posts") var posts = Template.shared.posts
    @AppStorage(Template.prefix + "followers") var followers = Template.shared.followers
    @AppStorage(Template.prefix + "following") var following = Template.shared.following
    @AppStorage(Template.prefix + "views") var views = Template.shared.views
    @AppStorage("storyViews") var storyViews = 3000
    @AppStorage("start") var start = 10
    @AppStorage("peak") var peak = 5000
    @AppStorage("seconds") var seconds = 60
    @AppStorage(Template.prefix + "note") var note = Template.shared.note
    @State var screen: Screen?
    @State var selected = 0
    @State var picker: PhotosPickerItem?
    @State var photo: UIImage?
    @State var error = false
    let file = URL.documentsDirectory.appending(path:"story.jpg")
    let preset = Template.shared
    @State var tab = 0
    @State var create = false
    @State var menu = false
    @State var notice = false
    @State var search = false
    @State var query = ""
    let symbols = ["square.grid.3x3.fill","crown","play.rectangle","arrow.2.squarepath","person.crop.square"]
    let titles = ["Publicações","Assinatura","Reels","Republicações","Marcações"]
    func tabs(_ s:CGFloat) -> some View {
        HStack(spacing:0) {
            ForEach(0..<5,id:\.self) { i in
                Button { tab = i } label: {
                    let x = i*142
                    Region(x,705,i == 4 ? 141 : 142,79,titles[i],original:tab == 0) {
                        Image(systemName:symbols[i]).font(.system(size:34*s,weight:.medium))
                            .foregroundStyle(i == tab ? Color.black : Color.gray)
                            .frame(width:105*s,height:77*s)
                            .overlay(alignment:.bottom) {
                                if tab == i { Rectangle().frame(height:3*s) }
                            }
                    }
                }.accessibilityAddTraits(tab == i ? .isSelected : [])
            }
        }
    }
    func feed(_ s:CGFloat) -> some View {
        VStack(spacing:0) {
            if tab == 0 || tab == 2 {
                ForEach(0..<2,id:\.self) { row in
                    HStack(spacing:2*s) {
                        ForEach(0..<3,id:\.self) { col in
                            tile(row*3+col,s,row == 0 ? 314 : 313)
                        }
                    }
                    if row == 0 { Color.white.frame(height:2*s) }
                }
                if let strip = Template.strip {
                    VStack(spacing:0) {
                        HStack(spacing:0) {
                            Color.white.frame(width:474*s)
                            Color.black.frame(width:235*s)
                        }.frame(height:85*s)
                        Image(uiImage:strip).resizable().frame(width:709*s,height:36*s)
                    }.padding(.top,2*s).clipped().accessibilityHidden(true)
                }
            } else {
                ContentUnavailableView(titles[tab],systemImage:symbols[tab],
                                       description:Text("Nenhum conteúdo nesta simulação."))
                    .frame(height:400*s)
            }
        }
    }
    func tile(_ i:Int,_ s:CGFloat,_ h:CGFloat) -> some View {
        Button {
            selected = i
            screen = pictures.images[i+1] == nil ? .settings : .post
        } label: {
            panelColor.frame(width:235*s,height:h*s)
                .overlay {
                    if let pic = pictures.images[i+1] {
                        Image(uiImage:pic).resizable().scaledToFill()
                    } else { Image(systemName:"photo.badge.plus").foregroundStyle(.secondary) }
                }.clipped().contentShape(Rectangle())
        }.accessibilityLabel("Publicação \(i+1)")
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
                Dock(s:s,pictures:pictures) { index in
                    switch index {
                    case 1: tab = 2; proxy.scrollTo("tabs",anchor:.top)
                    case 2: notice = true
                    case 3: search = true
                    default: tab = 0; proxy.scrollTo("start",anchor:.top)
                    }
                }.padding(.bottom,37*s)
            }
        }
        .environment(\.profileScale,s)
        .buttonStyle(.plain).tint(.black).foregroundStyle(.black)
    }
    var body: some View {
        GeometryReader { geo in
            home(geo.size.width / 709)
        }
        .ignoresSafeArea(.container,edges:.bottom)
        .background(Color.white.ignoresSafeArea())
        .preferredColorScheme(.light)
        .confirmationDialog("Criar na simulação",isPresented:$create,titleVisibility:.visible) {
            Button("Story") { screen = .story }
            Button("Ao vivo") { screen = .live }
            Button("Editar publicações") { screen = .settings }
        }
        .confirmationDialog("Simulação local",isPresented:$menu,titleVisibility:.visible) {
            Button("Editar perfil e métricas") { screen = .settings }
            Button("Abrir Story") { screen = .story }
            Button("Iniciar live simulada") { screen = .live }
        }
        .alert("Mensagens",isPresented:$notice) { Button("OK") {} }
            message: { Text("Nenhuma conversa nesta simulação local.") }
        .sheet(isPresented:$search) {
            NavigationStack {
                List {
                    if query.isEmpty || (handle+" "+name).localizedCaseInsensitiveContains(query) {
                        Button { search = false; tab = 0 } label: {
                            Label("@"+handle,systemImage:"person.circle")
                        }
                    } else { Text("Nenhum perfil encontrado") }
                }.searchable(text:$query,prompt:"Buscar no aparelho").navigationTitle("Pesquisar")
                    .toolbar { Button("Fechar") { search = false } }
            }
        }
        .onAppear { photo = UIImage(contentsOfFile:file.path) }
        .fullScreenCover(item:$screen) { page in
            switch page {
            case .settings: settings
            case .live: Live(start:start,peak:max(start,peak),seconds:max(1,seconds))
            case .story, .post:
                ZStack {
                    Color.black.ignoresSafeArea()
                    if page == .post {
                        pictures.image(selected+1).resizable().scaledToFit()
                    } else if let photo {
                        Image(uiImage:photo).resizable().scaledToFit()
                    } else { Text("Escolha uma foto para seu Story") }
                    VStack {
                        HStack {
                            Text("SIMULAÇÃO • @"+handle).font(.caption.bold())
                            Spacer()
                            Button("Fechar") { screen = nil }
                        }.padding().background(.black.opacity(0.65))
                        Spacer()
                        if page == .story {
                            HStack {
                                Label(number(storyViews),systemImage:"eye")
                                Spacer()
                                PhotosPicker(selection:$picker,matching:.images) { Text("Escolher foto") }
                            }.padding().background(.black.opacity(0.65))
                        }
                    }
                }.foregroundStyle(.white).tint(.white)
                .onChange(of:picker) { _, item in
                    Task {
                        do {
                            guard let data = try await item?.loadTransferable(type:Data.self),
                                  let img = UIImage(data:data), let jpeg = img.jpegData(compressionQuality:0.9) else { error = true; return }
                            try jpeg.write(to:file,options:.atomic)
                            photo = img
                        } catch { self.error = true }
                    }
                }.alert("Não foi possível salvar a foto",isPresented:$error) { Button("OK") {} }
            }
        }
    }
    func field(_ title:String,_ value:Binding<Int>) -> some View {
        HStack {
            Text(title)
            Spacer()
            TextField(title,text:Binding(get:{String(value.wrappedValue)},set:{ input in
                value.wrappedValue = Int(input.filter(\.isNumber).prefix(9)) ?? 0
            })).keyboardType(.numberPad).multilineTextAlignment(.trailing).frame(width:120)
        }
    }
    var settings: some View {
        NavigationStack {
            Form {
                Section("Perfil") {
                    TextField("Usuário",text:$handle).textInputAutocapitalization(.never)
                    TextField("Nome",text:$name)
                    TextField("Bio",text:$bio,axis:.vertical)
                    TextField("Nota",text:$note)
                    field("Posts",$posts)
                    field("Seguidores",$followers)
                    field("Seguindo",$following)
                    field("Visualizações em 30 dias",$views)
                    field("Visualizações do Story",$storyViews)
                }
                Section("Fotos no aparelho") {
                    ForEach(0..<7) { slot in
                        PickPicture(pictures: $pictures, slot: slot)
                    }
                }
                Section("Live simulada") {
                    field("Público inicial",$start)
                    field("Pico",$peak)
                    field("Segundos até o pico",$seconds)
                    if peak < start || seconds == 0 { Text("O pico deve ser igual ou superior ao início. Use pelo menos 1 segundo.").foregroundStyle(.red) }
                }
            }.scrollDismissesKeyboard(.interactively).navigationTitle("Simulação")
            .toolbar { Button("Concluir") { screen = nil }.disabled(peak < start || seconds == 0) }
        }
    }
}
