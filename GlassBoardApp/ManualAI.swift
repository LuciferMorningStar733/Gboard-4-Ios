import SwiftUI
import UIKit

struct ManualAI: View {
    @State private var service = GeminiFixService()
    @State private var deepl=GeminiFixService(account:"deepl")
    @State private var useDeepL=false
    @State private var consent = false
    @State private var relay = false
    @State private var address = ""
    @State private var key = ""
    @State private var text = ""
    @State private var mode = "AI Fix"
    @State private var status = ""
    @State private var preview: GeminiFixPreview?
    @State private var nonce = UUID()
    @State private var network:Task<Void,Never>?
    @State private var running = false

    private func stop() {
        network?.cancel();network=nil
        nonce = UUID()
        service.cancelInFlight()
        preview = nil
        running = false
    }
    var body: some View {
        DisclosureGroup("Dictation and voice transcription") { VoiceInput(text:$text) }
        Text("Only send public text. Google may use unpaid inputs and outputs to improve products. Human reviewers may read them. Never enter passwords, OTPs or private information. A client key can be extracted from a compromised device.").font(.caption)
        Toggle("Enable manual requests and accept data use",isOn:$consent).onChange(of:consent) { _,_ in stop() }
        if consent {
            Toggle("DeepL translation",isOn:$useDeepL).onChange(of:useDeepL) { _,_ in stop();relay=false;key="";mode="English" }
            if useDeepL {
                ServiceKey(title:"DeepL",service:deepl)
                Text("Sends the displayed text to DeepL. Use Gemini for Hinglish and unsupported languages.")
            } else {
            Toggle("Use my HTTPS relay",isOn:$relay).onChange(of:relay) { _,_ in stop(); key = "";mode="AI Fix" }
            if relay {
                TextField("HTTPS endpoint",text:$address).textInputAutocapitalization(.never).autocorrectionDisabled()
                SecureField("Private relay token • 24+ characters",text:$key)
                Text("Transfer copies your relay credential to the local pasteboard for 60 seconds. Other apps with paste access could read it. Import in Translate before copying your snippet.").font(.caption)
                Button("Copy relay setup for inline translation") {
                    guard let url = URL(string:address), url.scheme == "https", key.count >= 24,
                          let data = try? JSONEncoder().encode(RelayConfig(url:url,token:key)) else { status = "Check endpoint and relay token."; return }
                    UIPasteboard.general.setItems([["public.utf8-plain-text":"GBRelay:"+data.base64EncodedString()]],options:[.localOnly:true,.expirationDate:Date().addingTimeInterval(60)])
                    status = "Local relay setup copied."
                }
            } else {
                SecureField("Gemini key",text:$key)
                Button("Save in device Keychain") {
                    let parsed:String
                    do { parsed=try GeminiFixService.parseGeminiKey(key) }
                    catch let problem as GeminiFixService.KeyInputError {status=problem.message;return}
                    catch {status="Copy your key again.";return}
                    status = service.saveAPIKeyToKeychain(parsed) ? "Saved in the app only." : "Keychain unavailable. Use your relay."
                    key = ""
                }
            }
            }
            Picker("Action",selection:$mode) {
                if !useDeepL {
                    Text("AI Fix").tag("AI Fix")
                    if !relay { ForEach(["Enhance","Professional","Casual","Geeky","Formal","Rephrase","Shorten"],id:\.self){ Text($0) } }
                }
                ForEach(TranslateTargetLanguage.allCases) { lang in Text(lang.rawValue).tag(lang.rawValue) }
            }.onChange(of:mode) { _,_ in stop() }
            TextField("Exact text to send • up to 280 characters, no digits",text:$text,axis:.vertical)
                .autocorrectionDisabled().onChange(of:text) { _,_ in stop() }
            Button(running ? "Cancel" : "Send displayed text") {
                if running { stop(); return }
                service.isEnabled = true
                service.freeTierDisclosureAccepted = consent
                service.relayEndpointURL = relay ? URL(string:address) : nil
                service.relayToken = relay ? key : nil
                if relay && (service.relayEndpointURL?.scheme != "https" || key.count < 24) { status = "Check relay settings."; return }
                let ticket = nonce
                let request = GeminiFixRequest(snippet:text,contextFingerprint:ticket.uuidString)
                running = true
                preview = nil
                status = ""
                network=Task { @MainActor in
                    defer { if nonce == ticket { running = false } }
                    do {
                        let result:GeminiFixPreview
                        if useDeepL,let target=TranslateTargetLanguage(rawValue:mode) {
                            let translated=try await deepl.deepL(request.snippet,to:target,consent:consent,access:true)
                            result=GeminiFixPreview(original:request.snippet,suggested:translated,modelUsed:"DeepL",contextFingerprint:ticket.uuidString)
                        } else {result=try await service.requestFix(request,target:TranslateTargetLanguage(rawValue:mode),action:mode)}
                        if nonce == ticket && text == result.original { preview = result }
                    } catch { if nonce == ticket { status = serviceMessage(error) } }
                }
            }.disabled(!GeminiFixService.permitted(text))
            if let preview {
                Text(preview.suggested)
                Button("Copy preview") {
                    guard preview.original == text, let value = try? service.validatePreview(preview,currentContextFingerprint:nonce.uuidString) else { return }
                    UIPasteboard.general.string = value
                }
            }
        }
        Button("Remove app Gemini key",role:.destructive) {
            stop()
            service.deleteAPIKeyFromKeychain()
            key = ""
            status = "Check Google AI Studio to revoke a key."
        }
        Text(status).font(.caption).onDisappear { stop() }
    }
}
