import SwiftUI

struct SelectionSnapshot:Equatable {
    let document:UUID
    let before:String?
    let text:String
    let after:String?
    let revision:Int
    let mode:CanvasFieldMode
    @MainActor init?(_ proxy:UITextDocumentProxy,revision:Int) {
        let currentMode=KeyboardViewController.fieldMode(proxy)
        guard currentMode.allowsLanguageActions,
              let identity=KeyboardViewController.safeID(proxy) else {return nil}
        guard let selected=proxy.selectedText,!selected.isEmpty,selected.utf8.count<=24000 else {return nil}
        document=identity
        before=proxy.documentContextBeforeInput.map{String($0.suffix(64))}
        after=proxy.documentContextAfterInput.map{String($0.prefix(64))}
        text=selected
        self.revision=revision
        mode=currentMode
        guard KeyboardViewController.safeID(proxy)==identity,
              KeyboardViewController.fieldMode(proxy) == currentMode else {return nil}
    }
}

// Created only by a deliberate selection toolbar tap. Scope consent to
// these three actions, never to clipboard, translation or swipe repair.
struct SelectionSendGate {
    private var consumed=false
    static func supports(_ tone:String)->Bool {
        ["Enhance","Professional","Geeky"].contains(tone)
    }
    mutating func take(_ tone:String, sample:String, consent:Bool, access:Bool, ready:Bool, current:Bool)->Bool {
        guard !consumed else { return false }
        consumed=true
        return consent && access && ready && current && Self.supports(tone) &&
            GeminiFixService.safeSelection(sample)
    }
}

struct RewritePreview:View {
    let sample:String
    let tone:String
    let access:Bool
    let valid:()->Bool
    let apply:(String)->Void
    let setup:()->Void
    let close:()->Void
    @State private var service=GeminiFixService()
    @State private var output=""
    @State private var status=""
    @State private var job:Task<Void,Never>?
    @AppStorage("selectionQuickSendV1") private var quick=false
    @AppStorage("selectionMyVoice") private var myVoice=true
    @State private var gate=SelectionSendGate()
    @State private var offered=false
    @State private var ready=false
    var body:some View {
        VStack(spacing:7) {
            HStack {
                Image(systemName:"sparkles").foregroundStyle(.indigo)
                Text(tone).font(.headline)
                if tone=="Enhance" {
                    Toggle("My voice",isOn:$myVoice).font(.caption).fixedSize().disabled(job != nil || !output.isEmpty)
                }
                Spacer()
                Text("\(sample.count) / 6000").font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                Button(action:close){Image(systemName:"xmark.circle.fill").font(.title2)}.accessibilityLabel("Close")
            }
            ScrollView {
                Text(verbatim:output.isEmpty ? sample : output).frame(maxWidth:.infinity,alignment:.leading).padding(10)
            }.background(.thinMaterial,in:RoundedRectangle(cornerRadius:16))
            if !status.isEmpty {Text(status).font(.caption)}
            if !access { Text("Allow Full Access for Gemini edits.").font(.caption) }
            else if !ready {Button("Connect Gemini",action:setup)}
            else if !GeminiFixService.safeSelection(sample) {
                Text("Select up to 6,000 characters. Omit links, emails, codes and credentials.").font(.caption)
            } else if output.isEmpty {
                if job != nil {
                    HStack {
                        ProgressView()
                        Text("Rewriting with Gemini…").font(.subheadline)
                        Spacer()
                        Button("Cancel"){stop()}
                    }
                } else if SelectionSendGate.supports(tone) && !quick && !offered {
                    Text("Google may train on free-tier data and reviewers may read it. One-tap sends only selected text when you tap Enhance, Professional or Geeky. Skip private text. Change in AI Fix.").font(.caption2)
                    HStack {
                        Button("Just once"){offered=true;start()}
                        Spacer()
                        Button("Enable one-tap & send"){quick=true;start()}.buttonStyle(.borderedProminent)
                    }
                } else {
                    if tone=="Swipe repair" {
                        Text("Only these spellings go to Google. Free-tier data may be used for training and read by reviewers. Skip private words.").font(.caption2)
                    }
                    Button(tone=="Swipe repair" ? "Check with Gemini" : "Rewrite again"){start()}
                        .buttonStyle(.borderedProminent)
                }
            } else {
                HStack {
                    Button("Original"){output=""}
                    Spacer()
                    Button(tone=="Swipe repair" ? "Use spelling" : "Replace selection"){
                        guard valid() else {status="Selection changed. Nothing replaced.";return}
                        apply(output)
                    }.buttonStyle(.borderedProminent)
                }
            }
        }.padding(10).background(.regularMaterial,in:RoundedRectangle(cornerRadius:21)).padding(4)
        .onAppear {
            ready=access && service.loadAPIKeyFromKeychain() != nil
            if gate.take(tone,sample:sample,consent:quick,access:access,ready:ready,current:valid()) {start()}
        }
        .onDisappear {stop()}
    }
    private func start() {
        guard job == nil,access,ready,GeminiFixService.safeSelection(sample),valid() else {
            status="Selection changed or unavailable. Select again."
            return
        }
        status=""
        service.isEnabled=true
        service.freeTierDisclosureAccepted=true
        let action=tone=="Enhance" && myVoice ? "My voice" : tone
        let request=GeminiFixRequest(snippet:sample,contextFingerprint:UUID().uuidString)
        job=Task { @MainActor in
            defer {if !Task.isCancelled {job=nil}}
            guard !Task.isCancelled,valid() else {return}
            do {
                let result=try await service.requestFix(request,action:action)
                guard !Task.isCancelled else {return}
                guard valid(),result.original==sample,result.contextFingerprint==request.contextFingerprint else {
                    status="Selection changed. Select again."
                    return
                }
                if result.suggested==sample {status="No changes needed.";return}
                output=result.suggested
            } catch {if !Task.isCancelled {status=serviceMessage(error)}}
        }
    }
    private func stop(){job?.cancel();job=nil;service.cancelInFlight()}
}

