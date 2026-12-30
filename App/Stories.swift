import SwiftUI
import UIKit

enum StoryPanel:Identifiable {
    case edit,guest(Int),message(Int),boost,info,mention,note,comments,share
    var id:String { String(describing:self) }
}

struct StoryHub:View {
    @Binding var p:Page
    @Environment(\.dismiss) var dismiss
    @State private var selected:UUID?
    @State private var audience = false
    @State private var activity = false
    @State private var modal:StoryPanel?
    @State private var confirm = false
    @State private var more = false
    @State private var storyMuted = false
    @State private var amount = 100
    @State private var limit = 100
    @State private var atTop = true
    @State private var opening = false
    @GestureState private var slide:CGFloat = 0
    let blue = Color(red:65/255,green:80/255,blue:246/255)
    let background = Color(red:240/255,green:242/255,blue:245/255)
    init(p:Binding<Page>) {
        _p = p
        let page = p.wrappedValue
        _selected = State(initialValue:page.initialStoryID)
        _audience = State(initialValue:true)
        _activity = State(initialValue:page.usesActivitySet)
    }
    var list:[Story] { p.activeStories }
    var position:Int { list.firstIndex { $0.id == selected } ?? 0 }
    var index:Int? {
        let id = list.first(where: { $0.id == selected })?.id ?? list.first?.id
        return p.stories.firstIndex { $0.id == id }
    }
    func add() {
        let story = Story()
        p.appendStory(story)
        selected = story.id
        modal = .edit
    }
    func show(_ value:Bool) {
        withAnimation(.easeInOut(duration:0.23)) {
            if value { audience = true }
            activity = value
        }
    }
    func step(_ delta:Int) {
        let target = position+delta
        if target >= list.count { dismiss() }
        else { selected = list[max(0,target)].id }
    }
    var body:some View {
        GeometryReader { box in
            let s = box.size.width/430
            if let i = index {
                if activity {
                    dashboard(i,s,box.size.width).transition(.move(edge:.bottom).combined(with:.opacity))
                } else {
                    playback(i,s).transition(.scale(scale:0.4).combined(with:.opacity))
                }
            } else {
                VStack(spacing:24) {
                    Button("Adicionar Story") { add() }
                    Button("Fechar") { dismiss() }
                }.frame(maxWidth:.infinity,maxHeight:.infinity)
            }
        }.preferredColorScheme(activity || index == nil ? .light : .dark)
            .background((activity || index == nil ? Color.white : .black).ignoresSafeArea())
            .buttonStyle(.plain)
            .confirmationDialog("Mais opções",isPresented:$more) {
                Button("Editar Story") { modal = .edit }
                if let i = index, p.stories[i].movie != nil {
                    Button(storyMuted ? "Ativar som" : "Silenciar vídeo") { storyMuted.toggle() }
                }
                Button("Diga algo…") { modal = .note }
                Button("Atividade") { show(true) }
                Button("Novo Story") { add() }
                Button("Excluir",role:.destructive) { confirm = true }
            }
            .confirmationDialog("Excluir este Story e suas métricas?",isPresented:$confirm,titleVisibility:.visible) {
                Button("Excluir Story",role:.destructive) {
                    if let i = index {
                        let old = position
                        p.deleteStory(at:i)
                        selected = list.isEmpty ? nil : list[min(old,list.count-1)].id
                    }
                }
            }
            .sheet(item:$modal) { panel in
                if let i = index { sheet(panel,i).preferredColorScheme(.light) }
            }
    }
    func playback(_ i:Int,_ s:CGFloat) -> some View {
        StoryPlayer(story:p.stories[i],avatar:p.avatar,total:list.count,current:position,s:s,
                    stopped:modal != nil || more || confirm,
                    advance:step,close:{ dismiss() },activity:{ show(true) },add:add,
                    more:{ more = true },open:{ modal = $0 },muted:$storyMuted)
            .id(p.stories[i].id)
    }
    @ViewBuilder func sheet(_ panel:StoryPanel,_ i:Int) -> some View {
        switch panel {
        case .edit: StoryForm(page:$p,index:i)
        case .guest(let j): GuestForm(story:$p.stories[i],index:j)
        case .message(let j):
            let guest = Binding<Spectator>(get:{ p.stories[i].person(j) },set:{ p.stories[i].people[String(j)] = $0 })
            quick("@"+guest.wrappedValue.handle,guest.message)
        case .comments:
            NavigationStack {
                let lines = p.stories[i].commentLines
                List {
                    ForEach(lines.indices,id:\.self) { j in
                        comment(p.stories[i],lines[j],1,preview:false)
                    }
                    Section("Editar comentários") {
                        Line("Um comentário por linha",$p.stories[i].note.textValue)
                        Line("Tempo exibido",$p.stories[i].commentAge.textValue)
                    }
                }.navigationTitle("Comentários").navigationBarTitleDisplayMode(.inline)
                    .toolbar { Button("Concluir") { modal = nil } }
            }
        case .note: quick("Diga algo…",$p.stories[i].note.textValue)
        case .mention: quick("Mencionar",$p.stories[i].mention.textValue)
        case .boost: boost(i)
        case .share:
            VStack(spacing:24) {
                Text("Compartilhar Story").font(.headline)
                let text = "Story simulado • @"+p.username+"\n"+p.stories[i].caption
                if let file = p.stories[i].movie {
                    ShareLink(item:Media.directory.appendingPathComponent(file),message:Text(text))
                } else if let image = Media.load(p.stories[i].image) {
                    ShareLink(item:Image(uiImage:image),message:Text(text),preview:SharePreview(text,image:Image(uiImage:image)))
                } else { ShareLink(item:text) }
                Button("Cancelar") { modal = nil }
            }.presentationDetents([.medium])
        case .info:
            VStack(alignment:.leading,spacing:14) {
                Text("Sobre os dados").font(.title2.bold())
                Text("Visualizações incluem repetições. Os gráficos mostram a participação de seguidores e não seguidores em cada total.")
                Text("Os dados são simulados. Você pode gerar a sequência a partir do primeiro Story ou editar os valores manualmente. Toque nas métricas para editar. Para adicionar uma pessoa, aumente o total e personalize a nova linha.")
                Button("Fechar") { modal = nil }
            }.padding(24).presentationDetents([.medium])
        }
    }
    func quick(_ title:String,_ text:Binding<String>) -> some View {
        NavigationStack {
            Form {
                Line(title,text)
                Text("Visível apenas na simulação. Nenhuma mensagem será enviada.").font(.footnote)
            }.navigationTitle(title).navigationBarTitleDisplayMode(.inline)
                .toolbar { Button("Concluir") { modal = nil } }
        }.presentationDetents([.medium])
    }
    func dashboard(_ i:Int,_ s:CGFloat,_ width:CGFloat) -> some View {
        let story = p.stories[i]
        return VStack(spacing:0) {
            header(s,width)
            bar(i,s)
            ScrollView {
                VStack(spacing:0) {
                    Color.clear.frame(height:0).onAppear { atTop = true }
                        .onGeometryChange(for:Bool.self) { geo in
                            geo.frame(in:.named("report")).minY >= -1
                        } action: { top in atTop = top }
                    if audience { people(story,s) }
                    else if !story.hasInsights { PendingInsights(s:s,edit:{ modal = .edit }) }
                    else {
                        Report(story:story,info:{ modal = .info },edit:{ modal = .edit },s:s)
                            .redacted(reason:opening ? .placeholder : [])
                    }
                }
            }.coordinateSpace(name:"report")
                .id(story.id.uuidString+String(audience))
                .simultaneousGesture(DragGesture(minimumDistance:18).onEnded { drag in
                    if atTop && drag.translation.height > 110 && drag.startLocation.y < 130 { show(false) }
                })
        }.foregroundStyle(Color(red:12/255,green:15/255,blue:20/255))
            .background(Color.white)
            .task(id:story.id) {
                limit = 100
                opening = true
                do { try await Task.sleep(for:.milliseconds(260)) } catch { return }
                withAnimation(.easeOut(duration:0.18)) { opening = false }
                guard let count = story.growth,count > 0 else { return }
                do { try await Task.sleep(for:.seconds(10)) } catch { return }
                if modal == nil,let current = index,p.stories[current].id == story.id,p.stories[current].growth == count {
                    p.stories[current].boost(1)
                    p.stories[current].growth = count-1
                }
            }
    }
    func header(_ s:CGFloat,_ width:CGFloat) -> some View {
        ZStack(alignment:.top) {
            background.ignoresSafeArea(edges:.top)
            carousel(s,width).padding(.top,35*s)
            HStack {
                Button { modal = .edit } label: { StoryGear(s:s).frame(width:44*s,height:44*s).contentShape(Rectangle()) }
                    .accessibilityLabel("Editar Story")
                Spacer()
                Button { if p.usesActivitySet { dismiss() } else { show(false) } } label: { StorySymbol.close.icon(24*s).frame(width:44*s,height:44*s).contentShape(Rectangle()) }
                    .accessibilityLabel(p.usesActivitySet ? "Voltar ao perfil" : "Voltar ao Story")
            }.padding(.horizontal,2*s).padding(.top,2*s)
            VStack(spacing:0) {
                Spacer()
                StoryEdge().fill(.white)
                    .overlay(StoryEdge().stroke(Color.black.opacity(0.12),lineWidth:0.8*s))
                    .frame(height:12*s)
            }.allowsHitTesting(false)
        }.frame(height:181*s)
    }
    func carousel(_ s:CGFloat,_ width:CGFloat) -> some View {
        let items = list
        let center = position
        return HStack(spacing:4*s) {
            ForEach(items) { story in
                let active = items.indices.contains(center) && items[center].id == story.id
                Button {
                    if active { show(false) }
                    else { withAnimation(.snappy) { selected = story.id } }
                } label: { Thumb(story:story,active:active,s:s) }
            }
            Button { add() } label: {
                Color.black.frame(width:56*s,height:99.5*s).overlay {
                    StorySymbol.camera.icon(24*s).foregroundStyle(.white).shadow(color:.white.opacity(0.25),radius:2*s)
                }.clipShape(RoundedRectangle(cornerRadius:8*s))
            }.accessibilityLabel("Adicionar Story")
        }.fixedSize().frame(width:width,height:128*s,alignment:.leading)
            .offset(x:width/2-(36+60*CGFloat(center))*s+slide)
            .frame(width:width).clipped().contentShape(Rectangle())
            .simultaneousGesture(DragGesture(minimumDistance:12)
                .updating($slide) { drag,state,_ in state = drag.translation.width }
                .onEnded { drag in
                    if drag.translation.height > 55 { show(false); return }
                    let offset = Int((drag.predictedEndTranslation.width/(95*s)).rounded())
                    withAnimation(.snappy) { selected = items[min(items.count-1,max(0,center-offset))].id }
                })
    }
    func bar(_ i:Int,_ s:CGFloat) -> some View {
        let ink = Color(red:12/255,green:15/255,blue:20/255)
        return HStack(spacing:0) {
            Button { audience = false } label: {
                StorySymbol.chart.icon(24*s).frame(height:48*s)
                    .overlay(alignment:.bottom) { if !audience { blue.frame(height:2*s) } }
                    .frame(width:44*s).contentShape(Rectangle())
            }.foregroundStyle(audience ? ink : blue).accessibilityLabel("Estatísticas")
            Button { audience = true } label: {
                HStack(spacing:8*s) {
                    StorySymbol.audience.icon(24*s)
                    Text(number(p.stories[i].reach)).font(.system(size:14*s,weight:.semibold))
                        .lineLimit(1).minimumScaleFactor(0.85)
                }.frame(height:48*s).contentShape(Rectangle())
                    .overlay(alignment:.bottom) { if audience { blue.frame(height:2*s) } }
                    .padding(.leading,6*s)
            }.foregroundStyle(audience ? blue : ink)
                .accessibilityLabel(number(p.stories[i].reach)+" pessoas")
            Spacer(minLength:0)
            Button { p.stories[i].featured.toggle() } label: {
                StorySymbol.highlight.icon(24*s)
                    .overlay {
                        if ActivityAssets.glyph(5) == nil {
                            Image(systemName:"star.fill").font(.system(size:8*s)).offset(y:-2*s)
                        }
                    }
                    .foregroundStyle(p.stories[i].featured ? Color.orange : ink)
                    .frame(width:40*s,height:48*s).contentShape(Rectangle())
            }.accessibilityLabel("Destaque")
            Button { confirm = true } label: {
                StorySymbol.trash.icon(24*s).frame(width:40*s,height:48*s).contentShape(Rectangle())
            }.accessibilityLabel("Excluir Story")
        }.padding(.horizontal,6*s).frame(height:49*s,alignment:.bottom).background(.white)
            .overlay(alignment:.bottom) { Divider().opacity(0.45) }
    }
    func comment(_ story:Story,_ line:String,_ s:CGFloat,preview:Bool) -> some View {
        HStack(spacing:15*s) {
            Photo(key:p.avatar,person:true).frame(width:46*s,height:46*s).clipShape(Circle())
                .overlay(Circle().strokeBorder(.gray.opacity(0.25),lineWidth:0.7*s).padding(-2*s))
            VStack(alignment:.leading,spacing:1*s) {
                HStack(spacing:4*s) {
                    Text(p.username).fontWeight(.semibold)
                    Text((story.commentAge ?? "").isEmpty ? "agora" : story.commentAge ?? "")
                        .foregroundStyle(.secondary)
                }.font(.system(size:14*s)).lineLimit(1)
                Text(line).font(.system(size:16*s)).lineLimit(preview ? 1 : nil)
            }
            Spacer(minLength:0)
        }.contentShape(Rectangle())
    }
    func people(_ story:Story,_ s:CGFloat) -> some View {
        LazyVStack(alignment:.leading,spacing:0) {
            Button { modal = .boost } label: {
                HStack(spacing:12*s) {
                    Group {
                        if ActivityAssets.glyph(8) != nil {
                            ActivityGlyph(index:8,size:24*s)
                        } else { StorySymbol.trend.icon(24*s,stroke:1.8) }
                    }.frame(width:48*s,height:48*s)
                        .overlay(Circle().strokeBorder(.gray.opacity(0.28),lineWidth:s))
                    Text("Turbinar este story").font(.system(size:14*s,weight:.semibold))
                    Spacer()
                    Image(systemName:"chevron.right").font(.system(size:13*s,weight:.medium)).foregroundStyle(.secondary)
                }.frame(height:72*s)
            }
            if story.reshareCount > 0 {
                Button { modal = .edit } label: {
                    HStack {
                        Text("Recompartilhamentos")
                        Spacer()
                        Text(number(story.reshareCount))
                    }.font(.system(size:14*s)).padding(.leading,-4*s)
                        .frame(height:41*s).contentShape(Rectangle())
                        .overlay(alignment:.bottom) { Divider().opacity(0.35).padding(.horizontal,-16*s) }
                }
            }
            if let first = story.commentLines.first {
                Button { modal = .comments } label: {
                    HStack(spacing:4*s) {
                        Text("Comentários").font(.system(size:16*s,weight:.bold))
                        Spacer()
                        Text("Ver tudo").font(.system(size:14*s,weight:.semibold))
                        Image(systemName:"chevron.right").font(.system(size:10*s,weight:.medium))
                    }.frame(height:48*s).contentShape(Rectangle())
                }
                Button { modal = .comments } label: {
                    comment(story,first,s,preview:true).frame(height:62*s)
                }
            }
            Text("Quem viu este story").font(.system(size:16*s,weight:.bold)).frame(height:48*s)
            ForEach(0..<min(limit,story.reach),id:\.self) { j in
                GuestRow(person:story.person(j),s:s,open:{ modal = .guest(j) },message:{ modal = .message(j) })
            }
            if limit < story.reach {
                Color.clear.frame(height:4).id(limit).onAppear {
                    limit = story.nextLimit(limit)
                }
            }
            Button("Adicionar pessoa") {
                if let i = index {
                    let j = p.stories[i].reach
                    p.stories[i].reach += 1
                    modal = .guest(j)
                }
            }.padding(.vertical,18)
        }.padding(.horizontal,16*s)
    }
    func boost(_ i:Int) -> some View {
        NavigationStack {
            Form {
                CountField("Pessoas adicionais",$amount)
                Text("A simulação soma uma visualização por nova pessoa. Não há anúncios nem cobrança.").font(.footnote)
                Button("Aplicar simulação") { p.stories[i].boost(amount); modal = nil }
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
        let title = story.thumbnailCount
        let font = UIFont.systemFont(ofSize:12*s,weight:.regular)
        let measured = (title as NSString).size(withAttributes:[.font:font]).width
        let layout = StoryBadgeLayout(measured:measured,scale:s)
        return Photo(key:story.image).frame(width:(active ? 72 : 56)*s,height:(active ? 128 : 99.5)*s)
            .clipped().overlay(alignment:.bottom) {
                HStack(spacing:1.5*s) {
                    StorySymbol.audience.icon(12*s,stroke:2.15)
                    Text(title).font(Font(font)).lineLimit(1).fixedSize()
                        .scaleEffect(x:layout.horizontalScale,y:1)
                        .frame(width:layout.width).offset(y:0.5*s)
                }.fixedSize().foregroundStyle(.white).frame(height:18*s)
                    .frame(width:(active ? 72 : 56)*s,height:30*s,alignment:.bottom)
                    .background(LinearGradient(colors:[.clear,.black.opacity(0.29)],startPoint:.top,endPoint:.bottom))
                    .accessibilityElement(children:.ignore).accessibilityLabel(number(story.reach)+" pessoas")
            }.overlay(alignment:.topTrailing) {
                if story.featured { Image(systemName:"star.fill").font(.caption2).foregroundStyle(.yellow).padding(4) }
            }.clipShape(RoundedRectangle(cornerRadius:8*s)).contentShape(Rectangle())
    }
}
struct GuestRow:View {
    let person:Spectator
    let s:CGFloat
    let open:()->Void
    let message:()->Void
    var body:some View {
        HStack(spacing:0) {
            Button(action:open) {
                HStack(spacing:16*s) {
                    Photo(key:person.avatar,person:true).frame(width:44*s,height:44*s).clipShape(Circle())
                        .overlay {
                            if person.ring {
                                Circle().stroke(AngularGradient(colors:[Color(red:1,green:0,blue:0.33),.orange,.yellow,.orange,.red,Color(red:1,green:0,blue:0.5),Color(red:1,green:0,blue:0.33)],center:.center),lineWidth:1.65*s).padding(-3*s)
                            }
                        }.overlay(alignment:.bottomTrailing) {
                            if person.liked {
                                Image(systemName:"heart.fill").font(.system(size:10*s)).foregroundStyle(.white)
                                    .frame(width:18*s,height:18*s).background(Color(red:1,green:0,blue:0.23),in:Circle())
                                    .overlay(Circle().stroke(.white,lineWidth:1.7*s).padding(-0.85*s)).offset(x:2*s,y:2*s)
                            } else if person.online == true {
                                Circle().fill(.green).frame(width:12*s,height:12*s).overlay(Circle().stroke(.white,lineWidth:1.5*s))
                            }
                        }
                    HStack(spacing:4*s) {
                        Text(person.handle).lineLimit(1).font(.system(size:14*s,weight:.semibold))
                        if person.verified == true { Image(systemName:"checkmark.seal.fill").foregroundStyle(.blue).font(.caption) }
                    }
                    Spacer(minLength:0)
                }.contentShape(Rectangle())
            }
            Button(action:open) {
                StoryDots(s:s).frame(width:40*s,height:44*s).contentShape(Rectangle())
            }.accessibilityLabel("Opções de "+person.handle)
            Button(action:message) {
                Group {
                    if person.message.isEmpty && ActivityAssets.glyph(9) != nil {
                        ActivityGlyph(index:9,size:24*s)
                    } else if person.message.isEmpty { StorySymbol.plane.icon(24*s,stroke:1.85) }
                    else { Image(systemName:"paperplane.fill").font(.system(size:20*s)) }
                }.frame(width:40*s,height:44*s).contentShape(Rectangle())
            }.accessibilityLabel("Mensagem para "+person.handle)
        }.padding(.trailing,-8*s).frame(height:60*s)
    }
}
