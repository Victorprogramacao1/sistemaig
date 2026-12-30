import SwiftUI
import AVFoundation
import PhotosUI
import UniformTypeIdentifiers

private struct MovieFile:Transferable {
    let url:URL
    static var transferRepresentation:some TransferRepresentation {
        FileRepresentation(importedContentType:.movie) { item in
            let temp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString+".mov")
            try FileManager.default.copyItem(at:item.file,to:temp)
            return MovieFile(url:temp)
        }
    }
}

struct MovieField:View {
    @Binding var story:Story
    @State private var selection:PhotosPickerItem?
    @State private var busy = false
    @State private var failed = false
    var body:some View {
        HStack {
            PhotosPicker(selection:$selection,matching:.videos) {
                Label(story.movie == nil ? "Escolher vídeo" : "Trocar vídeo",systemImage:"video")
            }.disabled(busy)
            Spacer()
            if busy { ProgressView() }
            else if story.movie != nil { Button("Remover vídeo",role:.destructive) { story.movie = nil }.font(.footnote) }
        }.buttonStyle(.borderless).interactiveDismissDisabled(busy)
            .onChange(of:selection) { _, item in
                guard let item else { return }
                busy = true
                Task {
                    defer { busy = false; selection = nil }
                    do {
                        guard let movie = try await item.loadTransferable(type:MovieFile.self) else { throw CocoaError(.fileReadCorruptFile) }
                        defer { try? FileManager.default.removeItem(at:movie.url) }
                        let asset = AVURLAsset(url:movie.url)
                        let generator = AVAssetImageGenerator(asset:asset)
                        generator.appliesPreferredTrackTransform = true
                        generator.maximumSize = CGSize(width:1080,height:1920)
                        let (frame,_) = try await generator.image(at:.zero)
                        guard let data = UIImage(cgImage:frame).jpegData(compressionQuality:0.9) else { throw CocoaError(.fileReadCorruptFile) }
                        let key = "sim-"+UUID().uuidString
                        let cover = Media.directory.appendingPathComponent(key+".jpg")
                        try data.write(to:cover,options:.atomic)
                        do { try FileManager.default.moveItem(at:movie.url,to:Media.directory.appendingPathComponent(key+".mov")) }
                        catch { try? FileManager.default.removeItem(at:cover); throw error }
                        story.image = key+".jpg"
                        story.movie = key+".mov"
                    } catch { failed = true }
                }
            }
            .alert("Não foi possível importar o vídeo",isPresented:$failed) { Button("OK") {} }
    }
}
private final class PlayerSurface:UIView {
    override class var layerClass:AnyClass { AVPlayerLayer.self }
}
private struct MovieSurface:UIViewRepresentable {
    let player:AVPlayer
    func makeUIView(context:Context) -> PlayerSurface {
        let view = PlayerSurface()
        (view.layer as? AVPlayerLayer)?.videoGravity = .resizeAspectFill
        return view
    }
    func updateUIView(_ view:PlayerSurface,context:Context) {
        (view.layer as? AVPlayerLayer)?.player = player
    }
}

