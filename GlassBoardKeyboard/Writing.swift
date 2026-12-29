import SwiftUI
import UIKit

// Local cursor guard only. Never serialized into the Gemini request.
struct WritingOrigin:Equatable {
    let id:UUID
    let revision:Int
    let mode:CanvasFieldMode
    let left:String?
    let right:String?
    @MainActor init?(_ proxy:UITextDocumentProxy,revision:Int) {
        let currentMode=KeyboardViewController.fieldMode(proxy)
        guard currentMode.allowsLanguageActions,
              let identity=KeyboardViewController.safeID(proxy) else {return nil}
        guard proxy.selectedText?.isEmpty != false,proxy.isSecureTextEntry != true else {return nil}
        let before=proxy.documentContextBeforeInput, after=proxy.documentContextAfterInput
        guard before != nil || after != nil || !proxy.hasText else {return nil}
        id=identity
        self.revision=revision
        mode=currentMode
        left=before.map{String($0.suffix(96))}
        right=after.map{String($0.prefix(64))}
        guard KeyboardViewController.safeID(proxy)==identity,
              KeyboardViewController.fieldMode(proxy) == currentMode else {return nil}
    }
}

@MainActor final class WritingDraft:ObservableObject,LocalDraft {
    @Published private(set) var input=""
    @Published private(set) var reference=""
    @Published private(set) var error=""
    @Published private(set) var busy=false
    var valid:()->Bool = {false}
    var insert:(String)->Void = {_ in}
    private let service:GeminiFixService
    private var task:Task<Void,Never>?
    private var revision=UUID()
    init(service:GeminiFixService=GeminiFixService()){self.service=service}

    func cancel(){
        revision=UUID()
        task?.cancel()
        task=nil
        service.cancelInFlight()
        busy=false
    }
    func edit(_ value:String){
        cancel()
        guard value.count<=800 else {error="800 character limit";return}
        input=value
        error=""
    }
    func attach(_ value:String) {
        cancel()
        reference=""
        error=""
        guard !value.isEmpty else {return}
        guard value.utf8.count<=20000,value.count<=4800,GeminiFixService.safeSelection(value) else {
            error="Omit links, addresses, codes or secrets. Max 4,800 characters."
            return
        }
        reference=value
    }
    func payload()->String? {
        let brief=input.trimmingCharacters(in:.whitespacesAndNewlines)
        guard GeminiFixService.safeSelection(brief),
              let data=try? JSONSerialization.data(withJSONObject:["instruction":brief,"reference":reference],options:.sortedKeys),
              let text=String(data:data,encoding:.utf8),GeminiFixService.safeSelection(text) else {return nil}
        return text
    }
    func write(consent:Bool,overrideKey:String?=nil) {
        guard consent,!busy,valid() else {return}
        guard let body=payload() else {error="Use a shorter prompt without links, codes or secrets.";return}
        error=""
        busy=true
        let ticket=UUID()
        revision=ticket
        service.isEnabled=true
        service.freeTierDisclosureAccepted=true
        task=Task { @MainActor [weak self] in
            guard let self,self.revision==ticket,!Task.isCancelled else {return}
            defer {if self.revision==ticket {self.busy=false;self.task=nil}}
            guard self.valid() else {self.error="Cursor changed. Reopen Write.";return}
            do {
                let request=GeminiFixRequest(snippet:body,contextFingerprint:ticket.uuidString)
                let result=try await self.service.requestFix(request,overrideKey:overrideKey,action:"Write")
                guard !Task.isCancelled,self.revision==ticket else {return}
                guard self.valid(),result.contextFingerprint==ticket.uuidString,result.original==body,
                      self.payload()==body,!result.suggested.isEmpty else {
                    self.error="Draft changed. Nothing inserted."
                    return
                }
                self.insert(result.suggested)
            } catch {
                if self.revision==ticket && !Task.isCancelled {self.error=serviceMessage(error)}
            }
        }
    }
}

struct WritingStrip:View {
    @ObservedObject var model:WritingDraft
    let close:()->Void
    @AppStorage("writingDisclosureV1") private var approved=false
    @State private var details=false
    @State private var disclosure=false
    var body:some View {
        HStack(spacing:7) {
            Button {details=true} label:{
                Image(systemName:model.reference.isEmpty ? "paperclip" : "doc.text.fill")
                    .frame(width:30,height:32)
            }.accessibilityLabel("Review prompt or attach copied email")
            .popover(isPresented:$details) {
                ScrollView {
                    VStack(alignment:.leading,spacing:8) {
                        Text("Instructions").font(.headline)
                        Text(verbatim:model.input.isEmpty ? "Type your request above the keys." : model.input)
                        Divider()
                        HStack {
                            Text("Reference").bold()
                            Spacer()
                            PasteButton(payloadType:String.self) { items in
                                guard items.count==1,let text=items.first else {return}
                                model.attach(text)
                            }.buttonStyle(.bordered)
                        }
                        if model.reference.isEmpty {
                            Text("Optional. Paste the email body without signatures, addresses or private data.").foregroundStyle(.secondary)
                        } else {
                            Text(verbatim:model.reference)
                            Button("Remove reference",role:.destructive){model.attach("")}
                        }
                        if !model.error.isEmpty {Text(model.error).foregroundStyle(.red)}
                        Button("Done"){details=false}
                    }.font(.subheadline).frame(maxWidth:.infinity,alignment:.leading).padding()
                }.frame(width:285,height:155).presentationCompactAdaptation(.popover)
            }
            Button {details=true} label:{
                VStack(alignment:.leading,spacing:0){
                    Text(model.reference.isEmpty ? "GEMINI  ·  WRITE" : "GEMINI  ·  EMAIL ATTACHED")
                        .font(.system(size:9,weight:.bold)).foregroundStyle(.indigo)
                    Text(verbatim:!model.error.isEmpty ? model.error : model.busy ? "Writing…" :
                        model.input.isEmpty ? "What should I write?" : model.input)
                        .font(.subheadline).lineLimit(1).truncationMode(model.error.isEmpty ? .head : .tail)
                }.frame(maxWidth:.infinity,alignment:.leading)
            }.buttonStyle(.plain)
            if model.busy {
                Button("Cancel"){model.cancel()}
            } else {
                Button("Write"){
                    if approved {model.write(consent:true)} else {disclosure=true}
                }.font(.subheadline.bold()).buttonStyle(.borderedProminent).tint(.indigo)
                    .disabled(model.input.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty)
                    .popover(isPresented:$disclosure) {
                        ScrollView {
                            VStack(spacing:8) {
                                Text("Write sends your instructions and any attached reference to Gemini, then inserts the draft. You send it yourself. Google may train on free-tier data and reviewers may read it. Omit private text.").font(.caption)
                                Button("Allow and write"){
                                    disclosure=false
                                    approved=true
                                    model.write(consent:true)
                                }.buttonStyle(.borderedProminent)
                            }.padding(10)
                        }.frame(width:285,height:165).presentationCompactAdaptation(.popover)
                    }
            }
            Button(action:close){Image(systemName:"xmark.circle.fill").font(.title2)}
                .accessibilityLabel("Close Write")
        }.padding(.horizontal,10).background(.regularMaterial,in:Capsule())
    }
}
