import XCTest
import UIKit
@testable import GlassBoard

private struct Hard11SpeedDataset:Decodable {
    struct Schedule:Decodable {let seed:Int;let intervals_ms:[Double];let hold_ms:Double}
    struct Row:Decodable {let id:String;let raw:String;let expected:String;let required:Bool;let offsets:[[Double]]}
    let schedule:Schedule
    let literals:[Row]
    let corrections:[Row]
}
@MainActor
private final class Hard11SpeedProxy:NSObject,UITextDocumentProxy {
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
final class Hard11PacedProbe:XCTestCase {
    // Independent dataset at immutable c3d60afa1; injected callbacks, not
    // hardware touch sensing/actual haptic or screen-render timestamps.
    private let datasetJSON = #"""
{"schedule":{"seed":260095,"intervals_ms":[60,70,110,180,247],"mean_ms":133.4,"ideal_wpm":89.955,"hold_ms":22,"rotate_by_case_index":true,"offset_scale":"visible key width/height","mode_and_shift_offsets":[0,0]},"literals":[{"id":"L1","raw":"the quaternion and the isomorphism are only part of the simulation because the thermocouple telemetry also needs a reliable configuration and the engineering team should check the multiplexer before the next test","expected":"the quaternion and the isomorphism are only part of the simulation because the thermocouple telemetry also needs a reliable configuration and the engineering team should check the multiplexer before the next test","required":true,"offsets":[[-0.025,-0.425],[0.06,0.061],[0.083,0.147],[-0.027,0.135],[0.188,0.023],[0.023,0.016],[-0.222,0.026],[-0.408,-0.001],[0.135,0.038],[0.089,0.036],[-0.23,0.212],[0.085,0.1],[-0.04,-0.017],[0.226,0.075],[0.052,0.412],[-0.109,0.064],[-0.01,0.171],[0.09,-0.005],[0.131,0.245],[0.189,0.066],[0.092,-0.095],[0.101,-0.388],[-0.018,-0.023],[0.019,0.08],[-0.16,0.041],[0.083,-0.039],[-0.005,-0.01],[-0.074,0.115],[-0.392,-0.099],[0.038,-0.074],[-0.059,0.13],[0.004,-0.074],[-0.099,-0.089],[0.161,0.022],[0.054,-0.09],[0.021,0.429],[0.037,-0.206],[-0.08,0.038],[0.132,0.08],[0.091,-0.022],[0.026,0.123],[-0.129,-0.027],[0.407,0.082],[-0.077,-0.18],[0.049,0.063],[-0.047,0.086],[0.03,-0.096],[0.053,0.002],[-0.12,0.043],[0.029,-0.411],[-0.083,-0.134],[0.065,-0.037],[0.093,0.063],[-0.061,-0.026],[-0.193,0.153],[0.138,-0.011],[0.409,0.024],[-0.02,-0.157],[-0.06,0.235],[0.102,-0.084],[-0.062,0.077],[0.079,0.153],[-0.027,-0.019],[0.416,-0.252],[-0.158,0.118],[-0.136,-0.073],[-0.031,0.042],[0.111,0.14],[-0.115,-0.1],[-0.21,-0.163],[-0.427,0.088],[0.228,-0.05],[0.026,-0.064],[0.035,-0.133],[0.051,-0.217],[0.164,-0.201],[-0.052,-0.141],[-0.156,0.417],[0.016,-0.013],[-0.19,0.077],[-0.229,-0.061],[-0.118,-0.187],[0.148,0.157],[-0.113,-0.072],[-0.386,0.103],[0.047,-0.035],[0.059,0.106],[0.049,-0.016],[-0.128,-0.026],[-0.016,-0.034],[-0.021,-0.125],[-0.386,-0.033],[-0.105,0.181],[-0.03,0.059],[0.129,0.126],[0.015,0.03],[-0.032,-0.155],[-0.135,0.097],[-0.378,-0.149],[0.24,-0.18],[0.061,-0.005],[0.133,-0.181],[0.194,-0.074],[-0.001,-0.077],[0.139,-0.009],[-0.049,0.419],[0.198,0.002],[-0.021,0.02],[0.11,0.066],[-0.015,-0.081],[-0.077,0.113],[0.095,-0.097],[-0.426,0.211],[0.046,-0.018],[0.001,0.228],[-0.132,0.021],[0.046,-0.201],[-0.018,0.021],[-0.037,-0.201],[0.428,-0.227],[-0.205,0.115],[0.098,0.029],[0.225,-0.093],[-0.206,0.159],[0.071,-0.022],[-0.073,-0.058],[0.373,-0.153],[0.057,0.11],[0.041,0.008],[0.037,-0.074],[-0.18,-0.01],[-0.248,0.131],[0.074,0.047],[0.16,0.404],[0.022,-0.018],[0.049,-0.104],[-0.032,-0.024],[-0.186,-0.082],[-0.082,-0.085],[0.193,0.066],[-0.428,-0.076],[0.217,0.121],[0.067,0.064],[-0.042,0.038],[-0.002,0.003],[-0.109,0.027],[0.043,-0.228],[-0.024,-0.412],[-0.069,-0.021],[0.136,0.031],[0.09,0.135],[-0.079,0.057],[-0.217,-0.207],[0.151,-0.135],[-0.07,0.375],[-0.021,-0.033],[0.114,-0.234],[-0.159,0.11],[0.081,-0.227],[0.062,0.129],[-0.105,0.091],[-0.419,-0.025],[-0.019,0.029],[0.132,-0.125],[-0.046,-0.168],[-0.111,0.01],[-0.119,-0.005],[0.176,-0.058],[-0.42,-0.105],[0.128,0.052],[0.002,0.045],[0.031,-0.137],[-0.259,-0.121],[-0.08,-0.092],[-0.175,-0.109],[-0.054,0.407],[0.138,-0.097],[0.224,0.066],[-0.206,0.13],[0.094,-0.151],[0.051,-0.21],[-0.101,-0.083],[-0.397,-0.05],[0.136,-0.028],[0.105,0.178],[-0.219,-0.13],[-0.082,0.227],[0.12,0.127],[-0.126,0.198],[0.38,-0.021],[0.01,-0.044],[-0.03,-0.105],[0.067,0.072],[-0.11,-0.249],[-0.067,-0.006],[0.149,-0.179],[0.397,0.011],[0.18,0.004],[-0.133,0.084],[0.209,-0.109],[0.108,-0.065],[0.008,-0.044],[-0.056,0.152],[-0.38,0.019],[-0.02,0.114],[-0.227,0.021],[-0.037,0.002],[0.183,0.109],[0.054,-0.081],[-0.072,0.062],[-0.412,0.02],[-0.126,0.01]]},{"id":"L2","raw":"navrick: verify USB3 and IP65 labels, QA_112, ₹5,875 and 7.5% reserve; keep qa+beta@example.org, /build/cache_11 and v3.2 unchanged. bhai kal aana, we will review the exact datasheet after lunch.","expected":"navrick: verify USB3 and IP65 labels, QA_112, ₹5,875 and 7.5% reserve; keep qa+beta@example.org, /build/cache_11 and v3.2 unchanged. bhai kal aana, we will review the exact datasheet after lunch.","required":true,"offsets":[[-0.422,-0.185],[0.219,-0.029],[-0.195,0.202],[0.035,0.017],[0.011,0.046],[0.195,0.061],[-0.045,-0.108],[0.41,-0.006],[0.094,0.185],[-0.113,-0.047],[0.079,0.074],[-0.094,0.161],[-0.021,0.098],[-0.025,0.084],[0.383,0.003],[0.235,0.056],[0.051,-0.131],[0.018,-0.042],[0.113,-0.068],[0.132,-0.078],[0.027,-0.021],[0.385,-0.072],[-0.079,-0.021],[0.067,0.111],[-0.125,0],[-0.136,0.019],[0.018,-0.051],[0.048,0.029],[0.405,-0.204],[0.095,-0.146],[-0.071,0.215],[-0.072,-0.009],[0.088,0.02],[-0.153,-0.079],[0.154,-0.217],[-0.415,-0.117],[0.023,-0.1],[0,0.088],[0.144,-0.049],[0.063,0.213],[0.139,0.037],[0.015,0.135],[-0.08,0.426],[-0.05,0.168],[0.1,0.055],[0.009,-0.195],[-0.237,-0.008],[-0.102,0.051],[0.229,-0.187],[-0.381,0.073],[-0.012,-0.01],[-0.065,0.081],[0.188,-0.097],[0.039,-0.242],[-0.077,0.026],[0.059,-0.213],[-0.016,0.417],[0.015,-0.092],[0.221,0.141],[0.228,-0.041],[0.022,-0.043],[-0.061,0.045],[0.138,0.052],[0.199,0.386],[0.022,0.036],[0.116,0.042],[0.009,0.164],[0.004,0.139],[0.11,-0.106],[0.138,-0.215],[0.395,0.196],[-0.084,0.056],[0.007,-0.116],[-0.15,0.106],[0.173,0.122],[-0.063,0.059],[0.061,0.124],[0.374,-0.046],[-0.186,-0.125],[-0.121,0.194],[-0.182,-0.012],[0.235,0.084],[0.112,0.048],[0.048,-0.045],[-0.401,-0.174],[0.144,0.023],[-0.024,0.159],[0.047,0.076],[0.043,0.056],[0.066,0.044],[0.058,-0.035],[-0.116,0.372],[-0.028,0.127],[-0.079,-0.107],[-0.121,0.121],[0.083,-0.081],[0.198,-0.045],[0.039,0.164],[-0.066,-0.404],[0.143,0.103],[-0.048,0.079],[0.138,0.061],[-0.151,-0.024],[0.277,-0.043],[-0.077,0.067],[-0.085,0.388],[-0.007,-0.023],[-0.062,-0.035],[0.033,0.084],[0.268,-0.061],[-0.007,0.263],[-0.191,0.131],[0.377,0.116],[0.053,-0.103],[0.046,-0.06],[-0.033,-0.14],[-0.026,0.021],[-0.018,-0.04],[-0.243,-0.085],[-0.371,0.212],[-0.218,-0.097],[0.093,0.122],[-0.052,-0.165],[-0.097,-0.006],[-0.099,-0.023],[0.055,-0.046],[-0.049,-0.39],[0.045,-0.215],[-0.215,-0.029],[0.084,-0.056],[-0.062,-0.024],[-0.1,-0.005],[-0.227,-0.151],[-0.376,-0.076],[-0.003,-0.069],[0.18,-0.007],[0.014,-0.046],[-0.185,-0.03],[0.018,0.175],[0.089,0.051],[-0.033,0.388],[-0.063,-0.205],[-0.073,-0.051],[0.015,0.063],[-0.105,0.006],[-0.162,0.059],[0.093,-0.037],[0.194,0.429],[0.051,0.132],[-0.001,-0.184],[0.046,-0.071],[-0.076,0.068],[-0.061,0.076],[-0.014,0.125],[0.026,-0.394],[-0.127,-0.013],[-0.173,0.032],[0.109,-0.105],[-0.026,0.122],[0.118,0.029],[-0.193,0.21],[0.076,0.389],[-0.163,0.029],[0.081,-0.055],[0.184,-0.076],[0.04,-0.059],[-0.009,-0.116],[0.046,-0.183],[-0.405,-0.102],[0.143,-0.069],[0.049,0.047],[-0.211,-0.152],[0.028,-0.225],[-0.052,0.188],[0.038,-0.006],[0.388,0.079],[-0.165,0.142],[0.051,0.178],[-0.13,-0.002],[-0.001,0.102],[0.229,0.239],[0.018,-0.057],[0.414,-0.131],[0.115,-0.155],[0.158,0.208],[-0.06,-0.13],[0.008,0.132],[-0.156,-0.042],[-0.008,0.056],[0.211,-0.392],[0.167,0.116],[0.052,-0.054],[0.053,-0.267],[-0.21,0.223],[0.01,0.028]]}],"corrections":[{"id":"C1","raw":"the wireless frequensy and power consumtion of the new equipmant are important because the compatiblity test must be completed before the final cirtificate and a detailed explaination are ready ","expected":"the wireless frequency and power consumption of the new equipment are important because the compatibility test must be completed before the final certificate and a detailed explanation are ready ","required":true,"offsets":[[-0.073,-0.421],[0.226,0.102],[-0.179,0.187],[0.13,-0.196],[-0.152,-0.029],[0.245,-0.111],[0.063,0.14],[-0.402,0.002],[-0.12,-0.107],[0.069,0.12],[0.053,-0.023],[0.242,0.039],[-0.085,0.235],[-0.155,0.078],[0.123,0.38],[-0.004,0.164],[-0.116,0.132],[0.098,0.075],[-0.062,-0.106],[-0.094,0.187],[0.055,0.1],[-0.08,-0.413],[-0.013,0.011],[-0.18,-0.197],[0.028,0.047],[0.189,-0.07],[0.048,-0.185],[-0.095,-0.062],[0.2,0.407],[-0.191,-0.008],[0.131,0.087],[0.017,-0.017],[0.018,0.089],[0.012,0.21],[0.225,0.085],[0.4,-0.019],[-0.046,-0.015],[0.054,0.119],[0.124,-0.041],[0.072,-0.023],[0.096,0.132],[0.095,0.033],[0.423,-0.148],[0.08,0.135],[-0.068,-0.145],[0.048,-0.072],[-0.167,-0.122],[-0.074,0.005],[0.088,-0.089],[-0.424,0.057],[-0.009,0.148],[-0.065,0.004],[-0.04,0.178],[0.123,-0.032],[-0.107,0.011],[-0.077,0.153],[-0.4,0.081],[0.052,-0.028],[-0.059,-0.103],[0.039,-0.198],[-0.103,0.062],[0.275,0.099],[-0.182,0.007],[-0.407,-0.111],[-0.083,0.21],[0.045,-0.076],[-0.004,0.051],[0.093,0.029],[-0.008,-0.212],[0.204,0.033],[0.09,0.398],[-0.019,0.03],[0.121,0.046],[0.106,-0.148],[-0.194,0.097],[0.103,0.005],[-0.004,0.097],[0.01,0.402],[-0.075,-0.045],[0.204,0.069],[0.179,0.025],[0.119,0.134],[-0.112,-0.019],[-0.069,-0.058],[0.093,0.4],[0.057,-0.099],[0.082,-0.048],[0.011,0.08],[-0.002,0.097],[-0.001,0.088],[-0.032,-0.013],[-0.054,0.396],[0.016,-0.112],[-0.15,-0.143],[-0.056,0.226],[-0.053,-0.247],[0.147,-0.233],[-0.086,0.174],[-0.411,-0.124],[-0.034,0.212],[0.071,0.02],[-0.13,0.095],[0.039,0.204],[0.013,0.056],[0.011,0.083],[-0.389,0.01],[0.163,0.052],[0.042,0.034],[0.037,-0.187],[-0.267,0.035],[-0.198,0.12],[-0.122,0.186],[-0.052,0.396],[-0.083,-0.164],[-0.089,-0.042],[0.08,0.138],[-0.142,0.064],[0.056,0.148],[0.021,0.004],[0.127,-0.381],[0.149,-0.125],[-0.231,0.212],[-0.04,-0.212],[-0.039,-0.093],[0.146,-0.147],[0.177,0.008],[-0.39,-0.057],[0.197,0.114],[0.09,0.062],[0.012,0.074],[0.04,0.12],[-0.185,0.119],[0.121,0.065],[-0.22,0.391],[-0.161,0.036],[0.028,0.029],[0.083,0.061],[-0.024,-0.029],[-0.145,-0.005],[-0.085,0.026],[-0.372,-0.156],[-0.241,0.122],[-0.002,0.099],[0.033,-0.021],[-0.044,-0.159],[0.161,0.213],[-0.019,-0.033],[-0.059,0.374],[0.005,0.049],[0.23,-0.033],[0.154,0.039],[0.069,-0.072],[-0.154,-0.057],[-0.004,0.136],[-0.407,-0.093],[0.164,0.061],[-0.09,0.03],[-0.065,-0.11],[0.027,-0.181],[-0.056,-0.041],[-0.202,-0.074],[-0.418,-0.179],[-0.016,-0.1],[0.163,0.201],[0.013,0.164],[0.044,-0.144],[-0.052,0.012],[0.118,0.144],[-0.376,0.025],[-0.029,-0.108],[-0.003,0.096],[-0.029,0.089],[0.122,0.184],[0.177,0.054],[0.196,0.05],[-0.179,-0.403],[0.037,0.006],[-0.005,0.023],[-0.161,0.071],[-0.059,-0.078],[-0.004,0.202],[-0.089,-0.092],[-0.41,-0.173],[0.077,-0.075],[-0.109,0.001],[-0.044,0.001],[0.073,-0.046],[-0.221,0.003],[0.016,0.011],[0.069,0.401],[0.149,0.163],[0.084,-0.089],[-0.11,0.014],[-0.096,0.067]]},{"id":"C2","raw":"bhai pakka kal aana and check QA_112; the actual liabilty for ₹5,875 depends on the final reconcilation so keep qa+beta@example.org and the new arrangment details for the project mangament exactly as recorded ","expected":"bhai pakka kal aana and check QA_112; the actual liability for ₹5,875 depends on the final reconciliation so keep qa+beta@example.org and the new arrangement details for the project management exactly as recorded ","required":true,"offsets":[[-0.081,0.393],[-0.053,-0.104],[-0.067,0.049],[-0.222,-0.099],[0.218,-0.24],[0.088,0.023],[-0.117,-0.182],[0.42,-0.041],[-0.069,-0.094],[-0.038,0.052],[-0.251,0.101],[-0.058,-0.139],[-0.036,-0.113],[0.057,-0.026],[-0.423,0.139],[-0.189,-0.096],[0.129,-0.017],[-0.089,0.197],[-0.023,-0.002],[0.078,0.134],[0.135,0.077],[-0.042,0.391],[-0.079,-0.023],[0.119,0.037],[0.083,0.036],[0.052,-0.159],[0.235,0.055],[-0.004,-0.004],[0.045,0.428],[-0.27,0.18],[0.106,-0.001],[-0.119,-0.204],[-0.127,0.227],[-0.045,0.163],[0.152,-0.013],[-0.423,-0.138],[-0.134,0.034],[0.068,-0.152],[0.045,0.125],[-0.027,0.141],[0.187,0.008],[-0.057,0.059],[-0.412,0.021],[0.134,-0.124],[-0.059,0.043],[0.075,-0.017],[0.23,-0.112],[-0.125,0.076],[0.036,0.018],[-0.421,0.024],[0.087,-0.047],[-0.184,-0.143],[-0.049,0.052],[-0.023,-0.103],[-0.191,0.049],[-0.199,0.085],[0.4,0.108],[-0.134,-0.07],[-0.072,-0.01],[-0.096,0.228],[0.226,-0.08],[0.065,-0.037],[0.21,0.136],[0.026,-0.386],[-0.043,-0.113],[0.058,0.06],[-0.021,-0.257],[-0.019,-0.143],[0.004,0.034],[0.033,-0.186],[0.241,-0.394],[0.114,-0.27],[-0.106,0.051],[-0.041,0.019],[-0.092,-0.155],[-0.047,-0.195],[-0.006,0.067],[0.2,0.389],[0.004,0.184],[0.048,0.125],[0.023,-0.194],[-0.197,-0.102],[-0.157,0.069],[-0.024,-0.233],[-0.411,0.029],[0.056,-0.214],[-0.209,-0.156],[-0.013,-0.095],[0.017,0.107],[0.176,-0.125],[-0.229,-0.108],[0.415,0.109],[0.035,-0.095],[-0.134,-0.097],[-0.045,0.222],[-0.026,0.007],[0.009,0.153],[-0.269,-0.225],[-0.403,0.044],[0.01,-0.04],[0.053,0.185],[0.018,-0.1],[0.019,-0.051],[-0.007,-0.104],[-0.067,0.205],[-0.385,-0.122],[-0.116,0.167],[-0.077,-0.067],[0.047,0.053],[-0.09,0.135],[-0.187,-0.182],[0.026,-0.116],[-0.011,0.379],[0.086,-0.008],[-0.03,0.076],[0.069,-0.046],[0.095,-0.202],[0.005,-0.002],[0.06,-0.046],[-0.191,-0.416],[-0.158,0.061],[0.058,0.029],[-0.222,-0.185],[-0.061,0.164],[0.083,-0.064],[0.091,-0.04],[0.393,-0.081],[0.204,0.104],[-0.149,0.058],[-0.003,0.141],[0.169,-0.107],[-0.006,-0.046],[-0.148,-0.095],[-0.097,0.381],[-0.037,-0.028],[0.231,0.089],[-0.221,0.051],[0.081,0.118],[0.241,0.033],[0.114,-0.228],[0.032,0.409],[-0.044,-0.113],[0.013,-0.088],[0.053,0.098],[0.118,-0.078],[0.159,0.103],[-0.015,-0.015],[0.207,0.407],[0.095,0.199],[0.067,-0.252],[-0.058,-0.016],[0.144,0.179],[0.11,0.095],[0.059,-0.056],[0.186,0.397],[0.02,0.115],[0.007,0.038],[0.081,-0.073],[0.24,0.137],[0.011,-0.063],[0.037,-0.13],[-0.383,-0.079],[-0.083,-0.073],[-0.052,-0.185],[0.062,-0.006],[-0.083,-0.132],[-0.135,0.14],[0.102,-0.187],[-0.429,-0.001],[0.115,0.122],[-0.062,-0.045],[-0.017,0.124],[-0.208,-0.134],[0.195,-0.027],[-0.191,0.132],[-0.204,0.411],[-0.173,-0.043],[0.116,0.039],[-0.114,-0.034],[-0.073,-0.167],[0.015,-0.129],[0.009,-0.062],[-0.07,-0.384],[0.141,0.007],[0.025,0.045],[0.1,-0.207],[-0.056,-0.102],[-0.044,0.15],[0.046,-0.06],[0.021,-0.394],[0.046,0.061],[0.007,0.08],[0.045,-0.032],[0.071,0.121],[-0.156,0.116],[0.234,-0.06],[-0.406,0.063],[-0.047,-0.055],[0.14,0.004],[0.073,-0.17],[-0.166,0.149],[0.075,-0.048],[-0.001,0.048],[-0.39,-0.241],[0.099,0.023],[-0.02,-0.002],[0.216,-0.045],[0.17,0.01],[-0.024,-0.076]]}]}
"""#
    private func dataset()throws->Hard11SpeedDataset {try JSONDecoder().decode(Hard11SpeedDataset.self,from:Data(datasetJSON.utf8))}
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
        print("SYNAPSE_HARD11_PACED seed=\(data.schedule.seed) intervals=\(data.schedule.intervals_ms) holdMS=\(data.schedule.hold_ms)")
        var sumChars=0,sumSeconds=0.0,sumEvents=0,exactLiterals=0,literalCount=0,exactCorrections=0,correctionCount=0,protectedWrong=0,geometryMistakes=0
        for (index,row) in all.enumerated() {
            let correcting=index>=data.literals.count
            let raw=Array(row.raw)
            XCTAssertEqual(row.offsets.count,raw.count)
            let missing=raw.filter{ c in
                !(c.isASCII && c.isLetter) && !pages.contains(where:{spec.keys(for:$0).contains{$0.label==String(c)}})
            }
            if !missing.isEmpty {
                print("SYNAPSE_HARD11_PACED case=\(row.id) UNSUPPORTED missing=\(missing)");continue
            }
            let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
            defer{defaults.removePersistentDomain(forName:suite)}
            let profile=LocalProfile(defaults)
            profile.value.correct=correcting;profile.value.learn=false
            profile.value.options.capitalize=false;profile.value.options.period=false
            profile.value.options.adapt=false
            let board=KeyboardViewController(),doc=Hard11SpeedProxy()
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
            print("SYNAPSE_HARD11_PACED case=\(row.id) raw_chars=\(raw.count) delivered_chars=\(nPrintable) modifier_events=\(nEvents-nPrintable) elapsed=\(elapsed) WPM=\(actualWPM) eventWPM=\(eventWPM) actualMeanDownIntervalMS=\(average) callback_p95_ms=\(p95) geometry_misses=\(mistakes) selected_distance=\(distance(selected,row.raw)) final_target_distance=\(distance(result,row.expected)) exact=\(good) required=\(row.required)")
            print("SYNAPSE_HARD11_PACED_TEXT \(row.id) raw=\(row.raw) selected=\(selected) intended=\(row.expected) actual=\(result)")
        }
        print("SYNAPSE_HARD11_PACED aggregate chars=\(sumChars) events=\(sumEvents) elapsed=\(sumSeconds) actualWPM=\(Double(sumChars)*12/sumSeconds) literals=\(exactLiterals)/\(literalCount) corrections=\(exactCorrections)/\(correctionCount) protected_wrong=\(protectedWrong) geometry_misses=\(geometryMistakes)")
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
            let board=KeyboardViewController(),doc=Hard11SpeedProxy()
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
            print("SYNAPSE_HARD11_PACED overlap case=\(row.id) chars=\(raw.count) WPM=\(Double(raw.count)*12/seconds) selected_exact=\(selected==row.raw) actual_exact=\(doc.text==row.raw)")
        }
        print("SYNAPSE_HARD11_PACED overlap aggregate reversed-lift-pairs=\(pairs) chars=\(chars) exact_passages=\(correct) WPM=\(Double(chars)*12/max(0.001,elapsed))")
    }
}
