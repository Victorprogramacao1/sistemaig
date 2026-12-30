import SwiftUI

struct StoryRail:View {
    @Binding var page:Page
    let s:CGFloat
    let openOwn:()->Void
    @State private var editing:FeedPerson?
    @State private var preview:FeedPerson?
    @State private var manage = false
    @State private var fallback:[FeedPerson] = []

    private var people:[FeedPerson] {
        if let feed = page.homeFeed,feed.peopleRevision != nil || !feed.people.isEmpty {
            return feed.visiblePeople
        }
        return fallback
    }
    private func prepareEditor() {
        if page.homeFeed?.peopleRevision == nil && page.scrollingFeed.people.isEmpty {
            page.scrollingFeed.people = fallback
        }
    }
    var body:some View {
        ScrollView(.horizontal,showsIndicators:false) {
            LazyHStack(spacing:0) {
                Button(action:openOwn) {
                    badge("Seu story",page.avatar,own:true)
                }.contextMenu {
                    Button("Organizar perfis",systemImage:"list.bullet") { prepareEditor(); manage = true }
                    Button("Adicionar perfil",systemImage:"person.badge.plus") { prepareEditor(); editing = FeedPerson() }
                }
                ForEach(people) { person in
                    Button { preview = person } label: { badge(person.name,person.avatar,own:false) }
                        .contextMenu {
                            Button("Editar perfil e Story",systemImage:"pencil") { prepareEditor(); editing = person }
                            Button("Organizar perfis",systemImage:"list.bullet") { prepareEditor(); manage = true }
                            Button("Ocultar",systemImage:"eye.slash") {
                                prepareEditor()
                                var hidden = person
                                hidden.hidden = true
                                page.scrollingFeed.updatePerson(hidden)
                            }
                        }
                }
            }.padding(.trailing,9*s)
        }
        .frame(height:209*s)
        .onAppear { if fallback.isEmpty { fallback = page.storyRail } }
        .sheet(item:$editing) { value in
            RailEditor(value:value) { page.scrollingFeed.updatePerson($0) }
        }
        .sheet(isPresented:$manage) { RailManager(feed:$page.scrollingFeed) }
        .fullScreenCover(item:$preview) { selected in
            RailPreview(people:people,selection:selected.id)
        }
    }
    private func badge(_ name:String,_ avatar:String,own:Bool) -> some View {
        VStack(spacing:7*s) {
            Photo(key:avatar,person:true).frame(width:131*s,height:131*s).clipShape(Circle())
                .frame(width:153*s,height:153*s)
                .overlay {
                    if !own {
                        Circle().strokeBorder(AngularGradient(colors:[
                            Color(red:0.92,green:0,blue:0.50),
                            Color(red:1,green:0.18,blue:0.05),
                            Color(red:1,green:0.65,blue:0),
                            Color(red:1,green:0.79,blue:0),
                            Color(red:1,green:0.42,blue:0),
                            Color(red:1,green:0.02,blue:0.18),
                            Color(red:0.97,green:0,blue:0.55),
                            Color(red:0.91,green:0,blue:0.74),
                            Color(red:0.92,green:0,blue:0.50)
                        ],center:.center),lineWidth:5.7*s)
                    }
                }
                .overlay(alignment:.bottomTrailing) {
                    if own {
                        Image(systemName:"plus.circle.fill").font(.system(size:41*s))
                            .foregroundStyle(.white,Color(white:0.13))
                            .background(Circle().fill(.white).padding(-4*s)).padding(10*s)
                    }
                }
            Text(verbatim:name).font(.system(size:20*s)).foregroundStyle(dmInk)
                .lineLimit(1).frame(width:162*s,height:25*s)
        }.frame(width:172.5*s).offset(y:-8*s).contentShape(Rectangle())
    }
}

