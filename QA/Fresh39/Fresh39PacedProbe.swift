import XCTest
import UIKit
@testable import GlassBoard

private struct Fresh39SpeedDataset:Decodable {
    struct Schedule:Decodable {let seed:Int;let intervals_ms:[Double];let hold_ms:Double}
    struct Row:Decodable {let id:String;let raw:String;let expected:String;let required:Bool;let offsets:[[Double]]}
    let schedule:Schedule
    let literals:[Row]
    let corrections:[Row]
}
@MainActor
private final class Fresh39SpeedProxy:NSObject,UITextDocumentProxy {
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
final class Fresh39PacedProbe:XCTestCase {
    // Independent frozen holdout 16; injected callbacks, not
    // hardware touch sensing/actual haptic or screen-render timestamps.
    private let datasetJSON = #"""
{"schedule":{"seed":391227,"intervals_ms":[52,74,105,182,264],"hold_ms":22},"literals":[{"id":"L1","raw":"bro the electrical contractor is in Kokapet today, check the actual 16A socket and the USB-C charger before arranging the delivery. ghar pe electrician aa raha hai, please keep the quotation ready. ","expected":"bro the electrical contractor is in Kokapet today, check the actual 16A socket and the USB-C charger before arranging the delivery. ghar pe electrician aa raha hai, please keep the quotation ready. ","required":true,"offsets":[[0.348,-0.239],[-0.069,-0.003],[-0.233,0.132],[0.194,-0.237],[-0.199,0.199],[0.347,-0.092],[-0.046,-0.052],[0.198,-0.15],[-0.255,-0.249],[-0.045,0.057],[-0.368,0.238],[0.093,-0.022],[0.055,-0.027],[0.044,-0.237],[0.094,-0.125],[0.21,0.423],[-0.256,-0.068],[-0.054,-0.194],[-0.123,-0.258],[0.247,0.046],[0.329,-0.116],[0.013,-0.077],[0.156,-0.198],[-0.27,0.096],[0.259,0.025],[0.253,0.346],[-0.211,0.004],[0.206,-0.179],[0.124,0.193],[-0.144,-0.111],[0.153,-0.424],[-0.227,0.047],[0.252,-0.21],[-0.24,-0.088],[-0.076,0.215],[0.372,0.095],[0.263,-0.073],[-0.181,0.128],[0.262,-0.096],[0.014,-0.267],[-0.404,-0.154],[0.11,0.125],[0.195,0.187],[-0.042,0.07],[0.059,-0.154],[0.076,-0.372],[0.141,-0.017],[0.019,-0.039],[0.21,0.065],[0.239,0.053],[-0.424,-0.024],[-0.043,0.128],[-0.215,0.164],[0.188,0.171],[-0.246,0.02],[0.377,-0.141],[-0.042,0.008],[0.266,0.174],[0.175,0.143],[0.18,0.077],[-0.181,-0.416],[0.181,0.218],[-0.126,-0.076],[0.071,-0.026],[-0.026,0.098],[0.362,-0.05],[0.117,-0.269],[0.15,-0.23],[0.159,-0.025],[-0.087,-0.105],[0.378,-0.123],[0.109,-0.056],[-0.007,-0.051],[-0.004,-0.173],[0.13,0.107],[0.403,0.164],[-0.228,-0.082],[-0.108,0.162],[0.165,0.221],[-0.166,-0.137],[-0.036,-0.399],[0.133,-0.025],[-0.126,0.198],[0.054,-0.119],[0.188,-0.123],[-0.43,0.147],[0.038,-0.142],[-0.155,0.151],[-0.217,-0.011],[-0.243,0.097],[-0.335,0.252],[-0.157,-0.132],[0.263,-0.081],[0.191,-0.083],[-0.096,-0.196],[0.181,0.419],[0.054,-0.18],[0.125,-0.22],[0.24,0.033],[-0.087,0.101],[-0.203,-0.321],[-0.263,-0.044],[0.167,-0.011],[0.159,-0.041],[0.269,0.206],[-0.138,0.397],[-0.064,-0.122],[0.189,-0.138],[-0.049,0.068],[0.242,-0.054],[-0.37,-0.137],[-0.059,-0.246],[-0.075,0.081],[-0.108,0.021],[-0.114,-0.126],[0.225,-0.39],[0.187,0.163],[0.222,0.124],[-0.144,0.264],[0.212,-0.254],[0.033,-0.335],[-0.193,-0.173],[-0.198,-0.171],[0.157,-0.188],[0.133,0.006],[-0.411,0.167],[0.023,0.039],[-0.142,-0.131],[-0.01,0.044],[0.087,-0.221],[-0.018,0.366],[0.207,0.088],[0.202,-0.216],[0.11,0.11],[0.03,-0.238],[0.374,0.21],[-0.248,0.219],[0.216,-0.27],[0.1,-0.019],[0.062,0.007],[-0.193,0.379],[-0.211,-0.138],[-0.156,-0.223],[0.132,0.239],[-0.244,-0.245],[0.419,-0.071],[-0.219,-0.249],[-0.168,0.043],[-0.023,-0.248],[-0.169,0.05],[0.004,-0.323],[-0.077,0.216],[-0.029,-0.137],[-0.206,-0.027],[0.168,0.013],[-0.37,-0.156],[0.226,-0.148],[0.09,-0.068],[0.103,0.154],[-0.263,0.171],[-0.051,-0.361],[0.011,0.123],[-0.187,-0.076],[0.06,0.246],[-0.16,0.054],[-0.425,-0.113],[0.227,-0.095],[0.231,0.139],[-0.023,0.24],[-0.127,0.082],[0.405,0.021],[0.009,0.02],[0.114,-0.156],[0.096,0.037],[-0.077,0.103],[0.366,-0.206],[-0.06,-0.23],[-0.241,-0.095],[0.02,-0.207],[-0.096,-0.063],[-0.38,0.22],[-0.022,-0.223],[0.112,0.035],[-0.169,0.244],[0.149,0.212],[-0.426,0.027],[-0.268,0.192],[-0.118,-0.266],[0.042,-0.032],[-0.261,-0.098],[-0.425,0.005],[0.1,-0.086],[0.185,0.068],[0.219,-0.142],[-0.188,0.241],[-0.002,0.389],[-0.025,0.068],[-0.029,0.19]]},{"id":"L2","raw":"The Hyderabad warehouse has 24 modular switches, 4 MCBs, ₹8,450 and 12% spare capacity. Please confirm firmware v2.0.38, QA_39 and GPU-02; docker, kubectl, nginx and SwiftUI are not typos. ","expected":"The Hyderabad warehouse has 24 modular switches, 4 MCBs, ₹8,450 and 12% spare capacity. Please confirm firmware v2.0.38, QA_39 and GPU-02; docker, kubectl, nginx and SwiftUI are not typos. ","required":true,"offsets":[[0.132,0.326],[-0.266,0.153],[-0.091,0.08],[-0.129,-0.208],[0.01,-0.084],[0.174,0.38],[-0.247,0.006],[-0.244,-0.018],[0.132,0.019],[-0.185,-0.022],[-0.003,0.325],[0.159,0.152],[-0.001,-0.1],[0.26,-0.082],[0.022,0.061],[0.143,-0.43],[0.172,-0.011],[-0.123,-0.228],[0.067,-0.22],[-0.016,-0.257],[0.121,0.386],[-0.206,0.056],[0.018,0.074],[-0.201,-0.233],[0.223,-0.067],[0.021,0.418],[0.225,-0.128],[-0.243,0.113],[0.043,0.06],[0.081,-0.171],[0.389,-0.147],[-0.126,-0.172],[-0.119,0.143],[-0.124,0.039],[0.149,-0.039],[0.394,-0.09],[-0.054,-0.138],[0.076,0.097],[0.001,-0.081],[-0.173,0.123],[0.238,-0.425],[0.081,-0.011],[0.075,-0.108],[0.086,-0.139],[0.243,-0.255],[0.398,-0.026],[0.059,0.108],[0.246,0.192],[0.182,0.045],[0.213,0.137],[0.413,-0.253],[-0.016,-0.19],[0.046,-0.053],[0.173,-0.071],[0.091,-0.116],[0.352,-0.024],[0.226,0.177],[0.072,-0.136],[-0.162,0.088],[-0.242,0.095],[-0.06,-0.342],[0.01,-0.041],[0.106,0.19],[0.207,0.239],[-0.176,0.072],[0.412,0.128],[0.083,-0.251],[0.104,-0.185],[-0.128,0.119],[0.103,0.016],[-0.244,-0.343],[-0.006,-0.018],[-0.22,-0.137],[-0.098,0.258],[-0.002,-0.032],[0.39,-0.01],[-0.043,0.072],[0.008,-0.164],[0.161,-0.167],[-0.181,0.227],[0.354,-0.264],[-0.062,0.232],[0.012,0.13],[-0.161,-0.083],[0.047,-0.187],[0.351,-0.159],[-0.15,0.108],[-0.159,-0.192],[-0.119,0.07],[0.173,-0.063],[-0.333,-0.11],[-0.157,0.246],[0.188,0.098],[0.115,0.199],[-0.0,-0.141],[-0.32,-0.133],[-0.132,0.023],[0.026,-0.056],[-0.262,-0.195],[0.158,-0.057],[0.359,-0.002],[0.235,0.033],[0.001,0.254],[-0.079,0.175],[0.06,-0.01],[0.233,-0.329],[-0.133,-0.229],[-0.036,0.085],[0.232,-0.008],[-0.268,-0.072],[0.403,0.051],[0.239,0.124],[0.045,0.24],[0.095,-0.17],[-0.187,0.248],[-0.209,0.338],[0.0,-0.043],[-0.029,0.038],[-0.098,0.039],[0.122,-0.035],[-0.18,0.406],[-0.099,0.244],[-0.022,0.047],[-0.014,-0.262],[0.076,0.137],[-0.419,-0.245],[-0.135,-0.182],[0.125,-0.174],[-0.174,0.079],[0.256,0.096],[-0.385,-0.09],[-0.01,0.032],[0.244,-0.181],[0.098,-0.183],[-0.186,0.083],[0.332,0.19],[-0.155,-0.12],[-0.097,-0.11],[-0.048,-0.125],[-0.05,0.016],[0.354,0.238],[0.23,-0.255],[-0.118,-0.107],[0.028,0.089],[0.168,0.017],[0.172,-0.365],[0.052,-0.204],[0.178,-0.15],[0.233,-0.015],[0.18,-0.214],[0.37,0.069],[0.046,-0.201],[0.075,-0.142],[-0.195,0.142],[-0.177,0.234],[-0.059,0.337],[-0.234,0.165],[-0.042,0.122],[0.03,0.247],[0.071,-0.145],[-0.097,-0.36],[-0.181,-0.243],[0.111,-0.063],[0.256,0.036],[0.18,0.112],[-0.339,0.062],[-0.246,-0.148],[-0.046,0.083],[-0.035,0.143],[-0.247,0.005],[0.346,-0.264],[-0.221,0.227],[0.108,0.166],[0.188,0.142],[0.0,-0.005],[0.41,-0.085],[0.098,-0.26],[-0.198,-0.042],[-0.164,-0.004],[-0.071,-0.009],[-0.379,0.105],[0.106,-0.183],[0.193,-0.265],[0.18,-0.186],[-0.236,0.047],[0.421,0.027],[0.157,-0.18],[0.043,0.097],[-0.047,0.228]]}],"corrections":[{"id":"C1","raw":"please cnofirm the ammount and the delivrey adress before the elecrtician starts the instalation, the custmer needs the invocie and the replaceemnt adapter for the confernece room tomorow. ","expected":"please confirm the amount and the delivery address before the electrician starts the installation, the customer needs the invoice and the replacement adapter for the conference room tomorrow. ","required":true,"offsets":[[-0.06,-0.38],[0.153,0.027],[-0.019,0.109],[0.174,-0.094],[0.263,0.247],[-0.268,-0.421],[0.231,-0.002],[-0.056,0.245],[0.022,0.086],[-0.254,-0.201],[-0.125,-0.355],[0.028,0.12],[0.226,0.052],[-0.12,-0.109],[0.188,-0.27],[-0.407,-0.203],[-0.055,-0.086],[-0.038,-0.01],[-0.216,0.214],[0.16,0.173],[-0.064,-0.365],[0.245,-0.003],[-0.138,0.186],[-0.06,0.216],[0.004,0.078],[-0.012,-0.391],[0.164,-0.124],[-0.013,-0.012],[-0.256,-0.169],[-0.167,-0.23],[-0.003,0.38],[-0.031,0.269],[0.076,0.013],[0.214,0.143],[0.256,0.185],[0.23,-0.345],[0.207,-0.253],[-0.164,-0.209],[0.144,-0.002],[-0.074,-0.223],[-0.034,0.394],[-0.051,0.141],[-0.033,0.255],[0.145,0.145],[-0.26,0.185],[-0.387,0.002],[-0.227,-0.219],[0.078,-0.075],[0.147,0.114],[0.086,-0.144],[-0.338,0.163],[0.16,0.121],[-0.106,-0.226],[0.0,0.033],[-0.146,0.068],[0.386,0.054],[-0.108,-0.107],[0.116,-0.007],[0.141,-0.021],[-0.202,-0.143],[0.19,-0.343],[0.228,0.077],[0.269,-0.113],[0.031,-0.21],[-0.132,0.076],[-0.148,-0.381],[0.09,-0.18],[0.152,-0.11],[0.115,0.008],[-0.183,-0.162],[-0.178,0.406],[-0.216,0.085],[-0.257,0.077],[-0.026,0.266],[0.246,-0.093],[0.334,0.269],[0.224,0.267],[-0.263,-0.187],[0.223,-0.093],[-0.083,0.096],[0.167,0.38],[-0.047,0.119],[0.196,0.124],[-0.251,-0.225],[0.111,-0.264],[-0.366,0.024],[-0.185,-0.14],[-0.256,-0.173],[-0.079,0.244],[0.042,-0.144],[-0.048,0.372],[0.232,0.117],[-0.023,0.15],[-0.215,-0.086],[-0.266,-0.204],[0.393,-0.172],[0.231,-0.254],[-0.18,0.082],[-0.23,-0.079],[0.017,-0.255],[-0.09,0.413],[0.167,0.233],[0.074,0.107],[-0.25,0.166],[0.04,0.177],[-0.227,0.326],[-0.228,-0.232],[0.057,0.018],[-0.035,0.041],[0.234,0.239],[0.136,-0.427],[0.065,-0.103],[0.258,-0.041],[-0.227,-0.16],[-0.011,-0.236],[0.371,0.029],[-0.078,-0.203],[0.225,-0.085],[0.134,-0.049],[-0.14,-0.151],[-0.371,-0.16],[0.239,0.236],[-0.141,-0.013],[0.185,0.084],[-0.237,0.247],[0.125,0.383],[0.006,-0.179],[-0.151,-0.2],[0.11,-0.14],[0.25,-0.22],[-0.372,-0.253],[-0.022,-0.135],[0.09,0.044],[-0.128,0.19],[0.247,-0.196],[0.177,0.415],[-0.179,-0.012],[0.174,0.058],[-0.14,0.121],[0.195,-0.218],[-0.42,-0.198],[0.128,-0.078],[0.071,-0.019],[-0.104,-0.027],[-0.027,-0.007],[-0.194,-0.396],[0.077,-0.028],[0.072,0.132],[-0.127,0.16],[-0.261,0.073],[-0.168,0.342],[0.201,-0.141],[0.032,-0.19],[0.196,-0.096],[-0.11,-0.266],[0.11,-0.39],[0.196,-0.022],[0.006,-0.189],[-0.265,-0.198],[0.204,0.087],[-0.385,0.262],[-0.184,0.061],[0.201,0.122],[-0.054,-0.052],[0.266,-0.089],[-0.408,0.117],[0.155,0.148],[-0.266,0.253],[0.132,-0.234],[0.158,0.229],[-0.124,-0.428],[-0.197,0.204],[0.075,-0.148],[0.001,-0.199],[0.024,-0.107],[-0.232,0.402],[-0.2,-0.049],[0.194,-0.054],[0.268,-0.004],[-0.099,0.144],[0.368,0.215],[0.044,-0.234],[-0.125,0.016],[-0.257,-0.082],[0.209,0.208],[0.391,0.249],[0.051,-0.076],[-0.136,0.168],[-0.187,-0.012]]},{"id":"C2","raw":"bhai kal the contrctor said the qoutation and the invetory are alomst complete, also the swtichboard conection and the warrnty infomation need to be verifed for the new equipmnet at ₹8,450. ","expected":"bhai kal the contractor said the quotation and the inventory are almost complete, also the switchboard connection and the warranty information need to be verified for the new equipment at ₹8,450. ","required":true,"offsets":[[-0.338,0.177],[-0.217,0.039],[-0.062,0.174],[-0.196,-0.062],[0.018,0.198],[0.096,0.394],[-0.239,0.084],[-0.092,-0.245],[-0.139,-0.202],[-0.104,0.188],[-0.113,-0.351],[-0.203,0.209],[-0.036,-0.129],[0.081,0.003],[-0.239,-0.157],[0.122,-0.38],[-0.231,0.023],[-0.145,-0.186],[0.145,-0.241],[0.183,0.268],[0.327,-0.079],[-0.008,-0.216],[0.096,-0.158],[-0.193,0.019],[-0.046,-0.169],[-0.413,0.022],[-0.088,0.13],[0.263,0.198],[0.124,-0.188],[0.137,0.019],[-0.399,-0.116],[0.023,0.052],[-0.193,0.068],[0.139,-0.055],[0.013,0.213],[0.255,-0.367],[-0.211,0.194],[0.074,-0.017],[0.001,0.217],[0.113,-0.257],[-0.385,-0.016],[-0.215,-0.108],[0.244,-0.205],[-0.196,0.213],[0.079,-0.083],[-0.176,0.33],[-0.141,-0.26],[0.222,0.205],[0.114,-0.174],[0.035,0.042],[-0.073,-0.392],[0.048,0.257],[0.046,0.088],[0.157,-0.25],[-0.112,0.077],[-0.399,-0.015],[0.098,0.149],[-0.11,-0.155],[-0.041,0.002],[0.08,0.012],[0.107,0.342],[0.04,0.035],[0.033,0.214],[0.243,0.053],[0.143,-0.086],[0.173,-0.422],[0.203,0.005],[0.156,0.162],[0.075,0.059],[-0.268,-0.073],[-0.373,-0.256],[0.138,-0.002],[0.138,0.131],[0.221,0.048],[0.062,-0.024],[-0.068,0.342],[0.211,0.161],[-0.087,0.057],[0.241,0.104],[-0.036,0.154],[-0.375,0.08],[0.132,0.107],[-0.232,0.052],[0.243,0.036],[-0.186,-0.032],[0.163,0.424],[-0.248,-0.201],[0.153,0.056],[0.107,-0.119],[-0.002,-0.166],[0.33,0.065],[-0.194,-0.177],[-0.158,-0.164],[0.1,0.191],[-0.017,-0.036],[0.363,0.192],[-0.109,-0.027],[-0.03,0.018],[-0.121,-0.058],[0.255,-0.084],[-0.08,-0.333],[0.085,-0.045],[0.036,0.255],[0.115,-0.158],[-0.015,-0.141],[0.238,-0.387],[-0.105,0.008],[-0.243,-0.173],[-0.217,-0.2],[0.088,-0.057],[-0.119,-0.43],[0.033,-0.009],[-0.103,0.173],[-0.213,0.135],[-0.222,-0.245],[-0.055,0.42],[0.098,-0.167],[-0.237,-0.068],[-0.1,0.101],[-0.226,-0.149],[-0.418,0.258],[0.176,-0.141],[0.024,0.27],[-0.018,-0.229],[0.081,0.117],[-0.326,0.195],[-0.126,0.186],[-0.171,0.089],[-0.107,-0.057],[0.129,-0.27],[-0.269,-0.42],[0.008,0.183],[0.149,0.114],[-0.16,0.139],[0.202,-0.032],[0.107,-0.366],[0.1,-0.105],[0.267,-0.003],[-0.182,-0.145],[-0.263,0.131],[0.016,0.327],[-0.174,0.241],[-0.082,0.12],[0.196,-0.237],[-0.083,0.226],[-0.248,0.409],[-0.052,0.206],[0.016,-0.188],[-0.134,-0.223],[-0.214,0.047],[0.246,0.415],[-0.089,0.149],[0.233,0.1],[0.005,-0.038],[0.154,0.232],[0.351,0.118],[0.07,-0.181],[-0.02,0.251],[-0.141,-0.185],[0.243,-0.198],[0.36,-0.059],[-0.15,0.069],[0.037,0.153],[0.056,-0.049],[0.16,-0.065],[-0.392,-0.097],[-0.116,-0.001],[-0.158,-0.177],[-0.004,-0.025],[-0.246,-0.092],[0.132,-0.372],[0.036,0.115],[-0.025,-0.002],[0.076,-0.02],[-0.116,-0.098],[0.359,-0.138],[0.075,-0.13],[-0.189,-0.128],[0.258,-0.115],[0.212,-0.081],[0.247,0.403],[-0.075,-0.01],[0.024,-0.047],[-0.23,-0.211],[0.241,0.11],[-0.404,-0.017],[-0.026,0.017],[-0.257,-0.001],[-0.187,0.011],[-0.23,-0.148]]}]}
"""#
    private func dataset()throws->Fresh39SpeedDataset {try JSONDecoder().decode(Fresh39SpeedDataset.self,from:Data(datasetJSON.utf8))}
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
        print("SYNAPSE_FRESH39_PACED seed=\(data.schedule.seed) intervals=\(data.schedule.intervals_ms) holdMS=\(data.schedule.hold_ms)")
        var sumChars=0,sumSeconds=0.0,sumEvents=0,exactLiterals=0,literalCount=0,exactCorrections=0,correctionCount=0,protectedWrong=0,geometryMistakes=0
        for (index,row) in all.enumerated() {
            let correcting=index>=data.literals.count
            let raw=Array(row.raw)
            XCTAssertEqual(row.offsets.count,raw.count)
            let missing=raw.filter{ c in
                !(c.isASCII && c.isLetter) && !pages.contains(where:{spec.keys(for:$0).contains{$0.label==String(c)}})
            }
            if !missing.isEmpty {
                print("SYNAPSE_FRESH39_PACED case=\(row.id) UNSUPPORTED missing=\(missing)");continue
            }
            let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
            defer{defaults.removePersistentDomain(forName:suite)}
            let profile=LocalProfile(defaults)
            profile.value.correct=correcting;profile.value.learn=false
            profile.value.options.capitalize=false;profile.value.options.period=false
            profile.value.options.adapt=false
            let board=KeyboardViewController(),doc=Fresh39SpeedProxy()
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
            print("SYNAPSE_FRESH39_PACED case=\(row.id) raw_chars=\(raw.count) delivered_chars=\(nPrintable) modifier_events=\(nEvents-nPrintable) elapsed=\(elapsed) WPM=\(actualWPM) eventWPM=\(eventWPM) actualMeanDownIntervalMS=\(average) callback_p95_ms=\(p95) geometry_misses=\(mistakes) selected_distance=\(distance(selected,row.raw)) final_target_distance=\(distance(result,row.expected)) exact=\(good) required=\(row.required)")
            print("SYNAPSE_FRESH39_PACED_TEXT \(row.id) raw=\(row.raw) selected=\(selected) intended=\(row.expected) actual=\(result)")
        }
        print("SYNAPSE_FRESH39_PACED aggregate chars=\(sumChars) events=\(sumEvents) elapsed=\(sumSeconds) actualWPM=\(Double(sumChars)*12/sumSeconds) literals=\(exactLiterals)/\(literalCount) corrections=\(exactCorrections)/\(correctionCount) protected_wrong=\(protectedWrong) geometry_misses=\(geometryMistakes)")
    }

}
