import SwiftUI
import AVFoundation
import PhotosUI

final class CameraView: UIView {
    override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
    let session = AVCaptureSession()
    let queue = DispatchQueue(label:"local.camera")
    func open(_ front: Bool) {
        guard let preview = layer as? AVCaptureVideoPreviewLayer else { return }
        preview.videoGravity = .resizeAspectFill
        preview.session = session
        queue.async { [session] in
            guard let device = AVCaptureDevice.default(.builtInWideAngleCamera,for:.video,position:front ? .front : .back),
                  let input = try? AVCaptureDeviceInput(device:device) else { return }
            session.beginConfiguration()
            session.inputs.forEach { session.removeInput($0) }
            if session.canAddInput(input) { session.addInput(input) }
            session.commitConfiguration()
            if !session.isRunning { session.startRunning() }
        }
    }
}
struct Preview: UIViewRepresentable {
    let front: Bool
    func makeUIView(context:Context) -> CameraView {
        let view = CameraView()
        view.open(front)
        return view
    }
    func updateUIView(_ uiView:CameraView,context:Context) {}
    static func dismantleUIView(_ view:CameraView, coordinator:Void) {
        view.queue.async { [session = view.session] in session.stopRunning() }
    }
}


enum LivePanel:String,Identifiable {
    case settings = "Opções da Live", viewers = "Espectadores", effects = "Efeitos"
    case filters = "Filtros", link = "Link", shop = "Produto", guests = "Participantes"
    case invite = "Convidar", questions = "Perguntas", share = "Compartilhar"
    var id:String { rawValue }
}
struct LiveRoom {
    var front = false, camera = true, muted = false, showChat = true, showCount = true
    var elapsed = 0, highest = 0
    var hearts = 0
    var chat = LiveChat()
    var guest:Spectator?
    var invited = Set<String>()
    var tint = 0
    var effect = ""
    var seenFilter = false, seenShop = false
    var link = "", product = "", price = ""
    var questions:[String] = []
    var question = ""
    var panel:LivePanel?
    var notice = ""
    var filterColor:Color {
        switch tint {
        case 1: return Color.orange.opacity(0.19)
        case 2: return Color.blue.opacity(0.16)
        case 3: return Color.pink.opacity(0.15)
        case 4: return Color.black.opacity(0.34)
        case 5: return Color.white.opacity(0.16)
        default: return .clear
        }
    }
    var url:URL? {
        let text = link.trimmingCharacters(in:.whitespacesAndNewlines)
        guard let value = URL(string:text),["https","http"].contains(value.scheme?.lowercased() ?? ""),
              let host = value.host,!host.isEmpty else { return nil }
        return value
    }
    mutating func tick(_ time:Int,page:Page) {
        guard time > elapsed else { return }
        elapsed = time
        highest = max(highest,page.liveCount(time))
        let lines = page.messages
        if showChat,time >= 4,time % 2 == 0,!lines.isEmpty {
            chat.add(lines[((time-4)/2) % lines.count])
        }
    }
}