private struct RailEditor:View {
    @State var value:FeedPerson
    let save:(FeedPerson)->Void
    @Environment(\.dismiss) private var dismiss
    var body:some View {
        NavigationStack {
            Form {
                Section("Perfil") {
                    ImageField(key:$value.avatar,avatar:true)
                    Line("Nome de usuário",$value.name)
                    Toggle("Ocultar da faixa",isOn:$value.hidden)
                }
                Section {
                    ImageField(key:$value.storyPhoto.textValue)
                } header: { Text("Foto do Story") }
                footer: { Text("Sem uma foto de Story, o toque na bolinha abre a foto do perfil.") }
            }.navigationTitle("Editar bolinha").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement:.cancellationAction) { Button("Cancelar") { dismiss() } }
                    ToolbarItem(placement:.confirmationAction) {
                        Button("Salvar") {
                            value.name = value.name.trimmingCharacters(in:.whitespacesAndNewlines)
                            save(value)
                            dismiss()
                        }.disabled(value.name.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty)
                    }
                }
        }.tint(.blue)
    }
}

private struct RailManager:View {
    @Binding var feed:HomeFeed
    @State private var editing:FeedPerson?
    @Environment(\.dismiss) private var dismiss
    var body:some View {
        NavigationStack {
            List {
                Section {
                    ForEach(feed.people) { person in
                        HStack {
                            Button { editing = person } label: {
                                HStack {
                                    Photo(key:person.avatar,person:true).frame(width:42,height:42).clipShape(Circle())
                                    Text(person.name).lineLimit(1)
                                    Spacer()
                                }.contentShape(Rectangle())
                            }.buttonStyle(.plain)
                            Button {
                                var next = person
                                next.hidden.toggle()
                                feed.updatePerson(next)
                            } label: {
                                Image(systemName:person.hidden ? "eye.slash" : "eye")
                                    .frame(width:40,height:42).foregroundStyle(person.hidden ? Color.gray : Color.blue)
                            }.accessibilityLabel(person.hidden ? "Exibir" : "Ocultar").buttonStyle(.borderless)
                        }
                    }.onMove { source,destination in feed.people.move(fromOffsets:source,toOffset:destination) }
                } header: { Text("Toque no nome para editar ou no olho para mostrar e ocultar.") }
            }.navigationTitle("Organizar perfis").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement:.cancellationAction) { Button("Fechar") { dismiss() } }
                    ToolbarItemGroup(placement:.primaryAction) {
                        EditButton()
                        Button { editing = FeedPerson() } label: { Image(systemName:"plus") }
                            .accessibilityLabel("Adicionar perfil")
                    }
                }
                .sheet(item:$editing) { value in RailEditor(value:value) { feed.updatePerson($0) } }
        }.tint(.blue)
    }
}

private struct RailPreview:View {
    let people:[FeedPerson]
    @State var selection:UUID
    @Environment(\.dismiss) private var dismiss
    var body:some View {
        VStack(spacing:0) {
            HStack {
                if let person = people.first(where:{ $0.id == selection }) {
                    Photo(key:person.avatar,person:true).frame(width:36,height:36).clipShape(Circle())
                    Text(person.name).font(.subheadline.bold()).lineLimit(1)
                }
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName:"xmark").font(.title2).frame(width:44,height:44)
                }.accessibilityLabel("Fechar")
            }.padding(.horizontal,14)
            TabView(selection:$selection) {
                ForEach(people) { person in
                    Group {
                        if let photo = person.storyPhoto,!photo.isEmpty,let image = Media.load(photo) {
                            Image(uiImage:image).resizable().scaledToFit()
                        } else {
                            Photo(key:person.avatar,person:true).aspectRatio(1,contentMode:.fit)
                                .clipShape(Circle()).padding(36)
                        }
                    }.tag(person.id)
                }
            }.tabViewStyle(.page(indexDisplayMode:.never))
        }.foregroundStyle(.white).background(Color.black.ignoresSafeArea()).preferredColorScheme(.dark)
    }
}
