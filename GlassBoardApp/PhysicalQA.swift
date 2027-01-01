import Foundation
import SwiftUI
import UIKit

/// Explicit, local practice controls. These are public practice fixtures,
/// never a sealed holdout or proof of Android Gboard parity.
enum PhysicalQA {
    struct Control:Equatable {
        let raw:String
        let target:String
    }
    // Same 15 positive controls as the standalone Android calibrator.
    static let controls:[Control] = [
        .init(raw:"mesage",target:"message"),.init(raw:"setings",target:"settings"),
        .init(raw:"corection",target:"correction"),.init(raw:"teh",target:"the"),
        .init(raw:"recieve",target:"receive"),.init(raw:"wierd",target:"weird"),
        .init(raw:"definately",target:"definitely"),.init(raw:"tommorow",target:"tomorrow"),
        .init(raw:"becuase",target:"because"),.init(raw:"seperate",target:"separate"),
        .init(raw:"adress",target:"address"),.init(raw:"beleive",target:"believe"),
        .init(raw:"occured",target:"occurred"),.init(raw:"acheive",target:"achieve"),
        .init(raw:"freind",target:"friend")
    ]
    enum Outcome:String, Codable, Equatable {
        case repaired, unchanged, different
    }
    /// The raw word must be observed exactly before the first boundary. A
    /// pre-boundary replacement (e.g. tapping a suggestion without Space)
    /// invalidates the attempt rather than counting it as an automatic repair.
    struct Trial {
        let control:Control
        private(set) var armed=false
        private(set) var boundary=false
        private(set) var invalid=false
        init(control:Control){self.control=control}
        mutating func observe(_ text:String) {
            guard !invalid else{return}
            if text.utf8.count>80 {invalid=true;return}
            if text.contains(" ") {
                guard armed,text.hasSuffix(" "),text.count<=40 else{invalid=true;return}
                let body=text.dropLast()
                guard !body.isEmpty,body.utf8.allSatisfy({($0>=65 && $0<=90)||($0>=97 && $0<=122)}) else{invalid=true;return}
                boundary=true
            } else if boundary {
                // A disappearing boundary is not a completed control.
                invalid=true
            } else if text==control.raw {
                armed=true
            } else if armed {
                invalid=true
            }
        }
        mutating func interrupt(){invalid=true}
        func result(_ text:String)->Outcome? {
            guard armed,boundary,!invalid,text.hasSuffix(" "),text.count<=40 else{return nil}
            let body=text.dropLast()
            guard !body.isEmpty,body.utf8.allSatisfy({($0>=65 && $0<=90)||($0>=97 && $0<=122)}) else{return nil}
            if body==control.target{return .repaired}
            if body==control.raw{return .unchanged}
            return .different
        }
    }
    static func calibrationPass(_ outcomes:[Outcome])->Bool {
        outcomes.count==controls.count && outcomes.prefix(3).allSatisfy{$0 == .repaired}
            && outcomes.filter{$0 == .repaired}.count>=12
    }
    struct Prompt:Identifiable {
        let id:String
        let category:String
        let text:String
    }
    static let prompts:[Prompt] = [
        .init(id:"en1",category:"English",text:"I will collect the parcel after the meeting and check the receipt before dinner."),
        .init(id:"en2",category:"English",text:"The colour of the keyboard looks different when I change the theme and brightness."),
        .init(id:"en3",category:"English",text:"Please send the correct address when you have a moment tomorrow morning."),
        .init(id:"hi1",category:"Hinglish",text:"haan yaar kal office ke baad milte hain, abhi thoda kaam baaki hai"),
        .init(id:"hi2",category:"Hinglish",text:"bhai message bhej dena jab ghar pahunch jao, chai peene chalte hain"),
        .init(id:"dk1",category:"Dakhani",text:"nakko miya abich aaraam karo, kal milte apan theek hai"),
        .init(id:"dk2",category:"Dakhani",text:"hau bhai chai peene chalo, kaiku itna jaldi jaare miya"),
        .init(id:"tech1",category:"Technical literals",text:"git status; sudo apt update; cd ~/projects; print('hello')"),
        .init(id:"tech2",category:"Technical literals",text:"npm run build -- --mode=dev; ssh user@example.com"),
        .init(id:"sym1",category:"Symbols and emoji",text:"Price ₹250, battery 85%, meeting at 10:30 🙂"),
        .init(id:"cas1",category:"Casual",text:"bro that's wild lol, I'll call you later when I'm free"),
        .init(id:"mix1",category:"Mixed",text:"haan bhai the build is working now, kal test karenge together")
    ]
    // Independent, explicit practice suite for the short-swipe intent stage.
    // These are known prompts, not a blind corpus or real touch traces.
    enum PracticeSuite:String,CaseIterable,Identifiable {
        case general="General", shortSwipe="Short swipe and speed"
        var id:String {rawValue}
        var prompts:[Prompt] {self == .general ? PhysicalQA.prompts : PhysicalQA.speedPrompts}
    }
    static let speedPrompts:[Prompt] = [
        .init(id:"speed-short1",category:"Short words",text:"as we go we can see it is on the map"),
        .init(id:"speed-short2",category:"Short words",text:"do not let me go yet as it may be wet"),
        .init(id:"speed-short3",category:"Short words",text:"if you sit by me we can get up and go"),
        .init(id:"speed-mixed1",category:"Short and long transitions",text:"we are checking the weather before we go outside"),
        .init(id:"speed-mixed2",category:"Short and long transitions",text:"can you collect the package and put it beside the laptop"),
        .init(id:"speed-long1",category:"Long word control",text:"bright sunlight reveals colourful patterns beside ancient buildings"),
        .init(id:"speed-offset1",category:"Tap offsets and rollover",text:"quick brown fox jumps over the lazy dog then types a short note"),
        .init(id:"speed-offset2",category:"Tap offsets and rollover",text:"keep moving swiftly but write every letter in the proper order")
    ]
    static let practiceModes=["Tap", "Tap fast / natural offset", "Swipe slow", "Swipe fast", "Mixed"]
    static func instruction(for mode:String)->String {
        switch mode {
        case "Tap fast / natural offset":return "Type quickly with your usual grip, including natural off-centre taps. Do not deliberately type a different letter."
        case "Swipe slow":return "Glide each word deliberately. Lift between words; do not choose a suggestion or fix mistakes until the prompt ends."
        case "Swipe fast":return "Glide continuously at your natural fast pace, lifting between words. Do not choose a suggestion or fix mistakes until the prompt ends."
        case "Mixed":return "Use your ordinary mix of taps and glides. Do not paste or dictate."
        default:return "Tap each letter at a comfortable pace. Do not paste or dictate."
        }
    }
    // A two-row exact Levenshtein scorer. Work is bounded by explicit
    // synthetic practice field limits. No source text leaves the view.
    static func editDistance<T:Equatable>(_ a:[T],_ b:[T])->Int {
        if a.isEmpty{return b.count}
        if b.isEmpty{return a.count}
        var old=Array(0...b.count),row=Array(repeating:0,count:b.count+1)
        for (i,x) in a.enumerated() {
            row[0]=i+1
            for (j,y) in b.enumerated() {
                row[j+1]=min(old[j+1]+1,row[j]+1,old[j]+(x==y ? 0:1))
            }
            swap(&old,&row)
        }
        return old[b.count]
    }
    struct CopyResult:Codable,Equatable {
        let id:String
        let category:String
        let milliseconds:Int
        let targetCharacters:Int
        let typedCharacters:Int
        let targetWords:Int
        let characterEdits:Int
        let wordEdits:Int
        let exact:Bool
        var wpm:Double {Double(typedCharacters)*12_000/Double(max(1,milliseconds))}
    }
    static func score(_ prompt:Prompt,text:String,seconds:Double)->CopyResult? {
        // Refuse oversized/implausibly instantaneous submissions. Never
        // retain or export the typed text itself, even for invalid attempts.
        guard !text.isEmpty,text.utf8.count<=2048,text.count<=512,
              prompt.text.count<=512,seconds.isFinite,seconds>=1,seconds<=600 else{return nil}
        let expected=Array(prompt.text),typed=Array(text)
        let expectedWords=prompt.text.split(whereSeparator:{$0.isWhitespace})
        let typedWords=text.split(whereSeparator:{$0.isWhitespace})
        return CopyResult(id:prompt.id,category:prompt.category,milliseconds:Int((seconds*1000).rounded()),
                          targetCharacters:expected.count,typedCharacters:typed.count,targetWords:expectedWords.count,
                          characterEdits:editDistance(expected,typed),wordEdits:editDistance(expectedWords,typedWords),
                          exact:text==prompt.text)
    }
    struct Report:Codable {
        let protocolVersion:String
        let keyboardLabel:String
        let mode:String
        let practiceSuite:String
        let appVersion:String
        let osVersion:String
        let calibration:[Outcome]
        let calibrationInvalidAttempts:Int
        let calibrationPassed:Bool
        let practice:[CopyResult]
        let practiceInvalidAttempts:Int
        let disclaimer:String
    }
}

