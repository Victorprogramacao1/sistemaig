import SwiftUI

struct Cover:View {
    let item:Entry
    let s:CGFloat
    let views:String
    var slot:Int? { item.image.hasPrefix("sample:") ? Int(item.image.dropFirst(7)) : nil }
    var titleSize:CGFloat {
        switch slot {
        case 2,4: return 12
        case 5: return 10
        default: return 20
        }
    }
    var topHeight:CGFloat {
        switch slot {
        case 2: return 113
        case 3: return 85
        case 4,5: return 95
        default: return 69
        }
    }
    var body:some View {
        VStack(spacing:0) {
            if !item.title.isEmpty {
                Text(item.title).font(.system(size:titleSize*s,weight:titleSize < 12 ? .regular : .semibold)).italic(slot == 2 || slot == 3)
                    .multilineTextAlignment(.center).lineLimit(4).minimumScaleFactor(0.58)
                    .padding(.horizontal,8*s).padding(.vertical,8*s)
                    .frame(width:235*s,height:topHeight*s,alignment:.bottom).background(.white)
            }
            if slot == 1 || slot == 2 {
                Photo(key:item.image).frame(width:235*s,height:slot == 1 ? 175*s : 186*s).clipped()
                Spacer(minLength:0)
            } else {
                Color(white:0.95).overlay { Photo(key:item.image) }.clipped()
            }
        }.frame(width:235*s,height:313*s).clipped().background(.white)
            .overlay(alignment:.topTrailing) {
                if item.pinned || item.reel {
                    Image(systemName:item.pinned ? "pin.fill" : "play.rectangle.fill")
                        .font(.system(size:24*s)).foregroundStyle(.white).shadow(color:.black.opacity(0.55),radius:2)
                        .padding(10*s)
                }
            }
            .overlay(alignment:.bottomLeading) {
                if item.showViews {
                    Label(views,systemImage:"eye.fill").font(.system(size:20*s,weight:.semibold))
                        .lineLimit(1).minimumScaleFactor(0.5).foregroundStyle(.white).shadow(radius:2)
                        .padding(13*s).frame(maxWidth:.infinity,alignment:.leading)
                        .background(LinearGradient(colors:[.clear,.black.opacity(slot == 1 ? 0 : 0.38)],startPoint:.top,endPoint:.bottom))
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
