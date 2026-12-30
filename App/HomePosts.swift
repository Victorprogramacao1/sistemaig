import SwiftUI

struct FeedRing:View {
    let weight:CGFloat
    var body:some View {
        Circle().strokeBorder(LinearGradient(colors:[.purple,.pink,.red,.orange,.yellow],
                                            startPoint:.topTrailing,endPoint:.bottomLeading),lineWidth:weight)
    }
}

struct HomePosts:View {
    @Binding var page:Page
    let s:CGFloat
    var body:some View {
        ForEach(page.scrollingFeed.posts) { item in
            FeedCard(page:$page,item:item,s:s)
            if item.id == page.scrollingFeed.posts.dropFirst().first?.id {
                Suggestions(feed:$page.scrollingFeed,s:s)
            }
        }
    }
}

private enum FeedSheet:String,Identifiable {
    case editor, comments, recipients
    var id:String { rawValue }
}

private struct FeedCard:View {
    @Binding var page:Page
    let item:FeedPost
    let s:CGFloat
    @State private var panel:FeedSheet?
    @State private var slide = 0
    @State private var zoom = false
    @State private var heart = false
    @State private var sent = false
    @State private var confirm = false
    private var photo:String { slide == 1 && !item.second.isEmpty ? item.second : item.image }
    private var binding:Binding<FeedPost> {
        Binding(get:{ page.homeFeed?.posts.first(where:{ $0.id == item.id }) ?? item },set:{ value in
            if let i = page.homeFeed?.posts.firstIndex(where:{ $0.id == item.id }) {
                page.homeFeed?.posts[i] = value
            }
        })
    }
    private func change(_ action:(inout FeedPost)->Void) {
        var copy = binding.wrappedValue
        action(&copy)
        binding.wrappedValue = copy
    }