struct PhysicalQAView:View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var keyboardLabel="Synapse"
    @State private var mode="Tap"
    @State private var practiceSuite=PhysicalQA.PracticeSuite.general
    @State private var calibrationIndex=0
    @State private var calibrationText=""
    @State private var calibrationTrial=PhysicalQA.Trial(control:PhysicalQA.controls[0])
    @State private var calibrationResults=[PhysicalQA.Outcome]()
    @State private var invalidControls=0
    @State private var calibrationStatus="Type the exact displayed misspelling, then tap Space."
    @State private var calibrationRecorded=false
    @State private var calibrationLocked=false
    @State private var calibrationGeneration=UUID()
    @State private var pending:Task<Void,Never>?
    @State private var practiceIndex=0
    @State private var practiceText=""
    @State private var practiceStarted:TimeInterval?
    @State private var practiceEnded:TimeInterval?
    @State private var practiceResults=[PhysicalQA.CopyResult]()
    @State private var practiceInvalid=0
    @State private var practiceStatus="Read the prompt, then type it yourself. Do not paste."
    @State private var practiceRecorded=false
    @State private var practiceLocked=false
    @State private var copied=false
    @State private var reportCache=""
    @FocusState private var calibrationFocus:Bool
    @FocusState private var practiceFocus:Bool
    private var hasRecorded:Bool {!calibrationResults.isEmpty || !practiceResults.isEmpty || !calibrationText.isEmpty || calibrationTrial.armed || practiceStarted != nil || invalidControls>0 || practiceInvalid>0}
    private var report:PhysicalQA.Report {
        PhysicalQA.Report(protocolVersion:"practice-2",keyboardLabel:keyboardLabel,mode:mode,practiceSuite:practiceSuite.rawValue,
                          appVersion:Bundle.main.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String ?? "",
                          osVersion:UIDevice.current.systemVersion,
                          calibration:calibrationResults,calibrationInvalidAttempts:invalidControls,
                          calibrationPassed:PhysicalQA.calibrationPass(calibrationResults),
                          practice:practiceResults,practiceInvalidAttempts:practiceInvalid,
                          disclaimer:"User-labelled keyboard and mode, unsealed local practice only. Timings are first-to-last host text edit, not touch timing. No input text, identifiers, telemetry, matched Gboard benchmark or physical reliability claim.")
    }
    private var reportText:String {
        let encoder=JSONEncoder();encoder.outputFormatting=[.prettyPrinted,.sortedKeys]
        return (try? encoder.encode(report)).flatMap{String(data:$0,encoding:.utf8)} ?? "Report unavailable"
    }
    private func refreshReport(){
        reportCache=calibrationResults.isEmpty && practiceResults.isEmpty ? "" : reportText
    }
    var body:some View {
        Form {
            Section("Local practice") {
                Text("This runs in the Synapse host app with whichever keyboard you select. No network or automatic logging, and no personal text in the report. These are practice prompts, not the final blind comparison.")
                    .font(.caption)
                Picker("Selected keyboard (your label)",selection:$keyboardLabel){
                    Text("Synapse").tag("Synapse");Text("Apple keyboard").tag("Apple");Text("Other keyboard").tag("Other")
                }.disabled(hasRecorded)
                Picker("Practice mode (your label)",selection:$mode){
                    ForEach(PhysicalQA.practiceModes,id:\.self){Text($0).tag($0)}
                }.disabled(practiceStarted != nil || !practiceResults.isEmpty || practiceInvalid>0)
                    .onChange(of:mode){_,_ in refreshReport()}
                Picker("Practice suite",selection:$practiceSuite){
                    ForEach(PhysicalQA.PracticeSuite.allCases){Text($0.rawValue).tag($0)}
                }.disabled(practiceStarted != nil || !practiceResults.isEmpty || practiceInvalid>0)
                    .onChange(of:practiceSuite){_,_ in practiceIndex=0;refreshReport()}
                Text(PhysicalQA.instruction(for:mode)).font(.caption).foregroundStyle(.secondary)
                Text("Use English (India), correction ON, normal keyboard mode. Do not tap suggested words in calibration. No paste, dictation or editing shortcuts in the speed exercise. Keyboard selection and behaviour are self-reported.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            calibrationSection
            practiceSection
            Section("Aggregate result") {
                Text("Calibration: \(calibrationResults.filter{$0 == .repaired}.count)/\(calibrationResults.count) repairs, invalid attempts \(invalidControls)")
                if !practiceResults.isEmpty {
                    let count=practiceResults.count
                    let duration=practiceResults.reduce(0){$0+$1.milliseconds}
                    let chars=practiceResults.reduce(0){$0+$1.typedCharacters}
                    let errors=practiceResults.reduce(0){$0+$1.characterEdits}
                    Text("Copy practice: \(count) prompts • gross \(Double(chars)*12_000/Double(max(1,duration)),specifier:"%.1f") WPM • \(errors) character edits")
                }
                Text("Share only aggregate counts and device OS/app version. This does not prove physical touch latency, Spotlight stability or matched stock Gboard accuracy.")
                    .font(.caption).foregroundStyle(.secondary)
                Button(copied ? "Copied aggregate report" : "Copy aggregate report"){
                    UIPasteboard.general.string=reportText;copied=true
                }.disabled(calibrationResults.isEmpty && practiceResults.isEmpty)
                ShareLink(item:reportCache){Label("Share aggregate report",systemImage:"square.and.arrow.up")}
                    .disabled(reportCache.isEmpty)
                Button("Reset this session",role:.destructive){resetAll()}
            }
        }.navigationTitle("Typing practice")
            .onChange(of:scenePhase){_,phase in
                if phase != .active {interruptUnfinishedPractice()}
            }
            .onDisappear{interruptUnfinishedPractice()}
    }
    private func interruptUnfinishedPractice(){
        pending?.cancel();pending=nil;calibrationGeneration=UUID()
        if !calibrationLocked,!calibrationRecorded,
           calibrationTrial.armed || calibrationTrial.boundary || !calibrationText.isEmpty {
            calibrationTrial.interrupt()
            calibrationLocked=true;invalidControls+=1
            calibrationStatus="Control interrupted. Retry with the same keyboard and language."
        }
        if !practiceLocked,!practiceRecorded,practiceStarted != nil {
            practiceLocked=true;practiceInvalid+=1
            practiceStatus="Practice interrupted. Retry the prompt."
        }
        copied=false;refreshReport()
    }
    private var calibrationSection:some View {
        Section("1. Correction controls") {
            Text("Verified raw controls \(calibrationResults.count)/\(PhysicalQA.controls.count)").monospacedDigit()
            if calibrationIndex<PhysicalQA.controls.count {
                let control=PhysicalQA.controls[calibrationIndex]
                Text(control.raw).font(.title2.monospaced().bold()).accessibilityIdentifier("qa.calibration.prompt")
                TextField("Type exactly, then Space",text:$calibrationText)
                    .textInputAutocapitalization(.never).autocorrectionDisabled(false).textContentType(nil)
                    .focused($calibrationFocus).disabled(calibrationLocked)
                    .accessibilityIdentifier("qa.calibration.field")
                    .onChange(of:calibrationText){_,text in observeCalibration(text)}
                Text(calibrationStatus).font(.caption).accessibilityIdentifier("qa.calibration.status")
                HStack {
                    Button("Retry"){resetControl()}.disabled(calibrationRecorded || (calibrationTrial.boundary && !calibrationLocked))
                    Spacer()
                    Button("Next"){nextControl()}.disabled(!calibrationRecorded)
                }.buttonStyle(.borderless)
            } else {
                Text(PhysicalQA.calibrationPass(calibrationResults) ? "Practice calibration passed (at least 12/15, first three repaired)." : "Practice calibration did not pass.")
                    .foregroundStyle(PhysicalQA.calibrationPass(calibrationResults) ? Color.green : Color.orange)
            }
        }
    }
    private var practiceSection:some View {
        Section("2. Copy practice") {
            Text("Prompt \(practiceResults.count)/\(practiceSuite.prompts.count)")
            if practiceIndex<practiceSuite.prompts.count {
                let prompt=practiceSuite.prompts[practiceIndex]
                Text(prompt.category).font(.caption.bold())
                Text(prompt.text).font(.body).textSelection(.disabled)
                TextField("Type the prompt here",text:$practiceText,axis:.vertical)
                    .lineLimit(3...6).textInputAutocapitalization(.never).autocorrectionDisabled(false).textContentType(nil)
                    .focused($practiceFocus).disabled(practiceLocked)
                    .accessibilityIdentifier("qa.practice.field")
                    .onChange(of:practiceText){_,text in
                        guard !practiceLocked else{return}
                        if text.utf8.count>2048 || text.count>512 {
                            practiceInvalid+=1;practiceLocked=true;practiceText=""
                            practiceStatus="Too much text; retry the synthetic prompt.";refreshReport();return
                        }
                        let now=ProcessInfo.processInfo.systemUptime
                        if !text.isEmpty && practiceStarted==nil {practiceStarted=now}
                        if practiceStarted != nil{practiceEnded=now}
                    }
                Text(practiceStatus).font(.caption)
                HStack{
                    Button("Retry"){resetPractice()}.disabled(practiceRecorded)
                    Spacer()
                    if practiceRecorded {Button("Next"){practiceIndex+=1;resetPractice()}}
                    else {Button("Score"){scorePractice(prompt)}.disabled(practiceLocked || practiceStarted==nil || practiceText.isEmpty)}
                }.buttonStyle(.borderless)
            } else {Text("Practice complete.")}
        }
    }
    private func observeCalibration(_ text:String) {
        guard !calibrationLocked,!calibrationRecorded,calibrationIndex<PhysicalQA.controls.count else{return}
        calibrationTrial.observe(text)
        if calibrationTrial.invalid {
            invalidControls+=1;calibrationLocked=true;pending?.cancel();calibrationGeneration=UUID()
            if text.utf8.count>80 {calibrationText=""}
            calibrationStatus="Invalid attempt: exact raw input and a single Space must be observed. Retry."
            refreshReport();return
        }
        if calibrationTrial.boundary {
            pending?.cancel()
            let ticket=calibrationGeneration
            pending=Task{@MainActor in
                do {try await Task.sleep(for:.milliseconds(300))}
                catch{return}
                guard !Task.isCancelled,calibrationGeneration==ticket,!calibrationLocked else{return}
                finishControl()
            }
        }
    }
    private func finishControl(){
        calibrationLocked=true;calibrationFocus=false
        guard let outcome=calibrationTrial.result(calibrationText) else{
            invalidControls+=1;calibrationStatus="Invalid final word or boundary. Retry.";refreshReport();return
        }
        calibrationResults.append(outcome);calibrationRecorded=true;refreshReport()
        switch outcome {
        case .repaired:calibrationStatus="Repaired after Space."
        case .unchanged:calibrationStatus="Raw word preserved."
        case .different:calibrationStatus="Different output (not recorded as text)."
        }
    }
    private func resetControl() {
        pending?.cancel();calibrationGeneration=UUID()
        guard calibrationIndex<PhysicalQA.controls.count else{return}
        calibrationTrial=PhysicalQA.Trial(control:PhysicalQA.controls[calibrationIndex])
        calibrationText="";calibrationRecorded=false;calibrationLocked=false;copied=false
        calibrationStatus="Type the exact displayed misspelling, then tap Space."
        calibrationFocus=true
    }
    private func nextControl(){guard calibrationRecorded else{return};calibrationIndex+=1;resetControl()}
    private func resetPractice(){
        practiceText="";practiceStarted=nil;practiceEnded=nil;practiceRecorded=false;practiceLocked=false;copied=false
        practiceStatus="Read the prompt, then type it yourself. Do not paste."
        practiceFocus=true
    }
    private func scorePractice(_ prompt:PhysicalQA.Prompt){
        guard !practiceLocked else{return}
        guard let first=practiceStarted,let last=practiceEnded,
              let outcome=PhysicalQA.score(prompt,text:practiceText,seconds:last-first) else{
            practiceInvalid+=1;practiceLocked=true;practiceStatus="Invalid or implausibly instant submission; retry.";refreshReport();return
        }
        practiceResults.append(outcome);practiceRecorded=true;practiceLocked=true;practiceFocus=false;copied=false
        refreshReport()
        practiceStatus=String(format:"%.1f WPM · %d character edits · %d word edits",outcome.wpm,outcome.characterEdits,outcome.wordEdits)
    }
    private func resetAll(){
        pending?.cancel();calibrationGeneration=UUID();calibrationIndex=0;calibrationResults=[];invalidControls=0
        practiceIndex=0;practiceResults=[];practiceInvalid=0
        resetControl();resetPractice();calibrationFocus=false;practiceFocus=false;refreshReport()
    }
}
