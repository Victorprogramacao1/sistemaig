import SwiftUI
import PhotosUI

struct DMChat:View {
    @Binding var page:Page
    let id:UUID
    @Environment(\.dismiss) private var dismiss
    @FocusState private var typing:Bool
    @State private var draft = ""
    @State private var contact = false
    @State private var editor:DMLine?
    @State private var camera = false
    @State private var photo:PhotosPickerItem?
    @State private var recording = false
    @State private var failed = false
    @State private var call:DMCall?
    @State private var deleting:DMLine?
    @State private var viewing:String?
    @StateObject private var voice = DMVoice()

    private var thread:DMThread { page.inbox.first { $0.id == id } ?? DMThread(id:id) }
    private func save(_ line:DMLine) {
        var updated = thread
        let fresh = !updated.lines.contains { $0.id == line.id }
        updated.save(line)
        page.put(updated,first:fresh)
        if fresh { draft = "" }
    }
    private func sendPhoto(_ image:UIImage?) async {
        guard let image,let reduced = await image.byPreparingThumbnail(ofSize:CGSize(width:1920,height:1920)),
              let data = reduced.jpegData(compressionQuality:0.92) else { failed = true; return }
        do {
            let name = "sim-"+UUID().uuidString+".jpg"
            try data.write(to:Media.directory.appendingPathComponent(name),options:.atomic)
            save(DMLine(text:draft,photo:name))
        } catch { failed = true }
    }
    var body:some View {
        GeometryReader { geo in
            let scale = min(1,geo.size.width/430)
            VStack(spacing:0) {
                history(geo.size.width,geo.safeAreaInsets.top)
                composer(scale)
                    .padding(.horizontal,8).padding(.bottom,8)
            }
            .overlay(alignment:.top) { header(scale,geo.safeAreaInsets.top) }
            .overlay {
                if let viewing,let image = Media.load(viewing) {
                    Color.black.ignoresSafeArea()
                    Image(uiImage:image).resizable().scaledToFit()
                    VStack {
                        HStack { Spacer(); Button("Fechar") { self.viewing = nil }.padding() }
                        Spacer()
                    }.foregroundStyle(.white)
                }
            }
        }
        .background(.white).foregroundStyle(dmInk).buttonStyle(.plain)
        .preferredColorScheme(.light)
        .sheet(isPresented:$contact) { ContactEditor(value:thread) { page.put($0) } }
        .sheet(item:$editor) { line in DMLineEditor(line:line,save:save) }
        .sheet(isPresented:$recording) { VoicePanel { save(DMLine(audio:$0)) } }
        .fullScreenCover(item:$call) { kind in LocalCall(thread:thread,kind:kind) }
        .fullScreenCover(isPresented:$camera) {
            Capture { image in
                camera = false
                if let image { Task { await sendPhoto(image) } }
            }.ignoresSafeArea()
        }
        .onChange(of:photo) { _,item in
            guard let item else { return }
            Task {
                defer { photo = nil }
                let data = try? await item.loadTransferable(type:Data.self)
                await sendPhoto(data.flatMap { UIImage(data:$0) })
            }
        }
        .alert("Não foi possível abrir a mídia",isPresented:$failed) { Button("OK") {} }
        .alert("Excluir mensagem?",isPresented:Binding(get:{ deleting != nil },set:{ if !$0 { deleting = nil } }),
               presenting:deleting) { line in
            Button("Excluir",role:.destructive) {
                var value = thread
                value.remove(line)
                voice.stop()
                page.put(value)
            }
            Button("Cancelar",role:.cancel) {}
        }
        .onDisappear { voice.stop() }
    }

