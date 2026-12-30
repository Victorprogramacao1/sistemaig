import SwiftUI
import AVFoundation

struct StoryList:View {
    @Binding var p:Page
    @State private var target:Story?
    var body:some View {
        if !p.visibleIndices.isEmpty { ProjectionControls(page:$p) }
        if p.storyProjection == nil && p.visibleIndices.count >= 3 {
            SequenceControls(page:$p)
        }
        Section {
            Button { let item = Story(); p.appendStory(item); target = item } label: {
                Label("Novo Story",systemImage:"plus.circle.fill")
            }
            ForEach(p.stories) { story in
                Button { target = story } label: {
                    HStack {
                        Photo(key:story.image).frame(width:42,height:68).clipped().cornerRadius(6)
                        VStack(alignment:.leading) {
                            Text(number(story.reach)+" pessoas")
                            Text(number(story.views)+" visualizações").font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        if story.archived == true { Text("Arquivado").font(.caption) }
                        if story.featured { Image(systemName:"star.fill") }
                    }
                }
                .swipeActions {
                    Button(story.archived == true ? "Exibir" : "Arquivar") {
                        if let i = p.stories.firstIndex(where:{ $0.id == story.id }) { p.setArchived(story.archived != true,at:i) }
                    }.tint(.indigo)
                }
            }.onMove {
                var copy = p
                copy.stories.move(fromOffsets:$0,toOffset:$1)
                copy.refreshProjectedStories()
                p = copy
            }
        } header: { Text("Stories") } footer: { Text(p.usesActivitySet ? "A referência abre direto na lista de pessoas. Toque em um Story para editar ou deslize para arquivar." : "Abra a foto do perfil e deslize para cima para ver a atividade. Deslize uma linha para arquivar ou exibir um Story.") }
        .sheet(item:$target) { item in
            if let i = p.stories.firstIndex(where:{ $0.id == item.id }) {
                StoryForm(page:$p,index:i)
            }
        }
    }
}
struct SequenceControls:View {
    @Binding var page:Page
    var body:some View {
        let active = page.visibleIndices
        if let first = active.first,let last = active.last,active.count >= 3 {
            Section {
                Toggle("Calcular intermediários",isOn:$page.autoViews)
                if page.autoViews {
                    CountField("Primeiro Story",views(first))
                    CountField("Último Story",views(last))
                    Toggle("Igualar pessoas e visualizadores às visualizações",isOn:$page.syncStoryPeople.flag)
                    Button("Recalcular sequência") { page.distributeViews() }
                    if page.stories[first].views < page.stories[last].views {
                        Text("O último valor é maior. A sequência será crescente.").font(.caption).foregroundStyle(.secondary)
                    }
                }
            } header: { Text("Visualizações dos Stories ativos") } footer: {
                if page.autoViews {
                    Text("Editar um dos extremos recalcula os Stories do meio, na ordem abaixo, e desativa o acréscimo de uma pessoa após 10 s. Após reorganizar ou mudar a opção de pessoas, toque em Recalcular sequência.")
                } else { Text("Cada Story tem um valor independente.") }
            }
        }
    }
    func views(_ i:Int) -> Binding<Int> {
        Binding(get:{ page.stories[i].views },set:{ page.setStoryViews($0,at:i) })
    }
}

struct StoryForm:View {
    @Binding var story:Story
    @Binding var page:Page
    let index:Int
    init(page:Binding<Page>,index:Int) {
        _page = page
        _story = page.stories[index]
        self.index = index
    }
    @ViewBuilder var sequenceOptions:some View {
        let active = page.visibleIndices
        if page.storyProjection != nil && story.archived != true {
            if active.first == index {
                Text("Alterar este valor recalcula todos os Stories ativos.").font(.caption)
            } else {
                Text("Este ajuste recalcula só as métricas deste Story até o próximo cálculo da sequência.").font(.caption)
            }
        } else if active.count >= 3 && story.archived != true {
            Toggle("Calcular intermediários",isOn:$page.autoViews)
            if page.autoViews {
                if index == active.first || index == active.last {
                    Text("Ao mudar as visualizações deste Story, os valores do meio são recalculados e o acréscimo automático de uma pessoa é desligado.").font(.caption)
                } else {
                    Text("Um ajuste manual permanece até o próximo recálculo.").font(.caption)
                }
                Toggle("Igualar pessoas e visualizadores às visualizações",isOn:$page.syncStoryPeople.flag)
                Button("Recalcular sequência") { page.distributeViews() }
            }
        }
    }
    @Environment(\.dismiss) var dismiss
    @State private var camera = false
    @State private var failed = false
    var body:some View {
        NavigationStack {
            Form {
                if story.archived != true { ProjectionControls(page:$page) }
                Section("Conteúdo") {
                    ImageField(key:$story.image)
                    MovieField(story:$story)
                    if story.movie != nil { Text("A foto é a capa do vídeo. Remova o vídeo para exibir só a foto.").font(.caption) }
                    else { Stepper("Duração de \(story.seconds ?? 10) s",value:Binding(get:{ story.seconds ?? 10 },set:{ story.seconds = $0 }),in:1...60) }
                    Button { camera = true } label: { Label("Tirar foto",systemImage:"camera") }
                        .disabled(!UIImagePickerController.isSourceTypeAvailable(.camera))
                    Line("Texto do Story",$story.caption)
                    Line("Tempo exibido",$story.age.textValue)
                    Line("Menção",$story.mention.textValue)
                    Toggle("Adicionar aos destaques",isOn:$story.featured)
                }
                Section {
                    Line("Diga algo…",$story.note.textValue)
                    Line("Tempo do comentário",$story.commentAge.textValue)
                } header: { Text("Comentários") } footer: {
                    Text("Escreva um comentário por linha. A primeira linha aparece acima de quem viu o Story. Deixe em branco para ocultar a seção.")
                }
                Section {
                    CountField("Pessoas",$story.reach)
                    CountField("Visualizações",Binding(get:{ story.views },set:{ page.setStoryViews($0,at:index) }))
                    sequenceOptions
                    CountField("Visualizadores",Binding(get:{ story.metrics.unique ?? story.reach },set:{ story.metrics.unique = $0 }))
                    CountField("Interações",$story.interactions)
                    Toggle("Simular uma nova pessoa após 10 s no painel",isOn:Binding(get:{ (story.growth ?? 0) > 0 },set:{ story.growth = $0 ? 1 : 0 }))
                    CountField("Atividade do perfil",$story.activity)
                    if !story.hasInsights { Text("Os Insights aparecem quando você preencher as métricas. A lista de pessoas continua disponível.").font(.caption) }
                    else if story.reach > story.views { Text("Há mais pessoas que visualizações. Confira os valores.").font(.caption).foregroundStyle(.orange) }
                } header: { Text("Visão geral") } footer: {
                    Text("Você pode ajustar cada métrica. A lista é completada com perfis fictícios até a quantidade de pessoas informada.")
                }
                Section("Público") {
                    LabeledContent("Seguidores",value:percent(story.share))
                    Slider(value:$story.share,in:0...100,step:0.1)
                    Stepper("Ajustar em 0,1%",value:$story.share,in:0...100,step:0.1)
                    LabeledContent("Não seguidores",value:percent(100-story.share))
                }
                Section("Interações") {
                    distribution("Seguidores",$story.metrics.interactionShare)
                    CountField("Curtidas",$story.likes)
                    CountField("Respostas",$story.replies)
                    CountField("Compartilhamentos",$story.shared)
                    CountField("Recompartilhamentos",$story.reshareCount)
                    Text("A linha de recompartilhamentos fica oculta quando o total é zero.").font(.caption)
                }
                Section("Toques em figurinhas") {
                    Line("Figurinha",$story.metrics.sticker)
                    CountField("Toques",$story.metrics.taps)
                }
                Section("Navegação") {
                    CountField("Avanço",$story.metrics.forward)
                    CountField("Próximo story",$story.metrics.next)
                    CountField("Saiu",$story.metrics.exits)
                    CountField("Voltar",$story.metrics.back)
                    LabeledContent("Total",value:number(story.metrics.navigation))
                }
                Section("Atividade do perfil") {
                    CountField("Visitas ao perfil",Binding(get:{ story.metrics.visits ?? max(0,story.activity-story.metrics.gained) },set:{ story.metrics.visits = $0 }))
                    CountField("Seguidores",$story.metrics.gained)
                }
                Section {
                    distribution("Homens",$story.metrics.men)
                    LabeledContent("Mulheres",value:percent(100-story.metrics.men))
                    Line("País",$story.metrics.countries)
                    Line("Idade",$story.metrics.ages)
                } header: { Text("Público") } footer: {
                    Text("Escreva uma categoria por linha com nome e percentual separados por espaço. Exemplo Brasil 95,5")
                }
            }.scrollDismissesKeyboard(.interactively).navigationTitle("Editar Story")
                .navigationBarTitleDisplayMode(.inline).toolbar { Button("Concluir") { dismiss() } }
                .fullScreenCover(isPresented:$camera) {
                    Capture { photo in
                        camera = false
                        guard let photo else { return }
                        guard let data = photo.jpegData(compressionQuality:0.88) else { failed = true; return }
                        let path = "sim-"+UUID().uuidString+".jpg"
                        do { try data.write(to:Media.directory.appendingPathComponent(path),options:.atomic); story.image = path }
                        catch { failed = true }
                    }.ignoresSafeArea()
                }.alert("Erro ao salvar a foto",isPresented:$failed) { Button("OK") {} }
        }.tint(.blue)
    }
}
extension StoryForm {
    func distribution(_ label:String,_ number:Binding<Double>) -> some View {
        VStack {
            Stepper(label+" "+percent(number.wrappedValue),value:number,in:0...100,step:0.1)
            Slider(value:number,in:0...100,step:0.1)
        }
    }
}
struct Capture:UIViewControllerRepresentable {
    let done:(UIImage?)->Void
    func makeCoordinator() -> Coordinator { Coordinator(done) }
    func makeUIViewController(context:Context) -> UIImagePickerController {
        let camera = UIImagePickerController()
        camera.sourceType = .camera
        camera.delegate = context.coordinator
        return camera
    }
    func updateUIViewController(_ controller:UIImagePickerController,context:Context) {}
    final class Coordinator:NSObject,UIImagePickerControllerDelegate,UINavigationControllerDelegate {
        let done:(UIImage?)->Void
        init(_ done:@escaping (UIImage?)->Void) { self.done = done }
        func imagePickerControllerDidCancel(_ picker:UIImagePickerController) { done(nil) }
        func imagePickerController(_ picker:UIImagePickerController,didFinishPickingMediaWithInfo info:[UIImagePickerController.InfoKey:Any]) {
            done(info[.originalImage] as? UIImage)
        }
    }
}
func percent(_ value:Double) -> String {
    max(0,min(100,value)).formatted(.number.locale(Locale(identifier:"pt_BR")).precision(.fractionLength(1)))+"%"
}
struct GuestForm:View {
    @Binding var story:Story
    let index:Int
    @Environment(\.dismiss) var dismiss
    @State private var confirm = false
    var guest:Binding<Spectator> {
        Binding(get:{ story.person(index) },set:{ story.people[String(index)] = $0 })
    }
    var body:some View {
        NavigationStack {
            Form {
                Section("Quem viu") {
                    ImageField(key:guest.avatar,avatar:true)
                    Line("Usuário",guest.handle)
                    Toggle("Anel de Story",isOn:guest.ring)
                    Toggle("Curtiu",isOn:guest.liked)
                    Toggle("Online",isOn:guest.online.flag)
                    Toggle("Verificado",isOn:guest.verified.flag)
                }
                Section {
                    Line("Resposta simulada",guest.message)
                } footer: { Text("Esta mensagem fica somente no simulador.") }
                Button("Remover da lista",role:.destructive) { confirm = true }
            }.navigationTitle("Editar pessoa").navigationBarTitleDisplayMode(.inline)
                .toolbar { Button("Concluir") { dismiss() } }
                .confirmationDialog("Remover esta pessoa do Story?",isPresented:$confirm,titleVisibility:.visible) {
                    Button("Remover",role:.destructive) { story.remove(index); dismiss() }
                }
        }
    }
}
