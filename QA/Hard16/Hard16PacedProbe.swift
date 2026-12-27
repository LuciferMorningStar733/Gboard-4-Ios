import XCTest
import UIKit
@testable import GlassBoard

private struct Hard16SpeedDataset:Decodable {
    struct Schedule:Decodable {let seed:Int;let intervals_ms:[Double];let hold_ms:Double}
    struct Row:Decodable {let id:String;let raw:String;let expected:String;let required:Bool;let offsets:[[Double]]}
    let schedule:Schedule
    let literals:[Row]
    let corrections:[Row]
}
@MainActor
private final class Hard16SpeedProxy:NSObject,UITextDocumentProxy {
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
final class Hard16PacedProbe:XCTestCase {
    // Independent frozen holdout 16; injected callbacks, not
    // hardware touch sensing/actual haptic or screen-render timestamps.
    private let datasetJSON = #"""
{"schedule":{"seed":260100,"intervals_ms":[60,70,110,180,247],"mean_ms":133.4,"ideal_wpm":89.955,"hold_ms":22,"rotate_by_case_index":true,"offset_scale":"visible key width/height","mode_and_shift_offsets":[0,0]},"literals":[{"id":"L1","raw":"the coloured fibreboard and aluminium panel were labelled after the signalling test because the counsellor will analyse the neighbourhood report and the theatre team must keep the original flavour and centre layout","expected":"the coloured fibreboard and aluminium panel were labelled after the signalling test because the counsellor will analyse the neighbourhood report and the theatre team must keep the original flavour and centre layout","required":true,"offsets":[[-0.375,0.02],[-0.198,0.232],[-0.119,0.127],[0,0.015],[-0.132,0.074],[0.008,0.079],[0.374,-0.264],[0.185,0.073],[0.212,0.074],[-0.031,0.043],[-0.038,0.006],[0.169,-0.145],[-0.381,-0.124],[-0.181,0.07],[-0.056,0.081],[0.102,-0.13],[-0.115,-0.07],[0.191,-0.02],[-0.153,0.391],[0.191,0.039],[0.075,0.068],[-0.091,-0.065],[0.122,0.042],[-0.157,0.038],[-0.01,0.376],[-0.206,0.057],[-0.057,-0.098],[-0.144,-0.004],[0.132,0.141],[0.145,-0.054],[-0.12,0.404],[-0.082,-0.126],[-0.101,-0.117],[-0.217,-0.031],[0.011,0.067],[0.18,-0.096],[0.376,0.155],[-0.015,-0.05],[-0.1,-0.238],[-0.26,0.174],[-0.202,-0.165],[0.214,0.113],[-0.048,-0.433],[0.125,0.09],[-0.265,-0.222],[-0.101,-0.291],[0.031,0.108],[0.074,-0.256],[0.391,-0.041],[-0.205,-0.129],[-0.11,-0.036],[-0.206,-0.277],[0.21,0.091],[0.097,0.199],[-0.014,0.414],[-0.235,0.233],[0.047,-0.036],[0.006,0.127],[0.145,0.086],[0.152,0.042],[-0.022,0.418],[0.08,-0.01],[0.191,0],[0.071,0.184],[0.029,-0.06],[-0.071,0.038],[0.022,0.394],[0.076,-0.116],[0.042,0.124],[0.002,0.139],[0.098,-0.04],[0.14,-0.07],[-0.389,0.265],[0.158,0.058],[-0.13,-0.045],[0.066,0.057],[-0.186,-0.157],[-0.153,0.227],[0.376,-0.076],[-0.005,-0.166],[-0.062,0.181],[-0.029,0.07],[-0.077,-0.044],[-0.019,0.27],[0.09,0.375],[0.038,-0.08],[-0.03,-0.062],[0.11,-0.2],[-0.218,0.078],[0.172,0.14],[-0.238,0.437],[0.214,-0.16],[0.144,-0.141],[-0.005,0.064],[-0.059,-0.081],[0.013,0.038],[0.042,-0.402],[0.257,-0.103],[0.06,-0.004],[0.121,-0.027],[-0.212,0.161],[0.069,0.161],[0.083,-0.423],[0.004,0.016],[-0.248,-0.227],[0.204,-0.283],[0.173,0.094],[0.004,-0.041],[-0.398,-0.003],[0.001,-0.111],[0.049,0.025],[-0.091,-0.025],[0.077,0.142],[0.102,-0.017],[0.129,-0.376],[-0.037,0.242],[-0.151,0.198],[-0.148,-0.026],[0.21,-0.096],[0.116,-0.083],[-0.43,0.035],[0.001,0.066],[-0.244,-0.182],[0.011,0.143],[0.217,0.035],[0.168,-0.138],[-0.178,0.392],[0.063,0.036],[-0.103,0.064],[0.047,0.107],[0.087,-0.034],[0.092,0.074],[-0.22,-0.409],[-0.048,-0.056],[-0.114,0.11],[-0.147,-0.047],[-0.033,-0.142],[-0.194,-0.05],[0.416,0.029],[-0.225,-0.068],[-0.015,-0.052],[-0.033,-0.008],[0.156,-0.074],[0.174,-0.035],[-0.423,-0.023],[-0.138,0.113],[-0.036,-0.133],[-0.073,-0.269],[0.136,-0.023],[0.054,0.179],[-0.397,-0.102],[0.025,0.025],[-0.171,-0.077],[-0.134,0.109],[-0.065,-0.132],[0.139,0.138],[-0.035,-0.409],[0.15,0.081],[0.12,0.079],[0.208,0.089],[0.162,0.109],[-0.1,-0.033],[-0.438,-0.225],[0.038,0.067],[-0.163,0.035],[-0.003,0.046],[0.032,-0.065],[-0.023,-0.291],[-0.125,0.379],[-0.111,-0.189],[-0.101,-0.048],[-0.177,0.127],[0.068,-0.087],[0.121,-0.194],[-0.059,0.434],[0.122,0.056],[0.151,-0.142],[0.082,0.035],[-0.004,-0.111],[-0.08,-0.03],[-0.408,-0.041],[0.041,0.118],[-0.204,0.057],[0.12,-0.104],[-0.099,0.126],[0.04,-0.042],[0.388,-0.012],[0.099,0.095],[0.145,-0.058],[0.193,-0.112],[0.051,-0.207],[-0.085,0.259],[0.13,0.409],[0.124,-0.003],[0.17,-0.137],[0.046,0.128],[0.035,0.021],[0.026,0.134],[-0.39,0.057],[-0.146,-0.216],[0.256,-0.159],[-0.074,-0.194],[-0.045,-0.18],[-0.002,-0.132],[-0.102,-0.389],[0.093,0.014],[0.058,0.017],[0.173,0.042],[0.042,-0.006],[-0.145,-0.04],[-0.375,0.003],[0.22,-0.063],[-0.036,-0.105],[-0.049,0.057]]},{"id":"L2","raw":"Bhaisaab, check the colored fiberboard, labeled aluminum panel, signaling & leveling; GPU_01, RFC_8200, ₹6,750 + 12% reserve. bro bffr, qemu/Wayland at qa616@example.org; janab thodi ehtiyaat.","expected":"Bhaisaab, check the colored fiberboard, labeled aluminum panel, signaling & leveling; GPU_01, RFC_8200, ₹6,750 + 12% reserve. bro bffr, qemu/Wayland at qa616@example.org; janab thodi ehtiyaat.","required":true,"offsets":[[0.416,-0.269],[-0.04,-0.082],[-0.169,0.131],[-0.143,0.114],[0.031,-0.034],[0.119,0.177],[-0.394,0.078],[-0.02,-0.019],[-0.038,0.125],[-0.183,-0.006],[0.086,-0.132],[-0.135,-0.094],[0.158,0.383],[-0.058,-0.116],[0.238,-0.128],[0.028,0.179],[-0.152,0.018],[-0.088,0.043],[0.428,0.098],[-0.082,0.04],[0.055,0.084],[-0.16,0.031],[0.084,-0.002],[-0.152,-0.07],[0.436,-0.012],[-0.042,-0.113],[-0.155,0.107],[-0.041,0.06],[0.281,0.19],[0.199,-0.144],[-0.376,-0.025],[-0.016,-0.081],[-0.192,0.027],[-0.231,0.026],[0.077,-0.257],[0.092,-0.01],[-0.402,-0.102],[-0.152,-0.097],[-0.116,-0.227],[-0.007,-0.007],[-0.107,0.028],[-0.138,-0.221],[-0.423,0.055],[-0.141,0.086],[-0.076,-0.092],[0.064,0.023],[0.105,-0.039],[0.087,-0.046],[0.413,-0.025],[-0.059,0.104],[-0.207,-0.002],[0.027,-0.046],[-0.186,-0.105],[-0.042,-0.035],[-0.414,-0.04],[-0.136,0.149],[-0.076,0.007],[-0.128,0.187],[0.074,0.185],[-0.073,0.072],[0.061,0.39],[0.128,-0.131],[0.081,0.015],[0.252,0.09],[-0.083,-0.062],[0.018,0.173],[-0.058,-0.437],[0.106,-0.029],[0.142,-0.049],[-0.149,0.064],[-0.236,-0.078],[-0.175,0.015],[0.409,0.157],[0.081,-0.197],[0.19,0.057],[-0.037,0.025],[0.073,-0.234],[0.008,-0.024],[0.219,-0.433],[-0.072,-0.018],[0.07,-0.038],[-0.082,0.141],[-0.039,-0.033],[-0.161,0.058],[0.381,0.018],[-0.02,-0.067],[0.095,0.264],[-0.072,0.019],[-0.036,-0.064],[0.147,0.053],[0.14,0.403],[-0.088,-0.118],[0.05,-0.019],[0.125,0.106],[0.01,0.005],[-0.104,-0.163],[0.38,0.115],[-0.022,-0.102],[0.042,0.128],[0.146,0.246],[0.035,0.1],[0.013,0.081],[-0.232,0.385],[-0.025,-0.054],[0.026,-0.09],[-0.12,-0.017],[0.113,-0.144],[-0.186,-0.146],[-0.003,0.414],[-0.104,0.258],[-0.017,-0.158],[-0.007,0.136],[-0.248,0.033],[0.186,-0.136],[0.094,0.43],[-0.05,-0.004],[-0.188,0.078],[-0.123,-0.062],[0.033,0.016],[-0.081,0.251],[0.1,0.433],[-0.086,0.008],[-0.031,-0.231],[-0.101,0.105],[-0.143,0.23],[-0.179,-0.156],[-0.4,0.056],[0.007,0.101],[-0.052,0.09],[-0.114,0.08],[0.214,0.285],[-0.02,0.015],[-0.416,-0.15],[-0.009,0.078],[-0.112,-0.021],[-0.078,-0.056],[-0.229,0.125],[0.073,-0.087],[0.021,0.429],[-0.064,-0.019],[0.141,0.143],[-0.014,-0.13],[-0.176,0.219],[0.096,0.142],[-0.157,0.373],[0.058,0.003],[0.008,-0.169],[0.125,-0.065],[0.025,0.078],[0.15,-0.037],[-0.131,0.424],[-0.031,-0.046],[0.049,-0.117],[-0.04,0.087],[-0.075,-0.079],[-0.062,0.063],[-0.382,-0.157],[-0.168,0.048],[0.027,0.096],[-0.189,0.232],[0.125,-0.031],[-0.012,-0.058],[-0.044,-0.395],[0.059,-0.041],[-0.11,-0.052],[0.018,-0.006],[0.286,0.092],[0.175,0.214],[-0.016,-0.401],[0.039,0.135],[0.048,0.043],[0.198,0.007],[-0.256,-0.149],[0.155,0.047],[-0.178,0.437],[-0.061,-0.052],[-0.039,-0.128],[0.036,-0.169],[-0.03,0.059],[-0.018,0.135],[0.381,0.074],[0,0.115],[-0.028,-0.026],[-0.215,0.03],[-0.067,-0.132],[0.042,0.004],[-0.091,0.384],[0.043,-0.181],[-0.108,0.083],[0.148,0.048],[-0.026,-0.09],[-0.085,-0.03]]},{"id":"L3","raw":"bhaisaab 😂 colored fibreboard ₹6,750 ✅ bro bffr 🔥 janab tashweesh nakko 🙌","expected":"bhaisaab 😂 colored fibreboard ₹6,750 ✅ bro bffr 🔥 janab tashweesh nakko 🙌","required":false,"offsets":[[-0.384,0.164],[-0.064,0.009],[-0.069,0.176],[0.1,-0.002],[-0.017,0.087],[-0.173,-0.162],[0.414,-0.137],[0.186,0.149],[0.066,-0.185],[-0.024,-0.24],[0.217,0.106],[0.076,0.097],[-0.432,0.03],[-0.226,-0.059],[-0.141,0.008],[0.086,-0.062],[-0.099,-0.056],[-0.192,-0.169],[-0.062,0.372],[-0.002,-0.07],[-0.042,-0.202],[0.047,-0.105],[0.275,-0.053],[-0.205,-0.039],[-0.385,-0.151],[0,0.058],[-0.051,-0.076],[-0.025,0.139],[-0.064,-0.135],[0.04,-0.251],[-0.043,-0.404],[0.115,0.002],[0.053,0.15],[0.108,0.052],[0.223,0.176],[0.058,-0.018],[-0.045,0.396],[-0.128,0.104],[-0.003,0.026],[-0.033,0.129],[0.062,-0.025],[0.003,-0.02],[-0.04,-0.409],[-0.097,0.155],[0.124,-0.12],[-0.015,-0.061],[-0.188,-0.246],[-0.272,0.189],[0.375,-0.035],[-0.129,0.075],[-0.037,-0.01],[0,0.062],[-0.187,0.18],[0.098,0.076],[0.021,-0.387],[0.039,0.175],[-0.018,-0.192],[-0.084,-0.014],[0.008,-0.016],[-0.056,0.088],[0.373,0.285],[0.129,-0.259],[0.027,0.262],[-0.014,0.099],[0.116,0.099],[0.142,0.13],[-0.197,-0.434],[0.079,-0.091],[0.242,0.268],[-0.103,0.021],[0.087,0.098],[-0.09,0.12],[-0.005,0.384]]}],"corrections":[{"id":"C1","raw":"the coluor of the aluminiumm panel and the fibreboad should be checked before the labellng and signallng report is final because the school counsellorr needs the analysd results for the defence team ","expected":"the colour of the aluminium panel and the fibreboard should be checked before the labelling and signalling report is final because the school counsellor needs the analysed results for the defence team ","required":true,"offsets":[[-0.439,0.015],[-0.081,0.096],[0.103,-0.189],[0.206,-0.154],[-0.016,-0.135],[0.034,-0.057],[-0.418,-0.039],[-0.05,0.197],[-0.003,-0.123],[0.074,-0.112],[-0.206,-0.268],[0.007,0.238],[0.387,-0.01],[-0.16,0.086],[0.099,0.15],[-0.054,-0.277],[0.18,-0.2],[0.096,-0.17],[0.013,-0.371],[-0.056,0.155],[0.133,0.189],[-0.154,0.018],[-0.081,-0.184],[0.165,-0.023],[0.204,0.394],[-0.119,0.088],[-0.116,0.175],[0.255,-0.11],[0.247,-0.056],[-0.069,-0.009],[0.023,0.412],[-0.213,0.037],[-0.139,-0.109],[-0.022,0.092],[-0.077,0.005],[-0.183,-0.107],[-0.438,0.038],[0.09,0.173],[-0.078,-0.007],[0.181,-0.233],[-0.201,-0.011],[-0.075,0.049],[0.436,-0.086],[-0.08,0.001],[0.107,0.005],[-0.119,-0.201],[-0.262,0.211],[-0.095,0.056],[0.022,-0.404],[-0.12,-0.041],[0.04,-0.045],[0.077,-0.199],[0.111,0.207],[-0.086,-0.042],[0.091,-0.375],[-0.013,-0.117],[0.084,-0.139],[0.199,0.079],[0.106,0.022],[0.086,-0.129],[-0.425,0.101],[0.124,0.143],[0.111,-0.112],[0.028,-0.233],[-0.197,0.085],[-0.146,0.259],[0.395,-0.189],[0.015,-0.012],[0.009,-0.034],[-0.017,0.031],[-0.147,0.085],[0.163,0.225],[-0.375,0.008],[0.172,-0.15],[-0.228,-0.263],[0.155,-0.038],[0.213,-0.046],[0.132,0.072],[-0.416,0.086],[-0.039,-0.258],[0.09,-0.036],[-0.01,0.018],[0.197,-0.014],[0.06,-0.07],[-0.379,0.007],[0.102,-0.043],[-0.101,0.083],[0.042,-0.195],[-0.031,-0.109],[-0.088,-0.033],[0.399,0.007],[-0.074,0],[0.05,0.2],[-0.195,-0.045],[-0.027,-0.174],[0.025,-0.175],[-0.066,0.37],[-0.078,-0.17],[0.093,0.08],[-0.064,-0.046],[0.176,0.129],[-0.021,0.06],[-0.403,0.086],[0.04,-0.061],[0.17,-0.107],[-0.134,-0.052],[0.073,-0.071],[-0.068,0.234],[0.085,-0.391],[0.159,0.015],[0.036,0.024],[0.045,-0.163],[-0.107,0.102],[0.13,0.09],[-0.077,0.428],[0.076,0.134],[0.025,-0.081],[0.084,0.144],[0.045,-0.072],[0.066,0.069],[0.065,-0.417],[0.168,0.148],[0.039,0.018],[0.169,-0.149],[-0.008,-0.197],[-0.009,-0.132],[-0.437,-0.169],[0.072,-0.056],[0.263,-0.038],[-0.015,-0.057],[0.185,0.083],[0.257,0.199],[-0.094,-0.438],[0.102,-0.203],[-0.156,-0.098],[0.033,-0.073],[0.191,0.138],[0.147,0.166],[0.011,0.387],[0.046,-0.154],[0.219,0.024],[-0.043,-0.1],[0.057,-0.069],[0.086,0.039],[0.028,-0.404],[-0.013,-0.182],[-0.114,-0.2],[0.082,0.118],[-0.158,-0.125],[-0.077,-0.135],[0.071,-0.411],[-0.255,-0.021],[-0.01,-0.076],[0.031,-0.023],[0.1,0.06],[-0.075,-0.064],[-0.001,-0.383],[-0.064,0.234],[-0.038,0.228],[0.089,0.138],[-0.224,0.134],[-0.112,-0.146],[-0.381,0.136],[0.157,-0.171],[-0.06,-0.129],[0.034,-0.149],[0.091,-0.04],[0.115,-0.27],[-0.1,-0.39],[0.171,0.086],[0.002,0.187],[0.101,-0.22],[-0.119,0.017],[0.091,0.2],[0.113,-0.386],[0.008,-0.261],[0.007,-0.126],[-0.064,-0.21],[-0.053,0.029],[-0.174,0.116],[0.41,0.077],[-0.163,-0.202],[-0.05,0.061],[0.022,-0.022],[-0.022,-0.086],[-0.032,0.12],[-0.156,0.436],[-0.231,-0.04],[0.005,-0.055],[0.003,0.068],[0.02,0.143],[0.044,0.177],[0.418,-0.051],[0.047,0.019],[0.05,0.083],[-0.061,-0.108],[-0.091,-0.076],[0.025,0.04],[-0.403,-0.048]],"acceptable_variant_note":"Dialect targets may have valid British/US alternatives; exact requested whole passage still distinct from acceptable word-level variants."},{"id":"C2","raw":"janab thodi ehtiyaat bhai aajich QA_616 and GPU_01 need the new serializd file and the optmized layout for ₹6,750 so please send the normlised data to qa616@example.org before the final reccomendation ","expected":"janab thodi ehtiyaat bhai aajich QA_616 and GPU_01 need the new serialized file and the optimized layout for ₹6,750 so please send the normalized data to qa616@example.org before the final recommendation ","required":true,"offsets":[[0.064,-0.37],[0,0.26],[0.039,0.011],[0.156,-0.269],[-0.044,-0.019],[0.064,0.279],[0.106,-0.42],[-0.223,0.057],[0.18,-0.039],[-0.024,-0.038],[-0.182,0.105],[0.048,0.133],[-0.139,0.407],[-0.188,0.145],[0.21,-0.033],[-0.035,0.032],[-0.207,-0.117],[0.061,0.263],[-0.434,-0.077],[-0.025,-0.036],[0.072,0.192],[-0.236,0.066],[-0.148,-0.006],[-0.035,0.159],[0.429,-0.187],[0.133,-0.064],[-0.19,-0.026],[-0.105,-0.089],[-0.23,-0.002],[0.135,-0.196],[0.413,0.003],[0.075,0.147],[0.141,0.077],[-0.142,-0.1],[-0.083,-0.02],[0.034,0.099],[0.405,-0.08],[0.115,0.155],[0.005,-0.034],[-0.082,0.079],[-0.091,-0.081],[0.179,-0.027],[0.098,0.406],[0.061,0.105],[0.042,0.202],[-0.16,-0.287],[0.065,0.056],[0.204,0.018],[-0.404,-0.034],[-0.144,-0.102],[0.002,0.148],[0.258,-0.108],[0.167,0.119],[-0.007,-0.025],[0.118,-0.38],[0.095,-0.053],[-0.097,0.087],[0.016,0.081],[-0.141,-0.214],[0.048,0.091],[0.062,0.415],[0.034,0.076],[0.151,0.05],[0.024,-0.051],[0.066,0.003],[-0.147,0.053],[0.43,-0.002],[0.051,-0.196],[0.236,0.028],[-0.091,-0.257],[0.035,-0.07],[-0.027,0.205],[-0.032,-0.43],[0.032,-0.098],[-0.152,0.084],[0.057,-0.101],[0.021,-0.069],[-0.202,0.194],[0.429,-0.032],[-0.019,-0.024],[0.168,-0.224],[-0.08,0.107],[-0.023,-0.078],[-0.225,0.086],[-0.432,-0.022],[0.015,-0.015],[0.232,0.142],[0.017,-0.14],[-0.109,0.135],[-0.046,-0.038],[-0.03,0.391],[-0.272,0],[-0.064,0.025],[-0.018,0.001],[-0.055,-0.105],[0.232,-0.051],[0.214,-0.392],[0.14,0.114],[0.057,0.106],[0.057,-0.03],[-0.266,0.07],[0.062,-0.094],[0,0.394],[0.054,-0.144],[-0.155,0.072],[0.15,0.137],[0,-0.047],[0.018,-0.079],[-0.079,0.407],[0.022,-0.019],[-0.058,-0.022],[0.016,-0.024],[0.005,-0.193],[-0.07,-0.134],[-0.155,0.41],[-0.093,-0.004],[0.13,-0.097],[-0.116,-0.05],[0.018,-0.224],[0.147,-0.014],[-0.382,-0.009],[0.007,-0.125],[0.269,0.008],[-0.057,0.053],[0.175,-0.06],[0.048,-0.089],[0.062,0.379],[0.197,-0.151],[-0.045,0.049],[-0.038,-0.035],[-0.045,-0.069],[-0.029,-0.15],[0.41,-0.149],[0.27,0.152],[-0.023,-0.19],[0.196,-0.074],[0.168,0.002],[-0.076,-0.09],[-0.393,-0.077],[0.091,-0.149],[0.051,0.067],[-0.062,0.086],[-0.038,-0.06],[-0.047,0.055],[0.439,-0.059],[0.01,0.097],[-0.154,0.164],[0.054,-0.037],[0.143,0.081],[0.017,0.068],[0.034,-0.421],[-0.014,0.163],[0.056,-0.097],[-0.009,0.128],[0.094,-0.065],[-0.161,-0.105],[0.393,0.081],[0.073,0.091],[-0.008,0.114],[-0.077,-0.038],[-0.004,-0.012],[0.065,-0.111],[0.046,0.439],[0.022,0.146],[-0.024,-0.088],[-0.074,-0.24],[-0.07,-0.249],[0.038,-0.11],[-0.027,0.432],[0.187,0.196],[-0.112,0.024],[-0.104,-0.001],[-0.17,0.238],[-0.07,-0.111],[-0.391,0.154],[0.013,0.06],[0.097,0.093],[0.063,-0.127],[0.141,0.04],[0.278,0.008],[-0.018,0.388],[-0.054,0.182],[-0.209,-0.009],[-0.042,0.263],[0.063,-0.021],[-0.027,0.066],[-0.184,-0.425],[0.139,-0.1],[0.026,-0.004],[-0.013,-0.072],[-0.054,0.11],[-0.057,-0.034],[0.41,0.015],[0.021,0.091],[-0.014,0.158],[0.014,-0.128],[0.208,-0.065],[0.003,-0.026],[-0.158,0.378],[-0.082,0.161],[0.05,-0.141]],"acceptable_variant_note":"Dialect targets may have valid British/US alternatives; exact requested whole passage still distinct from acceptable word-level variants."},{"id":"C3","raw":"bhaisaab 😂 please check the labellng and the optmized layout for ₹6,750 before the analysd report ✅ ","expected":"bhaisaab 😂 please check the labelling and the optimized layout for ₹6,750 before the analysed report ✅ ","required":false,"offsets":[[-0.417,-0.125],[-0.107,-0.159],[0.156,0.096],[0.037,-0.071],[-0.038,0.137],[-0.079,0.073],[-0.14,0.419],[0.255,0.05],[0.187,-0.126],[0.033,0.029],[-0.033,0.125],[-0.143,-0.169],[0.392,0.071],[0.213,0.004],[-0.016,-0.168],[0.162,0.074],[-0.08,-0.019],[0.189,0.134],[0.143,-0.373],[-0.027,-0.262],[-0.054,0.126],[0.146,-0.173],[-0.116,-0.234],[0.038,0.038],[0.006,0.414],[-0.018,0.041],[-0.236,-0.015],[-0.069,-0.058],[-0.187,-0.014],[0.057,0.012],[0.38,-0.151],[-0.127,-0.068],[0.034,-0.154],[-0.12,-0.034],[0.206,0.003],[0.05,0.02],[-0.389,0.227],[-0.235,-0.031],[0.054,0.111],[-0.038,0.116],[-0.132,0.047],[-0.094,-0.116],[-0.097,0.425],[0.087,-0.22],[-0.19,-0.138],[-0.075,-0.109],[-0.088,0.09],[-0.081,0.167],[-0.412,-0.099],[0.009,-0.094],[-0.042,0.202],[0.159,0.013],[-0.136,-0.085],[0.023,-0.029],[0.423,-0.088],[-0.115,0.009],[-0.049,0.007],[-0.003,0.187],[0.09,-0.231],[-0.078,-0.114],[0.374,-0.257],[0.103,-0.089],[0.015,0.189],[-0.2,0.161],[-0.14,-0.042],[0.005,0.148],[0.438,-0.066],[-0.02,0.043],[-0.059,0.018],[-0.034,0.117],[0.024,0.134],[0.129,-0.095],[-0.381,-0.297],[0.098,-0.113],[0.108,0.185],[-0.161,-0.039],[-0.046,-0.045],[0.047,0.089],[-0.137,0.384],[-0.145,0.042],[-0.051,0.052],[0.208,-0.002],[-0.043,-0.015],[0.064,-0.091],[0.144,0.37],[-0.025,-0.182],[-0.027,0.166],[0.127,-0.095],[0.001,-0.249],[0.152,0.056],[-0.115,0.383],[-0.089,0.091],[0.014,0.024],[0.112,0.117],[-0.083,-0.011],[0.05,-0.134],[0.437,0.012],[0.236,0.186],[0.098,-0.092],[0.026,-0.134]],"acceptable_variant_note":"Dialect targets may have valid British/US alternatives; exact requested whole passage still distinct from acceptable word-level variants."}]}
"""#
    private func dataset()throws->Hard16SpeedDataset {try JSONDecoder().decode(Hard16SpeedDataset.self,from:Data(datasetJSON.utf8))}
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
        print("SYNAPSE_HARD16_PACED seed=\(data.schedule.seed) intervals=\(data.schedule.intervals_ms) holdMS=\(data.schedule.hold_ms)")
        var sumChars=0,sumSeconds=0.0,sumEvents=0,exactLiterals=0,literalCount=0,exactCorrections=0,correctionCount=0,protectedWrong=0,geometryMistakes=0
        for (index,row) in all.enumerated() {
            let correcting=index>=data.literals.count
            let raw=Array(row.raw)
            XCTAssertEqual(row.offsets.count,raw.count)
            let missing=raw.filter{ c in
                !(c.isASCII && c.isLetter) && !pages.contains(where:{spec.keys(for:$0).contains{$0.label==String(c)}})
            }
            if !missing.isEmpty {
                print("SYNAPSE_HARD16_PACED case=\(row.id) UNSUPPORTED missing=\(missing)");continue
            }
            let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
            defer{defaults.removePersistentDomain(forName:suite)}
            let profile=LocalProfile(defaults)
            profile.value.correct=correcting;profile.value.learn=false
            profile.value.options.capitalize=false;profile.value.options.period=false
            profile.value.options.adapt=false
            let board=KeyboardViewController(),doc=Hard16SpeedProxy()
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
            print("SYNAPSE_HARD16_PACED case=\(row.id) raw_chars=\(raw.count) delivered_chars=\(nPrintable) modifier_events=\(nEvents-nPrintable) elapsed=\(elapsed) WPM=\(actualWPM) eventWPM=\(eventWPM) actualMeanDownIntervalMS=\(average) callback_p95_ms=\(p95) geometry_misses=\(mistakes) selected_distance=\(distance(selected,row.raw)) final_target_distance=\(distance(result,row.expected)) exact=\(good) required=\(row.required)")
            print("SYNAPSE_HARD16_PACED_TEXT \(row.id) raw=\(row.raw) selected=\(selected) intended=\(row.expected) actual=\(result)")
        }
        print("SYNAPSE_HARD16_PACED aggregate chars=\(sumChars) events=\(sumEvents) elapsed=\(sumSeconds) actualWPM=\(Double(sumChars)*12/sumSeconds) literals=\(exactLiterals)/\(literalCount) corrections=\(exactCorrections)/\(correctionCount) protected_wrong=\(protectedWrong) geometry_misses=\(geometryMistakes)")
    }

}
