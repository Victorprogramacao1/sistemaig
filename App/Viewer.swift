import SwiftUI

struct Cover:View {
    let item:Entry
    let s:CGFloat
    let views:String
    var slot:Int? { item.image.hasPrefix("sample:") ? Int(item.image.dropFirst(7)) : nil }
    var titleSize:CGFloat {
        switch slot {
        case 2: return 12.4
        case 4: return 11.7
        case 5: return 9.1
        case 3: return 19
        default: return 20
        }
    }
    var topHeight:CGFloat {
        switch slot {
        case 2: return 114
        case 3: return 86
        case 4: return 94
        case 5: return 97
        default: return 70
        }
    }
    @ViewBuilder var headline:some View {
        if !item.title.isEmpty {
            Text(item.title)
                .font(.system(size:titleSize*s,weight:slot == 3 ? .heavy : (slot == 4 || slot == 5 ? .regular : .semibold)))
                .italic(slot == 2 || slot == 3).multilineTextAlignment(slot == 4 || slot == 5 ? .leading : .center)
                .lineLimit(4).minimumScaleFactor(0.57)
                .padding(.horizontal,8*s).padding(.bottom,(slot == 4 ? 24 : slot == 3 ? 10 : 6)*s)
                .frame(width:235*s,height:topHeight*s,alignment:.bottom).background(.white)
        }
    }
    @ViewBuilder var coverImage:some View {
        if let n = slot,n > 0,(n == 6 ? item.title.isEmpty : !item.title.isEmpty),
           Media.samples.indices.contains(n),let image = Media.samples[n] {
            let height:CGFloat = n == 1 ? 175 : (n == 6 ? 313 : 313-topHeight)
            Image(uiImage:image).resizable().interpolation(.high)
                .frame(width:235*s,height:height*s)
            if n == 1 { Spacer(minLength:0) }
        } else {
            Color(white:0.95).overlay { Photo(key:item.image) }.clipped()
        }
    }
    var body:some View {
        VStack(spacing:0) {
            headline
            coverImage
        }.frame(width:235*s,height:313*s,alignment:.top).clipped().background(.white)
            .overlay(alignment:.topTrailing) {
                if item.pinned || item.reel {
                    Group {
                        if item.pinned {
                            Image(systemName:"pin.fill").font(.system(size:28*s)).rotationEffect(.degrees(43))
                        } else {
                            ProfileGlyph(7,s,"play.rectangle").frame(width:31*s,height:31*s).scaleEffect(0.79)
                        }
                    }.foregroundStyle(.white).shadow(color:.black.opacity(0.23),radius:2*s)
                        .frame(width:32*s,height:32*s).padding(10*s)
                }
            }
            .overlay(alignment:.bottomLeading) {
                if item.showViews {
                    HStack(spacing:6*s) {
                        ProfileViews().fill(.white).frame(width:20*s,height:20*s)
                        Text(views).font(.system(size:20*s,weight:.semibold))
                            .lineLimit(1).minimumScaleFactor(0.5)
                    }.foregroundStyle(.white).shadow(color:.black.opacity(0.5),radius:3*s)
                        .padding(.leading,13*s).padding(.bottom,12*s)
                        .frame(maxWidth:.infinity,alignment:.leading)
                        .background(LinearGradient(colors:[.clear,.black.opacity(slot == 1 ? 0 : 0.13)],startPoint:.top,endPoint:.bottom))
                }
            }.contentShape(Rectangle())
    }
}
struct Viewer:View {
    @Binding var p:Page
    let id:UUID?
    @State private var editing = false
    @Environment(\.dismiss) var dismiss
    var item:Entry? { p.items.first { $0.id == id } }
    var body:some View {
        VStack(spacing:0) {
            HStack {
                Text("SIMULAÇÃO • @"+p.username).font(.caption.bold()).lineLimit(1)
                Spacer()
                Button("Editar") { editing = true }
                Button("Fechar") { dismiss() }.padding(.leading,10)
            }.padding()
            if let item {
                ScrollView {
                    VStack(alignment:.leading,spacing:12) {
                        if !item.title.isEmpty { Text(item.title).font(.headline).padding(.horizontal) }
                        if let image = Media.load(item.image) {
                            Image(uiImage:image).resizable().scaledToFit()
                        } else { Button("Escolher foto") { editing = true }.padding() }
                        VStack(alignment:.leading,spacing:12) {
                            Text([item.location,item.date].filter{ !$0.isEmpty }.joined(separator:" • ")).font(.caption)
                            Text(item.caption)
                            LazyVGrid(columns:[GridItem(.flexible()),GridItem(.flexible())],alignment:.leading,spacing:12) {
                                Label(number(item.views),systemImage:"eye")
                                Label(number(item.likes),systemImage:"heart")
                                Label(number(item.comments),systemImage:"bubble.right")
                                Label(number(item.shares),systemImage:"paperplane")
                                Label(number(item.saves),systemImage:"bookmark")
                            }.font(.subheadline)
                        }.padding()
                    }
                }
            }
        }.frame(maxWidth:.infinity,maxHeight:.infinity).background(Color.black.ignoresSafeArea())
            .foregroundStyle(.white).tint(.white)
            .sheet(isPresented:$editing) {
                Group {
                    if let id { PostEditor(p:$p,id:id) }

                }.foregroundStyle(.primary).tint(.blue)
            }
    }
}
