import XCTest
import UIKit
@testable import GlassBoard

private struct Hard12SpeedDataset:Decodable {
    struct Schedule:Decodable {let seed:Int;let intervals_ms:[Double];let hold_ms:Double}
    struct Row:Decodable {let id:String;let raw:String;let expected:String;let required:Bool;let offsets:[[Double]]}
    let schedule:Schedule
    let literals:[Row]
    let corrections:[Row]
}
@MainActor
private final class Hard12SpeedProxy:NSObject,UITextDocumentProxy {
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
final class Hard12PacedProbe:XCTestCase {
    // Independent dataset at immutable c3d60afa1; injected callbacks, not
    // hardware touch sensing/actual haptic or screen-render timestamps.
    private let datasetJSON = #"""
{"schedule":{"seed":260096,"intervals_ms":[60,70,110,180,247],"mean_ms":133.4,"ideal_wpm":89.955,"hold_ms":22,"rotate_by_case_index":true,"offset_scale":"visible key width/height","mode_and_shift_offsets":[0,0]},"literals":[{"id":"L1","raw":"the counterparty needs the acknowledgement for the new polycarbonate escutcheon and the dielectric measurement because the engineering team will record the results before the warranty inspection begins","expected":"the counterparty needs the acknowledgement for the new polycarbonate escutcheon and the dielectric measurement because the engineering team will record the results before the warranty inspection begins","required":true,"offsets":[[0.001,-0.401],[-0.108,-0.082],[-0.013,0.211],[-0.143,0.239],[0.075,-0.206],[0.081,0.03],[0.235,-0.418],[0.1,-0.141],[-0.142,0.228],[-0.17,-0.08],[0.095,-0.177],[0.107,-0.244],[0.414,0.14],[0.049,-0.206],[-0.218,0.078],[-0.013,0.029],[-0.031,-0.108],[0.056,-0.128],[0.202,0.402],[-0.148,-0.102],[-0.067,0.067],[-0.051,-0.149],[-0.051,-0.131],[0.165,-0.044],[-0.139,-0.402],[0.014,0.145],[0.258,0.081],[0.236,-0.136],[0.104,0.093],[0.241,-0.014],[-0.407,-0.062],[-0.006,-0.131],[-0.166,-0.053],[0.201,0.055],[0.058,-0.027],[0.249,-0.171],[-0.413,-0.086],[0.174,-0.283],[-0.188,0.144],[0.183,0.167],[0.05,0.108],[-0.116,-0.12],[-0.084,0.392],[-0.232,-0.042],[-0.217,0.228],[0.171,-0.164],[0.04,-0.02],[0.001,-0.081],[0.436,-0.246],[0.087,0.206],[0.063,0.039],[0.038,-0.011],[0.039,-0.013],[-0.103,-0.201],[-0.435,-0.181],[-0.027,-0.138],[-0.113,-0.262],[0.038,0.076],[0.162,0.238],[-0.174,0.036],[-0.152,-0.395],[-0.12,0.254],[0.002,-0.007],[0.078,0.077],[-0.047,0.06],[-0.039,0.181],[-0.116,0.386],[-0.01,0.097],[0.109,-0.189],[0.016,0.173],[0.115,-0.185],[-0.125,-0.064],[0.416,0.063],[-0.095,0.032],[-0.258,0.186],[-0.108,-0.122],[-0.005,0.009],[-0.141,-0.176],[0.047,-0.42],[0.127,0.166],[0.127,0.103],[0.009,-0.083],[-0.137,0.168],[-0.036,0.183],[-0.11,0.438],[0.098,0.086],[-0.14,-0.002],[0,0.006],[0.227,-0.123],[0.107,0.092],[-0.076,0.384],[0.138,0.122],[-0.04,-0.158],[0.227,-0.274],[-0.106,-0.103],[-0.25,0.072],[-0.028,-0.416],[0.258,0.185],[0.037,-0.008],[-0.16,-0.131],[-0.138,0.019],[0.131,-0.028],[-0.049,-0.436],[-0.084,0.037],[-0.085,0.064],[0.043,-0.014],[0.051,0.053],[-0.182,-0.021],[0.206,-0.399],[-0.144,0.208],[-0.085,-0.129],[0.208,0.155],[0.18,-0.091],[-0.084,0.063],[0.163,-0.425],[-0.006,-0.256],[-0.032,-0.094],[0.05,-0.02],[-0.101,0.165],[-0.178,0.187],[-0.383,0.02],[0.037,-0.007],[-0.033,0.064],[-0.148,-0.26],[0,0.174],[-0.037,0.141],[0.422,-0.042],[-0.044,0.09],[0.052,0.197],[0.113,0.056],[-0.16,0.063],[0.136,-0.028],[0.383,0.038],[0.077,0.151],[-0.171,-0.021],[0.223,-0.027],[0.08,0.026],[-0.056,-0.126],[-0.384,0.08],[-0.019,0.009],[-0.147,0.055],[-0.252,-0.1],[0.042,-0.109],[0.163,-0.207],[0.423,0.101],[-0.171,0.188],[0.001,-0.027],[0.127,-0.172],[-0.057,0.1],[0.004,-0.146],[-0.002,-0.426],[0.185,-0.065],[-0.141,0.197],[-0.056,0.251],[-0.227,0.198],[-0.106,-0.235],[-0.41,0.022],[-0.12,0.035],[-0.104,0.114],[-0.007,-0.116],[-0.1,-0.114],[-0.016,0.068],[0.066,-0.42],[-0.034,-0.051],[-0.002,0.017],[-0.085,0.219],[-0.151,-0.172],[0.125,-0.024],[0.053,0.395],[-0.005,0.218],[0.211,0.152],[-0.006,-0.128],[-0.212,0.097],[-0.049,-0.119],[-0.022,-0.438],[0.028,0.002],[-0.009,0.082],[-0.06,-0.113],[-0.207,0.267],[-0.026,0.071],[-0.032,-0.396],[-0.022,0.056],[0.011,-0.22],[-0.167,0.054],[0.083,0.014],[-0.22,0.041],[-0.391,-0.02],[-0.212,0.041],[0.183,-0.042],[0.096,-0.021],[0.036,-0.255],[-0.255,0.107],[0.034,0.436],[0.017,0.064],[0.008,-0.144],[-0.225,0.038],[0.066,-0.029],[-0.022,0.091],[0.247,-0.381],[0.005,0.157],[0.073,0.227]]},{"id":"L2","raw":"ravostin: check USB4, QA_120, SKU_001 and ₹7,600 with 9% reserve; preserve qa120@example.org and /docs/rev2b. bhai theek hai, please jaldi send the updated quote for 2BHK.","expected":"ravostin: check USB4, QA_120, SKU_001 and ₹7,600 with 9% reserve; preserve qa120@example.org and /docs/rev2b. bhai theek hai, please jaldi send the updated quote for 2BHK.","required":true,"offsets":[[0.088,-0.391],[0.106,0.038],[0.114,0.249],[-0.15,0.009],[-0.209,-0.02],[-0.055,0.006],[-0.395,-0.038],[-0.033,-0.015],[-0.212,0.045],[0.196,0.048],[0.297,-0.08],[0.083,-0.006],[-0.4,0.051],[0.039,0.159],[0.169,0.016],[0.019,0.009],[-0.008,0.061],[-0.091,-0.167],[0.43,-0.021],[0.06,-0.117],[-0.067,0.113],[-0.184,0.127],[-0.136,-0.101],[-0.081,0.022],[-0.417,-0.071],[-0.065,0.09],[-0.106,-0.133],[-0.085,0.06],[-0.11,0.127],[0.102,-0.055],[-0.206,0.435],[0.237,0.084],[-0.1,-0.005],[0.142,0.081],[0.215,-0.146],[0.011,0.289],[-0.181,0.389],[0.124,-0.069],[0.056,-0.109],[0.208,-0.019],[0.256,-0.156],[-0.033,-0.136],[0.384,-0.203],[0.186,-0.075],[0.173,-0.053],[-0.013,-0.011],[-0.095,-0.04],[0.021,-0.044],[-0.016,-0.411],[0.107,0.028],[0.04,0.001],[-0.239,-0.061],[-0.033,0.14],[-0.285,-0.037],[-0.415,0.077],[0.104,-0.091],[-0.086,-0.027],[-0.034,-0.218],[-0.098,0.01],[-0.068,-0.141],[-0.068,0.434],[-0.093,0.123],[-0.075,0.067],[0.034,0.149],[0.043,-0.192],[-0.203,0.13],[0.221,-0.404],[0.214,-0.113],[0.072,-0.152],[0.029,-0.068],[-0.022,0.156],[-0.142,0.03],[0.426,-0.261],[-0.154,-0.105],[-0.035,0.188],[-0.074,-0.059],[-0.254,0.012],[0.032,-0.016],[-0.386,-0.044],[-0.031,0.251],[-0.128,-0.098],[-0.107,-0.004],[-0.16,-0.175],[-0.001,0.1],[-0.385,-0.013],[0.185,-0.273],[0.063,0.165],[-0.093,-0.027],[-0.176,-0.079],[-0.064,0.174],[-0.037,0.383],[-0.056,0.135],[0.186,0.036],[0.09,-0.087],[-0.191,-0.055],[0.22,0.17],[-0.114,0.406],[-0.272,0.248],[-0.017,-0.158],[-0.233,0.105],[-0.046,-0.04],[-0.143,-0.002],[-0.421,-0.06],[0.201,-0.127],[-0.086,-0.006],[0.182,-0.001],[-0.187,-0.08],[0.069,0.06],[-0.415,-0.162],[-0.083,0.186],[0.022,-0.234],[0.063,-0.201],[0.158,-0.137],[-0.133,-0.094],[-0.207,-0.394],[0.088,-0.201],[-0.008,-0.008],[-0.064,0.066],[-0.052,-0.164],[-0.001,-0.224],[0.055,-0.406],[0.179,0.131],[-0.295,0.086],[-0.171,-0.157],[-0.054,0.034],[0.014,0.189],[-0.409,-0.154],[-0.213,0.014],[0.085,0.022],[0.02,-0.219],[-0.203,-0.145],[0.229,-0.011],[-0.383,0.214],[-0.002,-0.076],[0.013,0.027],[-0.058,0.122],[-0.108,0.141],[-0.058,0.023],[0.405,0.006],[0.027,-0.094],[0.109,-0.047],[0.214,0.001],[0.091,-0.11],[-0.065,-0.032],[-0.066,-0.429],[0.02,-0.038],[0.046,-0.121],[0.105,-0.004],[-0.1,-0.064],[0.17,-0.204],[0.01,0.401],[0.073,-0.005],[-0.266,0.059],[-0.006,0.175],[0.141,0.171],[0.089,-0.125],[-0.398,-0.238],[-0.139,0.12],[-0.061,-0.012],[-0.096,-0.163],[0.04,-0.253],[0.143,-0.014],[0.404,-0.2],[0.208,0.073],[-0.145,-0.225],[-0.216,0.037],[0.057,0.065],[-0.123,-0.051],[0.405,0.128],[-0.048,-0.097],[0.06,-0.041]]}],"corrections":[{"id":"C1","raw":"please finish the evalution and the electrical resistence test before the new feauture is approved because the software develpment team needs the final descripton and confirmation before the release ","expected":"please finish the evaluation and the electrical resistance test before the new feature is approved because the software development team needs the final description and confirmation before the release ","required":true,"offsets":[[0.396,-0.02],[-0.1,0.016],[-0.138,-0.009],[0.127,0.101],[0.057,-0.102],[-0.049,-0.138],[0.002,-0.411],[0.049,-0.119],[-0.094,0.176],[0.047,0.088],[0.137,-0.088],[0.171,0.119],[0.198,-0.41],[-0.016,-0.02],[0.229,-0.113],[0.039,0.053],[0.09,0.131],[0.087,0.097],[-0.415,0.152],[-0.001,0.193],[-0.196,0.096],[-0.101,0.136],[-0.2,0.013],[-0.195,-0.255],[-0.103,-0.384],[-0.026,-0.17],[-0.189,0.205],[0.061,0.008],[-0.12,0.004],[-0.001,-0.034],[0.232,0.393],[0.14,0.172],[-0.273,-0.019],[-0.189,-0.065],[0.097,0.156],[0.141,-0.029],[-0.406,-0.09],[0.012,0.022],[0.104,-0.111],[-0.196,0.065],[0.076,-0.103],[0.119,0.067],[-0.392,0.062],[-0.184,-0.019],[0.094,-0.006],[0.062,-0.046],[0.113,-0.046],[0.149,0.112],[-0.029,-0.411],[-0.143,-0.002],[0.231,0.026],[-0.085,-0.001],[0.163,-0.265],[-0.135,-0.128],[-0.402,-0.055],[0.16,0.15],[-0.011,-0.214],[0.066,-0.211],[-0.171,-0.062],[0.031,0.079],[0.096,-0.437],[-0.065,0.225],[0.083,0.233],[0.147,-0.102],[0.126,0.074],[-0.134,0.164],[-0.049,-0.385],[-0.129,0.007],[-0.067,-0.012],[0.141,0.01],[-0.047,-0.251],[0.233,0.206],[-0.007,0.405],[0.172,0.034],[-0.024,0.185],[-0.005,-0.15],[0.026,-0.096],[0.21,-0.027],[-0.101,0.429],[0.03,-0.018],[-0.198,-0.133],[-0.101,0.004],[0.068,-0.143],[-0.135,0.103],[0.386,0.038],[-0.278,-0.056],[0.121,0.05],[0.181,0.075],[0.208,-0.099],[0.213,0.179],[0.182,0.392],[0.261,0.043],[-0.126,-0.009],[-0.115,-0.013],[-0.051,-0.046],[-0.009,0.001],[0.003,-0.405],[-0.107,-0.071],[0.141,0.146],[0.136,0.019],[0.051,-0.088],[-0.171,-0.065],[-0.049,-0.427],[0.139,-0.003],[0.119,0.043],[-0.018,-0.054],[0.024,0.18],[0.057,0.028],[-0.39,0.123],[0.019,-0.198],[-0.267,-0.023],[-0.086,0.192],[0.077,0.211],[-0.151,-0.017],[-0.394,0.08],[0.122,-0.238],[-0.015,-0.264],[-0.061,0.182],[0.056,-0.237],[0.038,0.06],[0.224,-0.4],[0.137,0.087],[0.165,0.039],[0.176,0.002],[-0.175,-0.004],[-0.099,0.158],[0.119,0.394],[-0.253,-0.018],[-0.022,0.138],[-0.233,0.103],[-0.063,0.093],[-0.173,0.022],[0.069,0.435],[0.085,0.022],[-0.183,-0.08],[-0.079,0.046],[-0.076,0.041],[-0.125,0.043],[-0.066,0.391],[0.058,-0.046],[0.117,0.084],[-0.02,-0.015],[-0.09,0.089],[0.048,0.003],[-0.416,-0.238],[-0.105,0.079],[-0.095,0.058],[0.161,0.137],[-0.083,-0.127],[-0.153,-0.081],[-0.415,-0.095],[-0.11,-0.054],[0.007,0.079],[-0.007,0.014],[-0.011,0.231],[-0.054,0.077],[0.43,0.079],[-0.021,-0.119],[0.014,-0.057],[0.002,-0.227],[0.009,-0.057],[0.016,0.024],[-0.242,-0.422],[0.029,0.122],[0.251,-0.175],[0.167,-0.172],[-0.102,0.244],[-0.094,-0.24],[-0.231,-0.397],[0.184,-0.135],[-0.012,-0.09],[-0.059,0.013],[0.028,-0.032],[0.064,0.056],[0.437,0.13],[0.026,0.042],[-0.187,-0.145],[0.028,-0.077],[-0.071,0.035],[-0.074,-0.177],[0.02,0.402],[-0.007,-0.259],[0.057,-0.083],[-0.276,-0.16],[-0.096,0.136],[0.153,-0.062],[0.43,-0.158],[0.137,-0.068],[0.086,0.125],[-0.148,0.005],[0.044,-0.229],[-0.022,-0.012],[0.424,-0.038],[-0.062,-0.212],[-0.183,-0.114],[-0.203,-0.022],[-0.13,0.191],[-0.026,-0.12],[0.021,0.417]]},{"id":"C2","raw":"haan achha kal dekhna the invoice ammount for ₹7,600; please check QA_120 and SKU_001 before the order confrimation goes to qa120@example.org and the monthly invetory sheet is ready ","expected":"haan achha kal dekhna the invoice amount for ₹7,600; please check QA_120 and SKU_001 before the order confirmation goes to qa120@example.org and the monthly inventory sheet is ready ","required":true,"offsets":[[0.429,0.181],[-0.126,-0.202],[0.135,0.113],[0.155,0.013],[-0.022,-0.192],[0.106,0.097],[0.387,0.098],[0.042,-0.01],[-0.123,-0.024],[0.158,-0.16],[0.049,0.253],[0.085,0.141],[-0.101,-0.431],[-0.062,0.102],[-0.075,0.084],[0.102,-0.006],[-0.17,0.159],[0.182,-0.112],[0.403,-0.02],[-0.067,-0.078],[0.166,0.148],[-0.107,0.071],[-0.025,0.139],[-0.032,-0.005],[-0.192,0.428],[-0.13,0.038],[0.127,0.102],[-0.146,-0.232],[0.013,0.073],[0.009,0.087],[-0.214,0.418],[0.169,-0.047],[0.02,-0.026],[-0.025,-0.16],[0.037,-0.006],[-0.163,0.206],[-0.162,-0.38],[-0.08,0.07],[0.241,-0.199],[-0.173,-0.173],[-0.041,-0.139],[-0.103,-0.045],[-0.392,-0.03],[-0.115,0.197],[-0.148,0.021],[0.16,-0.149],[-0.064,0.189],[-0.014,-0.126],[0.184,0.412],[-0.114,-0.02],[0.223,-0.208],[-0.045,-0.2],[-0.129,0.111],[0.015,-0.091],[0.394,-0.2],[0.179,-0.15],[-0.054,0.032],[0.244,-0.037],[0.186,0.094],[-0.187,0.113],[-0.234,0.389],[0.174,0.059],[-0.065,-0.057],[0.063,-0.048],[-0.109,0.209],[-0.001,-0.029],[-0.122,0.408],[-0.14,0.052],[0.123,0.054],[-0.113,-0.096],[-0.273,-0.045],[0.176,-0.016],[-0.192,0.419],[0.033,0.091],[-0.221,-0.209],[0.241,0.226],[0.008,0.088],[0.158,0.242],[0.436,0.014],[0.15,0.099],[-0.185,0.091],[-0.046,-0.018],[-0.033,0.026],[-0.045,-0.038],[-0.404,0.087],[0.139,-0.003],[-0.107,0.209],[0.167,-0.206],[0.082,0.167],[-0.11,0.124],[-0.427,0.168],[-0.089,-0.062],[0.029,-0.097],[0.18,0.151],[0.143,0.136],[0.001,0.18],[0.434,0.049],[0.034,-0.073],[-0.066,-0.043],[0.046,0.12],[0.157,0.159],[0.147,0.076],[-0.035,0.429],[0.154,-0.056],[-0.15,-0.189],[-0.177,0.117],[0.124,0.067],[0.135,0.01],[-0.001,-0.388],[0.165,-0.034],[-0.079,0.005],[0.049,0.092],[0.036,0.156],[-0.033,0.041],[-0.07,0.416],[-0.155,0.058],[0.035,-0.15],[0.097,-0.029],[0.003,-0.067],[0.04,-0.083],[-0.411,-0.039],[0.256,0],[0.045,-0.071],[-0.189,-0.098],[-0.022,-0.021],[-0.165,-0.181],[0.439,-0.173],[-0.022,-0.012],[0.034,-0.057],[0.035,0.274],[-0.039,0.004],[-0.159,-0.037],[-0.433,0.024],[-0.094,0.128],[-0.137,0.122],[0.163,0.16],[0.066,-0.04],[0.104,0.163],[-0.085,0.434],[0.125,-0.125],[0.018,-0.023],[-0.08,0.181],[-0.185,0.061],[0.144,-0.255],[0.003,0.38],[0.078,0],[-0.007,-0.018],[-0.199,0.077],[0.007,0.012],[-0.029,0.135],[0.013,-0.425],[0.02,0.271],[0.037,0.017],[0.106,-0.161],[0.003,0.055],[0.05,-0.076],[0.412,-0.158],[-0.078,0.092],[-0.05,-0.203],[-0.106,-0.179],[-0.135,-0.051],[0.104,0.139],[0.005,0.412],[0.044,0.078],[-0.055,-0.056],[0.072,0.04],[-0.067,0.128],[0.067,-0.018],[-0.382,0.114],[-0.085,0.109],[0.144,0.089],[-0.083,0.037],[0.095,0.129],[-0.012,0.229],[-0.42,-0.148],[-0.155,0.043],[-0.097,0.169],[0.064,-0.017],[0.083,0.139],[-0.125,-0.145],[-0.138,0.391],[0.177,-0.13]]}]}
"""#
    private func dataset()throws->Hard12SpeedDataset {try JSONDecoder().decode(Hard12SpeedDataset.self,from:Data(datasetJSON.utf8))}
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
        print("SYNAPSE_HARD12_PACED seed=\(data.schedule.seed) intervals=\(data.schedule.intervals_ms) holdMS=\(data.schedule.hold_ms)")
        var sumChars=0,sumSeconds=0.0,sumEvents=0,exactLiterals=0,literalCount=0,exactCorrections=0,correctionCount=0,protectedWrong=0,geometryMistakes=0
        for (index,row) in all.enumerated() {
            let correcting=index>=data.literals.count
            let raw=Array(row.raw)
            XCTAssertEqual(row.offsets.count,raw.count)
            let missing=raw.filter{ c in
                !(c.isASCII && c.isLetter) && !pages.contains(where:{spec.keys(for:$0).contains{$0.label==String(c)}})
            }
            if !missing.isEmpty {
                print("SYNAPSE_HARD12_PACED case=\(row.id) UNSUPPORTED missing=\(missing)");continue
            }
            let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
            defer{defaults.removePersistentDomain(forName:suite)}
            let profile=LocalProfile(defaults)
            profile.value.correct=correcting;profile.value.learn=false
            profile.value.options.capitalize=false;profile.value.options.period=false
            profile.value.options.adapt=false
            let board=KeyboardViewController(),doc=Hard12SpeedProxy()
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
            print("SYNAPSE_HARD12_PACED case=\(row.id) raw_chars=\(raw.count) delivered_chars=\(nPrintable) modifier_events=\(nEvents-nPrintable) elapsed=\(elapsed) WPM=\(actualWPM) eventWPM=\(eventWPM) actualMeanDownIntervalMS=\(average) callback_p95_ms=\(p95) geometry_misses=\(mistakes) selected_distance=\(distance(selected,row.raw)) final_target_distance=\(distance(result,row.expected)) exact=\(good) required=\(row.required)")
            print("SYNAPSE_HARD12_PACED_TEXT \(row.id) raw=\(row.raw) selected=\(selected) intended=\(row.expected) actual=\(result)")
        }
        print("SYNAPSE_HARD12_PACED aggregate chars=\(sumChars) events=\(sumEvents) elapsed=\(sumSeconds) actualWPM=\(Double(sumChars)*12/sumSeconds) literals=\(exactLiterals)/\(literalCount) corrections=\(exactCorrections)/\(correctionCount) protected_wrong=\(protectedWrong) geometry_misses=\(geometryMistakes)")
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
            let board=KeyboardViewController(),doc=Hard12SpeedProxy()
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
            print("SYNAPSE_HARD12_PACED overlap case=\(row.id) chars=\(raw.count) WPM=\(Double(raw.count)*12/seconds) selected_exact=\(selected==row.raw) actual_exact=\(doc.text==row.raw)")
        }
        print("SYNAPSE_HARD12_PACED overlap aggregate reversed-lift-pairs=\(pairs) chars=\(chars) exact_passages=\(correct) WPM=\(Double(chars)*12/max(0.001,elapsed))")
    }
}
