import SwiftUI

let dmBlue = Color(red:0.32,green:0.39,blue:0.98)
let dmGray = Color(red:0.41,green:0.44,blue:0.47)
let dmPale = Color(red:0.937,green:0.946,blue:0.96)
let dmInk = Color(red:0.045,green:0.063,blue:0.075)
let dmFolders = ["Tudo","Principal","Geral","Pedidos"]

struct InboxView: View {
    @Binding var page:Page
    let s:CGFloat
    @State private var folder = 0
    @State private var current:DMThread?
    @State private var edit:DMThread?
    @State private var deleting:DMThread?
    @State private var note:DMNote?
    @State private var ownNote = false

    private func newThread() { edit = DMThread(folder:max(1,folder)) }
    private func open(_ item:DMThread) {
        var value = item
        if value.unread { value.unread = false; page.put(value) }
        current = value
    }

    var body:some View {
        ScrollView {
            LazyVStack(spacing:0) {
                notesRow
                HStack(spacing:13*s) {
                    ForEach(0..<4,id:\.self) { i in chip(i) }
                }.padding(.top,26*s).padding(.bottom,19*s)
                ForEach(page.filtered(folder)) { item in
                    Button { open(item) } label: { row(item) }
                        .contextMenu {
                            Button("Editar conversa",systemImage:"pencil") { edit = item }
                            Button(item.unread ? "Marcar como lida" : "Marcar como não lida",systemImage:"envelope") {
                                var value = item
                                value.unread.toggle()
                                page.put(value)
                            }
                            Button("Nova conversa",systemImage:"square.and.pencil") { newThread() }
                            Button("Excluir conversa",systemImage:"trash",role:.destructive) { deleting = item }
                        }
                }
                Button("Nova conversa",systemImage:"square.and.pencil") { newThread() }
                    .foregroundStyle(dmBlue).padding()
            }.padding(.bottom,150*s)
        }
        .foregroundStyle(dmInk)
        .overlay(alignment:.top) {
            Rectangle().fill(.ultraThinMaterial).frame(height:105*s)
                .mask(LinearGradient(colors:[.black,.black,.clear],startPoint:.top,endPoint:.bottom))
                .allowsHitTesting(false)
        }
        .fullScreenCover(item:$current) { item in
            DMChat(page:$page,id:item.id)
        }
        .sheet(item:$edit) { item in
            ContactEditor(value:item) { page.put($0) }
        }
        .sheet(item:$note) { value in
            DMNoteEditor(value:value,page:$page,own:ownNote)
        }
        .alert("Excluir a conversa?",isPresented:Binding(get:{ deleting != nil },set:{ if !$0 { deleting = nil } }),
               presenting:deleting) { item in
            Button("Excluir",role:.destructive) { page.deleteThread(item.id) }
            Button("Cancelar",role:.cancel) {}
        }
    }

    private func noteIcon(_ key:String,_ title:String,_ own:Bool) -> some View {
        VStack(spacing:7*s) {
            Photo(key:key,person:true).frame(width:130*s,height:130*s).clipShape(Circle())
                .blur(radius:9*s).frame(height:102*s,alignment:.bottom)
            Text(title).font(.system(size:20*s)).lineLimit(1).foregroundStyle(own ? dmGray : dmInk)
        }.frame(width:180*s,height:133*s)
    }
    private var notesRow:some View {
        ScrollView(.horizontal,showsIndicators:false) {
            HStack(spacing:15*s) {
                Button {
                    ownNote = true
                    note = DMNote(name:"Sua nota",avatar:page.avatar,text:page.note)
                } label: { noteIcon(page.avatar,"Sua nota",true) }
                .contextMenu {
                    Button("Nova conversa") { newThread() }
                    Button("Adicionar nota") { ownNote = false; note = DMNote() }
                }
                ForEach(page.notes ?? []) { item in
                    Button { ownNote = false; note = item } label: { noteIcon(item.avatar,item.name,false) }
                }
                Button("Adicionar nota",systemImage:"plus") { ownNote = false; note = DMNote() }
                    .foregroundStyle(dmBlue).padding(.top,74*s)
            }.padding(.horizontal,10*s)
        }
    }

    private func chip(_ i:Int) -> some View {
        let count = page.filtered(i).filter { $0.unread }.count
        let active = i == folder
        let width:CGFloat = [145,182,149,140][i]
        return Button { folder = i } label: {
            HStack(spacing:0) {
                if count > 0 { Circle().fill(dmBlue).frame(width:10*s,height:10*s).padding(.trailing,10*s) }
                Text(dmFolders[i])
                if count > 0 { Text(" "+String(count)).foregroundStyle(active ? dmBlue : dmGray) }
            }.font(.system(size:20*s,weight:.semibold)).lineLimit(1).minimumScaleFactor(0.8)
                .foregroundStyle(active ? dmBlue : dmInk)
                .padding(.horizontal,5*s).frame(width:width*s,height:54*s)
                .background(active ? Color(red:0.91,green:0.94,blue:0.99) : dmPale,in:RoundedRectangle(cornerRadius:13*s))
        }.accessibilityAddTraits(active ? .isSelected : [])
    }

