import SwiftUI

struct CountField: View {
    let title:String
    @Binding var value:Int
    @FocusState private var focused:Bool
    @State private var draft = ""
    init(_ title:String,_ value:Binding<Int>) { self.title = title; self._value = value }
    var body: some View {
        HStack {
            Text(title)
            Spacer()
            TextField("0",text:Binding(get:{ focused ? draft : number(value) },set:{ raw in
                draft = String(raw.filter { $0.isASCII && $0.isNumber }.prefix(10))
                value = Int(draft) ?? 0
            })).keyboardType(.numberPad).focused($focused)
                .onChange(of:focused) { _, editing in if editing { draft = String(value) } }
                .multilineTextAlignment(.trailing).frame(maxWidth:150)
                .accessibilityLabel(title)
        }
    }
}
struct Line: View {
    let label:String
    @Binding var text:String
    init(_ label:String,_ text:Binding<String>) { self.label = label; self._text = text }
    var body: some View {
        VStack(alignment:.leading,spacing:4) {
            Text(label).font(.caption).foregroundStyle(.secondary)
            TextField(label,text:$text,axis:.vertical).textInputAutocapitalization(.never)
                .autocorrectionDisabled().accessibilityLabel(label)
        }
    }
}
enum Panel: String, Identifiable, CaseIterable {
    case profile = "Perfil", metrics = "Painel e números", labels = "Botões e opções", grid = "Publicações", story = "Story", live = "Live"
    var id:String { rawValue }
    var symbol:String {
        switch self {
        case .profile: return "person.crop.circle"
        case .metrics: return "chart.bar"
        case .labels: return "slider.horizontal.3"
        case .grid: return "square.grid.3x3"
        case .story: return "circle.dotted"
        case .live: return "video"
        }
    }
}
struct Editor: View {
    @Binding var p:Page
    @State var panel:Panel
    @Environment(\.dismiss) var dismiss
    @State private var confirm = false
    @State private var target:UUID?
    @State private var storyTarget:Story?
    @State private var remove:UUID?
    @State private var askRemove = false
    var body: some View {
        NavigationStack {
            VStack(spacing:0) {
                Picker("Seção",selection:$panel) {
                    ForEach(Panel.allCases) { item in Label(item.rawValue,systemImage:item.symbol).tag(item) }
                }.pickerStyle(.menu).padding(.vertical,6)
                Form {
                    switch panel {
                    case .profile: identity
                    case .metrics: metrics
                    case .labels: labels
                    case .grid: grid
                    case .story: story
                    case .live: live
                    }
                    Section {
                        Menu("Outras seções") {
                            ForEach(Panel.allCases) { item in Button(item.rawValue) { panel = item } }
                        }
                        Button("Restaurar perfil inicial",role:.destructive) { confirm = true }
                    } footer: {
                        let version = Bundle.main.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String ?? ""
                        let build = Bundle.main.object(forInfoDictionaryKey:"CFBundleVersion") as? String ?? ""
                        Text("As alterações ficam salvas automaticamente neste aparelho.\nSocial Sim \(version) · Build \(build)")
                    }
                }.id(panel).scrollDismissesKeyboard(.interactively)
            }
            .navigationTitle("Editar página").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement:.confirmationAction) { Button("Concluir") { dismiss() } }
                ToolbarItem(placement:.topBarLeading) {
                    if panel == .grid || panel == .story { EditButton() }
                    else { Button { panel = .grid } label: { Image(systemName:"square.grid.3x3") }.accessibilityLabel("Publicações") }
                }
            }
            // Keep the presenter alive when adding the first row changes Form sections.
            .sheet(item:$storyTarget) { item in
                if let i = p.storyPage.stories.firstIndex(where:{ $0.id == item.id }) {
                    StoryForm(page:$p.storyPage,index:i)
                }
            }
            .sheet(item:targetItem) { item in
                PostEditor(p:$p,id:item.id)
            }
            .confirmationDialog("Substituir todas as edições, fotos e publicações pelos dados iniciais?",isPresented:$confirm,titleVisibility:.visible) {
                Button("Restaurar",role:.destructive) {
                    p = Page.initial(Template.embedded ?? .demo,prefix:Template.prefix,defaults:nil,directory:Media.directory)
                }
            }
            .confirmationDialog("Excluir esta publicação da simulação?",isPresented:$askRemove,titleVisibility:.visible) {
                Button("Excluir",role:.destructive) { p.items.removeAll { $0.id == remove } }
            }
        }.tint(.blue)
    }
    private var targetItem:Binding<Entry?> {
        Binding(get:{ p.items.first { $0.id == target } },set:{ target = $0?.id })
    }
    @ViewBuilder var identity:some View {
        Section("Identidade") {
            ImageField(key:$p.avatar,avatar:true)
            Line("Usuário sem @",$p.handle)
            Line("Nome de exibição",$p.name)
            Line("Categoria",$p.category)
            Line("Biografia e hashtags",$p.bio)
            Line("Link exibido",$p.link)
        }
        Section("Nota e conta vinculada") {
            Toggle("Mostrar nota",isOn:$p.showNote)
            Line("Nota sobre a foto",$p.note)
            Toggle("Mostrar conta vinculada",isOn:$p.showThread)
            Line("Usuário vinculado • vazio acompanha o perfil",$p.thread)
        }
        Section("Acesso rápido") {
            ForEach(Panel.allCases.filter { $0 != .profile }) { item in
                Button { panel = item } label: { Label(item.rawValue,systemImage:item.symbol) }
            }
        }
    }
    @ViewBuilder var metrics:some View {
        Section {
            CountField("Publicações",$p.posts)
            CountField("Seguidores",$p.followers)
            CountField("Seguindo",$p.following)
            Toggle("Abreviar números em mil e mi",isOn:$p.compact)
        } header: { Text("Totais do perfil") } footer: { Text("O total de publicações é independente das capas da grade.") }
        Section("Painel") {
            Toggle("Mostrar painel",isOn:$p.showPanel)
            Line("Título",$p.panel)
            CountField("Quantidade",$p.views)
            Line("Métrica",$p.metric)
            Line("Período",$p.period)
        }
        Section("Rótulos das contagens") {
            Line("Publicações",$p.postsLabel)
            Line("Seguidores",$p.followersLabel)
            Line("Seguindo",$p.followingLabel)
        }
    }
    @ViewBuilder var labels:some View {
        Section("Nomes dos botões") {
            Line("Adicionar",$p.add)
            Line("Editar",$p.edit)
            Line("Compartilhar perfil",$p.share)
            Line("Assinatura",$p.subscription)
            Line("Texto de compartilhamento opcional",$p.shareText)
        }
        Section("Indicadores") {
            Toggle("Pontos de notificação",isOn:$p.dots)
            CountField("Mensagens não lidas",$p.messageCount)
            Toggle("Selo ao lado do nome",isOn:Binding(get:{ p.badge ?? p.hasCollection ?? false },set:{ p.badge = $0 }))
            Toggle("Anel colorido no perfil",isOn:$p.ring)
            Toggle("Mostrar conta vinculada",isOn:$p.showThread)
            Toggle("Mostrar nota",isOn:$p.showNote)
            Toggle("Mostrar painel",isOn:$p.showPanel)
        }
    }
    @ViewBuilder var grid:some View {
        Section {
            Button { let item = Entry(); p.items.insert(item,at:0); target = item.id }
                label: { Label("Nova publicação",systemImage:"plus.circle.fill") }
        } footer: { Text("Toque em uma capa para editar. Use Editar no topo para arrastar e mudar a ordem. Deslize para excluir.") }
        Section("Grade") {
            ForEach(p.items) { item in
                Button { target = item.id } label: {
                    HStack {
                        Photo(key:item.image).frame(width:45,height:56).clipped().cornerRadius(6)
                        VStack(alignment:.leading) {
                            Text(item.title.isEmpty ? "Publicação" : item.title).lineLimit(2).foregroundStyle(.primary)
                            Text(number(item.views)+" visualizações").font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        if item.pinned { Image(systemName:"pin.fill") }
                        Image(systemName:"chevron.right").font(.caption)
                    }
                }.swipeActions {
                    Button("Excluir",role:.destructive) { remove = item.id; askRemove = true }
                }
            }.onMove { p.items.move(fromOffsets:$0,toOffset:$1) }
        }
    }
    @ViewBuilder var story:some View {
        if p.activitySet != nil {
            Section {
                Picker("Sequência",selection:$p.usesActivitySet) {
                    Text("Referência").tag(true)
                    Text("Meus Stories").tag(false)
                }.pickerStyle(.segmented)
            } footer: {
                Text("A foto do perfil abre a sequência escolhida. Cada sequência mantém suas próprias edições.")
            }
        }
        StoryList(p:$p.storyPage,target:$storyTarget).id(p.usesActivitySet)
    }
    var live:some View {
        LiveSettings(page:$p)
    }
}

