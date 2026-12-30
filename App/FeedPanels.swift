import SwiftUI

struct FeedEditor:View {
    @State var value:FeedPost
    let submit:(FeedPost)->Void
    @Environment(\.dismiss) private var dismiss
    var body:some View {
        NavigationStack {
            Form {
                Section("Perfil") {
                    ImageField(key:$value.avatar,avatar:true)
                    Line("Usuário",$value.author)
                    Toggle("Verificado",isOn:$value.verified)
                    Toggle("Anel de Story",isOn:$value.ring)
                    Toggle("Mostrar botão Seguir",isOn:$value.canFollow)
                    Line("Local ou faixa",$value.subtitle)
                    Toggle("Indicar faixa",isOn:$value.music)
                    Toggle("Selo de conteúdo explícito",isOn:$value.explicit)
                }
                Section("Publicação") {
                    ImageField(key:$value.image)
                    Text("Segunda foto do carrossel").font(.caption)
                    ImageField(key:$value.second)
                    Line("Legenda",$value.caption)
                    Line("Tempo",$value.age)
                    Line("Curtido por",$value.likedBy)
                }
                Section("Interações") {
                    CountField("Curtidas",$value.likes)
                    CountField("Comentários",$value.comments)
                    Toggle("Mostrar republicações",isOn:$value.showRepost)
                    CountField("Republicações",$value.reposts)
                    CountField("Envios",$value.shares)
                }
                Section("Comentários visíveis") {
                    ForEach($value.replies) { $reply in
                        VStack {
                            Line("Usuário",$reply.author)
                            Line("Texto",$reply.text)
                        }
                    }.onDelete { indices in
                        let ids = indices.map { value.replies[$0].id }
                        for id in ids { value.removeReply(id) }
                    }
                    Button("Adicionar comentário") {
                        value.replies.append(FeedReply(author:"",text:""))
                        value.comments += 1
                    }
                }
            }.navigationTitle("Editar publicação").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement:.cancellationAction) { Button("Cancelar") { dismiss() } }
                    ToolbarItem(placement:.confirmationAction) {
                        Button("Salvar") { submit(value); dismiss() }
                            .disabled(value.author.isEmpty || value.image.isEmpty)
                    }
                }
        }.tint(.blue)
    }
}

struct FeedComments:View {
    @Binding var post:FeedPost
    let username:String
    @State private var draft = ""
    @Environment(\.dismiss) private var dismiss
    var body:some View {
        NavigationStack {
            List {
                if !post.caption.isEmpty {
                    (Text(post.author+" ").bold()+Text(post.caption))
                }
                ForEach(post.replies) { reply in
                    HStack {
                        (Text(reply.author+" ").bold()+Text(reply.text))
                        Spacer()
                        Button {
                            if let i = post.replies.firstIndex(where:{ $0.id == reply.id }) { post.replies[i].liked.toggle() }
                        } label: {
                            Image(systemName:reply.liked ? "heart.fill" : "heart").foregroundStyle(reply.liked ? Color.red : Color.gray)
                        }.buttonStyle(.borderless)
                    }.swipeActions { Button("Excluir",role:.destructive) { post.removeReply(reply.id) } }
                }
            }.listStyle(.plain)
                .safeAreaInset(edge:.bottom) {
                    HStack {
                        TextField("Adicione um comentário...",text:$draft,axis:.vertical).lineLimit(1...4)
                        Button("Publicar") { post.reply(draft,as:username); draft = "" }
                            .disabled(draft.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty)
                    }.padding().background(.regularMaterial)
                }
                .navigationTitle("Comentários").navigationBarTitleDisplayMode(.inline)
                .toolbar { Button("Fechar") { dismiss() } }
        }.tint(.blue).presentationDetents([.medium,.large])
    }
}

