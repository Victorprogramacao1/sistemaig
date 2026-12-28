import SwiftUI

struct LivePanelView:View {
    @Binding var page:Page
    @Binding var room:LiveRoom
    let panel:LivePanel
    @Environment(\.dismiss) var dismiss
    @State private var questionText = ""
    @State private var query = ""
    @State private var product = ""
    @State private var price = ""
    @State private var link = ""
    var count:Int { page.liveCount(room.elapsed) }
    var shareText:String {
        "Live do Social Sim • "+page.hostName()+(room.url == nil ? "" : "\n"+room.link)
    }
    var body:some View {
        NavigationStack {
            Form {
                switch panel {
                case .settings: settings
                case .viewers,.guests,.invite: people
                case .filters: filters
                case .effects: effects
                case .link: links
                case .shop: products
                case .questions: questions
                case .share: sharing
                }
            }.navigationTitle(panel.rawValue).navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement:.confirmationAction) { Button("Fechar") { dismiss() } } }
                .scrollDismissesKeyboard(.interactively)
        }.buttonStyle(.automatic).tint(.blue)
            .onAppear { product = room.product; price = room.price; link = room.link }
    }
    @ViewBuilder var settings:some View {
        Section {
            LabeledContent("Tempo",value:"\(room.elapsed) s")
            LabeledContent("Pessoas agora",value:number(count))
            LabeledContent("Corações enviados",value:number(room.hearts))
            LabeledContent("Pico até agora",value:number(max(count,room.highest)))
            NavigationLink("Convidar pessoas") {
                Form { inviteList }.navigationTitle("Convidar")
            }
            Toggle("Mostrar público",isOn:$room.showCount)
            Toggle("Mostrar comentários",isOn:$room.showChat)
            if room.chat.pinned != nil { Button("Desafixar comentário") { room.chat.pinned = nil } }
        } footer: {
            Text("A Live funciona neste aparelho. O microfone é um controle visual. Não há captura de áudio, transmissão nem avisos reais.")
        }
        LiveSettings(page:$page)
    }
    var inviteList:some View {
        let entries = audience
        return Section {
            ForEach(entries.indices,id:\.self) { i in
                person(entries[i],invite:true)
            }
        } footer: { Text("Os convites ficam apenas no simulador.") }
    }
    var audience:[Spectator] {
        let stories = page.activeStories
        let source = stories.first ?? Story()
        let size = panel == .viewers ? min(100,count) : min(100,max(12,source.reach))
        return (0..<size).map { source.person($0) }.filter { query.isEmpty || $0.handle.localizedCaseInsensitiveContains(query) }
    }
    @ViewBuilder var people:some View {
        if let guest = room.guest {
            Section("Na tela") {
                LabeledContent("Participante",value:guest.handle)
                Button("Remover participante",role:.destructive) { room.guest = nil }
            }
        }
        Section {
            TextField("Pesquisar",text:$query).textInputAutocapitalization(.never).autocorrectionDisabled()
            let entries = audience
            ForEach(entries.indices,id:\.self) { index in
                person(entries[index])
            }
            if entries.isEmpty { Text("Nenhum perfil encontrado.").foregroundStyle(.secondary) }
        } header: {
            Text(panel == .viewers ? number(count)+" espectadores" : "Selecionar perfil")
        } footer: {
            Text("Até 100 perfis locais. Os convites ficam aqui. O participante aparece em tela dividida com a foto do perfil.")
        }
    }
    func person(_ guest:Spectator,invite:Bool = false) -> some View {
        let invited = room.invited.contains(guest.handle)
        return HStack {
            Photo(key:guest.avatar,person:true).frame(width:39,height:39).clipShape(Circle())
            Text(guest.handle).font(.subheadline.weight(.semibold)).lineLimit(1)
            Spacer()
            if panel == .invite || invite {
                Button(invited ? "Cancelar" : "Convidar") {
                    if invited { room.invited.remove(guest.handle) }
                    else { room.invited.insert(guest.handle) }
                }.buttonStyle(.bordered).controlSize(.small)
            } else {
                Button("Adicionar") {
                    room.guest = guest
                    room.invited.remove(guest.handle)
                    dismiss()
                }.buttonStyle(.bordered).controlSize(.small)
            }
        }
    }
    var filters:some View {
        let names = ["Original","Quente","Frio","Rosa","Sombra","Luz"]
        let colors:[Color] = [.gray,.orange,.blue,.pink,.black,.white]
        return Section("Tom da imagem") {
            ForEach(names.indices,id:\.self) { i in
                Button { room.tint = i; dismiss() } label: {
                    HStack {
                        Circle().fill(colors[i]).frame(width:24,height:24)
                        Text(names[i]).foregroundStyle(.primary)
                        Spacer()
                        if room.tint == i { Image(systemName:"checkmark") }
                    }
                }
            }
        }
    }
    var effects:some View {
        Section("Reações animadas") {
            ForEach(["","❤️","👏","🔥","✨","😂","🎉"],id:\.self) { value in
                Button { room.effect = value; dismiss() } label: {
                    HStack {
                        Text(value.isEmpty ? "Sem efeito" : value)
                        Spacer()
                        if room.effect == value { Image(systemName:"checkmark") }
                    }
                }
            }
        }
    }
    var validLink:URL? {
        var copy = room
        copy.link = link
        return copy.url
    }
    @ViewBuilder var links:some View {
        Section("Endereço") {
            TextField("https://",text:$link).keyboardType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled()
            Button("Fixar link") {
                room.link = link.trimmingCharacters(in:.whitespacesAndNewlines)
                dismiss()
            }.disabled(validLink == nil)
            if let url = validLink {
                Link("Abrir no navegador",destination:url)
                Button("Copiar link") { UIPasteboard.general.string = url.absoluteString; dismiss() }
            }
            if !room.link.isEmpty {
                Button("Remover link",role:.destructive) { room.link = ""; dismiss() }
            }
        }
    }
    @ViewBuilder var products:some View {
        Section {
            Line("Nome do produto",$product)
            Line("Preço exibido",$price)
            Button("Exibir na Live") { room.product = product; room.price = price; dismiss() }
                .disabled(product.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty)
            if !room.product.isEmpty {
                Button("Remover produto",role:.destructive) { room.product = ""; room.price = ""; dismiss() }
            }
        } footer: { Text("O cartão mostra o produto na tela. Nenhum pagamento é processado.") }
    }
    @ViewBuilder var questions:some View {
        Section {
            Line("Nova pergunta",$questionText)
            Button("Adicionar pergunta") {
                room.questions.append(questionText)
                questionText = ""
            }.disabled(questionText.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty)
            if !room.question.isEmpty {
                Button("Retirar pergunta da tela",role:.destructive) { room.question = "" }
            }
        }
        let entries = room.questions + page.messages.filter { $0.contains("?") }
        Section("Toque para exibir") {
            ForEach(entries.indices,id:\.self) { i in
                Button(entries[i]) { room.question = entries[i]; dismiss() }
            }
            if entries.isEmpty { Text("Nenhuma pergunta ainda.").foregroundStyle(.secondary) }
        }
    }
    var sharing:some View {
        Section {
            Text(shareText)
            ShareLink(item:shareText) { Label("Compartilhar pelo iPhone",systemImage:"square.and.arrow.up") }
            Button("Copiar texto") { UIPasteboard.general.string = shareText; dismiss() }
        } footer: {
            Text("Compartilha o texto e o link que você fixou. O vídeo permanece neste aparelho.")
        }
    }
}
