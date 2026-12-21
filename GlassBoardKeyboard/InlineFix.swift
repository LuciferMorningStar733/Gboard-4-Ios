import SwiftUI
import UIKit

/// No raw context leaves this process. Only the displayed excerpt reaches requestFix.
enum FixExcerpt {
    static func make(_ stamp:CursorStamp?, phrase:Bool) -> String? {
        guard let stamp, stamp.after?.first?.isLetter != true, stamp.after?.first?.isNumber != true else { return nil }
        let line = String(stamp.before.split(separator:"\n",omittingEmptySubsequences:false).last ?? "")
        let tail = line.reversed().prefix(while:{ $0 == " " }).count
        guard tail <= 2 else { return nil }
        let trimmed = String(line.dropLast(tail))
        let parts = trimmed.split(separator:" ",omittingEmptySubsequences:false)
        let sample = parts.suffix(phrase ? 10 : 1).joined(separator:" ")
        guard !sample.isEmpty, sample.count <= 80, sample.count < 96,
              !sample.hasPrefix(" "), GeminiFixService.permitted(sample),
              sample.allSatisfy({ $0.isLetter || " ',?!-’".contains($0) }),
              sample.split(separator:" ").allSatisfy({ $0.count <= 22 }),
              stamp.before.range(of:"(?i)password|passcode|secret|api[_ -]?key|bearer|otp|token|pin code",options:.regularExpression) == nil else { return nil }
        return sample + String(repeating:" ",count:tail)
    }

    static func replacement(_ preview:GeminiFixPreview, stamp:CursorStamp, live:CursorStamp?) -> String? {
        guard stamp == live, preview.original.trimmingCharacters(in:.whitespaces) != preview.suggested, [false,true].contains(where:{ make(stamp,phrase:$0) == preview.original }),
              !preview.suggested.isEmpty, preview.suggested.count <= 200,
              !preview.suggested.contains(where:{ $0.isNewline || $0.isNumber }) else { return nil }
        return preview.suggested + String(preview.original.reversed().prefix(while:{ $0 == " " }))
    }
}

struct InlineFix: View {
    let access:Bool
    let stamp:CursorStamp?
    let current:()->Bool
    let apply:(GeminiFixPreview,Bool)->Bool
    let close:()->Void
    @State private var service = GeminiFixService()
    @State private var check:Task<Void,Never>?
    @AppStorage("selectionQuickSendV1") private var quick=false
    @State private var configured = false
    @State private var action="Grammar"
    @State private var phrase = true
    @State private var running = false
    @State private var ticket = UUID()
    @State private var message = ""
    @State private var result:GeminiFixPreview?
    @State private var remember = false