    private func row(_ item:DMThread) -> some View {
        HStack(spacing:12*s) {
            Photo(key:item.avatar,person:true).frame(width:92*s,height:92*s).clipShape(Circle())
                .frame(width:108*s,height:108*s)
                .overlay {
                    if item.ring == 1 { Circle().strokeBorder(.gray.opacity(0.23),lineWidth:3*s) }
                    if item.ring == 2 {
                        Circle().strokeBorder(LinearGradient(colors:[.purple,.pink,.red,.orange,.yellow],startPoint:.topTrailing,endPoint:.bottomLeading),lineWidth:4*s)
                    }
                }.overlay {
                    if item.online {
                        Circle().fill(Color.green).frame(width:22*s,height:22*s)
                            .overlay(Circle().strokeBorder(.white,lineWidth:3*s)).offset(x:33*s,y:33*s)
                    }
                }
            VStack(alignment:.leading,spacing:4*s) {
                HStack(spacing:6*s) {
                    Text(item.name).fontWeight(item.unread ? .semibold : .regular)
                    if item.verified {
                        Image(systemName:"checkmark.seal.fill").symbolRenderingMode(.palette)
                            .foregroundStyle(.white,Color(red:0,green:0.60,blue:1)).font(.system(size:20*s))
                    }
                }
                HStack(spacing:0) {
                    Text(item.preview).foregroundStyle(item.unread ? dmInk : dmGray).fontWeight(item.unread ? .semibold : .regular)
                    if !item.age.isEmpty { Text(" · "+item.age).foregroundStyle(dmGray).layoutPriority(1) }
                }
                if !item.label.isEmpty {
                    if item.label == "Lead" {
                        Label(item.label,systemImage:"atom").font(.system(size:20*s,weight:.semibold)).foregroundStyle(.purple)
                    } else { Text(item.label).font(.system(size:20*s)).foregroundStyle(dmGray) }
                }
            }.font(.system(size:23*s)).lineLimit(1)
            Spacer(minLength:0)
            if item.unread { Circle().fill(dmBlue).frame(width:13*s,height:13*s) }
        }.padding(.leading,19*s).padding(.trailing,27*s).frame(height:118.6*s).contentShape(Rectangle())
    }
}

struct ContactEditor:View {
    @State var value:DMThread
    let save:(DMThread)->Void
    @Environment(\.dismiss) private var dismiss
    var body:some View {
        NavigationStack {
            Form {
                Section("Contato") {
                    ImageField(key:$value.avatar,avatar:true)
                    Line("Nome ou usuário",$value.name)
                    Line("Subtítulo",$value.subtitle)
                    Picker("Pasta",selection:$value.folder) {
                        ForEach(1...3,id:\.self) { i in Text(dmFolders[i]).tag(i) }
                    }
                    Picker("Anel",selection:$value.ring) {
                        Text("Sem anel").tag(0)
                        Text("Cinza").tag(1)
                        Text("Colorido").tag(2)
                    }
                    Toggle("Online",isOn:$value.online)
                    Toggle("Verificado",isOn:$value.verified)
                }
                Section("Mensagens") {
                    Line("Prévia da conversa",$value.preview)
                    Line("Tempo na lista",$value.age)
                    Line("Confirmação de leitura",$value.seen)
                    Line("Etiqueta",$value.label)
                    Toggle("Indicador na etiqueta",isOn:$value.tagDot)
                    Toggle("Não lida",isOn:$value.unread)
                }
            }.navigationTitle("Conversa").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement:.cancellationAction) { Button("Cancelar") { dismiss() } }
                    ToolbarItem(placement:.confirmationAction) {
                        Button("Salvar") { save(value); dismiss() }.disabled(value.name.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty)
                    }
                }
        }.tint(.blue)
    }
}

private struct DMNoteEditor:View {
    @State var value:DMNote
    @Binding var page:Page
    let own:Bool
    @Environment(\.dismiss) private var dismiss
    var body:some View {
        NavigationStack {
            Form {
                if !own {
                    ImageField(key:$value.avatar,avatar:true)
                    Line("Nome",$value.name)
                }
                Line("Nota",$value.text)
                if !own && (page.notes ?? []).contains(where:{ $0.id == value.id }) {
                    Button("Remover nota",role:.destructive) {
                        page.notes?.removeAll { $0.id == value.id }
                        dismiss()
                    }
                }
            }.navigationTitle(own ? "Sua nota" : "Nota").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement:.cancellationAction) { Button("Cancelar") { dismiss() } }
                    ToolbarItem(placement:.confirmationAction) {
                        Button("Salvar") {
                            if own { page.note = value.text }
                            else if let i = page.notes?.firstIndex(where:{ $0.id == value.id }) { page.notes?[i] = value }
                            else { page.notes = (page.notes ?? []) + [value] }
                            dismiss()
                        }.disabled(value.name.isEmpty)
                    }
                }
        }.tint(.blue)
    }
}
