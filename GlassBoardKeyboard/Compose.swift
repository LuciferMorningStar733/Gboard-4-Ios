import SwiftUI

struct SelectionSnapshot:Equatable {
    let document:UUID
    let before:String?
    let text:String
    let after:String?
    let revision:Int
    @MainActor init?(_ proxy:UITextDocumentProxy,revision:Int) {
        guard let selected=proxy.selectedText,!selected.isEmpty,selected.utf8.count<=24000 else {return nil}
        document=proxy.documentIdentifier
        before=proxy.documentContextBeforeInput.map{String($0.suffix(64))}
        after=proxy.documentContextAfterInput.map{String($0.prefix(64))}
        text=selected
        self.revision=revision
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
    @State private var myVoice=true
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
                Text(tone=="Swipe repair" ? "Only these spellings go to Google. Free-tier data may be used for training and read by reviewers. Skip private words." : "Send only this selection. Google may train on free-tier data and human reviewers may read it. Omit private text.").font(.caption2)
                Button(job == nil ? "Send to Gemini" : "Cancel") {
                    if job != nil {stop();return}
                    guard valid() else {status="Selection changed. Select again.";return}
                    status=""
                    service.isEnabled=true
                    service.freeTierDisclosureAccepted=true
                    job=Task { @MainActor in
                        defer {if !Task.isCancelled {job=nil}}
                        do {
                            let result=try await service.requestFix(.init(snippet:sample,contextFingerprint:UUID().uuidString),action:tone=="Enhance" && myVoice ? "My voice" : tone)
                            guard !Task.isCancelled else {return}
                            guard valid(),result.original==sample else {status="Selection changed. Select again.";return}
                            output=result.suggested
                        } catch {if !Task.isCancelled {status=serviceMessage(error)}}
                    }
                }.buttonStyle(.borderedProminent)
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
        .onAppear {ready=access && service.loadAPIKeyFromKeychain() != nil}
        .onDisappear {stop()}
    }
    private func stop(){job?.cancel();job=nil;service.cancelInFlight()}
}

@MainActor final class TranslationDraft:ObservableObject {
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
