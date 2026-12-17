import SwiftUI
import AVFoundation

struct ServiceKey:View {
    let title:String
    let service:GeminiFixService
    @State private var key=""
    @State private var message=""
    var body:some View {
        SecureField(title+" API key",text:$key).textInputAutocapitalization(.never).autocorrectionDisabled()
        Button("Save "+title+" key") {
            message=service.saveAPIKeyToKeychain(key) ? "Stored in app Keychain" : "Keychain unavailable"
            key=""
        }.disabled(key.isEmpty || key.contains(where:{$0.isWhitespace}))
        Button("Remove "+title+" key",role:.destructive){service.deleteAPIKeyFromKeychain();key="";message="Revoke the key at your provider if needed."}
        Text(message).font(.caption)
    }
}
struct VoiceInput:View {
    @Binding var text:String
    @State private var service=GeminiFixService(account:"speech")
    @State private var recorder:AVAudioRecorder?
    @State private var player:AVAudioPlayer?
    @State private var audio:Data?
    @State private var status=""
    @State private var task:Task<Void,Never>?
    @State private var ticket=UUID()
    @State private var approved=false
    @State private var transcript=""
    @Environment(\.scenePhase) private var phase
    private func stop() {
        if let r=recorder {
            r.stop()
            audio=try? Data(contentsOf:r.url)
            r.deleteRecording()
            recorder=nil
            status=audio==nil ? "No recording available" : "Listen before sending."
        }
        player?.stop();player=nil
        try? AVAudioSession.sharedInstance().setActive(false,options:.notifyOthersOnDeactivation)
    }
    private func discard(){
        ticket=UUID()
        task?.cancel();task=nil
        stop();audio=nil;approved=false;transcript="";status=""
    }
    private func record() {
        discard()
        let token=ticket
        task=Task { @MainActor in
            guard await AVAudioApplication.requestRecordPermission() else {status="Microphone permission denied";task=nil;return}
            guard token==ticket else {return}
            do {
                let session=AVAudioSession.sharedInstance()
                try session.setCategory(.playAndRecord,mode:.default,options:[.defaultToSpeaker])
                try session.setActive(true)
                let url=FileManager.default.temporaryDirectory.appendingPathComponent(token.uuidString+".m4a")
                let r=try AVAudioRecorder(url:url,settings:[AVFormatIDKey:kAudioFormatMPEG4AAC,AVSampleRateKey:24000,AVNumberOfChannelsKey:1,AVEncoderBitRateKey:48000])
                guard r.record(forDuration:20) else {throw CocoaError(.fileWriteUnknown)}
                recorder=r;status="Recording • up to 20 seconds"
                try await Task.sleep(for:.seconds(20))
                if token==ticket {stop();task=nil}
            } catch { if token==ticket {stop();task=nil;status="Could not record audio"} }
        }
    }
    var body:some View {
        Text("Use the iOS microphone in the text box below for system dictation. Alternatively, record and review a clip here. OpenAI transcription uses a separate, potentially billable API key. Never record secrets.").font(.caption)
        ServiceKey(title:"OpenAI speech",service:service)
        if recorder != nil {
            Button("Stop recording"){ticket=UUID();task?.cancel();task=nil;stop()}
        } else if let audio {
            Button("Play recording"){
                do {
                    let session=AVAudioSession.sharedInstance()
                    try session.setCategory(.playback);try session.setActive(true)
                    player=try AVAudioPlayer(data:audio);player?.play()
                } catch {status="Playback failed"}
            }
            Toggle("Send only this clip to OpenAI",isOn:$approved).disabled(task != nil)
            Button("Transcribe clip") {
                let token=ticket
                status="Transcribing…"
                task=Task { @MainActor in
                    do {
                        let result=try await service.transcribe(audio,approved:approved)
                        guard ticket==token else {return}
                        transcript=result;status=""
                    } catch {if token==ticket {status=serviceMessage(error)}}
                    if token==ticket {task=nil}
                }
            }.disabled(!approved || task != nil)
            if !transcript.isEmpty {
                Text(transcript)
                Button("Use transcript for edits or translation"){text=transcript}
                Button("Copy transcript"){UIPasteboard.general.string=transcript}
            }
            Button("Cancel and discard clip",role:.destructive){discard()}
        } else {Button("Record clip"){record()}.disabled(task != nil)}
        Text(status).font(.caption).onDisappear {discard()}.onChange(of:phase){_,new in if new == .background {discard()} }
    }
}