    private func glass(_ symbol:String,_ label:String,_ s:CGFloat,action:@escaping ()->Void) -> some View {
        Button(action:action) {
            Image(systemName:symbol).font(.system(size:22*s,weight:.medium))
                .frame(width:44*s,height:44*s).background(.ultraThinMaterial,in:Circle())
                .overlay(Circle().strokeBorder(.gray.opacity(0.25),lineWidth:0.5))
                .contentShape(Circle())
        }.accessibilityLabel(label)
    }
    private func header(_ s:CGFloat,_ top:CGFloat) -> some View {
        HStack(spacing:0) {
            glass("chevron.left","Voltar",s) { dismiss() }.padding(.trailing,8*s)
            Button { contact = true } label: {
                HStack(spacing:6*s) {
                    Photo(key:thread.avatar,person:true).frame(width:32*s,height:32*s)
                        .clipShape(Circle()).frame(width:40*s,height:40*s)
                        .overlay(Circle().strokeBorder(Color.gray.opacity(0.25),lineWidth:1.7*s))
                    VStack(alignment:.leading,spacing:1*s) {
                        Text(thread.name).font(.system(size:17*s,weight:.bold))
                        if !thread.subtitle.isEmpty { Text(thread.subtitle).font(.system(size:12*s)) }
                    }.lineLimit(1).frame(maxWidth:.infinity,alignment:.leading)
                }.contentShape(Rectangle())
            }
            HStack(spacing:12*s) {
                glass("phone","Chamada de áudio",s) { call = .audio }
                glass("video","Chamada de vídeo",s) { call = .video }
                glass("tag","Etiqueta",s) { contact = true }.overlay {
                    if thread.tagDot { Circle().fill(dmBlue).frame(width:8*s,height:8*s).offset(x:12*s,y:-8*s).allowsHitTesting(false) }
                }
            }
        }.padding(.leading,20*s).padding(.trailing,16*s).padding(.top,6*s)
            .background {
                Rectangle().fill(.ultraThinMaterial)
                    .padding(.top,-top).padding(.bottom,-25)
                    .mask(LinearGradient(stops:[.init(color:.black,location:0.64),.init(color:.clear,location:1)],startPoint:.top,endPoint:.bottom)
                            .padding(.top,-top).padding(.bottom,-25))
                    .allowsHitTesting(false)
            }
    }
    private func history(_ width:CGFloat,_ top:CGFloat) -> some View {
        let value = thread
        let rows = value.lines
        return ScrollViewReader { reader in
            ScrollView(showsIndicators:false) {
                LazyVStack(spacing:0) {
                    Color.clear.frame(height:top+62)
                    ForEach(Array(rows.enumerated()),id:\.element.id) { i,line in
                        let before = i > 0 && line.joins(rows[i-1])
                        let after = i+1 < rows.count && rows[i+1].joins(line)
                        if !line.stamp.isEmpty {
                            Text(line.stamp).font(.system(size:12)).foregroundStyle(dmGray).frame(height:50)
                        } else if i > 0 { Color.clear.frame(height:before ? 2 : 12) }
                        DMRow(line:line,before:before,after:after,avatar:value.avatar,
                              width:width,progress:Double(i)/Double(max(1,rows.count-2)),
                              playing:voice.playing == line.audio && !line.audio.isEmpty) {
                            if !line.audio.isEmpty {
                                do { try voice.play(line.audio) } catch { failed = true }
                            } else if !line.photo.isEmpty { viewing = line.photo }
                            else { typing = false }
                        }
                        .contextMenu {
                            Button("Editar",systemImage:"pencil") { editor = line }
                            Button("Trocar remetente",systemImage:"arrow.left.arrow.right") {
                                var copy = line
                                copy.mine.toggle()
                                save(copy)
                            }
                            if !line.text.isEmpty {
                                Button("Copiar",systemImage:"doc.on.doc") { UIPasteboard.general.string = line.text }
                            }
                            Button("Excluir",systemImage:"trash",role:.destructive) { deleting = line }
                        }
                    }
                    if !value.seen.isEmpty {
                        Text(value.seen).font(.system(size:12)).foregroundStyle(dmGray)
                            .frame(maxWidth:.infinity,alignment:.trailing).padding(.trailing,21).padding(.top,6)
                    }
                    Color.clear.frame(height:9).id("end")
                }.frame(maxWidth:.infinity)
            }.defaultScrollAnchor(.bottom).scrollDismissesKeyboard(.interactively)
                .ignoresSafeArea(.container,edges:.top)
                .onChange(of:rows.last?.id) { _,_ in withAnimation { reader.scrollTo("end",anchor:.bottom) } }
                .onChange(of:typing) { _,on in if on { reader.scrollTo("end",anchor:.bottom) } }
        }
    }
    private func tool(_ symbol:String,_ s:CGFloat) -> some View {
        Image(systemName:symbol).font(.system(size:22*s,weight:.medium))
            .frame(width:39*s,height:44).contentShape(Rectangle())
    }
    private func composer(_ s:CGFloat) -> some View {
        let clean = draft.trimmingCharacters(in:.whitespacesAndNewlines)
        return HStack(alignment:.bottom,spacing:0) {
            Button {
                if UIImagePickerController.isSourceTypeAvailable(.camera) { camera = true }
                else { failed = true }
            } label: {
                Image(systemName:"camera.fill").font(.system(size:19)).foregroundStyle(.white)
                    .frame(width:34,height:34).background(Color.indigo,in:Circle()).frame(width:44,height:44)
            }.accessibilityLabel("Câmera")
            TextField("Mensagem...",text:$draft,axis:.vertical).focused($typing)
                .font(.system(size:16)).lineLimit(1...5).padding(.vertical,11)
                .frame(minHeight:44).padding(.leading,4)
            if clean.isEmpty {
                Button { voice.stop(); recording = true } label: { tool("mic",s) }.accessibilityLabel("Áudio")
                PhotosPicker(selection:$photo,matching:.images) { tool("photo",s) }.accessibilityLabel("Fotos")
                Menu {
                    ForEach(["❤️","😂","🔥","👏","🤝","😍","👍"],id:\.self) { emoji in
                        Button(emoji) { save(DMLine(text:emoji)) }
                    }
                } label: { tool("ellipsis.bubble",s) }.accessibilityLabel("Emojis")
            } else {
                Button { save(DMLine(text:clean)) } label: {
                    tool("arrow.up.circle.fill",s).foregroundStyle(Color.indigo)
                }.accessibilityLabel("Enviar")
            }
            Menu {
                Button("Adicionar recebida",systemImage:"arrow.down.left") { editor = DMLine(text:draft,mine:false) }
                Button("Adicionar enviada",systemImage:"arrow.up.right") { editor = DMLine(text:draft) }
                Button("Editar conversa",systemImage:"pencil") { contact = true }
            } label: { tool("plus.circle",s) }.accessibilityLabel("Mais")
        }.padding(.trailing,12*s).background(Color(white:0.965),in:RoundedRectangle(cornerRadius:22))
    }
}

