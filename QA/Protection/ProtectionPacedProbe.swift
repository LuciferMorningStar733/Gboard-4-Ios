import XCTest
import UIKit
@testable import GlassBoard

private struct ProtectionSpeedDataset:Decodable {
    struct Schedule:Decodable {let seed:Int;let intervals_ms:[Double];let hold_ms:Double}
    struct Row:Decodable {let id:String;let raw:String;let expected:String;let required:Bool;let offsets:[[Double]]}
    let schedule:Schedule
    let literals:[Row]
    let corrections:[Row]
}
@MainActor
private final class ProtectionSpeedProxy:NSObject,UITextDocumentProxy {
    var text=""
    var documentIdentifier=UUID()
    var selectedText:String? {nil}
    var documentContextBeforeInput:String? {text}
    var documentContextAfterInput:String? {""}
    var documentInputMode:UITextInputMode? {nil}
    var hasText:Bool {!text.isEmpty}
    var returnKeyType:UIReturnKeyType = .default
    func insertText(_ value:String){text+=value}
    func deleteBackward(){if !text.isEmpty{text.removeLast()}}
    func adjustTextPosition(byCharacterOffset offset:Int){}
    func setMarkedText(_ markedText:String,selectedRange:NSRange){}
    func unmarkText(){}
}
final class ProtectionPacedProbe:XCTestCase {
    // Independent dataset at immutable c3d60afa1; injected callbacks, not
    // hardware touch sensing/actual haptic or screen-render timestamps.
    private let datasetJSON = #"""
{"schedule":{"seed":260092,"intervals_ms":[60,70,110,180,247],"mean_ms":133.4,"ideal_wpm":89.955,"hold_ms":22,"rotate_by_case_index":true,"offset_scale":"visible key width/height","mode_and_shift_offsets":[0,0]},"literals":[{"id":"L1","raw":"the idempotent service uses a monotonic counter and the hypervisor records the checksum before the backup","expected":"the idempotent service uses a monotonic counter and the hypervisor records the checksum before the backup","required":true,"offsets":[[-0.101,-0.408],[-0.017,-0.089],[0.087,-0.005],[0.013,0.151],[-0.017,0.107],[-0.136,-0.018],[0.134,-0.146],[0.38,-0.004],[0.097,0.076],[-0.009,0.09],[0.213,-0.055],[-0.239,-0.039],[0.069,0.098],[-0.013,0.182],[0.393,0.09],[-0.119,-0.105],[0.049,-0.135],[0.205,0.06],[-0.041,-0.051],[-0.121,0.058],[0.163,-0.193],[-0.193,0.393],[0.071,-0.003],[-0.106,0.163],[0.03,0.118],[-0.036,-0.043],[0.034,-0.014],[0.009,-0.03],[-0.144,0.408],[0.035,-0.256],[0.086,0.131],[0.11,0.097],[-0.101,-0.214],[-0.195,0.216],[-0.015,0.007],[0.385,-0.239],[-0.132,-0.024],[0.084,-0.028],[0.033,-0.09],[0.194,0.049],[0.139,0.183],[-0.189,0.017],[-0.374,-0.067],[-0.235,0.092],[-0.19,-0.066],[0.166,0.159],[0.123,-0.197],[0.111,0.058],[0.081,-0.028],[0.388,0.082],[0.175,0.016],[0.086,0.026],[0.027,-0.11],[-0.006,-0.189],[0.039,0.02],[-0.043,0.016],[-0.197,-0.414],[-0.177,-0.116],[-0.055,-0.081],[-0.199,0.017],[0.049,0.035],[-0.094,0.153],[-0.04,-0.019],[0.371,0.106],[0.007,-0.185],[-0.167,0.126],[-0.091,-0.088],[0.162,-0.15],[0.157,-0.09],[0.009,-0.115],[-0.42,0.028],[-0.009,0.091],[0.214,-0.002],[-0.228,-0.093],[0.252,-0.044],[0.006,0.2],[0.109,0.017],[-0.417,-0.116],[-0.059,-0.17],[0.242,0.185],[-0.041,-0.039],[-0.096,0.016],[0.023,-0.236],[-0.219,-0.183],[0.074,-0.417],[-0.081,-0.048],[0.05,0.148],[-0.045,0.047],[0.053,-0.103],[0.198,0.068],[-0.022,0.039],[0.041,-0.394],[-0.016,0.058],[-0.182,0.07],[0.117,-0.131],[-0.012,0.137],[-0.118,0.08],[0.099,0.188],[-0.145,-0.421],[-0.119,0.014],[0.268,0.149],[0.061,-0.06],[-0.115,0.179],[0.077,0.11],[0.113,0.073]]},{"id":"L2","raw":"team marlowick checks the ₹2,750 quote with 18% tax; keep ref_042 and qa+demo@example.org exactly as typed","expected":"team marlowick checks the ₹2,750 quote with 18% tax; keep ref_042 and qa+demo@example.org exactly as typed","required":true,"offsets":[[-0.138,-0.021],[0.03,-0.123],[-0.131,-0.228],[0.145,-0.09],[-0.083,0.08],[-0.103,-0.002],[0.091,-0.41],[-0.15,0.114],[0.136,0.207],[-0.012,-0.225],[0.047,0.027],[-0.062,-0.001],[0.023,0.004],[0.023,0.372],[0.058,-0.086],[-0.078,0.072],[0.14,-0.121],[-0.084,-0.095],[0.016,-0.02],[-0.211,-0.076],[0.166,-0.409],[0.013,-0.136],[0.163,0.086],[0.008,-0.115],[0.13,-0.017],[-0.14,0.134],[-0.087,0.029],[0.166,0.403],[0.143,-0.074],[0.116,-0.183],[0.012,0.034],[-0.091,0.054],[0.067,-0.141],[-0.006,-0.006],[-0.099,-0.423],[0.12,-0.128],[-0.212,-0.005],[-0.106,-0.199],[0.02,-0.128],[0.121,-0.18],[-0.068,0.145],[-0.371,-0.074],[0.058,0.052],[0.089,-0.034],[0.035,0.074],[0.025,-0.07],[0.047,0.207],[-0.044,-0.161],[0.049,-0.378],[0.042,0.136],[0.177,0.159],[0.02,0.088],[0.196,0.213],[-0.048,-0.007],[-0.057,-0.165],[-0.402,0.018],[-0.027,0.139],[-0.207,-0.019],[-0.059,-0.036],[0.063,-0.121],[0.052,-0.102],[0.044,-0.154],[-0.428,0.009],[0.125,-0.194],[0.248,0.019],[-0.025,-0.052],[-0.063,-0.014],[0.144,0.065],[0.111,-0.157],[-0.413,0.126],[0.1,-0.019],[0.075,-0.041],[0.015,0.101],[-0.026,-0.075],[-0.22,-0.032],[0.027,-0.006],[0.046,-0.409],[0.025,-0.119],[-0.228,0.022],[0.026,-0.227],[-0.09,-0.03],[0.063,0.194],[0.043,0.005],[0.422,-0.135],[0.071,-0.027],[0.141,-0.239],[-0.119,-0.097],[0.085,0.014],[0.023,0.053],[0.066,-0.124],[-0.377,0.094],[0.039,0.075],[-0.016,-0.054],[0.005,-0.151],[-0.049,-0.103],[0.017,0.06],[0.042,-0.139],[0.378,0.09],[-0.145,-0.08],[-0.031,0.038],[0.075,0.153],[0.057,-0.05],[0.172,0.022],[0.046,-0.24],[0.374,0.082],[-0.129,0.143]]}],"corrections":[{"id":"C1","raw":"the contoller and the termostat need a replacment before the service team arrives at the office tomorrow ","expected":"the controller and the thermostat need a replacement before the service team arrives at the office tomorrow ","required":true,"offsets":[[-0.044,0.008],[-0.084,0.042],[-0.164,0.207],[0.039,0.045],[0.027,-0.211],[0.385,-0.092],[-0.007,-0.225],[0.009,0.028],[0.239,0.072],[0.106,-0.087],[0.175,-0.161],[0.008,0.082],[-0.398,0.003],[0.087,-0.017],[0.219,-0.105],[-0.051,-0.028],[0.119,0.197],[0.097,0.048],[-0.116,0.157],[-0.045,0.402],[-0.13,-0.144],[-0.14,-0.101],[-0.049,0.05],[0.07,0.053],[-0.119,-0.021],[0.222,0.205],[-0.213,0.371],[-0.046,-0.066],[0.072,-0.009],[-0.021,-0.058],[-0.019,-0.196],[0.161,-0.119],[0.054,0.062],[-0.415,-0.2],[0.144,-0.043],[-0.067,-0.045],[-0.151,-0.043],[0.036,-0.035],[0.165,-0.045],[0.12,0.152],[-0.143,0.39],[0.181,-0.033],[0.159,0.165],[-0.119,-0.125],[-0.017,-0.048],[-0.077,-0.062],[-0.045,-0.233],[-0.372,0.133],[0.185,0.134],[0.069,-0.104],[0.044,-0.021],[0.128,0.064],[-0.206,0.196],[-0.013,-0.183],[-0.417,0.03],[0.189,-0.072],[-0.001,0.216],[0.146,0.175],[-0.051,-0.075],[0.032,0.042],[-0.122,0.016],[0.411,0.052],[0.256,0.075],[-0.112,0.096],[0.119,-0.03],[-0.011,0.123],[0.139,0.014],[0.038,-0.028],[0.381,-0.013],[0.068,-0.09],[-0.007,0.013],[-0.023,0.042],[0.176,0.15],[0.044,-0.05],[0.147,-0.09],[-0.097,-0.378],[-0.036,0.046],[-0.147,-0.108],[-0.215,-0.004],[-0.001,-0.002],[0.023,-0.151],[-0.18,0.002],[-0.409,0.211],[0.008,0.111],[0.222,-0.024],[0.114,0.014],[0.017,-0.113],[0.003,-0.084],[0.134,0.084],[0.416,-0.127],[-0.089,-0.094],[0.24,0.152],[-0.067,0.143],[0.181,-0.026],[-0.013,0.048],[0.038,-0.05],[0.421,0.187],[-0.123,-0.111],[-0.05,0.05],[-0.099,-0.013],[-0.078,0.099],[0.013,-0.264],[-0.185,0.032],[0.386,-0.174],[0.025,0.009]]},{"id":"C2","raw":"haan bhai samajh gaya check ref_042 and the requirment list for ₹850 before you send the suggesstion later ","expected":"haan bhai samajh gaya check ref_042 and the requirement list for ₹850 before you send the suggestion later ","required":true,"offsets":[[-0.076,0.04],[0.062,-0.061],[0.08,-0.214],[0.159,-0.206],[-0.423,0.012],[-0.006,-0.209],[0.136,0.184],[0.008,-0.245],[0.136,-0.073],[0.016,-0.01],[-0.108,-0.003],[-0.004,0.386],[-0.178,0.153],[0.107,-0.082],[0.257,0.134],[-0.095,0.216],[-0.023,0.042],[0.025,-0.161],[-0.04,0.377],[-0.075,0.046],[-0.068,0.078],[0.015,0.067],[0.118,-0.035],[0.076,-0.115],[-0.186,-0.017],[-0.017,-0.417],[-0.079,-0.117],[0.173,0.165],[0.026,0.109],[-0.049,-0.123],[-0.016,-0.026],[0.057,0.013],[-0.399,0.045],[-0.004,0],[-0.041,-0.045],[-0.104,-0.031],[-0.093,0.087],[-0.002,-0.05],[0.259,0.244],[-0.024,-0.402],[-0.029,0.064],[-0.05,0.053],[-0.104,0.085],[0.001,0.05],[0.137,0],[-0.001,-0.266],[0.408,-0.002],[0.091,-0.017],[0.003,0.013],[-0.233,0.208],[-0.055,0.072],[-0.027,-0.001],[-0.151,-0.018],[-0.414,-0.102],[0.056,0.145],[-0.057,0.125],[-0.003,-0.01],[-0.024,-0.055],[-0.153,0.165],[0.194,0.256],[0.428,0.025],[-0.057,-0.202],[0.088,-0.148],[0.068,-0.023],[0.097,-0.018],[0.122,0.226],[-0.128,0.215],[-0.001,0.397],[-0.047,-0.076],[-0.201,0.085],[-0.191,0.066],[0.154,-0.003],[0.099,0.018],[-0.136,0.078],[-0.024,0.427],[-0.162,0.21],[-0.057,0.11],[0.161,-0.156],[0.211,-0.097],[-0.021,0.041],[0.037,0.219],[-0.05,0.386],[0.012,0.109],[-0.032,-0.011],[0.036,-0.054],[-0.096,-0.043],[0.029,0.196],[-0.023,0.114],[0.144,-0.39],[0.187,-0.04],[-0.041,-0.11],[-0.013,0.008],[0.039,-0.043],[-0.174,-0.026],[0.229,-0.145],[0.104,0.372],[-0.088,-0.231],[0.181,-0.082],[0.232,0.043],[-0.062,-0.147],[-0.052,0.089],[0.11,0.12],[0.256,-0.403],[-0.044,0.001],[-0.087,-0.232],[-0.014,-0.202],[0.009,0.093]]}]}
"""#
    private func dataset()throws->ProtectionSpeedDataset {try JSONDecoder().decode(ProtectionSpeedDataset.self,from:Data(datasetJSON.utf8))}
    private func distance(_ a:String,_ b:String)->Int {
        let x=Array(a),y=Array(b)
        var row=Array(0...y.count)
        for (i,c) in x.enumerated(){
            var next=[i+1];next.reserveCapacity(y.count+1)
            for (j,d) in y.enumerated(){next.append(min(next[j]+1,row[j+1]+1,row[j]+(c==d ? 0:1)))}
            row=next
        }
        return row[y.count]
    }
    @MainActor func testPacedMixedLanguageOffCenterHoldout() async throws {
        let data=try dataset(),spec=LayoutSpec.loadBundled()
        let pages:[KeyboardPage]=[.letters,.symbols,.symbols2]
        let all=data.literals+data.corrections
        print("SYNAPSE_PROTECTION_PACED seed=\(data.schedule.seed) intervals=\(data.schedule.intervals_ms) holdMS=\(data.schedule.hold_ms)")
        var sumChars=0,sumSeconds=0.0,sumEvents=0,exactLiterals=0,literalCount=0,exactCorrections=0,correctionCount=0,protectedWrong=0,geometryMistakes=0
        for (index,row) in all.enumerated() {
            let correcting=index>=data.literals.count
            let raw=Array(row.raw)
            XCTAssertEqual(row.offsets.count,raw.count)
            let missing=raw.filter{ c in
                !(c.isASCII && c.isLetter) && !pages.contains(where:{spec.keys(for:$0).contains{$0.label==String(c)}})
            }
            if !missing.isEmpty {
                print("SYNAPSE_PROTECTION_PACED case=\(row.id) UNSUPPORTED missing=\(missing)");continue
            }
            let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
            defer{defaults.removePersistentDomain(forName:suite)}
            let profile=LocalProfile(defaults)
            profile.value.correct=correcting;profile.value.learn=false
            profile.value.options.capitalize=false;profile.value.options.period=false
            profile.value.options.adapt=false
            let board=KeyboardViewController(),doc=ProtectionSpeedProxy()
            board.useTestDefaults(defaults);board.testProxy=doc;board.loadViewIfNeeded();board.waitForTestEngine()
            let canvas=board.testCanvas
            canvas.frame=CGRect(x:0,y:0,width:428,height:248)
            var nextDown=CACurrentMediaTime(),firstDown:Double?,lastUp=0.0
            var actualDowns=[Double](), callbacks=[Double]()
            var nEvents=0,nPrintable=0,mistakes=0
            var selected=""
            func waitUntil(_ time:Double)async throws {
                let d=time-CACurrentMediaTime()
                if d>0{try await Task.sleep(nanoseconds:UInt64(d*1_000_000_000))}
            }
            func tap(_ planned:KeySpec,offset:[Double],printable:Bool)async throws {
                try await waitUntil(nextDown)
                canvas.frame=CGRect(x:0,y:0,width:428,height:248)
                let frame=planned.rect(in:canvas.bounds)
                let point=CGPoint(x:frame.midX+CGFloat(offset[0])*frame.width,y:frame.midY+CGFloat(offset[1])*frame.height)
                let down=CACurrentMediaTime()
                if firstDown==nil{firstDown=down}
                actualDowns.append(down)
                // The actual geometry hit determines emitted key; never
                // replace a wrong resolved key with the intended one.
                let hit=try XCTUnwrap(canvas.keyAt(point:point),"missed visible hitbox")
                if !printable{XCTAssertEqual(hit.id,planned.id,"modifier at its center")}
                else {
                    if hit.id != planned.id{mistakes+=1}
                    let visible=hit.kind=="char" && canvas.shiftState>0 ? hit.label.uppercased():hit.label
                    selected+=visible;nPrintable+=1
                }
                try await Task.sleep(nanoseconds:UInt64(data.schedule.hold_ms*1_000_000))
                canvas.frame=CGRect(x:0,y:0,width:428,height:248)
                let begin=CACurrentMediaTime()
                canvas.deliver(hit,at:point);board.textDidChange(nil)
                lastUp=CACurrentMediaTime()
                callbacks.append((lastUp-begin)*1000)
                nextDown += data.schedule.intervals_ms[(index+nEvents)%data.schedule.intervals_ms.count]/1000
                nEvents+=1
            }
            func modifier(_ id:String)async throws {
                try await tap(XCTUnwrap(spec.keys(for:canvas.page).first{$0.id==id}),offset:[0,0],printable:false)
            }
            func page(_ target:KeyboardPage)async throws {
                if canvas.page==target{return}
                if target == .letters{try await modifier("mode_letters")}
                else{
                    if canvas.page == .letters{try await modifier("mode_symbols")}
                    if canvas.page != target{try await modifier(target == .symbols2 ? "mode_symbols2":"mode_symbols")}
                }
            }
            for (i,c) in raw.enumerated() {
                let label=String(c),offset=row.offsets[i]
                if c.isASCII && c.isLetter {
                    try await page(.letters)
                    if c.isUppercase {
                        if canvas.shiftState==0{try await modifier("shift")}
                    } else if canvas.shiftState != 0 {
                        try await modifier("shift")
                        if canvas.shiftState != 0 {try await modifier("shift")}
                    }
                    let key=try XCTUnwrap(spec.keys(for:.letters).first{$0.label==label.lowercased()})
                    try await tap(key,offset:offset,printable:true)
                } else {
                    let target=try XCTUnwrap(([canvas.page]+pages).first{spec.keys(for:$0).contains{$0.label==label}})
                    try await page(target)
                    let key=try XCTUnwrap(spec.keys(for:target).first{$0.label==label})
                    try await tap(key,offset:offset,printable:true)
                }
            }
            let elapsed=max(0.001,lastUp-(firstDown ?? lastUp))
            let actualWPM=Double(nPrintable)*12/elapsed
            let eventWPM=Double(nEvents)*12/elapsed
            let intervals=zip(actualDowns,actualDowns.dropFirst()).map{($1-$0)*1000}
            let average=intervals.reduce(0,+)/Double(max(1,intervals.count))
            let sorted=callbacks.sorted(),p95=sorted[min(sorted.count-1,Int(Double(sorted.count)*0.95))]
            let result=doc.text,good=result==row.expected
            if correcting{
                correctionCount+=1;if good{exactCorrections+=1}
                if row.raw==row.expected && selected==row.raw && result != row.raw{protectedWrong+=1}
            }else{
                literalCount+=1;if good{exactLiterals+=1}
                XCTAssertEqual(doc.text,selected,"Literal path must preserve the actually selected keys, not assume intended centres")
            }
            sumChars+=nPrintable;sumSeconds+=elapsed;sumEvents+=nEvents;geometryMistakes+=mistakes
            print("SYNAPSE_PROTECTION_PACED case=\(row.id) raw_chars=\(raw.count) delivered_chars=\(nPrintable) modifier_events=\(nEvents-nPrintable) elapsed=\(elapsed) WPM=\(actualWPM) eventWPM=\(eventWPM) actualMeanDownIntervalMS=\(average) callback_p95_ms=\(p95) geometry_misses=\(mistakes) selected_distance=\(distance(selected,row.raw)) final_target_distance=\(distance(result,row.expected)) exact=\(good) required=\(row.required)")
            print("SYNAPSE_PROTECTION_PACED_TEXT \(row.id) raw=\(row.raw) selected=\(selected) intended=\(row.expected) actual=\(result)")
        }
        print("SYNAPSE_PROTECTION_PACED aggregate chars=\(sumChars) events=\(sumEvents) elapsed=\(sumSeconds) actualWPM=\(Double(sumChars)*12/sumSeconds) literals=\(exactLiterals)/\(literalCount) corrections=\(exactCorrections)/\(correctionCount) protected_wrong=\(protectedWrong) geometry_misses=\(geometryMistakes)")
    }

    @MainActor func testSeparatePacedTwoThumbReplay() async throws {
        let data=try dataset(),spec=LayoutSpec.loadBundled(),keys=spec.keys(for:.letters)
        let sequence=TapSequence(),a=NSObject(),b=NSObject()
        let ids=[ObjectIdentifier(a),ObjectIdentifier(b)]
        var pairs=0,correct=0,chars=0,elapsed=0.0
        // Fresh lowercase passages from independent holdout. Simulated
        // overlapping finger-down order; this is separate from the 22ms
        // single-tap comparator lane.
        for (index,row) in data.literals.prefix(3).enumerated() {
            let raw=Array(row.raw)
            guard raw.allSatisfy({$0==" " || ($0.isASCII && $0.isLowercase)}) else{continue}
            let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
            defer{defaults.removePersistentDomain(forName:suite)}
            let p=LocalProfile(defaults);p.value.correct=false;p.value.learn=false;p.value.options.capitalize=false
            let board=KeyboardViewController(),doc=ProtectionSpeedProxy()
            board.useTestDefaults(defaults);board.testProxy=doc;board.loadViewIfNeeded();board.waitForTestEngine()
            let canvas=board.testCanvas
            canvas.frame=CGRect(x:0,y:0,width:428,height:248)
            let start=CACurrentMediaTime()
            var times=[start],selected=""
            for i in 1..<raw.count{times.append(times.last!+data.schedule.intervals_ms[(index+i-1)%data.schedule.intervals_ms.count]/1000)}
            func wait(_ time:Double)async throws {let d=time-CACurrentMediaTime();if d>0{try await Task.sleep(nanoseconds:UInt64(d*1e9))}}
            func resolved(_ i:Int)throws->(KeySpec,CGPoint) {
                let id=raw[i]==" " ? "space":"char_"+String(raw[i])
                let key=try XCTUnwrap(keys.first{$0.id==id})
                canvas.frame=CGRect(x:0,y:0,width:428,height:248)
                let r=key.rect(in:canvas.bounds),o=row.offsets[i]
                let pt=CGPoint(x:r.midX+CGFloat(o[0])*r.width,y:r.midY+CGFloat(o[1])*r.height)
                return (try XCTUnwrap(canvas.keyAt(point:pt)),pt)
            }
            func deliver(_ hit:(KeySpec,CGPoint)){
                selected+=hit.0.label
                canvas.frame=CGRect(x:0,y:0,width:428,height:248)
                canvas.deliver(hit.0,at:hit.1);board.textDidChange(nil)
            }
            var i=0
            while i<raw.count {
                try await wait(times[i])
                let left=try resolved(i)
                sequence.begin(ids[0])
                if i+1<raw.count && times[i+1]-times[i]<0.075 {
                    try await wait(times[i+1]);let right=try resolved(i+1)
                    sequence.begin(ids[1])
                    try await wait(times[i+1]+0.022)
                    sequence.finish(ids[1]){deliver(right)}
                    try await wait(times[i+1]+0.028)
                    sequence.finish(ids[0]){deliver(left)}
                    pairs+=1;i+=2
                } else {
                    try await wait(times[i]+0.022)
                    sequence.finish(ids[0]){deliver(left)};i+=1
                }
            }
            let seconds=CACurrentMediaTime()-start
            XCTAssertEqual(doc.text,selected)
            if doc.text==row.raw{correct+=1}
            chars+=raw.count;elapsed+=seconds
            print("SYNAPSE_PROTECTION_PACED overlap case=\(row.id) chars=\(raw.count) WPM=\(Double(raw.count)*12/seconds) selected_exact=\(selected==row.raw) actual_exact=\(doc.text==row.raw)")
        }
        print("SYNAPSE_PROTECTION_PACED overlap aggregate reversed-lift-pairs=\(pairs) chars=\(chars) exact_passages=\(correct) WPM=\(Double(chars)*12/max(0.001,elapsed))")
    }
}
