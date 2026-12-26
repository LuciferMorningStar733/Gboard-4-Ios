import XCTest
import UIKit
@testable import GlassBoard

private struct Hard13SpeedDataset:Decodable {
    struct Schedule:Decodable {let seed:Int;let intervals_ms:[Double];let hold_ms:Double}
    struct Row:Decodable {let id:String;let raw:String;let expected:String;let required:Bool;let offsets:[[Double]]}
    let schedule:Schedule
    let literals:[Row]
    let corrections:[Row]
}
@MainActor
private final class Hard13SpeedProxy:NSObject,UITextDocumentProxy {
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
final class Hard13PacedProbe:XCTestCase {
    // Independent dataset at immutable c3d60afa1; injected callbacks, not
    // hardware touch sensing/actual haptic or screen-render timestamps.
    private let datasetJSON = #"""
{"schedule":{"seed":260097,"intervals_ms":[60,70,110,180,247],"mean_ms":133.4,"ideal_wpm":89.955,"hold_ms":22,"rotate_by_case_index":true,"offset_scale":"visible key width/height","mode_and_shift_offsets":[0,0]},"literals":[{"id":"L1","raw":"the interdisciplinary research team checks the electroencephalogram and the spectrophotometer because the gastrointestinal and neurophysiological measurements require strict instrumentation and reproducibility across laboratories","expected":"the interdisciplinary research team checks the electroencephalogram and the spectrophotometer because the gastrointestinal and neurophysiological measurements require strict instrumentation and reproducibility across laboratories","required":true,"offsets":[[0.417,-0.028],[0.018,0.067],[-0.106,-0.032],[0.04,0.031],[-0.048,0.153],[0.128,-0.241],[0.101,-0.139],[-0.025,0.386],[-0.12,0.107],[0.154,0.094],[0.128,0.018],[-0.166,0.006],[0.074,-0.001],[-0.082,-0.09],[-0.141,-0.385],[0.085,-0.01],[-0.049,-0.092],[0.014,0.046],[-0.034,-0.025],[0.021,-0.022],[0.232,-0.029],[0.017,-0.385],[-0.077,0.058],[0.009,0.118],[-0.099,-0.104],[-0.024,0.056],[0.063,-0.194],[0.058,0.025],[0.037,0.421],[-0.147,0.047],[0.032,0.035],[0.027,0.092],[-0.004,0.182],[-0.068,-0.015],[-0.18,0.032],[0.021,0.399],[-0.037,-0.234],[0.09,-0.012],[-0.082,0.007],[0.022,-0.162],[-0.236,0.083],[0.004,-0.15],[-0.388,0.181],[0.123,-0.174],[0.209,-0.224],[-0.002,-0.056],[0.154,0.065],[-0.079,0.058],[-0.162,-0.19],[-0.075,0.425],[0.025,-0.141],[-0.041,-0.079],[-0.049,0.086],[-0.004,-0.197],[-0.16,-0.039],[-0.021,-0.122],[-0.052,-0.426],[-0.009,0.096],[0.123,-0.022],[-0.165,-0.059],[0.05,0.012],[0.008,-0.034],[0.169,0.075],[-0.035,-0.405],[0.106,-0.054],[0.258,-0.112],[-0.085,-0.058],[0.171,0.148],[-0.203,0.081],[0.111,-0.194],[-0.103,-0.392],[-0.08,0.136],[-0.005,-0.106],[0.024,-0.159],[-0.177,0.041],[-0.104,-0.001],[-0.16,-0.06],[-0.377,0.163],[-0.027,0.185],[-0.104,0.098],[-0.075,0.018],[0.147,0.145],[-0.236,0.14],[0.238,0.096],[-0.425,-0.17],[0.039,0.067],[0.158,0.078],[0.111,0.035],[0.124,0.026],[0.028,-0.102],[0.072,0.045],[-0.421,-0.109],[0.023,0.077],[-0.022,-0.134],[-0.144,-0.262],[0.033,0.052],[0.119,0.248],[-0.011,-0.15],[-0.408,0.168],[0.105,-0.03],[0.203,-0.014],[-0.098,-0.076],[0.121,0.038],[0.228,-0.015],[-0.03,-0.158],[-0.176,-0.414],[-0.078,0.078],[-0.006,0.076],[-0.011,-0.127],[-0.024,-0.094],[-0.159,0.064],[0.059,0.043],[-0.374,0.09],[-0.038,0.074],[-0.171,-0.105],[-0.03,0.005],[0.024,-0.031],[-0.087,-0.03],[0.025,0.202],[0.183,-0.388],[-0.047,0.112],[-0.028,-0.099],[0.092,-0.021],[-0.213,0.028],[0.001,-0.161],[0.091,0.041],[0.376,-0.071],[-0.073,-0.057],[-0.119,-0.095],[-0.03,0.04],[-0.056,-0.159],[-0.031,0.223],[0.051,0.122],[0.416,0.151],[0.049,-0.08],[0.052,0.132],[-0.165,0.058],[-0.032,-0.065],[-0.017,-0.016],[-0.046,-0.109],[-0.385,0.052],[-0.13,0.116],[0.061,-0.059],[-0.215,-0.008],[-0.016,-0.023],[0.067,0.091],[0.179,0.013],[-0.171,0.419],[-0.044,0.016],[-0.097,-0.037],[0.005,0.253],[0.146,-0.051],[-0.044,0.071],[0.219,-0.051],[-0.413,0.101],[-0.109,-0.14],[-0.075,-0.019],[-0.03,0.037],[-0.05,0.012],[-0.059,-0.149],[0.161,-0.027],[0.095,0.423],[0.094,0.012],[0.003,0.023],[0.203,0.015],[0.07,0.108],[0.055,0.19],[0.101,-0.19],[0.01,-0.421],[0.115,0.2],[-0.129,-0.081],[-0.208,-0.179],[-0.029,-0.031],[-0.086,-0.185],[-0.115,-0.13],[0.217,-0.373],[0.052,-0.101],[0.145,-0.147],[-0.022,-0.125],[-0.111,-0.256],[-0.163,-0.001],[-0.006,0.021],[-0.037,-0.4],[-0.124,0.155],[0.134,-0.073],[-0.04,-0.001],[0.051,0.154],[0.035,-0.101],[-0.005,-0.121],[-0.114,0.382],[-0.125,0.121],[0.092,0.027],[-0.168,0.169],[-0.103,-0.227],[0.152,-0.075],[0.194,-0.013],[-0.079,0.405],[0.115,0.007],[-0.007,-0.014],[0.195,-0.226],[0.131,-0.045],[-0.106,-0.005],[0.037,-0.1],[-0.417,0.178],[-0.096,-0.116],[0.183,0.001],[0.033,0.064],[0.016,0.212],[-0.047,-0.211],[-0.015,0.072],[0.088,0.427],[-0.004,-0.052],[0.14,-0.126],[0.189,0.14],[0.064,0.133],[0.087,0.039],[0.115,-0.023],[0.406,0.131],[-0.007,-0.163],[-0.189,0.167],[0.214,0.116],[0.252,0.198],[0.058,0.015],[0.094,-0.232],[-0.405,0.075],[0.015,0.046],[0.17,-0.124],[-0.098,-0.085],[-0.073,-0.007]]},{"id":"L2","raw":"vorlenn: check SKU_013 and IP44, ₹8,240 and 4.5% reserve. The photolithography team needs exact microarchitecture and confidentiality notes at qa13@example.org; bhai zaroor kal aayenge.","expected":"vorlenn: check SKU_013 and IP44, ₹8,240 and 4.5% reserve. The photolithography team needs exact microarchitecture and confidentiality notes at qa13@example.org; bhai zaroor kal aayenge.","required":true,"offsets":[[0.389,0.023],[0.004,0.053],[0.132,-0.188],[-0.006,0.013],[-0.069,-0.272],[-0.142,0.059],[0.09,-0.04],[-0.38,-0.063],[-0.155,0.014],[-0.024,0.204],[0.185,0.048],[0.014,-0.015],[-0.204,0.042],[-0.124,0.144],[0.408,-0.041],[0.043,0.036],[0.081,-0.004],[0.108,0.004],[0.086,-0.051],[0.127,0.026],[0.124,-0.093],[0.014,0.393],[0.005,0.017],[0.121,0.078],[-0.034,-0.019],[0.134,0.07],[0.136,0.062],[0.118,0.086],[0.424,0.045],[-0.156,0.065],[0.03,0.135],[-0.09,0.102],[0.009,0.047],[0.071,0.238],[0.176,0.016],[-0.393,0.257],[-0.07,0.138],[0.179,0.081],[0.17,0.074],[-0.139,-0.024],[-0.036,-0.174],[-0.145,0.094],[0.406,0.145],[-0.273,-0.119],[0.13,0.088],[0.139,0.003],[-0.046,0.025],[-0.127,0.058],[-0.006,-0.044],[0.044,-0.427],[0.08,0.076],[-0.039,-0.033],[0.032,-0.259],[0.17,0.143],[-0.026,0.146],[0.08,-0.104],[0.076,0.428],[0.205,-0.042],[0.056,0.204],[-0.108,-0.126],[-0.018,0.243],[-0.075,-0.042],[-0.189,0.026],[-0.386,0.096],[-0.006,0.148],[0.02,0.112],[-0.003,-0.024],[-0.182,0.033],[-0.115,-0.168],[-0.193,-0.181],[-0.375,0.027],[-0.146,0.075],[-0.029,0.023],[-0.167,-0.175],[-0.175,-0.023],[0.008,0.004],[-0.002,-0.068],[-0.378,0.217],[-0.086,-0.162],[-0.029,-0.031],[-0.03,0.187],[0.05,0.169],[-0.134,-0.032],[-0.049,-0.044],[-0.213,0.426],[0.129,-0.075],[-0.183,0.057],[-0.142,0.104],[0.128,0.054],[-0.025,-0.172],[-0.142,0.108],[0.041,0.391],[0.105,-0.125],[-0.146,0.123],[-0.013,-0.108],[0.031,-0.025],[-0.14,0.008],[0.009,0.032],[0.382,0.027],[-0.119,0.087],[-0.08,-0.101],[0.084,0.058],[0.005,-0.215],[-0.077,-0.174],[0.143,0.061],[-0.016,0.429],[0.129,-0.186],[-0.04,0.116],[-0.076,-0.001],[-0.184,0.007],[-0.111,0.061],[0.1,0.047],[-0.081,0.38],[0.107,0.016],[-0.116,0.035],[0.093,0.065],[0.139,0.06],[-0.124,0.056],[0.078,-0.149],[0.208,0.421],[0.031,0.017],[0.081,-0.017],[-0.003,-0.052],[0.071,0.102],[0.17,0.073],[0.118,-0.078],[0.262,0.397],[-0.166,0.132],[0.107,0.104],[0.043,0.027],[-0.132,0.037],[0.099,-0.054],[0.095,0.019],[0.372,0.033],[0.086,0.026],[0.082,-0.133],[-0.099,0.132],[0.075,0.127],[0.127,0.158],[-0.174,0.078],[-0.043,-0.388],[0.134,0.015],[-0.109,0.112],[0.07,0.139],[0.031,0.066],[-0.173,-0.194],[-0.045,0.104],[-0.382,-0.097],[-0.207,-0.017],[0.005,0.078],[-0.043,0.089],[-0.106,0.039],[0.232,-0.031],[0.026,-0.014],[-0.385,-0.016],[-0.024,0.182],[-0.024,-0.057],[0.13,0.087],[-0.184,0.015],[-0.033,0.005],[0.128,0.006],[0.006,0.388],[-0.038,0.008],[0.154,-0.08],[-0.099,0.151],[0.223,0.198],[-0.001,0.032],[0.127,-0.03],[0.135,0.403],[-0.119,-0.011],[0.18,0.137],[0.144,0.117],[-0.243,0.109],[0.029,0.143],[0.089,-0.087],[0.061,-0.405],[0.114,0.191],[0.084,0.152],[0.142,0.143],[-0.166,0.119],[0.136,-0.028],[0.151,-0.162],[0.371,-0.01],[0.075,0.107],[0,-0.039]]}],"corrections":[{"id":"C1","raw":"the interdisciplinary team is reviewing the miscommunicaiton and the incompatibilitty in the recent implementaiton because the application requires proper interconnectivty and an accurate final report ","expected":"the interdisciplinary team is reviewing the miscommunication and the incompatibility in the recent implementation because the application requires proper interconnectivity and an accurate final report ","required":true,"offsets":[[0.425,-0.068],[0.021,-0.065],[0.035,-0.063],[-0.033,-0.242],[0.155,-0.027],[-0.043,0.246],[0.213,-0.019],[0.231,0.401],[-0.145,0.082],[0.015,-0.053],[-0.016,-0.056],[0.044,-0.018],[-0.029,0.018],[0.235,-0.086],[0.385,-0.189],[0.089,-0.112],[0.261,0.136],[0.106,0.18],[0.079,0.139],[-0.024,-0.047],[-0.125,-0.199],[0.396,0.223],[0.057,-0.005],[-0.045,-0.002],[0.181,0.118],[-0.196,0.112],[-0.007,-0.05],[0.196,0.07],[0.391,0.013],[-0.023,0.051],[0.122,0.003],[0.1,0.145],[0.089,0.063],[-0.084,0.022],[-0.117,-0.05],[-0.015,-0.414],[0.096,-0.033],[0.029,0.091],[-0.008,0.113],[-0.05,0.077],[0.139,0.267],[0.191,0.138],[-0.386,0.054],[-0.055,0.046],[-0.263,0.051],[0.006,0.013],[-0.09,0.123],[0.114,-0.164],[0.089,0.156],[0.406,-0.021],[0.021,0.069],[-0.045,0.049],[0.054,-0.023],[-0.037,0.047],[0.1,0.018],[-0.044,0.053],[0.387,-0.098],[-0.116,-0.165],[-0.062,0.141],[-0.02,-0.146],[-0.178,-0.046],[0.011,-0.061],[0.108,0.015],[0.203,-0.388],[0.011,0.224],[-0.086,0.05],[0.01,-0.171],[-0.206,-0.187],[-0.006,0.188],[0.061,0.035],[-0.125,-0.4],[-0.026,0.09],[0.132,0.038],[0.154,-0.206],[0.11,0.174],[-0.147,0.179],[-0.056,-0.038],[0.056,-0.37],[-0.224,0.098],[-0.113,-0.021],[-0.142,0.004],[-0.182,-0.019],[0.161,0.077],[-0.04,0.161],[-0.066,0.393],[0.095,-0.029],[-0.033,0.018],[0.029,0.209],[0.079,0.079],[0.176,-0.118],[0.077,0.116],[0.381,0.05],[0.239,-0.039],[0.146,0.06],[-0.091,-0.032],[-0.014,0.007],[-0.181,-0.03],[-0.118,0.011],[0.371,0.069],[0.017,-0.127],[-0.104,-0.023],[-0.067,0.016],[-0.241,-0.119],[0.044,-0.085],[0.177,-0.147],[0.021,-0.378],[0.099,0.023],[0.011,0.056],[0.256,0.053],[-0.012,0.049],[-0.041,0.127],[0.019,-0.024],[-0.374,-0.04],[-0.119,0.055],[0.062,0.061],[-0.115,0.179],[-0.035,0.077],[-0.214,-0.132],[-0.102,-0.109],[0.075,-0.42],[0.169,-0.037],[-0.056,-0.097],[0.15,-0.154],[-0.221,-0.054],[-0.134,-0.061],[-0.095,0.109],[-0.056,0.406],[0.049,-0.091],[-0.067,0.222],[0.076,0.152],[0.077,-0.022],[0.054,-0.041],[0.117,-0.068],[0.377,0.052],[-0.138,0.068],[-0.092,0.154],[0.031,0.049],[0.022,-0.008],[0.008,0.091],[-0.209,0.253],[-0.101,-0.396],[0.097,-0.13],[0.098,0.112],[0.057,-0.029],[-0.017,-0.071],[0.021,-0.157],[0.146,-0.187],[-0.036,0.378],[-0.176,0.016],[-0.085,0.094],[0.111,0.09],[0.073,-0.125],[0.061,-0.075],[0.117,0.059],[-0.109,0.391],[-0.103,0.054],[-0.158,-0.192],[0.069,-0.032],[-0.084,0.121],[-0.104,-0.082],[-0.262,-0.047],[-0.392,0.08],[-0.07,0.068],[0.041,-0.02],[-0.02,0.247],[-0.082,-0.156],[0.038,0.052],[0.142,0.038],[-0.387,-0.082],[-0.027,0.086],[-0.007,0.15],[-0.06,-0.017],[0.218,-0.06],[0.049,-0.001],[-0.086,-0.11],[-0.035,-0.406],[-0.072,-0.094],[-0.034,0.139],[-0.17,0.005],[-0.262,-0.233],[-0.038,0.161],[-0.106,-0.151],[-0.425,-0.041],[-0.083,0.02],[0.159,0.051],[0.004,-0.144],[-0.106,0.087],[0.215,-0.051],[0.12,0.112],[0.417,-0.211],[0.275,0.219],[-0.142,-0.241],[0.092,0.015],[0.187,0.139],[0.035,0.049],[0.037,-0.068],[0.053,0.382],[0.015,-0.136],[0.015,0.175],[-0.051,0.15],[-0.106,-0.02]]},{"id":"C2","raw":"haan kal aayenge and check SKU_013 before sending the confidentaility notes and the differentiatoin report for ₹8,240 to qa13@example.org; the final technical infrastructure must remain unchanged ","expected":"haan kal aayenge and check SKU_013 before sending the confidentiality notes and the differentiation report for ₹8,240 to qa13@example.org; the final technical infrastructure must remain unchanged ","required":true,"offsets":[[-0.424,-0.071],[-0.092,-0.087],[0.014,0.141],[-0.139,-0.067],[0.155,-0.109],[0.112,0.104],[0.102,0.127],[0.064,0.42],[-0.052,-0.183],[0.129,0.028],[0.005,-0.033],[-0.014,0.177],[0.048,-0.175],[0.077,-0.023],[0,0.419],[-0.229,-0.113],[0.136,0.138],[0.01,-0.16],[0.033,0.092],[-0.027,-0.136],[-0.042,0.08],[-0.413,-0.052],[0.135,-0.136],[-0.008,0.048],[0.165,-0.057],[-0.078,0.07],[0.024,-0.164],[-0.04,-0.028],[-0.407,-0.147],[-0.241,-0.038],[-0.03,0.034],[-0.245,0.016],[-0.005,-0.117],[-0.035,-0.071],[-0.04,0.135],[0.373,-0.227],[0.014,0.097],[-0.179,-0.088],[0.019,0.151],[-0.069,0.038],[0.039,0.054],[0.014,-0.067],[0.162,0.423],[0.018,0.085],[-0.036,0.012],[0.123,-0.131],[0.072,0.096],[0.055,-0.148],[0.008,-0.199],[0.14,0.4],[-0.028,-0.13],[0.105,-0.092],[-0.107,-0.016],[0.081,0.183],[0.052,-0.04],[0.066,-0.201],[0.023,0.396],[-0.081,-0.089],[-0.189,0.058],[0.012,-0.058],[-0.057,-0.047],[0.053,-0.142],[-0.032,0.034],[0.386,-0.105],[-0.015,-0.025],[-0.192,-0.149],[0.077,0.109],[0.026,-0.089],[-0.068,0.12],[0.036,-0.003],[0.228,-0.425],[0.163,0.048],[0.105,0.029],[0.106,0.107],[0.01,-0.14],[-0.148,0.194],[0.144,0.108],[-0.024,-0.401],[-0.007,0.074],[0.059,-0.07],[0.009,0.141],[0.034,0.087],[0.017,-0.047],[-0.021,0.054],[-0.074,0.41],[-0.095,0.08],[-0.13,-0.195],[0.01,-0.171],[0.013,-0.137],[-0.074,-0.176],[-0.13,-0.057],[-0.385,-0.061],[-0.117,-0.074],[-0.092,0.135],[-0.086,-0.009],[-0.231,0.123],[-0.03,0.075],[-0.241,0.067],[0.419,0.071],[-0.101,0.034],[-0.174,-0.111],[0.035,0.004],[-0.07,0.149],[0.02,0.021],[-0.217,-0.029],[0.104,0.373],[-0.088,-0.152],[-0.105,0.017],[-0.025,-0.138],[0.191,0.173],[-0.149,-0.102],[-0.101,-0.155],[-0.16,0.407],[-0.058,-0.104],[-0.143,-0.09],[-0.088,0.002],[0.124,0.129],[-0.049,0.018],[0.172,0.062],[-0.408,0.219],[-0.175,0.059],[-0.033,-0.109],[-0.052,0.052],[0.013,0.021],[-0.094,-0.049],[-0.047,0.006],[0.003,-0.419],[-0.154,0.06],[0.014,-0.008],[-0.139,0.161],[-0.109,0.058],[0.009,-0.162],[0.096,-0.02],[-0.424,0.106],[0.06,0.04],[0.058,-0.061],[0.044,0.23],[0.136,-0.093],[-0.124,-0.103],[-0.101,-0.202],[-0.068,0.386],[-0.043,-0.247],[0.115,-0.034],[-0.202,-0.091],[0.163,-0.253],[-0.08,-0.149],[-0.195,-0.208],[0.029,0.373],[0.106,-0.147],[0.035,-0.162],[0.16,-0.214],[-0.147,0.141],[0.065,0.009],[0.098,-0.132],[-0.401,-0.088],[0.144,0.133],[-0.101,-0.14],[0.164,-0.106],[0.142,0.142],[0.035,0.239],[0.077,-0.01],[-0.098,0.375],[-0.05,-0.008],[-0.188,-0.064],[0.029,0.049],[-0.193,-0.095],[0.117,0.026],[-0.028,0.042],[0.392,0.167],[-0.106,-0.077],[0.005,-0.099],[0.027,0.041],[-0.081,-0.05],[-0.097,-0.038],[0.007,0.128],[-0.396,-0.034],[-0.045,0.013],[-0.09,0.224],[0.012,0],[0.003,0.098],[-0.066,-0.022],[0.031,0.018],[-0.401,0.15],[0.089,-0.026],[-0.069,0],[-0.205,0.088],[0.01,0.209],[-0.018,-0.051],[-0.009,0.034],[0.371,0.025],[-0.003,0.087],[0.152,-0.006],[0.118,-0.174],[-0.179,-0.001],[-0.051,0.191],[-0.226,-0.101]]}]}
"""#
    private func dataset()throws->Hard13SpeedDataset {try JSONDecoder().decode(Hard13SpeedDataset.self,from:Data(datasetJSON.utf8))}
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
        print("SYNAPSE_HARD13_PACED seed=\(data.schedule.seed) intervals=\(data.schedule.intervals_ms) holdMS=\(data.schedule.hold_ms)")
        var sumChars=0,sumSeconds=0.0,sumEvents=0,exactLiterals=0,literalCount=0,exactCorrections=0,correctionCount=0,protectedWrong=0,geometryMistakes=0
        for (index,row) in all.enumerated() {
            let correcting=index>=data.literals.count
            let raw=Array(row.raw)
            XCTAssertEqual(row.offsets.count,raw.count)
            let missing=raw.filter{ c in
                !(c.isASCII && c.isLetter) && !pages.contains(where:{spec.keys(for:$0).contains{$0.label==String(c)}})
            }
            if !missing.isEmpty {
                print("SYNAPSE_HARD13_PACED case=\(row.id) UNSUPPORTED missing=\(missing)");continue
            }
            let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
            defer{defaults.removePersistentDomain(forName:suite)}
            let profile=LocalProfile(defaults)
            profile.value.correct=correcting;profile.value.learn=false
            profile.value.options.capitalize=false;profile.value.options.period=false
            profile.value.options.adapt=false
            let board=KeyboardViewController(),doc=Hard13SpeedProxy()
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
            print("SYNAPSE_HARD13_PACED case=\(row.id) raw_chars=\(raw.count) delivered_chars=\(nPrintable) modifier_events=\(nEvents-nPrintable) elapsed=\(elapsed) WPM=\(actualWPM) eventWPM=\(eventWPM) actualMeanDownIntervalMS=\(average) callback_p95_ms=\(p95) geometry_misses=\(mistakes) selected_distance=\(distance(selected,row.raw)) final_target_distance=\(distance(result,row.expected)) exact=\(good) required=\(row.required)")
            print("SYNAPSE_HARD13_PACED_TEXT \(row.id) raw=\(row.raw) selected=\(selected) intended=\(row.expected) actual=\(result)")
        }
        print("SYNAPSE_HARD13_PACED aggregate chars=\(sumChars) events=\(sumEvents) elapsed=\(sumSeconds) actualWPM=\(Double(sumChars)*12/sumSeconds) literals=\(exactLiterals)/\(literalCount) corrections=\(exactCorrections)/\(correctionCount) protected_wrong=\(protectedWrong) geometry_misses=\(geometryMistakes)")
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
            let board=KeyboardViewController(),doc=Hard13SpeedProxy()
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
            print("SYNAPSE_HARD13_PACED overlap case=\(row.id) chars=\(raw.count) WPM=\(Double(raw.count)*12/seconds) selected_exact=\(selected==row.raw) actual_exact=\(doc.text==row.raw)")
        }
        print("SYNAPSE_HARD13_PACED overlap aggregate reversed-lift-pairs=\(pairs) chars=\(chars) exact_passages=\(correct) WPM=\(Double(chars)*12/max(0.001,elapsed))")
    }
}
