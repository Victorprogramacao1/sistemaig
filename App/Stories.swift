import SwiftUI

enum StoryPanel:Identifiable {
    case edit,preview,guest(Int),boost,info
    var id:String { String(describing:self) }
}

struct StoryHub:View {
    @Binding var p:Page
    @Environment(\.dismiss) var dismiss
    @State private var selected:UUID?
    @State private var audience = false
    @State private var modal:StoryPanel?
    @State private var confirm = false
    @State private var limit = 50
    @State private var amount = 100
    var index:Int? {
        p.stories.firstIndex { $0.id == selected } ?? p.stories.indices.last
    }
    func add() {
        let story = Story()
        p.stories.append(story)
        selected = story.id
        modal = .edit
    }
    var body:some View {
        GeometryReader { box in
            VStack(spacing:0) {
                header(box.size.width)
                if let i = index {
                    bar(i)
                    ScrollView {
                        if audience { people(p.stories[i]) }
                        else { Report(story:p.stories[i],info:{ modal = .info },edit:{ modal = .edit }) }
                    }.id(p.stories[i].id.uuidString+String(audience))
                } else {
                    Spacer()
                    Button("Adicionar Story") { add() }
                    Spacer()
                }
            }
        }.preferredColorScheme(.light).buttonStyle(.plain)
            .confirmationDialog("Excluir este Story e suas métricas?",isPresented:$confirm,titleVisibility:.visible) {
                Button("Excluir Story",role:.destructive) {
                    if let i = index { p.stories.remove(at:i); selected = p.stories.last?.id }
                }
            }.sheet(item:$modal) { panel in
                if let i = index {
                    switch panel {
                    case .edit: StoryForm(story:$p.stories[i])
                    case .guest(let j): GuestForm(story:$p.stories[i],index:j)
                    case .preview: StoryPreview(story:p.stories[i],handle:p.username)
                    case .boost: boost(i)
                    case .info:
                        VStack(alignment:.leading,spacing:14) {
                            Text("Sobre os dados").font(.title2.bold())
                            Text("Pessoas são os perfis que viram o Story. Visualizações incluem repetições. O gráfico divide as visualizações entre seguidores e não seguidores.")
                            Text("Todos os dados são simulados. Toque nas métricas para editar.")
                            Button("Fechar") { modal = nil }
                        }.padding(24).presentationDetents([.medium])
                    }
                }
            }
    }
    func header(_ width:CGFloat) -> some View {
        let s = min(1.05,width/430)
        return VStack(spacing:0) {
            HStack {
                Button { modal = .edit } label: { Image(systemName:"gearshape").frame(width:44,height:40) }
                    .disabled(index == nil).accessibilityLabel("Editar Story")
                Spacer()
                Text("SIMULAÇÃO").font(.caption2.bold()).tracking(1).foregroundStyle(.secondary)
                Spacer()
                Button { dismiss() } label: { Image(systemName:"xmark").frame(width:44,height:40) }
            }.font(.system(size:21,weight:.medium)).padding(.horizontal,5)
            ScrollViewReader { proxy in
                ScrollView(.horizontal,showsIndicators:false) {
                    HStack(spacing:5*s) {
                        ForEach(p.stories) { story in
                            let active = story.id == (selected ?? p.stories.last?.id)
                            Button {
                                if active { modal = .preview }
                                else { selected = story.id; limit = 50 }
                            } label: {
                                Thumb(story:story,active:active,s:s)
                            }.id(story.id)
                        }
                        Button { add() } label: {
                            Color.black.frame(width:56*s,height:100*s).overlay {
                                Image(systemName:"camera").font(.title2).foregroundStyle(.white)
                            }.cornerRadius(8)
                        }.accessibilityLabel("Adicionar Story")
                    }.frame(height:130*s).padding(.horizontal,max(0,width/2-36*s))
                }.onAppear {
                    if let i = index { proxy.scrollTo(p.stories[i].id,anchor:.center) }
                }.onChange(of:selected) { _, id in
                    if let id { withAnimation { proxy.scrollTo(id,anchor:.center) } }
                }
            }
            Rectangle().fill(.white).frame(width:16,height:16).rotationEffect(.degrees(45)).offset(y:10)
        }.background(Color(red:0.935,green:0.944,blue:0.96).ignoresSafeArea(edges:.top)).clipped()
    }
    func bar(_ i:Int) -> some View {
        HStack(spacing:16) {
            Button { audience = false } label: { Image(systemName:"chart.bar").frame(height:46) }
                .foregroundStyle(audience ? Color.black : Color.indigo)
                .overlay(alignment:.bottom) { if !audience { Color.indigo.frame(height:2) } }
                .accessibilityLabel("Estatísticas")
            Button { audience = true } label: {
                HStack { Image(systemName:"person.2"); Text(number(p.stories[i].reach)).font(.subheadline.bold()) }.frame(height:46)
            }.foregroundStyle(audience ? Color.indigo : Color.black)
                .overlay(alignment:.bottom) { if audience { Color.indigo.frame(height:2) } }
            Spacer()
            Button { p.stories[i].featured.toggle() } label: {
                Image(systemName:p.stories[i].featured ? "star.fill" : "star")
                    .foregroundStyle(p.stories[i].featured ? Color.orange : Color.black)
            }.accessibilityLabel("Destaque")
            Button { confirm = true } label: { Image(systemName:"trash") }.accessibilityLabel("Excluir Story")
        }.font(.system(size:21,weight:.medium)).padding(.horizontal,17).background(.white)
            .overlay(alignment:.bottom) { Divider() }
    }
    func people(_ story:Story) -> some View {
        LazyVStack(alignment:.leading,spacing:0) {
            Button { modal = .boost } label: {
                HStack(spacing:12) {
                    Image(systemName:"chart.line.uptrend.xyaxis").frame(width:44,height:44).overlay(Circle().stroke(.gray.opacity(0.28)))
                    Text("Turbinar este story").font(.subheadline.bold())
                    Spacer()
                    Image(systemName:"chevron.right").foregroundStyle(.secondary)
                }.padding(.vertical,10)
            }
            HStack {
                Text("Quem viu este story").font(.headline)
                Spacer()
                Button {
                    if let i = index {
                        let j = p.stories[i].reach
                        p.stories[i].reach += 1
                        modal = .guest(j)
                    }
                } label: { Image(systemName:"person.badge.plus").frame(width:40,height:40) }
            }.padding(.top,7)
            ForEach(0..<min(limit,story.reach),id:\.self) { j in
                GuestRow(person:story.person(j),open:{ modal = .guest(j) })
            }
            if limit < story.reach { Button("Mostrar mais") { limit += 50 }.padding() }
        }.padding(.horizontal,16)
    }
    func boost(_ i:Int) -> some View {
        NavigationStack {
            Form {
                CountField("Pessoas adicionais",$amount)
                Text("A simulação soma uma visualização por nova pessoa. Não há anúncios nem cobrança.").font(.footnote)
                Button("Aplicar simulação") {
                    p.stories[i].boost(amount)
                    modal = nil
                }
            }.navigationTitle("Turbinar Story").navigationBarTitleDisplayMode(.inline)
                .toolbar { Button("Cancelar") { modal = nil } }
        }.presentationDetents([.medium])
    }
}
struct Thumb:View {
    let story:Story
    let active:Bool
    let s:CGFloat
    var body:some View {
        Photo(key:story.image).frame(width:(active ? 72 : 56)*s,height:(active ? 128 : 100)*s)
            .clipped().overlay(alignment:.bottom) {
                Label(number(story.reach),systemImage:"person.2").font(.system(size:12*s,weight:.medium))
                    .lineLimit(1).minimumScaleFactor(0.45).foregroundStyle(.white)
                    .padding(3).frame(maxWidth:.infinity).background(LinearGradient(colors:[.clear,.black.opacity(0.65)],startPoint:.top,endPoint:.bottom))
            }.overlay(alignment:.topTrailing) {
                if story.featured { Image(systemName:"star.fill").font(.caption2).foregroundStyle(.yellow).padding(4) }
            }.clipShape(RoundedRectangle(cornerRadius:8)).contentShape(Rectangle())
    }
}
struct GuestRow:View {
    let person:Spectator
    let open:()->Void
    var body:some View {
        HStack(spacing:13) {
            Button(action:open) {
                HStack(spacing:14) {
                    ZStack {
                        if person.avatar.isEmpty {
                            Circle().fill(Color.indigo.opacity(0.12))
                            Text(String(person.handle.prefix(1)).uppercased()).bold().foregroundStyle(.indigo)
                        } else { Photo(key:person.avatar,person:true) }
                    }.frame(width:42,height:42).clipShape(Circle()).overlay {
                        if person.ring { Circle().stroke(LinearGradient(colors:[.pink,.orange],startPoint:.top,endPoint:.bottom),lineWidth:2).padding(-3) }
                    }
                    Text(person.handle).lineLimit(1).font(.system(size:14,weight:.semibold))
                    if person.liked { Image(systemName:"heart.fill").foregroundStyle(.red).font(.caption) }
                    Spacer()
                }.contentShape(Rectangle())
            }
            Button(action:open) { Image(systemName:"ellipsis").frame(width:30,height:44) }
            Button(action:open) { Image(systemName:person.message.isEmpty ? "paperplane" : "paperplane.fill").font(.title3) }
        }.frame(height:59)
    }
}
struct StoryPreview:View {
    let story:Story
    let handle:String
    @Environment(\.dismiss) var dismiss
    var body:some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let photo = Media.load(story.image) { Image(uiImage:photo).resizable().scaledToFit() }
            VStack {
                HStack {
                    Text("SIMULAÇÃO • @"+handle).font(.caption.bold())
                    Spacer()
                    Button("Fechar") { dismiss() }
                }
                Spacer()
                Text(story.caption).font(.title3.bold()).shadow(radius:3)
                HStack { Label(number(story.views),systemImage:"eye"); Spacer(); Label(number(story.likes),systemImage:"heart") }
            }.padding()
        }.foregroundStyle(.white)
    }
}