struct LiveSettings:View {
    @Binding var page:Page
    var body:some View {
        Section("Live") {
            Line("Nome na Live • vazio usa o perfil",$page.liveName.textValue)
            LabeledContent("Exibição",value:page.hostName())
            Picker("Selo",selection:$page.displayBadge) {
                Text("Ao vivo").tag("Ao vivo")
                Text("LIVE").tag("LIVE")
            }
            Toggle("Controles do apresentador",isOn:$page.liveStudio.flag)
            Toggle("Ocultar avisos de entrada",isOn:$page.hideArrivals.flag)
            Toggle("Iniciar com a câmera frontal",isOn:$page.liveFront.flag)
            CountField("Público inicial",$page.start)
            CountField("Pico de pessoas",$page.peak)
            CountField("Segundos até o pico",$page.seconds)
            if page.peak < page.start { Text("O público inicial será limitado ao pico configurado.").foregroundStyle(.orange) }
            if page.seconds == 0 { Text("O tempo mínimo até o pico é um segundo.").foregroundStyle(.orange) }
            Toggle("Oscilação natural",isOn:$page.fluctuates)
            if page.fluctuates {
                Toggle("Continuar oscilando após o pico",isOn:$page.varyAfterPeak.flag)
                Text(page.varyAfterPeak == true ? "Depois de atingir o pico, o público varia um pouco abaixo do limite." : "O público sobe e desce até o tempo configurado e depois permanece no pico.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Line("Comentário fixado • apague para ocultar",$page.pinText)
            Stepper("Intervalo do chat • \(page.chatInterval) s",value:$page.chatInterval,in:1...10)
            Line("Comentários • um por linha. Apague todos para ocultar.",$page.chat)
        }
    }
}
struct PostEditor: View {
    @Binding var p:Page
    let id:UUID
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            Form {
                if let i = p.items.firstIndex(where:{ $0.id == id }) {
                    let entry = $p.items[i]
                    Section("Publicação") {
                        ImageField(key:entry.image)
                        Line("Título da capa",entry.title)
                        Line("Legenda",entry.caption)
                        Line("Localização",entry.location)
                        Line("Data ou horário",entry.date)
                    }
                    Section("Números") {
                        Toggle("Exibir visualizações na capa",isOn:entry.showViews)
                        CountField("Visualizações",entry.views)
                        CountField("Curtidas",entry.likes)
                        CountField("Comentários",entry.comments)
                        CountField("Compartilhamentos",entry.shares)
                        CountField("Salvamentos",entry.saves)
                    }
                    Section("Exibição") {
                        Toggle("Mostrar alfinete",isOn:entry.pinned)
                        Toggle("Reels",isOn:entry.reel)
                        Toggle("Assinatura",isOn:entry.subscriber)
                        Toggle("Republicações",isOn:entry.repost)
                        Toggle("Marcações",isOn:entry.tagged)
                    }
                }
            }.scrollDismissesKeyboard(.interactively)
                .navigationTitle("Editar publicação").navigationBarTitleDisplayMode(.inline)
                .toolbar { Button("Concluir") { dismiss() } }
        }.tint(.blue)
    }
}
