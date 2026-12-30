import SwiftUI
import AVFoundation

final class DMVoice:NSObject,ObservableObject,AVAudioPlayerDelegate {
    @Published var playing = ""
    private var player:AVAudioPlayer?
    func play(_ key:String) throws {
        let same = playing == key
        stop()
        if same { return }
        let player = try AVAudioPlayer(contentsOf:Media.directory.appendingPathComponent(key))
        player.delegate = self
        guard player.play() else { throw CocoaError(.fileReadUnknown) }
        self.player = player
        playing = key
    }
    func stop() {
        player?.stop()
        player = nil
        playing = ""
    }
    func audioPlayerDidFinishPlaying(_ player:AVAudioPlayer,successfully flag:Bool) {
        DispatchQueue.main.async { if player === self.player { self.stop() } }
    }
}

struct VoicePanel:View {
    let send:(String)->Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scene
    @State private var recorder:AVAudioRecorder?
    @State private var active = false
    @State private var pending = false
    @State private var failed = false
    @State private var start = Date()
    @State private var visible = false
    @State private var ownsSession = false
    private func releaseAudio() {
        if ownsSession {
            let session = AVAudioSession.sharedInstance()
            try? session.setActive(false,options:.notifyOthersOnDeactivation)
            try? session.setCategory(.ambient,mode:.default)
            ownsSession = false
        }
    }
    private func stop() {
        recorder?.stop()
        active = false
        releaseAudio()
    }
    private func begin() {
        pending = true
        Task { @MainActor in
            defer { pending = false }
            let allowed = await AVAudioApplication.requestRecordPermission()
            guard visible else { return }
            guard allowed else { failed = true; return }
            do {
                let session = AVAudioSession.sharedInstance()
                try session.setCategory(.playAndRecord,mode:.default,options:.defaultToSpeaker)
                ownsSession = true
                try session.setActive(true)
                let file = Media.directory.appendingPathComponent("sim-"+UUID().uuidString+".m4a")
                let r = try AVAudioRecorder(url:file,settings:[
                    AVFormatIDKey:kAudioFormatMPEG4AAC,AVSampleRateKey:44100.0,AVNumberOfChannelsKey:1,
                    AVEncoderAudioQualityKey:AVAudioQuality.high.rawValue])
                guard r.record() else { throw CocoaError(.fileWriteUnknown) }
                recorder = r
                start = Date()
                active = true
            } catch { failed = true; releaseAudio() }
        }
    }
    var body:some View {
        VStack(spacing:22) {
            Text("Mensagem de voz").font(.headline)
            if failed { Text("Confira a permissão do microfone em Ajustes.").foregroundStyle(.secondary) }
            if active {
                Text(start,style:.timer).monospacedDigit().font(.title)
                Button("Parar",systemImage:"stop.circle.fill") { stop() }.tint(.red)
            } else if let recorder {
                Button("Adicionar à conversa",systemImage:"paperplane.fill") {
                    send(recorder.url.lastPathComponent)
                    self.recorder = nil
                    dismiss()
                }
            } else {
                Button("Gravar",systemImage:"mic.fill") { begin() }.disabled(pending)
            }
            Button("Cancelar",role:.cancel) { dismiss() }
        }.buttonStyle(.bordered).tint(.indigo).presentationDetents([.medium])
            .onAppear { visible = true }
            .onChange(of:scene) { _,phase in if phase == .background { stop() } }
            .onDisappear {
                visible = false
                stop()
                recorder?.deleteRecording()
            }
    }
}

enum DMCall:String,Identifiable {
    case audio = "Chamada de áudio", video = "Chamada de vídeo"
    var id:String { rawValue }
}
struct LocalCall:View {
    let thread:DMThread
    let kind:DMCall
    @Environment(\.dismiss) private var dismiss
    @State private var start = Date()
    var body:some View {
        VStack(spacing:18) {
            Spacer()
            Photo(key:thread.avatar,person:true).frame(width:110,height:110).clipShape(Circle())
            Text(thread.name).font(.title2.bold())
            Label(kind.rawValue,systemImage:kind == .video ? "video" : "phone")
            Text("Prévia local • Nenhuma ligação será feita").font(.footnote)
            Text(start,style:.timer).monospacedDigit()
            Spacer()
            Button { dismiss() } label: {
                Image(systemName:"phone.down.fill").font(.title).frame(width:66,height:66).background(.red,in:Circle())
            }.accessibilityLabel("Encerrar").padding(.bottom,32)
        }.frame(maxWidth:.infinity).foregroundStyle(.white)
            .background(LinearGradient(colors:[.indigo,.black],startPoint:.top,endPoint:.bottom).ignoresSafeArea())
    }
}