struct StoryPlayer:View {
    let story:Story
    let avatar:String
    let total:Int
    let current:Int
    let s:CGFloat
    let stopped:Bool
    let advance:(Int)->Void
    let close:()->Void
    let activity:()->Void
    let add:()->Void
    let more:()->Void
    let open:(StoryPanel)->Void
    @Environment(\.scenePhase) private var phase
    @State private var player:AVPlayer?
    @State private var progress:CGFloat = 0
    @State private var pressed:Date?
    @Binding var muted:Bool
    private let backdrop = Color(red:12/255,green:16/255,blue:19/255)
    private let timer = Timer.publish(every:0.05,on:.main,in:.common).autoconnect()
    private var paused:Bool { stopped || pressed != nil || phase != .active }
    private func start() {
        player?.pause()
        player = nil
        progress = 0
        if let file = story.movie {
            let item = AVPlayer(url:Media.directory.appendingPathComponent(file))
            item.isMuted = muted
            player = item
            if !paused { item.play() }
        }
    }
    private func tick() {
        guard !paused else { return }
        if let player,player.currentItem?.status != .failed {
            let duration = player.currentItem?.duration.seconds ?? 0
            if duration.isFinite && duration > 0 {
                progress = CGFloat(player.currentTime().seconds/duration)
                if player.currentTime().seconds >= duration-0.035 { progress = 1 }
            }
        } else { progress += 0.05/CGFloat(max(1,story.seconds ?? 10)) }
        if progress >= 1 { progress = 0; advance(1) }
    }
    var body:some View {
        VStack(spacing:0) {
            GeometryReader { box in
                ZStack {
                    if let photo = Media.load(story.image) {
                        Image(uiImage:photo).resizable().scaledToFill()
                            .frame(width:box.size.width,height:box.size.height).clipped()
                    } else { Color(white:0.13) }
                    if let player { MovieSurface(player:player) }
                    LinearGradient(stops:[
                        .init(color:.black.opacity(0.20),location:0),
                        .init(color:.clear,location:0.155),
                        .init(color:.clear,location:0.865),
                        .init(color:.black.opacity(0.46),location:1)
                    ],startPoint:.top,endPoint:.bottom)
                        .contentShape(Rectangle()).gesture(control(box.size.width))
                    overlay
                }.frame(width:box.size.width,height:box.size.height).clipShape(RoundedRectangle(cornerRadius:8*s))
            }
            actions
        }.background(backdrop.ignoresSafeArea())
            .foregroundStyle(.white)
            .onAppear { start() }.onDisappear { player?.pause(); player = nil }
            .onChange(of:story.movie) { _,_ in start() }
            .onChange(of:muted) { _,value in player?.isMuted = value }
            .onChange(of:paused) { _,value in if value { player?.pause() } else { player?.play() } }
            .onReceive(timer) { _ in tick() }
    }
    func control(_ width:CGFloat) -> some Gesture {
        DragGesture(minimumDistance:0).onChanged { _ in
            if pressed == nil { pressed = Date() }
        }.onEnded { value in
            let time = -(pressed ?? Date()).timeIntervalSinceNow
            pressed = nil
            if value.translation.height < -45 { activity() }
            else if value.translation.height > 65 { close() }
            else if abs(value.translation.width) > 48 { advance(value.translation.width < 0 ? 1 : -1) }
            else if time < 0.30 {
                if value.location.x < width*0.32 {
                    if current == 0 { start() } else { advance(-1) }
                } else { advance(1) }
            }
        }
    }
    var overlay:some View {
        VStack(spacing:2*s) {
            HStack(spacing:2*s) {
                ForEach(0..<total,id:\.self) { i in
                    GeometryReader { box in
                        Capsule().fill(.white.opacity(0.34)).overlay(alignment:.leading) {
                            Capsule().fill(.white).frame(width:box.size.width*(i < current ? 1 : i > current ? 0 : min(1,max(0,progress))))
                        }
                    }
                }
            }.frame(height:2*s).allowsHitTesting(false)
            HStack(spacing:9*s) {
                Button(action:add) {
                    Photo(key:avatar,person:true).frame(width:32*s,height:32*s).clipShape(Circle())
                        .overlay {
                            Circle().fill(Color(red:32/255,green:35/255,blue:40/255))
                                .overlay(Circle().strokeBorder(.white.opacity(0.9),lineWidth:1.25*s))
                                .overlay(Image(systemName:"plus").font(.system(size:10*s,weight:.bold)))
                                .frame(width:19*s,height:19*s).offset(x:11*s,y:10*s)
                        }.frame(width:44*s,height:44*s).contentShape(Rectangle())
                }.accessibilityLabel("Adicionar Story")
                    .padding(.leading,-3*s).padding(.trailing,-3*s)
                Text("Seu story").font(.system(size:14*s,weight:.semibold))
                Text(story.playbackAge).font(.system(size:14*s)).lineLimit(1)
                Spacer(minLength:0)
                Button(action:close) {
                    StorySymbol.close.stroke(style:StrokeStyle(lineWidth:2*s,lineCap:.round))
                        .frame(width:24*s,height:24*s)
                        .frame(width:44*s,height:44*s).contentShape(Rectangle())
                }.padding(.trailing,-11*s).accessibilityLabel("Fechar")
            }
            Spacer()
            VStack {
                Text(story.caption).font(.system(size:22*s,weight:.semibold))
                if let name = story.mention,!name.isEmpty { Text(name.hasPrefix("@") ? name : "@"+name).underline().font(.headline) }
            }.multilineTextAlignment(.center).shadow(radius:3).allowsHitTesting(false)
            HStack {
                Button { open(.note) } label: {
                    let note = story.commentLines.first
                    Text(note ?? "Diga algo…").lineLimit(1)
                        .font(.system(size:12*s)).foregroundStyle(.white.opacity(note == nil ? 0.08 : 0.95))
                        .frame(minHeight:40).contentShape(Rectangle())
                }
                Spacer()
            }
        }.padding(.horizontal,9*s).padding(.top,8*s)
    }

    var actions:some View {
        HStack(spacing:0) {
            item("Atividade",110,activity) {
                HStack(spacing:-4*s) {
                    if story.reach == 0 { StorySymbol.chart.icon(24*s) }
                    ForEach(0..<max(0,min(3,story.reach)),id:\.self) { i in
                        Photo(key:story.person(i).avatar,person:true).frame(width:26*s,height:26*s).clipShape(Circle())
                            .overlay(Circle().stroke(backdrop,lineWidth:1.5*s))
                    }
                }
            }
            item("Compartilhar no...",102,{ open(.share) }) { PlayerShareMark(scale:s) }
            item("Turbinar",78,{ open(.boost) }) { StorySymbol.trend.icon(24*s) }
            item("Mencionar",64,{ open(.mention) }) {
                PlayerMentionMark().stroke(style:StrokeStyle(lineWidth:2*s,lineCap:.round,lineJoin:.round))
                    .frame(width:24*s,height:24*s)
            }
            item("Mais",71.5,more) { StoryDots(s:s) }
        }.padding(.trailing,4.5*s)
            .font(.system(size:11*s,weight:.medium)).lineLimit(1).minimumScaleFactor(0.8)
            .frame(height:74*s).frame(maxWidth:.infinity)
    }
    private func item<Mark:View>(_ name:String,_ width:CGFloat,_ action:@escaping ()->Void,
                                 @ViewBuilder mark:()->Mark) -> some View {
        let icon = mark()
        return Button(action:action) {
            VStack(spacing:6.5*s) {
                icon.frame(height:26*s).accessibilityHidden(true)
                Text(name).frame(height:14*s)
            }.padding(.bottom,4.5*s)
                .frame(width:width*s,height:74*s,alignment:.bottom)
                .contentShape(Rectangle())
        }
    }
}