    private func cancel() {
        check?.cancel(); check=nil
        ticket = UUID()
        service.cancelInFlight()
        running = false
        result = nil
        remember = false
        message = ""
    }
    private func send(_ sample:String,style:String?=nil) {
        let selected=style ?? action
        guard access, configured, current() else { message = "Reopen AI Fix at the intended cursor."; return }
        cancel()
        running = true
        service.isEnabled = true
        service.freeTierDisclosureAccepted = true
        let generation = ticket
        check = Task { @MainActor in
            defer { if generation == ticket { running = false; check=nil } }
            do {
                let request = GeminiFixRequest(snippet:sample,contextFingerprint:generation.uuidString)
                let preview = try await service.requestFix(request,target:selected=="Hinglish to English" ? .english : nil,action:selected)
                guard generation == ticket else { return }
                if preview.suggested == sample.trimmingCharacters(in:.whitespaces) { message = "No changes suggested."; return }
                guard current(), preview.original == sample, preview.contextFingerprint == generation.uuidString,
                      let stamp, FixExcerpt.replacement(preview,stamp:stamp,live:stamp) != nil else {
                    message = "Text changed or unusable response. Reopen AI Fix."
                    return
                }
                result = preview
            } catch { if generation == ticket { message = serviceMessage(error) } }
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment:.leading,spacing:10) {
                if access {
                    if !message.isEmpty { Text(message).font(.caption.bold()).accessibilityLabel(message) }
                    if configured {
                        HStack {
                            Button(check == nil ? "Test key" : "Cancel test") {
                                if check != nil {cancel(); return}
                                guard let key=service.loadAPIKeyFromKeychain() else {configured=false;message="Keychain unavailable. Paste again after unlocking.";return}
                                let generation=ticket
                                message="Checking model access…"
                                check=Task { @MainActor in
                                    defer { if generation==ticket {check=nil} }
                                    do {
                                        let models=try await service.discoverAvailableModels(apiKey:key)
                                        guard generation==ticket else {return}
                                        message=models.isEmpty ? "Key accepted. No compatible Flash model available." : "Key accepted. Gemini Flash models available."
                                    } catch {if generation==ticket {message=serviceMessage(error)}}
                                }
                            }.buttonStyle(.bordered).disabled(running)
                            Text("Checks Google’s model list without sending any typed text.").font(.caption)
                        }
                        Picker("Edit",selection:$action) {
                            ForEach(["Grammar","Hinglish to English","Enhance","Professional","Casual","Geeky","Formal","Rephrase","Shorten"],id:\.self) { Text($0) }
                        }.onChange(of:action) { _,_ in cancel() }
                        Picker("Send",selection:$phrase) {
                            Text("Last word").tag(false)
                            Text("Last phrase").tag(true)
                        }.pickerStyle(.segmented).onChange(of:phrase) { _,_ in cancel() }
                        if let sample = FixExcerpt.make(stamp,phrase:phrase) {
                            Text("Text to send").font(.caption).foregroundStyle(.secondary)
                            Text(verbatim:sample).font(.body).padding(8).background(.thinMaterial,in:RoundedRectangle(cornerRadius:10))
                            Text("Send buttons share the displayed excerpt with Google. Avoid private data.").font(.caption)
                            ScrollView(.horizontal,showsIndicators:false) {
                                HStack {
                                    ForEach(["Enhance","Professional","Geeky","Casual"],id:\.self) { style in
                                        Button("Send · "+style) { send(sample,style:style) }
                                            .buttonStyle(.bordered).disabled(running || check != nil)
                                    }
                                }
                            }
                            if let result {
                                Text(verbatim:result.suggested).font(.body.weight(.medium))
                                if Profile.validFix(sample,result.suggested) {
                                    Toggle("Remember this word fix offline",isOn:$remember)
                                }
                                Button("Apply correction") {
                                    if current() && apply(result,remember) { close() }
                                    else { cancel(); message = "Cursor changed. Nothing replaced." }
                                }.buttonStyle(.borderedProminent)
                            } else {
                                Text("Google may use free-tier requests and responses for training and human review. Never send secrets or private text.").font(.caption)
                                Button(running ? "Cancel" : "Send to Gemini") {
                                    if running { cancel() } else { send(sample) }
                                }.disabled(check != nil && !running).buttonStyle(.borderedProminent)
                            }
                        } else { Text("Place the cursor after a short, non-sensitive word. Numbers, links and sensitive formats are blocked.") }
                    }
                    if !configured {
                        Text("Connect Gemini").font(.headline)
                        Text("Copy your own Gemini key from AI Studio and paste it here only. This saves it to the keyboard’s device-only Keychain. Other apps with paste access or a compromised device could expose it. Overwrite the clipboard after setup.").font(.caption)
                        PasteButton(payloadType:String.self) { strings in
                            guard strings.count==1, let raw=strings.first else {message="Copy just one Gemini key.";return}
                            let key:String
                            do { key=try GeminiFixService.parseGeminiKey(raw) }
                            catch let problem as GeminiFixService.KeyInputError {message=problem.message;return}
                            catch {message="Copy the full key from Google AI Studio.";return}
                            configured = service.saveAPIKeyToKeychain(key)
                            message = configured ? "Saved on this device. Tap Test key to verify access." : "Keychain unavailable. Use AI Fix in Synapse."
                        }
                    } else {
                        Divider()
                        Toggle("One-tap selection rewrites",isOn:$quick)
                        Text("Tapping Enhance, Professional or Geeky sends only the selection to Gemini. Google may train on free-tier data and reviewers may read it. Never select sensitive text.").font(.caption)
                        Button("Remove keyboard key",role:.destructive) {
                            cancel()
                            quick=false
                            UserDefaults.standard.removeObject(forKey:"writingDisclosureV1")
                            service.deleteAPIKeyFromKeychain()
                            configured = service.loadAPIKeyFromKeychain() != nil
                            message = configured ? "Unable to remove key." : "Removed here. Revoke it in AI Studio if needed."
                        }.font(.caption)
                    }
                } else {
                    Text("Inline AI Fix requires Allow Full Access. Offline correction stays on. You can also use AI Fix inside Synapse without granting keyboard access.")
                }
            }.frame(maxWidth:.infinity,alignment:.leading).padding(.horizontal).padding(.bottom,12)
        }
        .onAppear { configured = access && service.loadAPIKeyFromKeychain() != nil }
        .onDisappear { cancel() }
    }
}
