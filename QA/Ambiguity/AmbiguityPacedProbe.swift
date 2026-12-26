import XCTest
import UIKit
@testable import GlassBoard

private struct AmbiguitySpeedDataset:Decodable {
    struct Schedule:Decodable {let seed:Int;let intervals_ms:[Double];let hold_ms:Double}
    struct Row:Decodable {let id:String;let raw:String;let expected:String;let required:Bool;let offsets:[[Double]]}
    let schedule:Schedule
    let literals:[Row]
    let corrections:[Row]
}
@MainActor
private final class AmbiguitySpeedProxy:NSObject,UITextDocumentProxy {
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
final class AmbiguityPacedProbe:XCTestCase {
    // Independent dataset at immutable c3d60afa1; injected callbacks, not
    // hardware touch sensing/actual haptic or screen-render timestamps.
    private let datasetJSON = #"""
{"schedule":{"seed":260093,"intervals_ms":[60,70,110,180,247],"mean_ms":133.4,"ideal_wpm":89.955,"hold_ms":22,"rotate_by_case_index":true,"offset_scale":"visible key width/height","mode_and_shift_offsets":[0,0]},"literals":[{"id":"L1","raw":"the calibration engineer checks the photodiode and the oscillogram before the telemetry report goes to the team","expected":"the calibration engineer checks the photodiode and the oscillogram before the telemetry report goes to the team","required":true,"offsets":[[-0.076,0.374],[0.102,0.054],[-0.008,0.046],[-0.093,-0.041],[-0.135,-0.108],[-0.083,-0.007],[0.015,0.192],[0.429,-0.003],[0.109,-0.03],[0.024,-0.022],[-0.028,-0.153],[0.056,0.194],[0.126,-0.034],[-0.026,-0.041],[-0.379,-0.195],[-0.022,0.138],[0.029,0.153],[0.167,-0.055],[0.016,-0.046],[-0.204,-0.126],[-0.047,-0.16],[0.185,0.391],[0.041,0.177],[0.029,0.042],[0.06,-0.094],[-0.09,0.145],[-0.072,0.174],[-0.206,0.205],[0.172,0.422],[-0.057,-0.195],[0.131,-0.056],[-0.019,0.04],[0.086,0.201],[-0.17,0.058],[0.008,-0.212],[0.022,-0.4],[0.111,0.102],[0.029,0.087],[0.066,0.153],[0.16,0.119],[0.008,0.163],[0.018,0.096],[0.425,-0.017],[0.004,0.095],[0.17,0.07],[-0.092,-0.052],[-0.095,0.024],[-0.095,-0.054],[-0.079,-0.004],[-0.396,0.159],[-0.191,0.153],[-0.108,0.005],[-0.044,0.041],[-0.118,0.145],[0.055,-0.216],[0.018,0.1],[0.392,0.121],[-0.031,-0.13],[0.037,-0.069],[-0.192,0.17],[-0.175,-0.138],[0.15,0.059],[-0.223,0.168],[0.212,-0.426],[0.139,0.009],[0.03,-0.034],[0.022,0.142],[0.051,-0.147],[0.253,0],[0.029,0.149],[0.402,-0.045],[-0.023,0.044],[0.058,-0.023],[0.046,-0.106],[-0.001,-0.195],[0.152,0.16],[0.055,0.058],[0.397,0.052],[0.06,-0.211],[0.005,0.056],[0.176,0.14],[-0.103,0.042],[-0.029,0.175],[-0.184,0.041],[0.407,0.095],[0.055,-0.137],[0.24,0.134],[-0.014,-0.067],[0.179,-0.077],[0.22,0.034],[0.165,-0.015],[-0.411,0.042],[0.048,0.006],[-0.038,-0.027],[-0.159,-0.046],[-0.003,0.008],[0.097,0.002],[0.021,0.064],[0.407,0.094],[-0.186,-0.051],[-0.081,0.004],[0.085,-0.007],[-0.012,-0.185],[-0.229,-0.139],[0.029,-0.141],[0.425,0.005],[0.193,-0.074],[-0.035,-0.037],[-0.049,-0.021],[-0.005,-0.069],[0.005,0.163]]},{"id":"L2","raw":"qa_067: verify 16A sockets at ₹1,480; allow 5% spare and preserve demo+qa@example.org exactly","expected":"qa_067: verify 16A sockets at ₹1,480; allow 5% spare and preserve demo+qa@example.org exactly","required":true,"offsets":[[0.13,0.384],[0.122,0.053],[-0.15,0.17],[0.172,0.001],[0.046,0.037],[0.067,0.19],[0.051,0.073],[-0.099,-0.424],[0.125,0.109],[-0.083,-0.162],[0.224,-0.124],[0.079,0.115],[-0.198,0.01],[-0.138,0.116],[0.042,-0.389],[0.049,-0.178],[0.187,-0.004],[-0.08,0.111],[-0.176,-0.188],[-0.024,-0.142],[-0.185,0.038],[-0.183,0.429],[-0.097,0.095],[-0.006,0.043],[0.046,-0.06],[-0.18,-0.105],[-0.059,-0.099],[0.132,-0.154],[-0.127,0.405],[0.039,-0.018],[0.005,0.126],[0.074,0.186],[-0.148,0.083],[0.013,0.029],[-0.005,-0.037],[-0.376,0.091],[-0.043,0.076],[0.186,-0.058],[0.089,-0.18],[0.175,0.018],[0.257,0.166],[-0.11,0.075],[0.084,-0.427],[0.001,0.053],[0.066,-0.206],[0.023,0.11],[-0.007,0.183],[-0.067,0.094],[-0.098,-0.153],[-0.392,-0.07],[0.091,0.199],[0.147,0.046],[-0.019,0.007],[-0.015,-0.072],[-0.011,-0.088],[-0.013,0.08],[-0.41,-0.207],[0.137,0.173],[-0.138,0.184],[0.134,0.17],[-0.009,-0.096],[0.07,0.068],[-0.074,0.001],[-0.39,-0.087],[0.147,0.005],[0.223,-0.093],[-0.257,-0.002],[0.17,0.105],[0.019,-0.046],[-0.015,0.141],[0.084,-0.428],[-0.039,-0.02],[0.117,0.07],[0.075,0.149],[-0.119,0.02],[0.064,-0.259],[0.205,0.075],[-0.406,-0.043],[0.007,-0.153],[-0.135,0.07],[0.127,0.043],[-0.258,-0.026],[-0.117,0.008],[-0.006,0.063],[0.104,-0.428],[0.222,-0.103],[-0.036,0],[0.02,-0.098],[0.224,0.007],[0.086,0.195],[0.122,-0.082],[0.131,0.398],[-0.131,0.131]]}],"corrections":[{"id":"C1","raw":"please confrm the deparure time and the final aproval before the team starts the weekly planning session ","expected":"please confirm the departure time and the final approval before the team starts the weekly planning session ","required":true,"offsets":[[0.055,-0.401],[0.127,0.208],[0.043,0.022],[-0.005,0.043],[-0.057,0.027],[-0.131,-0.072],[-0.06,0.119],[-0.383,0.072],[0.176,-0.17],[0.009,0.101],[-0.019,-0.086],[0.23,-0.217],[0.034,-0.236],[0.075,-0.262],[-0.083,-0.423],[0.079,0.063],[0.017,0.16],[0.11,0.171],[-0.158,-0.018],[-0.227,-0.196],[0.069,-0.096],[-0.065,0.398],[0.256,-0.23],[0.017,-0.152],[-0.158,0.02],[0.022,-0.04],[-0.058,-0.189],[0.131,0.032],[0.06,-0.38],[-0.007,-0.172],[-0.134,-0.046],[-0.028,-0.105],[-0.004,-0.184],[-0.118,0.024],[0.061,-0.025],[0.394,0.01],[0.021,-0.147],[-0.048,0.081],[0.018,0.126],[0.029,-0.165],[-0.148,0.004],[-0.107,0.125],[-0.079,0.386],[-0.253,0.037],[-0.022,-0.233],[-0.086,0.121],[0.172,0.103],[0.122,0.129],[-0.123,-0.003],[-0.215,-0.413],[0.258,0.125],[0.035,0.026],[0.158,-0.083],[-0.002,-0.076],[-0.038,-0.082],[-0.234,-0.034],[-0.012,0.424],[0.019,-0.09],[0.034,0.082],[0.136,-0.068],[-0.011,-0.081],[0.148,-0.063],[-0.053,-0.029],[-0.406,0.059],[-0.127,0.145],[0.126,0.075],[-0.009,-0.034],[-0.076,0.042],[0.038,0.033],[0.029,0.002],[-0.142,0.42],[0.012,-0.112],[0.203,-0.056],[0.113,0.086],[-0.099,-0.06],[-0.071,-0.077],[-0.021,-0.178],[-0.411,-0.171],[0.023,-0.147],[-0.061,0.21],[-0.058,-0.01],[-0.077,-0.004],[0.141,0.005],[0.098,0.194],[-0.397,-0.186],[-0.149,0.011],[-0.163,0.118],[-0.132,0.185],[-0.013,0.136],[-0.084,0.019],[-0.077,-0.016],[-0.421,0.214],[-0.036,-0.011],[-0.102,0.004],[0.141,0.028],[0.025,0.025],[-0.048,0.038],[0.161,0.066],[0.004,0.403],[-0.172,0.056],[-0.07,0.254],[0.127,-0.235],[-0.009,0.071],[-0.028,-0.001],[-0.135,-0.059]]},{"id":"C2","raw":"haan bilkul kal milenge check qa_067 and the delivery estimete of ₹1,480 before the inspecion tomorrow ","expected":"haan bilkul kal milenge check qa_067 and the delivery estimate of ₹1,480 before the inspection tomorrow ","required":true,"offsets":[[-0.386,-0.139],[0.143,-0.018],[0.152,0.097],[0.006,-0.174],[0.024,-0.044],[0.13,0.028],[0.177,0.137],[-0.012,-0.387],[-0.067,0.016],[-0.046,-0.101],[-0.013,0.002],[0.016,-0.076],[-0.13,0.003],[-0.147,-0.158],[0.381,0.09],[0.165,-0.081],[0.015,-0.13],[-0.161,0.029],[-0.13,0.04],[0.066,-0.045],[0.043,-0.259],[-0.01,0.417],[0.005,-0.061],[-0.087,-0.059],[-0.091,-0.013],[-0.065,0.021],[-0.043,0.174],[-0.157,-0.161],[0.186,0.426],[0.033,0.234],[0.004,0.197],[0.041,0.053],[0.018,0.178],[0.048,-0.063],[-0.083,-0.044],[0.415,0.193],[-0.051,-0.006],[0.008,-0.132],[-0.003,-0.188],[-0.06,-0.023],[0.159,-0.076],[-0.044,0.088],[0.18,0.403],[0.202,-0.002],[-0.045,0.009],[-0.041,0.025],[-0.151,0.057],[0.236,0.159],[-0.151,0.014],[0.143,-0.401],[0.052,-0.006],[0.12,0.125],[0.092,0.237],[-0.123,-0.043],[0.042,-0.169],[-0.203,0.005],[0.07,-0.37],[0.073,-0.153],[0.039,-0.075],[-0.032,-0.005],[-0.121,0.155],[0.093,0.228],[-0.216,-0.055],[-0.402,0.002],[0.012,0.061],[0.117,-0.03],[0.137,0.092],[0.081,-0.045],[0.006,0.18],[-0.023,0.25],[-0.408,0.106],[-0.072,-0.028],[0.191,-0.117],[-0.239,0.052],[0.018,0.083],[0.08,-0.072],[0.201,0.154],[0.226,0.395],[0.024,-0.011],[-0.19,0.031],[0.113,0.03],[0.08,-0.075],[0.037,-0.084],[0.023,-0.002],[0.403,0.014],[-0.018,-0.012],[-0.096,-0.085],[-0.045,0.058],[0.014,-0.119],[-0.146,-0.006],[0.069,0.059],[-0.161,0.385],[-0.179,0.063],[0.132,-0.052],[0.153,0.137],[-0.069,0.123],[0.027,-0.026],[-0.064,-0.095],[-0.008,-0.374],[-0.035,0],[0.03,0.131],[-0.2,-0.017],[-0.125,0.027]]}]}
"""#
    private func dataset()throws->AmbiguitySpeedDataset {try JSONDecoder().decode(AmbiguitySpeedDataset.self,from:Data(datasetJSON.utf8))}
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
        print("SYNAPSE_AMBIGUITY_PACED seed=\(data.schedule.seed) intervals=\(data.schedule.intervals_ms) holdMS=\(data.schedule.hold_ms)")
        var sumChars=0,sumSeconds=0.0,sumEvents=0,exactLiterals=0,literalCount=0,exactCorrections=0,correctionCount=0,protectedWrong=0,geometryMistakes=0
        for (index,row) in all.enumerated() {
            let correcting=index>=data.literals.count
            let raw=Array(row.raw)
            XCTAssertEqual(row.offsets.count,raw.count)
            let missing=raw.filter{ c in
                !(c.isASCII && c.isLetter) && !pages.contains(where:{spec.keys(for:$0).contains{$0.label==String(c)}})
            }
            if !missing.isEmpty {
                print("SYNAPSE_AMBIGUITY_PACED case=\(row.id) UNSUPPORTED missing=\(missing)");continue
            }
            let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
            defer{defaults.removePersistentDomain(forName:suite)}
            let profile=LocalProfile(defaults)
            profile.value.correct=correcting;profile.value.learn=false
            profile.value.options.capitalize=false;profile.value.options.period=false
            profile.value.options.adapt=false
            let board=KeyboardViewController(),doc=AmbiguitySpeedProxy()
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
            print("SYNAPSE_AMBIGUITY_PACED case=\(row.id) raw_chars=\(raw.count) delivered_chars=\(nPrintable) modifier_events=\(nEvents-nPrintable) elapsed=\(elapsed) WPM=\(actualWPM) eventWPM=\(eventWPM) actualMeanDownIntervalMS=\(average) callback_p95_ms=\(p95) geometry_misses=\(mistakes) selected_distance=\(distance(selected,row.raw)) final_target_distance=\(distance(result,row.expected)) exact=\(good) required=\(row.required)")
            print("SYNAPSE_AMBIGUITY_PACED_TEXT \(row.id) raw=\(row.raw) selected=\(selected) intended=\(row.expected) actual=\(result)")
        }
        print("SYNAPSE_AMBIGUITY_PACED aggregate chars=\(sumChars) events=\(sumEvents) elapsed=\(sumSeconds) actualWPM=\(Double(sumChars)*12/sumSeconds) literals=\(exactLiterals)/\(literalCount) corrections=\(exactCorrections)/\(correctionCount) protected_wrong=\(protectedWrong) geometry_misses=\(geometryMistakes)")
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
            let board=KeyboardViewController(),doc=AmbiguitySpeedProxy()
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
            print("SYNAPSE_AMBIGUITY_PACED overlap case=\(row.id) chars=\(raw.count) WPM=\(Double(raw.count)*12/seconds) selected_exact=\(selected==row.raw) actual_exact=\(doc.text==row.raw)")
        }
        print("SYNAPSE_AMBIGUITY_PACED overlap aggregate reversed-lift-pairs=\(pairs) chars=\(chars) exact_passages=\(correct) WPM=\(Double(chars)*12/max(0.001,elapsed))")
    }
}
