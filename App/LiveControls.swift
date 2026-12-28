import SwiftUI
import PhotosUI

extension Live {
    func controls(_ s:CGFloat,_ height:CGFloat) -> some View {
        let joined = room.notice.isEmpty && !composing ? page.arrival(at:room.elapsed) : nil
        return VStack(spacing:0) {
            header(s)
            ZStack(alignment:.topTrailing) {
                VStack(alignment:.leading,spacing:10*s) {
                    Spacer(minLength:0)
                    if room.elapsed >= 4 || room.chat.sent > 0 {
                        cards(s)
                        if room.showChat && (page.liveFrame != true || joined == nil || room.chat.rows.last?.host == true) { comments(s,height) }
                    }
                    if let guest = joined {
                        arrivalRow(guest,s)
                    }
                    if !room.notice.isEmpty {
                        notice(room.notice,s)
                    } else if page.studio && room.elapsed < 4 && room.chat.sent == 0 {
                        notice("Estamos avisando seus seguidores que você começou uma live.",s)
                    }
                }.padding(.horizontal,17*s).padding(.bottom,14*s)
                    .frame(maxWidth:.infinity,alignment:.leading)
                if page.studio && !composing {
                    tools(s,min(81*s,max(34,(height-188*s)/8)))
                }
            }
        }
    }
    func arrivalRow(_ guest:Spectator,_ s:CGFloat) -> some View {
        HStack(spacing:14*s) {
            Photo(key:guest.avatar,person:true).frame(width:54*s,height:54*s).clipShape(Circle())
            Text(guest.handle+" entrou").font(.system(size:23*s,weight:.semibold))
                .lineLimit(1).minimumScaleFactor(0.68)
            Spacer(minLength:0)
        }.padding(.leading,10*s).shadow(color:.black.opacity(0.5),radius:2)
            .transition(.move(edge:.bottom).combined(with:.opacity))
    }
    func header(_ s:CGFloat) -> some View {
        HStack(spacing:0) {
            Button { show(.settings) } label: {
                HStack(spacing:0) {
                    Photo(key:page.avatar,person:true).frame(width:53*s,height:53*s).clipShape(Circle())
                    Text(page.hostName()).font(.system(size:24*s,weight:.semibold)).lineLimit(1)
                        .minimumScaleFactor(0.62).padding(.leading,20*s)
                    Image(systemName:"chevron.down").font(.system(size:19*s,weight:.semibold)).padding(.leading,11*s)
                }.frame(maxWidth:.infinity,alignment:.leading).contentShape(Rectangle())
            }
            Button { show(.viewers) } label: {
                Text(page.displayBadge).font(.system(size:21*s,weight:.semibold))
                    .frame(width:110*s,height:43*s)
                    .background(Color(red:1,green:0,blue:0.39),in:Capsule())
            }
            if room.showCount {
                Button { show(.viewers) } label: {
                    HStack(spacing:5*s) {
                        LiveEye().frame(width:17*s,height:14*s)
                        Text(page.formatted(viewers)).font(.system(size:20*s,weight:.semibold))
                            .lineLimit(1).minimumScaleFactor(0.76)
                    }.padding(.horizontal,13*s).frame(minWidth:63*s,maxWidth:134*s,minHeight:46*s)
                        .fixedSize(horizontal:true,vertical:false)
                        .background(Color(white:0.18).opacity(0.54),in:Capsule())
                        .contentShape(Capsule())
                }.accessibilityLabel(number(viewers)+" espectadores").padding(.leading,13*s)
            }
            Button { show(.settings) } label: {
                Image(systemName:"ellipsis").font(.system(size:27*s,weight:.bold))
                    .frame(width:72*s,height:68*s).contentShape(Rectangle())
            }.accessibilityLabel("Opções da Live")
            Button { composing = false; confirm = true } label: {
                Image(systemName:"xmark").font(.system(size:33*s,weight:.medium))
                    .frame(width:54*s,height:68*s).contentShape(Rectangle())
            }.accessibilityLabel("Encerrar Live")
        }.padding(.leading,27*s).padding(.trailing,26*s)
            .frame(height:73*s).shadow(color:.black.opacity(0.26),radius:2)
    }
    func tools(_ s:CGFloat,_ step:CGFloat) -> some View {
        VStack(spacing:0) {
            tool(background == nil ? "photo" : "photo.fill","Galeria",s,step) {
                if background == nil { choosing = true } else { background = nil }
            }
            tool(room.muted ? "mic.slash" : "mic","Microfone",s,step) {
                room.muted.toggle()
                room.notice = room.muted ? "Microfone silenciado" : "Microfone ativado"
            }
            tool(room.camera && background == nil ? "video" : "video.slash","Vídeo",s,step) {
                if background != nil { background = nil; room.camera = true }
                else { room.camera.toggle() }
                if allowed == false { room.notice = "Permita o acesso à câmera nos Ajustes do iPhone." }
            }
            tool("arrow.triangle.2.circlepath","Virar câmera",s,step) {
                background = nil
                room.camera = true
                room.front.toggle()
                if allowed == false { room.notice = "Câmera sem permissão" }
            }
            tool("face.smiling","Efeitos",s,step) { show(.effects) }
                .overlay { Image(systemName:"sparkles").font(.system(size:15*s)).offset(x:15*s,y:-14*s).allowsHitTesting(false) }
            tool("wand.and.stars","Filtros",s,step,!room.seenFilter) { room.seenFilter = true; show(.filters) }
            tool("link","Adicionar link",s,step) { show(.link) }
            tool("bag","Produto",s,step,!room.seenShop) { room.seenShop = true; show(.shop) }
        }.padding(.top,5*s).padding(.trailing,13*s).shadow(color:.black.opacity(0.35),radius:2)
    }
    func tool(_ icon:String,_ name:String,_ s:CGFloat,_ step:CGFloat,_ dot:Bool = false,action:@escaping ()->Void) -> some View {
        Button(action:action) {
            Image(systemName:icon).font(.system(size:36*s,weight:.medium))
                .frame(width:80*s,height:step).contentShape(Rectangle())
                .overlay(alignment:.topTrailing) {
                    if dot { Circle().fill(Color(red:0.27,green:0.36,blue:1)).frame(width:16*s,height:16*s).padding(5*s) }
                }
        }.accessibilityLabel(name)
    }
    func notice(_ text:String,_ s:CGFloat) -> some View {
        HStack(spacing:13*s) {
            Image(systemName:"info.circle").font(.system(size:26*s,weight:.bold))
                .foregroundStyle(.black).frame(width:53*s,height:53*s).background(.white,in:Circle())
            Text(text).font(.system(size:23*s)).lineLimit(3).minimumScaleFactor(0.78)
            Spacer(minLength:0)
        }.padding(.horizontal,10*s).frame(minHeight:96*s)
            .background(Color(white:0.19).opacity(0.94),in:RoundedRectangle(cornerRadius:13*s))
    }
    @ViewBuilder func cards(_ s:CGFloat) -> some View {
        if !room.question.isEmpty {
            card("questionmark.bubble",room.question,s) { room.question = "" }
        }
        if !room.product.isEmpty {
            card("bag",room.product+(room.price.isEmpty ? "" : " • "+room.price),s) { show(.shop) }
        }
        if let url = room.url {
            card("link",url.host ?? room.link,s) { show(.link) }
        }
        if let pinned = room.chat.pinned {
            card("pin.fill",pinned.user+"  "+pinned.text,s) { room.chat.pinned = nil }
        }
    }
    func card(_ symbol:String,_ title:String,_ s:CGFloat,_ action:@escaping ()->Void) -> some View {
        Button(action:action) {
            Label(title,systemImage:symbol).font(.system(size:22*s,weight:.semibold))
                .lineLimit(2).multilineTextAlignment(.leading)
                .padding(.horizontal,18*s).padding(.vertical,11*s)
                .background(.black.opacity(0.56),in:RoundedRectangle(cornerRadius:14*s))
        }.padding(.trailing,90*s)
    }
    func comments(_ s:CGFloat,_ height:CGFloat) -> some View {
        let count = page.liveFrame == true && room.guest == nil && !composing ? 1 : (composing || height < 850*s ? 2 : 4)
        return VStack(alignment:.leading,spacing:12*s) {
            ForEach(Array(room.chat.rows.suffix(count))) { row in
                HStack(spacing:12*s) {
                    Group {
                        if row.host { Photo(key:page.avatar,person:true) }
                        else {
                            Circle().fill(Color(white:0.25)).overlay {
                                Text(String(row.user.prefix(1)).uppercased()).font(.system(size:19*s,weight:.semibold))
                            }
                        }
                    }.frame(width:47*s,height:47*s).clipShape(Circle())
                    VStack(alignment:.leading,spacing:2*s) {
                        if !row.user.isEmpty { Text(row.user).font(.system(size:20*s,weight:.semibold)).lineLimit(1) }
                        Text(row.text).font(.system(size:22*s)).lineLimit(2)
                    }
                }.shadow(color:.black.opacity(0.6),radius:2).contextMenu {
                    Button("Fixar comentário") { room.chat.pinned = row }
                    Button("Remover",role:.destructive) {
                        if room.chat.pinned?.id == row.id { room.chat.pinned = nil }
                        room.chat.rows.removeAll { $0.id == row.id }
                    }
                }.transition(.move(edge:.bottom).combined(with:.opacity))
            }
        }.padding(.leading,9*s).padding(.trailing,90*s)
            .animation(.easeOut(duration:0.22),value:room.chat.rows.last?.id)
    }
    func send() {
        guard !input.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty else { return }
        room.chat.add(input,author:page.hostName())
        room.showChat = true
        input = ""
        composing = false
    }
    func footer(_ s:CGFloat) -> some View {
        HStack(spacing:0) {
            TextField("",text:$input,prompt:Text(page.studio ? "Comentar" : "Adicione um comentário...").foregroundColor(.white))
                .font(.system(size:23*s)).focused($composing).submitLabel(.send)
                .onSubmit { send() }.padding(.horizontal,40*s).frame(height:68*s)
                .overlay(Capsule().stroke(.white.opacity(0.47),lineWidth:1.5*s).allowsHitTesting(false))
                .accessibilityLabel("Comentar")
            if composing || !input.isEmpty {
                Button("Enviar") { send() }.font(.system(size:23*s,weight:.bold))
                    .disabled(input.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty)
                    .padding(.horizontal,24*s)
                Button { composing = false; input = "" } label: {
                    Image(systemName:"xmark").frame(width:50*s,height:68*s)
                }.accessibilityLabel("Cancelar comentário")
            } else if page.studio {
                tool("video.badge.plus","Adicionar participante",s,77*s) { show(.guests) }
                tool("person.2.badge.plus","Convidar pessoas",s,77*s) { show(.invite) }
                tool("questionmark.bubble","Perguntas",s,77*s) { show(.questions) }
                tool("paperplane","Compartilhar",s,77*s) { show(.share) }
            } else {
                tool("paperplane","Compartilhar",s,77*s) { show(.share) }.padding(.leading,6*s)
                Button { room.hearts += 1 } label: {
                    Image(systemName:room.hearts == 0 ? "heart" : "heart.fill")
                        .font(.system(size:36*s,weight:.medium))
                        .foregroundStyle(room.hearts == 0 ? Color.white : Color.red)
                        .symbolEffect(.bounce,value:room.hearts)
                        .frame(width:69*s,height:77*s).contentShape(Rectangle())
                }.accessibilityLabel("Enviar coração").overlay(alignment:.top) {
                    if room.hearts > 0 {
                        RisingHeart(s:s).id(room.hearts).allowsHitTesting(false)
                    }
                }
            }
        }.padding(.leading,27*s).padding(.trailing,(page.studio ? 20 : 25)*s)
            .frame(height:composing ? 92*s : 123*s).background(dark)
    }
}

private struct LiveEye:View {
    var body:some View {
        GeometryReader { box in
            let w = box.size.width
            let h = box.size.height
            ZStack {
                Path { path in
                    path.move(to:CGPoint(x:0.07*w,y:0.52*h))
                    path.addCurve(to:CGPoint(x:0.93*w,y:0.52*h),
                                  control1:CGPoint(x:0.26*w,y:-0.04*h),
                                  control2:CGPoint(x:0.74*w,y:-0.04*h))
                }.stroke(.white,style:StrokeStyle(lineWidth:w*0.12,lineCap:.round))
                Circle().fill(.white).frame(width:0.51*w,height:0.51*w).offset(y:0.15*h)
            }
        }
    }
}

private struct RisingHeart:View {
    let s:CGFloat
    @State private var raised = false
    var body:some View {
        Image(systemName:"heart.fill").font(.system(size:37*s)).foregroundStyle(.pink)
            .rotationEffect(.degrees(raised ? -14 : 6))
            .scaleEffect(raised ? 1.3 : 0.85)
            .opacity(raised ? 0 : 1).offset(x:raised ? -27*s : 0,y:raised ? -415*s : -20*s)
            .onAppear { withAnimation(.easeOut(duration:1.55)) { raised = true } }
    }
}