struct Suggestions:View {
    @Binding var feed:HomeFeed
    let s:CGFloat
    @State private var all = false
    private var visible:[FeedPerson] { feed.suggestions.filter { !$0.hidden } }
    private func toggle(_ person:FeedPerson,hide:Bool = false) {
        guard let i = feed.suggestions.firstIndex(where:{ $0.id == person.id }) else { return }
        if hide { feed.suggestions[i].hidden.toggle() }
        else { feed.suggestions[i].following.toggle() }
    }
    var body:some View {
        VStack(spacing:0) {
            HStack(spacing:32*s) {
                Text("Sugestões para você")
                Spacer()
                Button("Ver tudo") { all = true }.foregroundStyle(dmBlue)
                Menu {
                    Button("Gerenciar sugestões") { all = true }
                    Button("Ocultar sugestões") { for i in feed.suggestions.indices { feed.suggestions[i].hidden = true } }
                } label: { Image(systemName:"ellipsis") }.accessibilityLabel("Opções das sugestões")
            }.font(.system(size:23*s,weight:.semibold)).padding(.horizontal,27*s).frame(height:83*s)
            if !visible.isEmpty {
                ScrollView(.horizontal,showsIndicators:false) {
                    HStack(spacing:20*s) {
                        ForEach(visible) { person in card(person) }
                    }.padding(.horizontal,20*s)
                }.padding(.bottom,28*s)
            }
        }
        .sheet(isPresented:$all) {
            NavigationStack {
                List(feed.suggestions) { person in
                    VStack(alignment:.leading) {
                        Text(person.name).bold()
                        HStack {
                            Button(person.following ? "Seguindo" : "Seguir") { toggle(person) }
                            Spacer()
                            Button(person.hidden ? "Exibir" : "Ocultar") { toggle(person,hide:true) }
                        }.buttonStyle(.borderless)
                    }
                }.navigationTitle("Sugestões").toolbar { Button("Fechar") { all = false } }
            }.tint(.blue)
        }
    }
    private func card(_ person:FeedPerson) -> some View {
        VStack(spacing:0) {
            if person.avatar == "feed:suggest2",let image = Media.load(person.avatar) {
                // Only the visible left portion of the logo was supplied.
                HStack(spacing:0) {
                    Image(uiImage:image).resizable().frame(width:143*s,height:244*s)
                    Color.white
                }.frame(width:244*s,height:244*s).clipShape(Circle())
                    .overlay(Circle().strokeBorder(.gray.opacity(0.15)))
            } else {
                Photo(key:person.avatar,person:true).frame(width:244*s,height:244*s).clipShape(Circle())
            }
            Text(person.name).font(.system(size:23*s,weight:.semibold)).padding(.top,21*s)
            HStack(spacing:10*s) {
                let key = person.avatar == "feed:suggest1" ? "feed:friends1" : "feed:friends2"
                if let friends = Media.load(key) {
                    Image(uiImage:friends).resizable().frame(width:87*s,height:34*s)
                }
                Text(person.detail).font(.system(size:20*s)).foregroundStyle(dmGray)
            }.padding(.top,3*s)
            Spacer(minLength:0)
            Button { toggle(person) } label: {
                Text(person.following ? "Seguindo" : "Seguir").font(.system(size:23*s,weight:.semibold))
                    .frame(width:392*s,height:56*s).foregroundStyle(person.following ? dmInk : Color.white)
                    .background(person.following ? dmPale : dmBlue,in:RoundedRectangle(cornerRadius:13*s))
            }
        }.padding(.vertical,20*s).frame(width:432*s,height:450*s)
            .overlay(RoundedRectangle(cornerRadius:28*s).strokeBorder(.gray.opacity(0.18),lineWidth:s))
            .overlay(alignment:.topTrailing) {
                Button { toggle(person,hide:true) } label: {
                    Image(systemName:"xmark").font(.system(size:18*s,weight:.semibold)).frame(width:86*s,height:86*s)
                }.accessibilityLabel("Ocultar")
            }
    }
}