struct Live:View {
    @Binding var page:Page
    @Environment(\.dismiss) var dismiss
    @Environment(\.scenePhase) var phase
    @State var room = LiveRoom()
    @State var allowed:Bool?
    @State var countdown = 3
    @State var finished = false
    @State var confirm = false
    @State var input = ""
    @State var selection:PhotosPickerItem?
    @State var background:UIImage?
    @State var choosing = false
    @FocusState var composing:Bool
    var dark:Color { Color(red:0.05,green:0.065,blue:0.075) }
    var viewers:Int { page.liveCount(room.elapsed) }
    var body:some View {
        GeometryReader { box in
            let s = box.size.width/709
            if finished { summary }
            else {
                VStack(spacing:0) {
                    stage(s).frame(maxWidth:.infinity,maxHeight:.infinity)
                    if countdown > 0 {
                        Button("Cancelar") { dismiss() }
                            .font(.system(size:24*s,weight:.semibold)).foregroundStyle(.black)
                            .frame(width:165*s,height:71*s)
                            .background(.white,in:RoundedRectangle(cornerRadius:21*s))
                            .frame(height:123*s)
                    } else { footer(s) }
                }
            }
        }.background(dark.ignoresSafeArea()).foregroundStyle(.white)
            .preferredColorScheme(.dark).buttonStyle(.plain)
            .task { await begin() }
            .task(id:room.notice) {
                guard !room.notice.isEmpty else { return }
                do { try await Task.sleep(for:.seconds(2)) } catch { return }
                room.notice = ""
            }
            .photosPicker(isPresented:$choosing,selection:$selection,matching:.images)
            .task(id:selection) {
                guard let item = selection else { return }
                defer { selection = nil }
                if let data = try? await item.loadTransferable(type:Data.self),
                   let image = UIImage(data:data),
                   let thumb = await image.byPreparingThumbnail(ofSize:CGSize(width:1920,height:1920)) {
                    background = thumb
                } else { room.notice = "Não foi possível abrir a foto." }
            }
            .sheet(item:$room.panel) { panel in
                LivePanelView(page:$page,room:$room,panel:panel)
                    .preferredColorScheme(.dark)
                    .presentationDetents([.medium,.large]).presentationDragIndicator(.visible)
            }
            .confirmationDialog("Encerrar a Live?",isPresented:$confirm,titleVisibility:.visible) {
                Button("Encerrar Live",role:.destructive) {
                    room.highest = max(room.highest,viewers)
                    finished = true
                    background = nil
                }
                Button("Continuar",role:.cancel) {}
            }
    }
    @MainActor func begin() async {
        room.front = page.liveFront ?? false
        allowed = await AVCaptureDevice.requestAccess(for:.video)
        guard !Task.isCancelled else { return }
        do {
            while countdown > 0 {
                try await Task.sleep(for:.seconds(1))
                if phase == .active { countdown -= 1 }
            }
            room.highest = page.start
            let start = Date()
            while !finished && !Task.isCancelled {
                try await Task.sleep(for:.seconds(1))
                if !finished { room.tick(Int(Date().timeIntervalSince(start)),page:page) }
            }
        } catch { return }
    }
    func show(_ panel:LivePanel) {
        composing = false
        room.panel = panel
    }
    func stage(_ s:CGFloat) -> some View {
        GeometryReader { box in
            ZStack {
                VStack(spacing:1) {
                    if page.liveFrame == true && room.guest == nil && !composing && countdown == 0 {
                        framedVideo(s,box.size.height)
                    } else {
                        video(s).frame(maxWidth:.infinity,maxHeight:.infinity)
                    }
                    if let guest = room.guest {
                        ZStack {
                            Color(white:0.13)
                            VStack {
                                Photo(key:guest.avatar,person:true).frame(width:124*s,height:124*s).clipShape(Circle())
                                Text(guest.handle).font(.system(size:23*s,weight:.semibold))
                            }
                        }.frame(height:box.size.height*0.5)
                    }
                }.allowsHitTesting(false)
                if countdown > 0 {
                    dark.opacity(0.68)
                    if allowed != nil {
                        CountdownSquare(value:countdown,s:s).offset(y:box.size.height*0.032)
                    } else { ProgressView().tint(.white) }
                } else {
                    LinearGradient(colors:[.black.opacity(0.32),.clear,.clear,.black.opacity(0.6)],startPoint:.top,endPoint:.bottom)
                        .contentShape(Rectangle()).onTapGesture { composing = false }
                    controls(s,box.size.height)
                }
            }.frame(width:box.size.width,height:box.size.height)
                .clipShape(RoundedRectangle(cornerRadius:(countdown > 0 ? 34 : 12)*s,style:.continuous))
        }
    }
    func video(_ s:CGFloat) -> some View {
        GeometryReader { box in
            ZStack {
                Color.black
                if let background {
                    Image(uiImage:background).resizable().scaledToFill()
                        .frame(width:box.size.width,height:box.size.height).clipped()
                } else if room.camera && allowed == true && phase == .active {
                    Preview(front:room.front).id(room.front)
                } else {
                    VStack(spacing:15*s) {
                        Photo(key:page.avatar,person:true).frame(width:160*s,height:160*s).clipShape(Circle())
                        Text(page.hostName()).font(.system(size:27*s,weight:.semibold))
                        if allowed == false { Text("Câmera sem permissão").font(.caption) }
                    }
                }
                room.filterColor
                if !room.effect.isEmpty {
                    LiveEffect(symbol:room.effect).id(room.effect)
                }
            }.frame(width:box.size.width,height:box.size.height).clipped()
        }
    }
    var summary:some View {
        VStack(spacing:20) {
            Photo(key:page.avatar,person:true).frame(width:84,height:84).clipShape(Circle())
            Text(page.hostName()).font(.headline)
            Text("Live encerrada").font(.title2.bold())
            Text("Duração de \(room.elapsed) s")
            Text("Pico de \(number(room.highest)) espectadores")
            Text("\(room.chat.sent) comentários")
            if room.hearts > 0 { Label(number(room.hearts),systemImage:"heart.fill") }
            Button("Voltar ao perfil") { dismiss() }.buttonStyle(.borderedProminent)
        }.frame(maxWidth:.infinity,maxHeight:.infinity)
    }
}

