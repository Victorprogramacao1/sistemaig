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
    @State private var muted = false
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
                    LinearGradient(colors:[.black.opacity(0.36),.clear,.clear,.clear,.black.opacity(0.46)],startPoint:.top,endPoint:.bottom)
                        .contentShape(Rectangle()).gesture(control(box.size.width))
                    overlay
                }.frame(width:box.size.width,height:box.size.height).clipShape(RoundedRectangle(cornerRadius:10*s))
            }
            actions
        }.background(Color(red:0.05,green:0.07,blue:0.08).ignoresSafeArea())
            .foregroundStyle(.white)
            .onAppear { start() }.onDisappear { player?.pause(); player = nil }
            .onChange(of:story.movie) { _,_ in start() }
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
        VStack(spacing:6*s) {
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
                        .overlay(alignment:.bottomTrailing) {
                            Image(systemName:"plus").font(.system(size:9*s,weight:.bold)).padding(3*s).background(.black,in:Circle())
                        }
                }
                Text("Seu story").font(.system(size:14*s,weight:.semibold))
                Text(story.age ?? "agora").font(.system(size:14*s)).lineLimit(1)
                Spacer()
                if player != nil {
                    Button { muted.toggle(); player?.isMuted = muted } label: {
                        Image(systemName:muted ? "speaker.slash.fill" : "speaker.wave.2.fill").frame(width:36,height:38)
                    }
                }
                Button(action:close) { Image(systemName:"xmark").font(.system(size:23*s)).frame(width:32,height:38) }
            }.shadow(radius:2)
            Spacer()
            VStack {
                Text(story.caption).font(.system(size:22*s,weight:.semibold))
                if let name = story.mention,!name.isEmpty { Text(name.hasPrefix("@") ? name : "@"+name).underline().font(.headline) }
            }.multilineTextAlignment(.center).shadow(radius:3).allowsHitTesting(false)
            HStack {
                Button { open(.note) } label: {
                    Text(story.commentLines.first ?? "Diga algo…").lineLimit(1)
                        .font(.system(size:12*s)).foregroundStyle(.white.opacity(0.7)).frame(minHeight:40)
                }
                Spacer()
            }
        }.padding(.horizontal,9*s).padding(.top,8*s)
    }
    var actions:some View {
        HStack(spacing:0) {
            Button(action:activity) {
                VStack(spacing:5*s) {
                    HStack(spacing:-6*s) {
                        if story.reach == 0 { Image(systemName:"chart.bar") }
                        ForEach(0..<min(3,story.reach),id:\.self) { i in
                            Photo(key:story.person(i).avatar,person:true).frame(width:26*s,height:26*s).clipShape(Circle())
                                .overlay(Circle().stroke(.black,lineWidth:1))
                        }
                    }.frame(height:26*s)
                    Text("Atividade")
                }.frame(width:98*s)
            }
            item("Compartilhar no…","bubble.left.and.bubble.right",105) { open(.share) }
            item("Turbinar","arrow.up.right",72) { open(.boost) }
            item("Mencionar","at",72) { open(.mention) }
            item("Mais","ellipsis",64,more)
        }.font(.system(size:11*s,weight:.medium)).lineLimit(1).minimumScaleFactor(0.75)
            .frame(height:74*s).frame(maxWidth:.infinity)
    }
    func item(_ name:String,_ icon:String,_ width:CGFloat,_ action:@escaping ()->Void) -> some View {
        Button(action:action) {
            VStack(spacing:5*s) {
                if icon == "ellipsis" { StoryDots(s:s).frame(width:32*s,height:26*s) }
                else { Image(systemName:icon).font(.system(size:20*s)).frame(height:26*s) }
                Text(name)
            }.frame(width:width*s)
        }
    }
}
