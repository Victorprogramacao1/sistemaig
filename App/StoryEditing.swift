import SwiftUI
import AVFoundation

struct StoryList:View {
    @Binding var p:Page
    @State private var target:Story?
    var body:some View {
        Section {
            Button { let item = Story(); p.stories.append(item); target = item } label: {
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
                        if story.featured { Image(systemName:"star.fill") }
                    }
                }
            }.onMove { p.stories.move(fromOffsets:$0,toOffset:$1) }
        } header: { Text("Stories") } footer: { Text("Abra a foto do perfil para ver os gráficos e editar quem viu cada Story.") }
        .sheet(item:$target) { item in
            if let i = p.stories.firstIndex(where:{ $0.id == item.id }) {
                StoryForm(story:$p.stories[i])
            }
        }
    }
}
struct StoryForm:View {
    @Binding var story:Story
    @Environment(\.dismiss) var dismiss
    @State private var camera = false
    @State private var failed = false
    var body:some View {
        NavigationStack {
            Form {
                Section("Conteúdo") {
                    ImageField(key:$story.image)
                    Button { camera = true } label: { Label("Tirar foto",systemImage:"camera") }
                        .disabled(!UIImagePickerController.isSourceTypeAvailable(.camera))
                    Line("Texto do Story",$story.caption)
                    Toggle("Adicionar aos destaques",isOn:$story.featured)
                }
                Section {
                    CountField("Pessoas",$story.reach)
                    CountField("Visualizações",$story.views)
                    CountField("Interações",$story.interactions)
                    CountField("Atividade do perfil",$story.activity)
                    if story.reach > story.views { Text("Há mais pessoas que visualizações. Confira os valores.").font(.caption).foregroundStyle(.orange) }
                } header: { Text("Visão geral") } footer: {
                    Text("Os totais são independentes. A lista é completada com perfis fictícios até a quantidade de pessoas informada.")
                }
                Section("Público") {
                    LabeledContent("Seguidores",value:percent(story.share))
                    Slider(value:$story.share,in:0...100,step:0.1)
                    Stepper("Ajustar em 0,1%",value:$story.share,in:0...100,step:0.1)
                    LabeledContent("Não seguidores",value:percent(100-story.share))
                }
                Section("Detalhes") {
                    CountField("Curtidas",$story.likes)
                    CountField("Respostas",$story.replies)
                    CountField("Compartilhamentos",$story.shared)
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