@MainActor protocol LocalDraft:AnyObject {
    var input:String {get}
    func edit(_ value:String)
    func cancel()
}

@MainActor final class TranslationDraft:ObservableObject,LocalDraft {
    @Published var input=""
    @Published var output=""
    @Published var hint="Type here"
    @Published var target:TranslateTargetLanguage
    private let service=TranslateService()
    private var task:Task<Void,Never>?
    var valid:()->Bool
    init(target:TranslateTargetLanguage,valid:@escaping()->Bool){
        self.target=target
        self.valid=valid
        service.gemini.isEnabled=true
        service.gemini.freeTierDisclosureAccepted=true
    }
    func cancel(){ task?.cancel();task=nil;service.gemini.cancelInFlight() }
    func edit(_ value:String){
        cancel()
        input=String(value.prefix(280))
        output=""
        hint="Type here"
        let snippet=input.trimmingCharacters(in:.whitespacesAndNewlines)
        guard !snippet.isEmpty else {return}
        guard GeminiFixService.permitted(snippet),GeminiFixService.safeSelection(snippet) else {hint="Omit numbers, links and secrets";return}
        hint="Translating…"
        let language=target
        task=Task { @MainActor [weak self] in
            do {
                try await Task.sleep(nanoseconds:850_000_000)
                guard let self,self.valid() else {self?.hint="Reopen Translate";return}
                let value=try await self.service.translate(text:snippet,target:language,hasFullAccess:true)
                guard !Task.isCancelled,self.valid(),self.target==language else {return}
                self.output=value
            } catch {if !Task.isCancelled {self?.hint=serviceMessage(error)}}
        }
    }
}
struct TranslationStrip:View {
    @ObservedObject var draft:TranslationDraft
    let insert:()->Void
    let close:()->Void
    @State private var expanded=false
    var body:some View {
        HStack(spacing:6) {
            Menu {
                ForEach(TranslateTargetLanguage.allCases){ lang in
                    Button(lang.rawValue){draft.target=lang;draft.edit(draft.input)}
                }
            } label:{Text(draft.target.isoCode.uppercased()).font(.caption.bold()).lineLimit(1)}
            Button {expanded=true} label:{
                VStack(alignment:.leading,spacing:0){
                    Text(verbatim:draft.input.isEmpty ? "Live · Gemini" : draft.input).font(.caption2).foregroundStyle(.secondary).truncationMode(.head)
                    Text(verbatim:draft.output.isEmpty ? draft.hint : draft.output).font(.subheadline.weight(.medium))
                }.lineLimit(1).frame(maxWidth:.infinity,alignment:.leading)
            }.buttonStyle(.plain)
            .popover(isPresented:$expanded) {
                ScrollView {VStack(alignment:.leading){
                    Text(verbatim:draft.input).foregroundStyle(.secondary)
                    Divider()
                    Text(verbatim:draft.output.isEmpty ? draft.hint : draft.output)
                }.padding()}.frame(width:260,height:120).presentationCompactAdaptation(.popover)
            }
            Button("Insert",action:insert).font(.subheadline.bold()).disabled(draft.output.isEmpty)
            Button(action:close){ Image(systemName:"xmark.circle.fill").font(.title2) }.accessibilityLabel("Stop live translation")
        }.padding(.horizontal,10).background(.regularMaterial,in:Capsule())
    }
}