private struct DMRow:View {
    let line:DMLine
    let before,after:Bool
    let avatar:String
    let width:CGFloat
    let progress:Double
    let playing:Bool
    let tap:()->Void
    private func tint(_ t:Double) -> Color {
        let k = min(1,max(0,t))
        return Color(red:0.67-0.29*k,green:0.245,blue:0.79+0.18*k)
    }
    private var corners:UnevenRoundedRectangle {
        UnevenRoundedRectangle(topLeadingRadius:!line.mine && before ? 4 : 20,
                               bottomLeadingRadius:!line.mine && after ? 4 : 20,
                               bottomTrailingRadius:line.mine && after ? 4 : 20,
                               topTrailingRadius:line.mine && before ? 4 : 20,style:.circular)
    }
    @ViewBuilder private var content:some View {
        if line.isEmoji && line.photo.isEmpty && line.audio.isEmpty {
            Text(line.text).font(.system(size:48)).frame(height:58)
        } else {
            VStack(alignment:.leading,spacing:0) {
                if !line.photo.isEmpty,let image = Media.load(line.photo,small:true) {
                    Image(uiImage:image).resizable().scaledToFit().frame(maxWidth:width*0.65,maxHeight:340)
                }
                if !line.audio.isEmpty {
                    Label(playing ? "Parar áudio" : "Ouvir áudio",systemImage:playing ? "stop.circle" : "play.circle")
                        .padding(.horizontal,12).padding(.vertical,10)
                }
                if !line.text.isEmpty {
                    Text(verbatim:line.text).font(.system(size:16)).fixedSize(horizontal:false,vertical:true)
                        .padding(.horizontal,12).padding(.vertical,10)
                }
            }.foregroundStyle(line.mine ? Color.white : dmInk)
                .background {
                    if line.mine {
                        LinearGradient(colors:[tint(progress-0.045),tint(progress+0.045)],startPoint:.top,endPoint:.bottom)
                    } else { dmPale }
                }.clipShape(corners)
        }
    }
    var body:some View {
        HStack(alignment:.bottom,spacing:0) {
            if line.mine { Spacer(minLength:0) }
            else {
                Photo(key:avatar,person:true).frame(width:28,height:28).clipShape(Circle())
                    .opacity(after ? 0 : 1).padding(.leading,8).padding(.trailing,12)
            }
            content.frame(maxWidth:width*0.742,alignment:line.mine ? .trailing : .leading)
                .onTapGesture(perform:tap)
            if !line.mine { Spacer(minLength:0) }
        }.padding(.horizontal,8)
    }
}

private struct DMLineEditor:View {
    @State var line:DMLine
    let save:(DMLine)->Void
    @Environment(\.dismiss) private var dismiss
    var body:some View {
        NavigationStack {
            Form {
                Picker("Mensagem",selection:$line.mine) {
                    Text("Recebida").tag(false)
                    Text("Enviada").tag(true)
                }.pickerStyle(.segmented)
                Line("Texto",$line.text)
                if line.audio.isEmpty { ImageField(key:$line.photo) }
                Line("Data ou horário acima da mensagem",$line.stamp)
                Toggle("Iniciar outro grupo",isOn:$line.separate)
            }.navigationTitle("Mensagem").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement:.cancellationAction) { Button("Cancelar") { dismiss() } }
                    ToolbarItem(placement:.confirmationAction) {
                        Button("Salvar") { save(line); dismiss() }
                            .disabled(line.text.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty && line.audio.isEmpty && line.photo.isEmpty)
                    }
                }
        }.tint(.blue)
    }
}
