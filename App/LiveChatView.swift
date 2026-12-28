import SwiftUI

struct LiveChatList:View {
    @Binding var chat:LiveChat
    let avatar:String
    let showArrivals:Bool
    let s:CGFloat
    let compact:Bool
    @State private var paused = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var visible:[LiveMessage] {
        chat.rows.filter { (showArrivals || !$0.joined) && $0.id != chat.pinned?.id }
    }
    var body:some View {
        GeometryReader { box in
            ScrollViewReader { proxy in
                let entries = visible
                ScrollView(.vertical,showsIndicators:false) {
                    VStack(alignment:.leading,spacing:0) {
                        ForEach(entries) { row in
                            LiveChatLine(row:row,hostPhoto:avatar,s:s)
                                .contextMenu {
                                    if !row.joined {
                                        Button { chat.pinned = row } label: { Label("Fixar comentário",systemImage:"pin") }
                                    }
                                    Button("Remover",role:.destructive) { chat.rows.removeAll { $0.id == row.id } }
                                }
                        }
                        Color.clear.frame(height:1).id("recent")
                    }.frame(maxWidth:.infinity,minHeight:box.size.height,alignment:.bottomLeading)
                }
                .scrollDismissesKeyboard(.interactively)
                .simultaneousGesture(DragGesture(minimumDistance:10).onChanged { drag in
                    if abs(drag.translation.height) > 10 && entries.count > (compact ? 2 : 4) {
                        paused = true
                    }
                })
                .mask(LinearGradient(stops:[.init(color:.clear,location:0),
                                           .init(color:.black,location:compact ? 0.18 : 0.22),
                                           .init(color:.black,location:1)],
                                     startPoint:.top,endPoint:.bottom))
                .overlay(alignment:.bottomTrailing) {
                    if paused {
                        Button {
                            paused = false
                            follow(proxy)
                        } label: {
                            Image(systemName:"arrow.down").font(.system(size:16,weight:.bold))
                                .frame(width:36,height:36).background(.black.opacity(0.65),in:Circle())
                        }.accessibilityLabel("Voltar às mensagens recentes")
                    }
                }
                .onAppear { proxy.scrollTo("recent",anchor:.bottom) }
                .onChange(of:entries.last?.id) { _,_ in
                    if entries.last?.host == true || entries.isEmpty { paused = false }
                    if !paused { follow(proxy) }
                }
                .onChange(of:box.size.height) { _,_ in
                    if !paused { proxy.scrollTo("recent",anchor:.bottom) }
                }
            }
        }.padding(.leading,10*s).padding(.trailing,24*s)
    }
    func follow(_ proxy:ScrollViewProxy) {
        withAnimation(reduceMotion ? nil : .easeOut(duration:0.34)) {
            proxy.scrollTo("recent",anchor:.bottom)
        }
    }
}

struct LiveChatLine:View {
    let row:LiveMessage
    let hostPhoto:String
    let s:CGFloat
    var pinned = false
    var badge = false
    var body:some View {
        HStack(alignment:.center,spacing:14*s) {
            face
            if row.joined {
                Text(row.user+" entrou").font(.system(size:23*s,weight:.semibold))
                    .lineLimit(1).minimumScaleFactor(0.75)
            } else {
                VStack(alignment:.leading,spacing:1*s) {
                    HStack(spacing:6*s) {
                        if !row.user.isEmpty {
                            Text(row.user).font(.system(size:23*s,weight:.semibold))
                                .lineLimit(1).minimumScaleFactor(0.7)
                        }
                        if badge {
                            Image(systemName:"checkmark.seal.fill").font(.system(size:21*s))
                        }
                        if pinned {
                            Image(systemName:"pin").rotationEffect(.degrees(35))
                                .font(.system(size:17*s,weight:.semibold)).padding(.leading,7*s)
                            Text("FIXADO").font(.system(size:18*s,weight:.semibold)).fixedSize()
                        }
                    }
                    Text(row.text).font(.system(size:23*s)).lineLimit(pinned ? 2 : 3)
                        .fixedSize(horizontal:false,vertical:true)
                }
            }
            Spacer(minLength:0)
        }.frame(minHeight:74*s).contentShape(Rectangle())
            .shadow(color:.black.opacity(0.55),radius:2)
    }
    var face:some View {
        let key = row.host ? hostPhoto : row.avatar
        return ZStack {
            if !key.isEmpty {
                Photo(key:key,person:true)
            } else {
                Circle().fill(Color(white:0.26))
                Text(String(row.user.prefix(1)).uppercased()).font(.system(size:22*s,weight:.semibold))
            }
        }.frame(width:54*s,height:54*s).clipShape(Circle())
    }
}