struct CountdownSquare:View {
    let value:Int
    let s:CGFloat
    @State private var remaining:CGFloat = 1
    var body:some View {
        ZStack {
            RoundedRectangle(cornerRadius:68*s,style:.circular)
                .trim(from:0,to:remaining)
                .stroke(.white,style:StrokeStyle(lineWidth:24*s,lineCap:.butt))
                .rotationEffect(.degrees(90)).scaleEffect(x:-1,y:1)
            Text(String(value)).font(.system(size:112*s,weight:.semibold)).monospacedDigit()
        }.frame(width:244*s,height:244*s)
            .onAppear { withAnimation(.linear(duration:3)) { remaining = 0 } }
    }
}

struct LiveEffect:View {
    let symbol:String
    @State private var origin = Date()
    var body:some View {
        TimelineView(.animation(minimumInterval:1.0/30)) { frame in
            GeometryReader { box in
                let t = frame.date.timeIntervalSince(origin)
                ForEach(0..<10,id:\.self) { i in
                    let progress = (t/4 + Double(i)/10).truncatingRemainder(dividingBy:1)
                    let x = 0.12 + Double(i%4)*0.18 + sin(t+Double(i))*0.06
                    Text(symbol).font(.system(size:CGFloat(20+i%3*6))).opacity(1-progress)
                        .position(x:box.size.width*CGFloat(x),y:box.size.height*CGFloat(1-progress))
                }
            }
        }
    }
}

extension Live {
    func framedVideo(_ s:CGFloat,_ height:CGFloat) -> some View {
        let top = height*0.335
        let middle = height*0.328
        let phone = (page.liveContact ?? "").trimmingCharacters(in:.whitespacesAndNewlines)
        let call = (page.liveCall ?? "").trimmingCharacters(in:.whitespacesAndNewlines)
        return VStack(spacing:0) {
            ZStack {
                RadialGradient(colors:[Color(red:0.02,green:0.20,blue:0.91),Color(red:0,green:0.06,blue:0.43)],center:.center,startRadius:0,endRadius:410*s)
                Photo(key:page.avatar,person:true).frame(width:top*0.54,height:top*0.54).clipShape(Circle())
                    .overlay(Circle().stroke(.white.opacity(0.86),lineWidth:4*s))
                    .shadow(color:.black.opacity(0.36),radius:10*s,y:7*s)
                    .offset(y:37*s)
            }.frame(height:top)
            video(s).frame(height:middle)
            VStack(spacing:8*s) {
                Text(call.isEmpty ? "PARTICIPE AO VIVO" : call.uppercased())
                    .font(.system(size:19*s,weight:.heavy)).italic().tracking(4*s)
                if !phone.isEmpty {
                    HStack(spacing:14*s) {
                        Image(systemName:"phone.circle").font(.system(size:49*s))
                        Text(phone).font(.system(size:45*s,weight:.black)).italic()
                    }.foregroundStyle(Color(red:0.2,green:0.95,blue:1))
                }
                Text("SIGA NOSSAS REDES SOCIAIS").font(.system(size:22*s,weight:.heavy)).padding(.top,9*s)
                HStack(spacing:9*s) {
                    Image(systemName:"camera")
                    Text("@"+page.username).italic()
                }.font(.system(size:33*s,weight:.heavy))
                Spacer(minLength:0)
            }.lineLimit(1).minimumScaleFactor(0.52).padding(.horizontal,24*s).padding(.top,15*s)
                .frame(maxWidth:.infinity,maxHeight:.infinity)
                .background(LinearGradient(colors:[Color(red:0.01,green:0.09,blue:0.54),Color(red:0,green:0.025,blue:0.18)],startPoint:.top,endPoint:.bottom))
        }.frame(height:height).clipped()
    }
}