    var body:some View {
        VStack(spacing:0) {
            byline
            media
            metrics
            footer
        }.foregroundStyle(dmInk).padding(.bottom,27*s)
            .sheet(item:$panel) { sheet in
                switch sheet {
                case .editor: FeedEditor(value:item) { value in
                    binding.wrappedValue = value
                    slide = 0
                }
                case .comments: FeedComments(post:binding,username:page.username)
                case .recipients:
                    NavigationStack {
                        List(page.inbox) { recipient in
                            Button {
                                page.sharePost(item.id,photo:photo,to:recipient.id)
                                panel = nil
                                sent = true
                            } label: {
                                HStack {
                                    Photo(key:recipient.avatar,person:true).frame(width:42,height:42).clipShape(Circle())
                                    Text(recipient.name)
                                    Spacer()
                                    Image(systemName:"paperplane")
                                }.contentShape(Rectangle())
                            }
                        }.overlay { if page.inbox.isEmpty { ContentUnavailableView("Nenhuma conversa",systemImage:"envelope") } }
                        .navigationTitle("Enviar no Social Sim").navigationBarTitleDisplayMode(.inline)
                        .toolbar { Button("Cancelar") { panel = nil } }
                    }.presentationDetents([.medium,.large])
                }
            }
            .alert("Adicionada à conversa local",isPresented:$sent) { Button("OK") {} }
            .alert("Remover esta publicação do Início?",isPresented:$confirm) {
                Button("Remover",role:.destructive) { page.homeFeed?.posts.removeAll { $0.id == item.id } }
                Button("Cancelar",role:.cancel) {}
            }
            .fullScreenCover(isPresented:$zoom) {
                ZStack(alignment:.topTrailing) {
                    Color.black.ignoresSafeArea()
                    ScrollView([.horizontal,.vertical]) {
                        if let image = Media.load(photo) {
                            Image(uiImage:image).resizable().scaledToFit().frame(width:UIScreen.main.bounds.width)
                        }
                    }.defaultScrollAnchor(.center)
                    Button { zoom = false } label: {
                        Image(systemName:"xmark.circle.fill").font(.title).foregroundStyle(.white,.black.opacity(0.6)).padding()
                    }.accessibilityLabel("Fechar")
                }.onTapGesture { zoom = false }
            }
    }
    private var byline:some View {
        HStack(spacing:9*s) {
            Photo(key:item.avatar,person:true).frame(width:53*s,height:53*s).clipShape(Circle())
                .frame(width:65*s,height:65*s)
                .overlay { if item.ring { FeedRing(weight:3*s) } }
            VStack(alignment:.leading,spacing:2*s) {
                HStack(spacing:7*s) {
                    Text(item.author).font(.system(size:23*s,weight:.semibold))
                    if item.verified {
                        Image(systemName:"checkmark.seal.fill").symbolRenderingMode(.palette)
                            .foregroundStyle(.white,Color(red:0,green:0.6,blue:1)).font(.system(size:18*s))
                    }
                }
                if !item.subtitle.isEmpty {
                    HStack(spacing:8*s) {
                        if item.music { Image(systemName:"arrow.up.right").font(.system(size:19*s,weight:.bold)) }
                        Text(item.subtitle)
                        if item.explicit { Image(systemName:"e.square.fill").foregroundStyle(.gray) }
                    }.font(.system(size:20*s))
                }
            }.lineLimit(1)
            Spacer(minLength:0)
            if item.canFollow {
                Button(item.following ? "Seguindo" : "Seguir") { change { $0.following.toggle() } }
                    .font(.system(size:23*s,weight:.semibold)).padding(.horizontal,20*s)
                    .frame(height:53*s).background(dmPale,in:RoundedRectangle(cornerRadius:13*s))
            }
            Menu {
                Button("Editar publicação",systemImage:"pencil") { panel = .editor }
                Button("Ver foto",systemImage:"photo") { zoom = true }
                Button("Remover do Início",systemImage:"trash",role:.destructive) { confirm = true }
            } label: {
                VStack(alignment:.leading,spacing:10*s) {
                    Capsule().frame(width:33*s,height:3*s)
                    Capsule().frame(width:23*s,height:3*s)
                }.frame(width:58*s,height:70*s).contentShape(Rectangle())
            }.accessibilityLabel("Opções da publicação")
        }.padding(.leading,12*s).padding(.trailing,8*s).frame(height:87*s)
    }
    private func still(_ key:String) -> some View {
        Photo(key:key).frame(width:709*s,height:height).clipped().contentShape(Rectangle())
            .onTapGesture(count:2) {
                if !item.liked { change { $0.toggleLike() } }
                withAnimation(.spring) { heart = true }
                DispatchQueue.main.asyncAfter(deadline:.now()+0.65) { withAnimation { heart = false } }
            }.onLongPressGesture { panel = .editor }
    }
    private var height:CGFloat {
        guard let size = Media.load(item.image)?.size,size.width > 0 else { return 886*s }
        return 709*s*min(1.8,max(0.45,size.height/size.width))
    }
    private var media:some View {
        VStack(spacing:0) {
            if item.second.isEmpty { still(item.image) }
            else {
                TabView(selection:$slide) {
                    still(item.image).tag(0)
                    still(item.second).tag(1)
                }.tabViewStyle(.page(indexDisplayMode:.never)).frame(width:709*s,height:height)
                    .overlay(alignment:.topTrailing) {
                        Text("\(slide+1)/2").font(.system(size:19*s)).foregroundStyle(.white)
                            .padding(.horizontal,15*s).frame(height:43*s)
                            .background(.black.opacity(0.45),in:Capsule()).padding(23*s)
                    }
                HStack(spacing:6*s) {
                    ForEach(0..<2,id:\.self) { i in
                        Circle().fill(i == slide ? dmBlue : Color.gray.opacity(0.25)).frame(width:10*s,height:10*s)
                    }
                }.padding(.top,20*s)
            }
        }.overlay {
            if heart { Image(systemName:"heart.fill").font(.system(size:152*s)).foregroundStyle(.white).shadow(radius:12).transition(.scale).allowsHitTesting(false) }
        }
    }
    private func action(_ name:String,_ icon:String,_ label:String,_ count:Int,active:Bool = false,
                        perform:@escaping ()->Void) -> some View {
        Button(action:perform) {
            HStack(spacing:7*s) {
                if !active,let image = Media.load("feed:"+name) {
                    Image(uiImage:image).resizable().frame(width:43*s,height:43*s)
                } else {
                    Image(systemName:icon).font(.system(size:34*s)).frame(width:43*s,height:43*s)
                        .foregroundStyle(active && name == "heart" ? Color.red : active && name == "repost" ? Color.purple : dmInk)
                }
                if count > 0 { Text(page.formatted(count)).font(.system(size:23*s,weight:.semibold)).lineLimit(1).minimumScaleFactor(0.6) }
            }.frame(minHeight:64*s).contentShape(Rectangle())
        }.accessibilityLabel(label+" "+page.formatted(count)).accessibilityAddTraits(active ? .isSelected : [])
    }
    private var metrics:some View {
        HStack(spacing:19*s) {
            action("heart",item.liked ? "heart.fill" : "heart","Curtir",item.likes,active:item.liked) { change { $0.toggleLike() } }
            action("comment","bubble.right","Comentar",item.comments) { panel = .comments }
            if item.showRepost {
                action("repost","arrow.2.squarepath","Republicar",item.reposts,active:item.reposted) { change { $0.toggleRepost() } }
            }
            action("send","paperplane","Enviar",item.shares) { panel = .recipients }
            Spacer(minLength:0)
            action("bookmark",item.saved ? "bookmark.fill" : "bookmark","Salvar",0,active:item.saved) { change { $0.saved.toggle() } }
        }.frame(height:78*s).padding(.horizontal,18*s)
    }
    private var footer:some View {
        VStack(alignment:.leading,spacing:5*s) {
            if !item.likedBy.isEmpty {
                HStack(spacing:6*s) {
                    if let faces = Media.load(item.faces) {
                        Image(uiImage:faces).resizable().scaledToFit().frame(height:34*s)
                    }
                    (Text("Curtido por ")+Text(item.likedBy).fontWeight(.semibold)+Text(" e ")+Text("outras pessoas").fontWeight(.semibold))
                        .lineLimit(1).minimumScaleFactor(0.78)
                }
            }
            if !item.caption.isEmpty {
                Button { panel = .comments } label: {
                    (Text(item.author+" ").fontWeight(.semibold)+Text(item.caption)+Text(item.caption.hasSuffix("...") ? " mais" : "").foregroundColor(dmGray))
                        .multilineTextAlignment(.leading).lineLimit(2)
                }
            }
            ForEach(item.replies.suffix(2)) { reply in
                HStack {
                    Button { panel = .comments } label: {
                        (Text(reply.author+" ").fontWeight(.semibold)+Text(reply.text)).lineLimit(1)
                    }
                    Spacer()
                    Button {
                        change { post in
                            if let i = post.replies.firstIndex(where:{ $0.id == reply.id }) { post.replies[i].liked.toggle() }
                        }
                    } label: {
                        Image(systemName:reply.liked ? "heart.fill" : "heart").font(.system(size:18*s))
                            .foregroundStyle(reply.liked ? Color.red : Color.gray)
                    }.accessibilityLabel("Curtir comentário")
                }
            }
            if !item.age.isEmpty { Text(item.age).foregroundStyle(dmGray).font(.system(size:20*s)).padding(.top,5*s) }
        }.font(.system(size:23*s)).frame(maxWidth:.infinity,alignment:.leading).padding(.horizontal,20*s)
    }
}
