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
    @AppStorage("handle") var handle = "diario.demo"
    @AppStorage("name") var name = "Diário de Viagem"
    @AppStorage("bio") var bio = "Fotos e histórias pelo caminho 🌎"
    @AppStorage("posts") var posts = 6
    @AppStorage("followers") var followers = 25000
    @AppStorage("following") var following = 120
    @AppStorage("views") var views = 100000
    @AppStorage("storyViews") var storyViews = 3000
    @AppStorage("start") var start = 10
    @AppStorage("peak") var peak = 5000
    @AppStorage("seconds") var seconds = 60
    @State var screen: Screen?
    @State var selected = 0
    @State var picker: PhotosPickerItem?
    @State var photo: UIImage?
    @State var error = false
    let file = URL.documentsDirectory.appending(path:"story.jpg")
    func stat(_ n:Int,_ label:String) -> some View {
        VStack(alignment:.leading, spacing:1) {
            Text(short(n)).font(.headline)
            Text(label).font(.subheadline)
        }.lineLimit(1).minimumScaleFactor(0.6)
    }
    var body: some View {
        ScrollView {
            VStack(alignment:.leading,spacing:13) {
                HStack {
                    Button { screen = .story } label: { Image(systemName:"plus").font(.title2) }
                    Spacer()
                    Text(handle).bold().lineLimit(1)
                    Image(systemName:"chevron.down").font(.caption)
                    Circle().fill(.red).frame(width:7,height:7)
                    Spacer()
                    Button { screen = .settings } label: { Image(systemName:"line.3.horizontal").font(.title2) }
                }
                HStack(spacing:16) {
                    Button { screen = .story } label: {
                        pictures.image(0).resizable().scaledToFill().frame(width:80,height:80).clipShape(Circle())
                            .padding(4).overlay(Circle().stroke(photo == nil ? Color.gray.opacity(0.3) : .pink,lineWidth:3))
                    }
                    VStack(alignment:.leading,spacing:8) {
                        Text(name).font(.subheadline.bold())
                        HStack {
                            stat(posts,"posts")
                            Spacer()
                            stat(followers,"seguidores")
                            Spacer()
                            stat(following,"seguindo")
                        }
                    }
                }
                Text(bio).font(.subheadline)
                Text("@"+handle).font(.caption.bold()).padding(7).overlay(Capsule().stroke(.gray.opacity(0.3)))
                VStack(alignment:.leading,spacing:2) {
                    Text("Seu painel").bold()
                    Text("\(short(views)) visualizações nos últimos 30 dias.").foregroundStyle(.secondary)
                }.font(.subheadline).padding(12).frame(maxWidth:.infinity,alignment:.leading).background(.gray.opacity(0.12),in:RoundedRectangle(cornerRadius:12))
                HStack {
                    Button("Editar") { screen = .settings }.frame(maxWidth:.infinity)
                    Button("Story") { screen = .story }.frame(maxWidth:.infinity)
                    Button("Ao vivo") { screen = .live }.frame(maxWidth:.infinity).foregroundStyle(.pink)
                }.font(.subheadline.bold()).buttonStyle(.bordered)
            }.padding()
            Label("Publicações",systemImage:"square.grid.3x3.fill").font(.footnote.bold())
            LazyVGrid(columns:Array(repeating:GridItem(.flexible(),spacing:1),count:3),spacing:1) {
                ForEach(0..<6) { i in
                    Button { selected = i; screen = pictures.images[i+1] == nil ? .settings : .post } label: {
                        Rectangle().fill(.gray.opacity(0.12)).aspectRatio(0.75,contentMode:.fit)
                            .overlay {
                                if let pic = pictures.images[i+1] {
                                    Image(uiImage:pic).resizable().scaledToFill()
                                } else { Image(systemName:"photo.badge.plus").foregroundStyle(.secondary) }
                            }.clipped()
                    }
                }
            }
        }.tint(.primary)
        .safeAreaInset(edge:.bottom) {
            Text("SIMULAÇÃO LOCAL").font(.caption2.bold()).tracking(2).padding(10).frame(maxWidth:.infinity).background(.regularMaterial)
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
