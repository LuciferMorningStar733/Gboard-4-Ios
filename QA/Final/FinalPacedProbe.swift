import XCTest
import UIKit
@testable import GlassBoard

private struct FinalSpeedDataset:Decodable {
    struct Schedule:Decodable {let seed:Int;let intervals_ms:[Double];let hold_ms:Double}
    struct Row:Decodable {let id:String;let raw:String;let expected:String;let required:Bool;let offsets:[[Double]]}
    let schedule:Schedule
    let literals:[Row]
    let corrections:[Row]
}
@MainActor
private final class FinalSpeedProxy:NSObject,UITextDocumentProxy {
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
final class FinalPacedProbe:XCTestCase {
    // Independent dataset at immutable c3d60afa1; injected callbacks, not
    // hardware touch sensing/actual haptic or screen-render timestamps.
    private let datasetJSON = #"""
{"schedule":{"seed":260091,"intervals_ms":[60,70,110,180,247],"mean_ms":133.4,"ideal_wpm":89.955,"hold_ms":22,"rotate_by_case_index":true,"offset_scale":"visible key width/height, x positive right, y positive down","mode_and_shift_offsets":[0,0]},"literals":[{"id":"L1","raw":"please leave the important documents beside the keyboard and check whether the latest instructions are clear","expected":"please leave the important documents beside the keyboard and check whether the latest instructions are clear","required":true,"offsets":[[-0.382,-0.12],[0.144,0.048],[-0.098,-0.055],[0.12,0.063],[-0.179,0.042],[-0.189,-0.03],[0.252,0.077],[0.39,-0.005],[0.084,-0.099],[-0.041,-0.079],[-0.105,0.042],[0.027,0.008],[0.011,-0.051],[0.001,-0.156],[-0.121,0.407],[0.064,-0.067],[-0.212,0.136],[0.243,0.174],[-0.098,-0.056],[-0.037,-0.038],[0.093,-0.226],[0.394,-0.001],[-0.179,-0.184],[0.039,0.004],[0,0.051],[0.017,0.049],[-0.14,0.078],[-0.057,0.015],[-0.393,-0.013],[0.127,0.243],[0.04,0.039],[-0.042,-0.126],[-0.009,-0.069],[0.059,-0.186],[-0.038,-0.055],[0.37,-0.027],[-0.095,0.13],[0.139,-0.143],[0,-0.054],[-0.051,-0.021],[-0.009,0.203],[0.165,-0.062],[0.383,-0.116],[0.085,0.089],[0.01,0.077],[0.143,-0.19],[0.06,-0.137],[0.037,-0.11],[-0.038,0.228],[0.381,0.004],[-0.019,-0.121],[-0.001,-0.233],[0.098,0.019],[0.106,0.036],[0.022,-0.024],[0.177,-0.069],[-0.057,-0.376],[-0.042,0.177],[0.134,-0.092],[0.074,0.145],[-0.008,-0.073],[0.222,0.246],[-0.138,-0.206],[0.376,-0.149],[0.155,0.18],[-0.084,0.005],[0.076,-0.038],[-0.008,-0.154],[0.062,-0.18],[-0.012,-0.1],[0.378,0.101],[0.005,-0.142],[0.089,0.019],[0.058,-0.079],[-0.054,0.107],[0.14,-0.04],[-0.117,-0.023],[-0.043,-0.377],[-0.177,-0.129],[0.199,0.035],[0.021,0.062],[0.191,-0.009],[0.075,-0.088],[0.025,0.153],[-0.427,-0.193],[-0.218,0.04],[0.141,0.162],[-0.076,0.162],[-0.073,-0.129],[0.176,0.102],[0.071,-0.186],[0.376,0.118],[-0.08,0.111],[-0.046,-0.113],[-0.167,-0.217],[-0.021,-0.014],[-0.053,0.159],[-0.104,0.032],[0.376,0.057],[-0.052,-0.202],[0.057,0.013],[0.037,-0.112],[0.062,-0.017],[0.103,-0.201],[-0.082,0.007],[0.37,-0.046],[-0.091,-0.149],[-0.05,-0.094]]},{"id":"L2","raw":"haan yaar kal phir milte hain abhi kaam baaki hai lol fyi the update is ready but idk about the next test","expected":"haan yaar kal phir milte hain abhi kaam baaki hai lol fyi the update is ready but idk about the next test","required":true,"offsets":[[0.072,-0.108],[0.004,0.224],[-0.193,0.212],[0.166,-0.098],[-0.067,-0.106],[0.029,0.069],[0.022,0.394],[-0.057,0.053],[0.089,0.02],[-0.161,0.125],[0.118,-0.167],[-0.079,-0.038],[-0.037,0.081],[0.371,-0.001],[0.212,0.043],[-0.191,-0.139],[0.212,-0.025],[-0.122,0.023],[-0.044,-0.037],[-0.141,0.231],[0.38,0.018],[0.172,0.259],[0.132,0.006],[-0.122,0.225],[0.12,-0.104],[-0.049,-0.175],[-0.191,-0.148],[-0.083,0.393],[-0.048,-0.187],[0.067,0.165],[0.067,-0.222],[0.112,0.136],[-0.203,-0.052],[-0.065,-0.088],[0.082,-0.427],[0.025,-0.151],[0.027,0.055],[-0.181,-0.101],[-0.228,0.131],[-0.008,0.236],[-0.128,0.053],[-0.386,0.099],[-0.019,0.18],[0.033,-0.005],[-0.003,0.077],[0.017,-0.021],[0.079,-0.025],[0.185,0.083],[0.37,-0.019],[0.145,-0.025],[0.064,0.135],[0.022,0.125],[0.203,0.048],[0.061,0.008],[-0.047,0.074],[-0.376,-0.018],[0.016,0.025],[0.088,0.094],[-0.186,0.165],[0.047,0.205],[0.036,0.057],[-0.215,-0.006],[-0.416,0.08],[-0.05,-0.054],[-0.16,-0.022],[0.211,0.094],[-0.015,0.214],[-0.035,-0.046],[-0.035,0.186],[-0.402,0.015],[-0.013,0.08],[-0.056,0.059],[-0.081,-0.068],[-0.011,-0.01],[-0.243,0.044],[0.002,-0.005],[-0.036,0.423],[-0.019,-0.109],[-0.07,-0.186],[0.01,0.023],[-0.088,-0.005],[0.052,-0.029],[-0.007,0.026],[-0.08,0.422],[-0.023,0.156],[-0.123,-0.014],[0.055,0.132],[0.059,0.048],[-0.218,-0.09],[-0.094,-0.014],[-0.17,0.377],[-0.042,0.124],[0.063,-0.104],[0.236,-0.121],[-0.242,0.096],[0.057,-0.02],[0.099,0.221],[-0.419,0.24],[0.104,-0.122],[0.238,-0.098],[0.255,0.178],[-0.185,0.042],[-0.06,-0.002],[0.077,-0.059],[-0.41,0.06]]},{"id":"L3","raw":"the quote for ₹2,450 includes 18% tax; check Model QA_048 and the 16A / 6A note before sending #B12","expected":"the quote for ₹2,450 includes 18% tax; check Model QA_048 and the 16A / 6A note before sending #B12","required":true,"offsets":[[-0.146,0.134],[0.041,-0.169],[0.061,0.182],[0.005,0.023],[0.006,-0.073],[-0.404,-0.044],[0.125,0.208],[-0.042,0.036],[-0.035,-0.039],[-0.047,-0.121],[0.111,0.151],[0.151,-0.035],[-0.048,0.427],[0.134,-0.024],[0.08,-0.016],[0.022,0.029],[0.1,-0.056],[-0.014,0.107],[0.167,-0.015],[-0.409,0.174],[0.107,0.047],[0.129,0.003],[0.04,-0.133],[0.038,0.245],[0.085,0.236],[-0.057,0.234],[0.002,0.377],[0.236,-0.021],[-0.015,0.005],[0.065,-0.025],[-0.034,0.236],[0.043,-0.153],[0.045,-0.044],[-0.048,-0.386],[-0.045,-0.249],[-0.082,0.073],[0.079,0.032],[-0.087,-0.083],[-0.266,-0.001],[-0.044,0.094],[-0.39,0.07],[0.051,-0.03],[0.04,-0.089],[-0.026,-0.086],[-0.073,-0.132],[0.023,-0.123],[0.1,0.097],[0.392,-0.031],[0.006,-0.155],[0.053,0.016],[0.14,0.21],[0.065,0.014],[0.029,0.037],[0.008,-0.069],[0.394,-0.146],[-0.051,0.033],[-0.105,-0.011],[-0.069,0.071],[0.045,-0.048],[-0.108,0.226],[-0.058,0.102],[0.424,-0.078],[-0.15,0.032],[0.11,0.036],[-0.083,0.006],[-0.002,0.053],[0.219,-0.174],[-0.172,0.079],[-0.396,-0.096],[0.061,0.023],[0.039,-0.156],[-0.083,-0.203],[-0.043,-0.005],[0.264,0.056],[0.071,0.039],[0.398,0.126],[0.091,-0.063],[0.026,0.021],[-0.019,0.18],[0.049,-0.252],[0.05,-0.122],[0.016,-0.116],[0.411,-0.199],[-0.221,-0.03],[0.016,0.028],[0.071,0.055],[-0.034,-0.004],[-0.001,-0.184],[-0.044,0.042],[-0.176,0.429],[0.001,0.217],[0.001,-0.108],[-0.169,0.029],[-0.179,-0.053],[-0.097,-0.03],[-0.12,0.052],[0.001,-0.384],[-0.017,-0.035],[0.029,-0.018]]}],"corrections":[{"id":"C1","raw":"please verfiy the measurment and the inspecion report before you send the updated electrical list to the team ","expected":"please verify the measurement and the inspection report before you send the updated electrical list to the team ","required":true,"offsets":[[-0.179,-0.152],[0.215,-0.09],[0.129,-0.127],[-0.057,0.168],[-0.424,-0.064],[0.049,0.145],[0.198,-0.153],[-0.043,0.209],[-0.097,-0.043],[0.079,0.206],[-0.131,0.137],[0.082,0.383],[-0.132,0.119],[0.139,0.065],[-0.168,-0.063],[-0.011,0.067],[0.086,-0.12],[-0.148,-0.122],[0.371,-0.076],[0.208,-0.054],[-0.004,0.123],[-0.021,-0.156],[0.007,0.024],[0.166,0.122],[-0.019,0.219],[-0.144,0.426],[-0.059,0.028],[0.016,-0.125],[0.048,0.177],[-0.083,0.046],[-0.016,-0.034],[0.031,0.033],[-0.403,0.061],[-0.165,-0.069],[-0.071,0.033],[-0.06,-0.077],[-0.119,-0.104],[-0.166,0.165],[-0.106,0.091],[0.427,0.068],[0.04,-0.162],[-0.033,0.074],[0.002,-0.193],[0.09,0.001],[-0.005,-0.083],[0.006,0.105],[-0.429,-0.111],[0.006,0.146],[0.032,0.129],[-0.247,0.02],[0.182,-0.029],[0.126,0.034],[0.092,0.192],[0.421,-0.169],[-0.07,0.136],[0.148,0.034],[-0.01,0.09],[0.15,-0.097],[0.008,0.226],[-0.043,-0.041],[0.044,-0.372],[-0.113,0.035],[0.179,0.124],[-0.02,-0.085],[0.031,0.002],[0.161,-0.03],[0.066,-0.057],[0.419,0.152],[0.01,-0.103],[-0.121,-0.264],[0.159,0.161],[-0.149,0.067],[0.088,-0.1],[-0.126,-0.225],[0.001,0.406],[0.241,-0.073],[-0.069,-0.029],[-0.04,-0.105],[0.018,0.063],[-0.112,0.076],[-0.043,0.071],[0.136,-0.379],[-0.118,0.051],[0.01,-0.023],[-0.151,0.131],[0.005,-0.024],[0.085,0.137],[0.055,-0.108],[-0.258,-0.407],[0,0.112],[-0.104,-0.021],[-0.021,-0.009],[-0.133,-0.02],[0.064,0.204],[-0.239,0.199],[0.052,0.422],[-0.172,-0.119],[0.184,-0.014],[-0.123,-0.087],[0.16,-0.081],[0.174,0.035],[-0.039,-0.126],[-0.027,-0.381],[0.05,0.119],[0.087,0.155],[0.047,-0.042],[-0.03,-0.252],[-0.14,0.124],[0.055,-0.038],[0.107,-0.38]]},{"id":"C2","raw":"the client chose the specific finish and the commitee will appriciate the profesional explanation later today ","expected":"the client chose the specific finish and the committee will appreciate the professional explanation later today ","required":true,"offsets":[[-0.051,-0.104],[0.116,-0.066],[-0.041,0.008],[-0.422,0.036],[-0.224,-0.035],[-0.026,-0.09],[-0.071,-0.133],[-0.028,0.019],[0.009,0.147],[0.085,-0.141],[-0.375,0.068],[-0.086,0.1],[-0.035,-0.067],[-0.121,-0.059],[-0.061,0.172],[0.034,0.171],[0.089,-0.075],[0.099,0.382],[0.049,0.17],[0.004,0.115],[0.181,-0.084],[0.141,0.044],[0.075,-0.066],[-0.149,0.045],[0.41,0.12],[-0.103,0.073],[-0.041,-0.08],[0.129,-0.008],[0.04,-0.131],[-0.038,0.129],[0.049,0.176],[0.018,0.399],[0.06,0.04],[0.162,0.017],[-0.007,0.063],[-0.028,-0.007],[-0.033,0.029],[0.019,0.019],[-0.023,0.419],[0.013,0.083],[-0.129,0.148],[0.059,0.006],[-0.189,-0.053],[0.165,0.031],[-0.074,0.174],[0.39,0.233],[-0.216,-0.02],[-0.178,0.193],[0.019,0.142],[0.157,0.028],[-0.092,0.048],[0.116,-0.033],[-0.07,0.418],[0.235,0.046],[0.115,0.069],[0.145,-0.054],[0.016,0.08],[-0.176,0.09],[-0.167,0.152],[-0.375,-0.208],[0.041,-0.082],[-0.134,-0.058],[0.002,-0.114],[0.12,0.083],[0.155,0.236],[-0.104,-0.13],[-0.097,-0.373],[-0.043,-0.134],[-0.094,-0.098],[-0.113,-0.152],[0.121,-0.092],[0.003,-0.029],[-0.11,-0.201],[-0.421,0.2],[-0.046,0.111],[0.265,-0.081],[-0.03,-0.254],[-0.089,-0.1],[-0.116,0.006],[0.062,0.098],[0.083,-0.416],[-0.19,-0.183],[-0.134,0.011],[-0.229,0.087],[-0.142,0.147],[-0.149,-0.238],[-0.009,-0.051],[0.404,-0.111],[0.121,-0.051],[-0.012,-0.053],[-0.077,0.173],[0.007,0.25],[0.158,0.02],[-0.068,0.015],[-0.425,0.01],[-0.121,-0.031],[-0.161,0.012],[-0.198,0.19],[-0.112,-0.208],[0.007,-0.123],[-0.04,0.184],[-0.05,0.398],[-0.031,-0.089],[0.025,0.06],[0.186,0.08],[-0.16,0.102],[0.077,0.03],[-0.029,-0.135],[0.021,0.422],[0.027,-0.177]]},{"id":"C3","raw":"yaan bhai check item_07 and the warrenty note for ₹1,800 before you send the elctrical list to qa+demo@example.org ","expected":"yaan bhai check item_07 and the warranty note for ₹1,800 before you send the electrical list to qa+demo@example.org ","required":true,"offsets":[[-0.105,-0.039],[-0.059,0.257],[0.409,0.051],[0.103,0.102],[0.014,-0.031],[0.002,-0.09],[-0.006,-0.08],[-0.008,-0.022],[0.013,-0.176],[0.39,0.079],[-0.062,0.202],[0.096,-0.121],[-0.226,-0.044],[0.016,0.066],[0.071,0.215],[0.261,-0.011],[-0.024,0.373],[0.177,-0.012],[0.038,-0.162],[0.103,0.098],[-0.095,0.177],[0.08,-0.046],[0.024,-0.046],[-0.373,-0.152],[-0.065,-0.044],[0.066,-0.106],[-0.04,-0.075],[0.057,0.141],[-0.026,-0.059],[0.012,0.118],[-0.208,-0.381],[-0.099,-0.099],[0.143,0.05],[-0.066,-0.015],[-0.009,0.029],[-0.002,-0.06],[-0.192,-0.04],[0.129,-0.398],[0.246,-0.133],[-0.098,-0.005],[0.019,0.167],[0.051,-0.08],[0.039,0.247],[0.009,-0.087],[0.17,0.413],[-0.093,0.049],[0.232,0.052],[-0.031,0.026],[-0.106,0.059],[0.024,-0.208],[-0.031,-0.016],[-0.372,-0.196],[0.001,0.047],[0.197,-0.033],[-0.051,0.166],[-0.11,0.049],[0.186,-0.055],[0.116,0.152],[0.121,0.382],[0.022,0.004],[-0.073,-0.005],[0.182,0.047],[-0.027,-0.033],[-0.02,0.055],[0.032,-0.063],[-0.397,-0.056],[-0.065,-0.09],[-0.058,0.052],[0.203,0.027],[-0.112,0.062],[-0.048,-0.041],[0.234,0.076],[-0.427,-0.137],[0.097,0.041],[0.08,0.041],[0.115,-0.262],[-0.167,0.06],[-0.08,-0.147],[0.144,0.212],[0.386,0.084],[0.076,-0.208],[-0.004,-0.079],[0.102,-0.039],[0.191,-0.002],[0.073,0.214],[0.161,0.024],[0.201,0.424],[0.18,-0.068],[0.01,-0.087],[-0.078,-0.023],[0.025,-0.141],[0.146,-0.109],[-0.086,0.175],[-0.399,0.03],[-0.097,0.009],[0.049,-0.044],[0.114,0.035],[-0.145,-0.02],[0.049,0.015],[0.031,-0.105],[-0.401,-0.135],[0.114,-0.062],[0.199,0.201],[-0.019,0.079],[-0.054,-0.031],[-0.043,-0.047],[0.158,-0.018],[0.173,0.37],[-0.205,0.004],[-0.047,0.073],[-0.092,0.233],[-0.04,-0.204],[-0.085,0.014],[0.12,-0.144],[0.082,0.415]]}]}
"""#
    private func dataset()throws->FinalSpeedDataset {try JSONDecoder().decode(FinalSpeedDataset.self,from:Data(datasetJSON.utf8))}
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
        print("SYNAPSE_FINAL_PACED seed=\(data.schedule.seed) intervals=\(data.schedule.intervals_ms) holdMS=\(data.schedule.hold_ms)")
        var sumChars=0,sumSeconds=0.0,sumEvents=0,exactLiterals=0,literalCount=0,exactCorrections=0,correctionCount=0,protectedWrong=0,geometryMistakes=0
        for (index,row) in all.enumerated() {
            let correcting=index>=data.literals.count
            let raw=Array(row.raw)
            XCTAssertEqual(row.offsets.count,raw.count)
            let missing=raw.filter{ c in
                !(c.isASCII && c.isLetter) && !pages.contains(where:{spec.keys(for:$0).contains{$0.label==String(c)}})
            }
            if !missing.isEmpty {
                print("SYNAPSE_FINAL_PACED case=\(row.id) UNSUPPORTED missing=\(missing)");continue
            }
            let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
            defer{defaults.removePersistentDomain(forName:suite)}
            let profile=LocalProfile(defaults)
            profile.value.correct=correcting;profile.value.learn=false
            profile.value.options.capitalize=false;profile.value.options.period=false
            profile.value.options.adapt=false
            let board=KeyboardViewController(),doc=FinalSpeedProxy()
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
            print("SYNAPSE_FINAL_PACED case=\(row.id) raw_chars=\(raw.count) delivered_chars=\(nPrintable) modifier_events=\(nEvents-nPrintable) elapsed=\(elapsed) WPM=\(actualWPM) eventWPM=\(eventWPM) actualMeanDownIntervalMS=\(average) callback_p95_ms=\(p95) geometry_misses=\(mistakes) selected_distance=\(distance(selected,row.raw)) final_target_distance=\(distance(result,row.expected)) exact=\(good) required=\(row.required)")
            print("SYNAPSE_FINAL_PACED_TEXT \(row.id) raw=\(row.raw) selected=\(selected) intended=\(row.expected) actual=\(result)")
        }
        print("SYNAPSE_FINAL_PACED aggregate chars=\(sumChars) events=\(sumEvents) elapsed=\(sumSeconds) actualWPM=\(Double(sumChars)*12/sumSeconds) literals=\(exactLiterals)/\(literalCount) corrections=\(exactCorrections)/\(correctionCount) protected_wrong=\(protectedWrong) geometry_misses=\(geometryMistakes)")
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
            let board=KeyboardViewController(),doc=FinalSpeedProxy()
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
            print("SYNAPSE_FINAL_PACED overlap case=\(row.id) chars=\(raw.count) WPM=\(Double(raw.count)*12/seconds) selected_exact=\(selected==row.raw) actual_exact=\(doc.text==row.raw)")
        }
        print("SYNAPSE_FINAL_PACED overlap aggregate reversed-lift-pairs=\(pairs) chars=\(chars) exact_passages=\(correct) WPM=\(Double(chars)*12/max(0.001,elapsed))")
    }
}
