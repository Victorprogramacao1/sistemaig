import SwiftUI
import AVFoundation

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

struct Live: View {
    let start:Int
    let peak:Int
    let seconds:Int
    @Environment(\.dismiss) var dismiss
    @State var front = true
    @State var allowed:Bool?
    @State var began = Date()
    @State var ended:Int?
    let comments:[String]
    init(start:Int,peak:Int,seconds:Int,comments:[String]) {
        self.start = start
        self.peak = max(start,peak)
        self.seconds = max(1,seconds)
        self.comments = comments
    }
    func count(_ t:Int) -> Int {
        guard t < seconds else { return peak }
        return start + Int(Double(peak-start)*Double(max(0,t))/Double(seconds))
    }
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let ended {
                VStack(spacing:20) {
                    Text("Simulação encerrada").font(.title2.bold())
                    Text("Duração de \(ended) s")
                    Text("Pico de \(number(count(ended))) espectadores")
                    Button("Voltar ao perfil") { dismiss() }.buttonStyle(.bordered)
                }
            } else {
                if allowed == true { Preview(front:front).id(front).ignoresSafeArea() }
                else if allowed == false { Text("Simulação sem câmera") }
                LinearGradient(colors:[.black.opacity(0.55),.clear,.black.opacity(0.8)],startPoint:.top,endPoint:.bottom).ignoresSafeArea()
                TimelineView(.periodic(from:began,by:1)) { tick in
                    let t = max(0,Int(tick.date.timeIntervalSince(began)))
                    VStack(alignment:.leading,spacing:14) {
                        HStack {
                            Text("LIVE SIMULADA").font(.caption.bold()).padding(6).background(.pink,in:Capsule())
                            Label(number(count(t)),systemImage:"eye").font(.subheadline.bold())
                            Spacer()
                            Button("Encerrar") { ended = t }
                        }
                        Spacer()
                        if !comments.isEmpty { ForEach(max(0,t-3)...t,id:\.self) { i in
                            Text(comments[i % comments.count]).font(.subheadline.bold()).lineLimit(2).shadow(radius:3) }
                        }
                        HStack {
                            Text("Comentários fictícios").font(.caption)
                            Spacer()
                            Button { front.toggle() } label: { Image(systemName:"camera.rotate.fill").font(.title) }
                        }
                    }.padding()
                }
            }
        }.foregroundStyle(.white).tint(.white)
        .task { allowed = await AVCaptureDevice.requestAccess(for:.video) }
    }
}
