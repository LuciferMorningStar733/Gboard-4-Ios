import XCTest
import UIKit
@testable import GlassBoard

private struct Hard17SpeedDataset:Decodable {
    struct Schedule:Decodable {let seed:Int;let intervals_ms:[Double];let hold_ms:Double}
    struct Row:Decodable {let id:String;let raw:String;let expected:String;let required:Bool;let offsets:[[Double]]}
    let schedule:Schedule
    let literals:[Row]
    let corrections:[Row]
}
@MainActor
private final class Hard17SpeedProxy:NSObject,UITextDocumentProxy {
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
final class Hard17PacedProbe:XCTestCase {
    // Independent frozen holdout 17; injected callbacks, not
    // hardware touch sensing/actual haptic or screen-render timestamps.
    private let datasetJSON = #"""
{"schedule":{"seed":260101,"intervals_ms":[60,70,110,180,247],"mean_ms":133.4,"ideal_wpm":89.955,"hold_ms":22,"rotate_by_case_index":true,"offset_scale":"visible key width/height","mode_and_shift_offsets":[0,0]},"literals":[{"id":"L1","raw":"the coroutine and the allocator share a callback while the quantizer computes the covariance and the demultiplexer updates the signal because the optocoupler and the rectifier need a stable transceiver before testing","expected":"the coroutine and the allocator share a callback while the quantizer computes the covariance and the demultiplexer updates the signal because the optocoupler and the rectifier need a stable transceiver before testing","required":true,"offsets":[[-0.163,0.405],[0.229,0.085],[-0.22,-0.119],[-0.114,0.109],[0.042,0.144],[0.065,0.092],[0.416,0.097],[-0.019,-0.023],[0.225,-0.039],[0.004,-0.076],[0.004,0.201],[0.185,-0.196],[0.024,0.426],[-0.014,0.214],[0.06,0.082],[-0.095,0.13],[0.164,-0.061],[0.15,-0.143],[-0.091,-0.373],[-0.024,-0.075],[0.036,-0.082],[-0.176,-0.119],[0.09,-0.065],[-0.012,0.208],[0.022,0.371],[0.188,0.185],[0.014,-0.068],[-0.239,0.103],[0.064,0.002],[0.046,0.011],[-0.405,0.135],[-0.026,0.175],[0.066,0.166],[0.129,-0.277],[0.15,0.09],[0.163,0.072],[-0.421,-0.01],[0.238,0.009],[0.072,-0.034],[-0.071,0.026],[-0.115,0.067],[-0.004,0.096],[0.428,0],[0.064,-0.176],[-0.202,0.19],[-0.169,-0.022],[-0.046,0.141],[-0.057,0.226],[0.433,0.01],[-0.128,-0.063],[-0.079,-0.055],[-0.117,-0.118],[0.028,0.117],[0.072,-0.001],[0.391,0.054],[0.012,0.1],[0.012,-0.055],[0.148,-0.16],[0.141,-0.027],[0.084,0.119],[0.374,-0.226],[-0.02,-0.001],[-0.137,0.002],[-0.156,-0.014],[-0.028,-0.09],[-0.154,0.228],[-0.399,-0.012],[0.173,-0.094],[0.025,0.202],[0.224,-0.019],[-0.056,0.071],[0.131,0.228],[-0.418,0.166],[-0.004,-0.085],[-0.174,-0.102],[0.109,0.102],[-0.006,-0.048],[0.219,0.177],[0.031,-0.419],[-0.113,-0.173],[-0.035,0.126],[-0.188,0.108],[-0.138,-0.171],[-0.165,-0.084],[0.065,-0.377],[0.023,-0.047],[0.148,0.073],[-0.162,-0.176],[0.046,-0.022],[0.113,0.077],[0.4,0.116],[-0.142,-0.006],[0.041,0.163],[0.087,-0.227],[-0.198,0.15],[-0.071,-0.045],[0.435,-0.229],[0.032,0.125],[-0.009,0.222],[-0.034,-0.002],[-0.155,-0.029],[-0.021,0.133],[-0.438,-0.096],[0.101,0.086],[0.161,0.226],[-0.055,0.025],[-0.097,0.029],[0.051,0.253],[0.435,-0.047],[-0.113,-0.116],[-0.067,-0.161],[0.06,0.08],[-0.024,0.05],[0.074,0.187],[-0.03,0.399],[0.031,-0.083],[-0.106,0.196],[0.177,0.123],[0.137,0.288],[-0.186,0],[-0.426,0.113],[-0.008,-0.065],[0.079,-0.019],[-0.174,0.019],[0.046,0.076],[-0.081,-0.057],[0.183,-0.403],[0.015,0.022],[-0.067,-0.12],[0.181,0.194],[-0.226,0.167],[0.081,0.099],[-0.051,0.436],[-0.004,0.043],[0.126,-0.233],[-0.015,0.023],[0.014,0.116],[-0.004,0.119],[0.427,-0.058],[-0.126,-0.237],[0.093,-0.004],[0.172,0.091],[-0.19,0.16],[-0.124,0.008],[0.406,-0.13],[0.095,-0.281],[0.254,-0.159],[0.102,-0.144],[0.259,0.096],[-0.009,0.186],[0.426,0.015],[-0.015,-0.103],[-0.179,0.005],[0.147,-0.077],[0.126,0.236],[0.05,-0.069],[-0.392,0.12],[-0.157,0.018],[0.026,-0.08],[0.037,-0.01],[-0.222,0.09],[0.104,0.016],[0.153,-0.426],[0.131,0.021],[0.246,0.114],[0.092,0.078],[-0.072,0.262],[0.015,-0.133],[0.377,-0.11],[-0.137,0.16],[0.196,0.202],[0.005,0.115],[-0.087,-0.058],[-0.061,0.162],[0.231,0.398],[-0.23,-0.081],[-0.259,0.101],[-0.033,-0.153],[0.197,0.245],[-0.093,0.095],[0.378,-0.011],[-0.093,-0.016],[-0.257,0.276],[0.042,0.007],[-0.145,0.004],[-0.045,0.087],[0.389,-0.01],[-0.123,-0.117],[0.061,0.013],[-0.083,0.09],[0.205,-0.195],[0.032,-0.228],[0.004,0.384],[-0.15,0.055],[-0.014,0.015],[-0.036,0.076],[0.178,0.108],[-0.111,-0.006],[0.412,-0.223],[0.041,-0.009],[0.227,-0.03],[0.036,-0.018],[0.175,0.259],[-0.115,0.201],[-0.042,0.414],[-0.056,-0.202],[-0.213,-0.055],[0.035,-0.013],[-0.042,0.111],[0.156,-0.009],[0.141,0.406],[0.126,-0.058],[0.009,-0.129],[-0.061,0.059],[-0.005,-0.096],[0.074,0.008]]},{"id":"L2","raw":"Miyan chaiwala! QA_617, RFC_8032, Ed25519, X509 cert, ₹8,950 & 20% reserve; xcframework + OpenSSL at qa617@example.org, /var/tmp/core. bro poggers, bhai qeemat batao.","expected":"Miyan chaiwala! QA_617, RFC_8032, Ed25519, X509 cert, ₹8,950 & 20% reserve; xcframework + OpenSSL at qa617@example.org, /var/tmp/core. bro poggers, bhai qeemat batao.","required":true,"offsets":[[0.374,0.249],[0.048,0.278],[0.062,0.15],[-0.054,-0.224],[0.027,-0.181],[-0.012,0.13],[0.102,0.387],[-0.119,-0.057],[-0.247,-0.17],[0.128,-0.025],[0.006,-0.049],[0.071,0.016],[-0.403,-0.138],[0.212,0.192],[0.084,-0.039],[0.091,0.056],[-0.224,0.214],[0.079,-0.009],[-0.393,0.003],[-0.103,-0.224],[0.028,-0.224],[-0.22,-0.1],[-0.038,0.017],[-0.059,-0.085],[0.198,-0.41],[-0.04,0.04],[-0.015,0.046],[0.192,0.095],[-0.04,-0.162],[0.173,0.022],[0.38,-0.01],[-0.189,-0.032],[-0.058,-0.086],[-0.107,0.042],[0.137,-0.075],[-0.099,0.064],[0.387,0.037],[0.075,-0.044],[-0.138,0.119],[-0.098,0.005],[0.088,0.056],[-0.194,-0.153],[-0.426,-0.002],[-0.12,-0.049],[-0.152,-0.013],[-0.174,0.147],[-0.108,0.009],[0.114,0.202],[-0.392,-0.081],[0.098,-0.009],[0.118,0.212],[-0.107,0.041],[0.046,-0.005],[0.12,-0.003],[0.396,-0.086],[-0.079,-0.105],[-0.022,0.149],[-0.082,0.081],[-0.072,0.044],[0.091,-0.007],[-0.438,-0.088],[0.228,-0.041],[0.039,-0.074],[0.172,0.002],[0.06,0.066],[0.276,0.028],[-0.419,0.139],[0.229,-0.177],[-0.07,0.103],[-0.021,0.247],[0.01,-0.023],[0.019,-0.045],[0.051,-0.436],[-0.002,0.126],[-0.042,-0.111],[0.019,-0.067],[-0.119,0.284],[0.18,0.005],[-0.163,-0.37],[-0.054,-0.26],[-0.179,-0.234],[-0.022,-0.062],[0.113,-0.013],[0.003,0.114],[0.417,-0.183],[-0.003,-0.191],[-0.01,0.145],[-0.046,-0.218],[-0.003,0.119],[-0.051,0.001],[0.402,0.14],[-0.172,0.077],[-0.005,0.217],[0.102,0.137],[0.108,0.018],[-0.026,0.009],[-0.108,0.382],[-0.007,0.117],[0.227,0.073],[0.143,0.09],[0.004,0.065],[0.029,0.145],[-0.413,0.068],[0.163,0.17],[-0.158,0.176],[-0.021,0.115],[-0.05,-0.025],[-0.129,-0.025],[-0.066,0.407],[-0.145,0.087],[-0.088,-0.006],[0.094,-0.056],[0.074,0.092],[0.266,-0.012],[0.384,0.023],[-0.252,-0.116],[0.134,0.098],[0.049,0.111],[-0.05,0.183],[-0.056,-0.153],[0.005,0.399],[0.051,-0.054],[0.06,-0.019],[0.256,0.104],[0.066,0.029],[0.056,-0.036],[0.128,-0.371],[0.06,-0.098],[-0.016,0.139],[0.217,0.209],[-0.065,0.008],[-0.017,-0.016],[0.42,0.173],[0.003,0.171],[0.046,-0.018],[0.014,-0.142],[-0.188,-0.117],[-0.076,0.04],[0.373,-0.096],[-0.053,0.019],[-0.017,0.08],[0.058,0.087],[-0.252,0.088],[0.052,-0.036],[0.416,0.054],[-0.079,0.057],[-0.004,0.175],[0.116,-0.296],[0.22,0.273],[0.103,-0.069],[0.139,-0.42],[-0.064,0.093],[-0.138,-0.236],[-0.167,0.047],[-0.169,0.025],[-0.065,-0.071],[0.007,0.424],[0.063,0.077],[0.204,0.044],[0.101,0.033],[-0.068,-0.039],[0.139,-0.177],[0.43,-0.143],[0.033,0.013],[0.035,-0.008],[0,-0.121]]},{"id":"L3","raw":"chaiwala 😂 bro poggers 🔥 QA_617 ₹8,950 ✅ qeemat batao 🙌","expected":"chaiwala 😂 bro poggers 🔥 QA_617 ₹8,950 ✅ qeemat batao 🙌","required":false,"offsets":[[-0.009,0.426],[0.156,0.064],[-0.214,-0.068],[0.178,0.107],[0.004,-0.17],[0.242,0.009],[0.426,-0.284],[-0.098,0.21],[-0.081,-0.198],[-0.004,-0.175],[-0.098,-0.017],[0.012,-0.069],[-0.39,0.257],[-0.101,-0.092],[-0.009,-0.236],[0.031,0.228],[0.148,-0.041],[-0.084,0.137],[0.389,-0.172],[-0.021,-0.218],[-0.119,-0.163],[0.036,0.078],[0.001,0.114],[-0.25,-0.21],[-0.43,-0.02],[0.184,-0.132],[0.055,0.092],[0.025,0.021],[0.265,-0.162],[0.081,-0.13],[0.382,0.128],[-0.023,0.019],[-0.011,-0.172],[-0.002,-0.04],[0.142,0.212],[-0.004,-0.152],[0.399,-0.04],[-0.02,0.048],[0.056,-0.093],[0.035,0.09],[-0.246,-0.191],[0.012,-0.085],[0.024,-0.425],[-0.044,-0.056],[0.004,-0.014],[0.009,-0.203],[-0.237,-0.102],[0.096,-0.176],[-0.009,-0.383],[-0.158,0.052],[0.212,0.053],[-0.162,0.048],[-0.074,-0.132],[0.158,-0.122],[-0.004,-0.423]]}],"corrections":[{"id":"C1","raw":"the corutine calls the allocatior and the dispatchre checks the quantizre because the transceivre and the rectifire need a stable demodulaton before the final covaraince test can begin ","expected":"the coroutine calls the allocator and the dispatcher checks the quantizer because the transceiver and the rectifier need a stable demodulation before the final covariance test can begin ","required":true,"offsets":[[-0.419,-0.113],[-0.045,0.132],[-0.05,0.123],[0.088,0.02],[0.068,-0.118],[-0.085,0.055],[-0.392,0.153],[0.005,-0.129],[-0.084,0.198],[-0.091,0.005],[-0.052,0.125],[0.034,0.115],[-0.378,-0.024],[-0.168,0.195],[0.155,0.105],[-0.041,0.046],[-0.136,-0.006],[0.048,-0.148],[0.397,-0.157],[0.094,-0.044],[-0.017,-0.017],[-0.221,0.091],[0.052,0.102],[0.017,0.032],[-0.154,0.412],[-0.029,0.015],[-0.048,0.107],[-0.081,0.005],[0.016,-0.057],[0.022,-0.172],[0.42,0.051],[0.199,-0.184],[0.081,-0.112],[0.113,0.075],[0.057,0.065],[0.061,0.105],[0.067,0.373],[-0.134,0.001],[-0.216,0.002],[-0.102,-0.124],[-0.136,0.079],[0.087,-0.011],[-0.027,0.419],[0.045,0.043],[-0.134,0.28],[0.141,-0.126],[0.19,0.166],[0.076,0.058],[0.414,0.061],[-0.038,-0.017],[0.034,0.09],[0.186,-0.13],[0.072,-0.137],[-0.059,-0.062],[-0.123,0.405],[-0.177,-0.04],[0.186,0.077],[0.156,0.097],[-0.013,0.109],[0.259,-0.113],[-0.388,0.03],[0.066,-0.045],[0.103,0.019],[0.018,0.095],[0.167,0.164],[-0.152,-0.059],[-0.391,0.097],[-0.216,0.084],[0.001,0.024],[0.007,-0.177],[-0.14,0.082],[-0.254,0.057],[0.396,-0.073],[0.179,0.078],[-0.064,0.131],[-0.073,0],[0.003,-0.227],[0.172,-0.266],[0.422,0.004],[0.017,-0.086],[-0.108,-0.228],[-0.017,0.006],[-0.061,-0.059],[0.165,-0.109],[0.428,-0.01],[0.199,0.192],[0.193,-0.066],[-0.223,-0.116],[-0.107,-0.027],[0.011,-0.245],[0.026,-0.426],[0.103,-0.133],[-0.035,-0.151],[0.036,0.21],[-0.01,0.035],[-0.169,-0.2],[-0.022,-0.375],[-0.232,0.058],[0,-0.008],[0.184,0.18],[-0.042,0.025],[0.116,0.2],[0.138,-0.41],[0.01,-0.016],[0.027,0.204],[0.166,0.016],[-0.017,-0.164],[-0.03,0.285],[0.103,0.382],[0,0.079],[0.121,-0.169],[0.155,0.124],[0.098,-0.072],[0.097,-0.081],[0.416,-0.291],[0.052,-0.011],[-0.017,-0.077],[-0.08,-0.061],[-0.104,-0.074],[0.178,-0.012],[-0.384,-0.155],[0.042,0.174],[-0.043,0.087],[0.004,0.09],[0.042,0.152],[-0.107,0.147],[-0.383,-0.203],[-0.023,-0.075],[0.23,-0.035],[-0.028,0.253],[0.137,-0.151],[0.14,0.029],[-0.001,-0.406],[-0.01,0.143],[0.071,-0.143],[0.01,-0.026],[0.024,-0.013],[0.135,-0.038],[-0.388,-0.166],[-0.154,-0.125],[0.042,-0.216],[-0.138,-0.057],[-0.063,0.097],[-0.23,-0.05],[-0.4,-0.14],[-0.221,-0.139],[0.01,0.036],[-0.255,-0.062],[-0.258,0.061],[0.153,0.19],[0.377,0.083],[0.194,-0.134],[-0.028,0.229],[0.031,0.228],[0.122,-0.155],[0.142,0.019],[0.417,-0.033],[0.083,0.087],[0.092,0.025],[-0.054,0.004],[0.109,0.02],[0.095,0.008],[0.143,-0.422],[0.091,0.138],[-0.217,0.003],[-0.057,0.017],[-0.088,-0.107],[0.162,0.103],[0.428,0.006],[0.045,-0.061],[-0.05,-0.028],[-0.203,-0.052],[-0.107,-0.088],[-0.031,-0.009],[-0.194,0.371],[-0.055,0.054],[-0.044,0.032],[-0.13,-0.135],[0.007,0.14],[0.032,0.059],[0.386,0.053],[-0.065,-0.096],[-0.211,0.033],[-0.042,0.018],[-0.031,-0.124]]},{"id":"C2","raw":"miyan chaiwala bhai qeemat batao QA_617 and RFC_8032 need the optocouplre and the derefernece fix for ₹8,950 so send qa617@example.org the new illustratoin and the final documetary report before the call ","expected":"miyan chaiwala bhai qeemat batao QA_617 and RFC_8032 need the optocoupler and the dereference fix for ₹8,950 so send qa617@example.org the new illustration and the final documentary report before the call ","required":true,"offsets":[[-0.19,-0.428],[0.108,0.01],[0.114,-0.162],[-0.014,-0.043],[-0.171,0.065],[0.004,0.043],[0.017,0.418],[-0.151,-0.192],[-0.078,-0.023],[-0.246,-0.005],[-0.217,-0.076],[0.083,0.074],[0.01,-0.424],[0.016,-0.048],[0.089,0.092],[0.163,-0.144],[-0.09,0.094],[0.097,0.01],[-0.387,-0.071],[-0.185,-0.182],[0.023,-0.134],[-0.225,0.127],[-0.256,-0.064],[-0.229,0.171],[-0.097,-0.396],[0.047,0.045],[0.124,0.038],[0.061,0.001],[-0.011,0.049],[-0.12,-0.263],[0.403,0.174],[0.091,0.017],[0.068,0.001],[-0.177,-0.086],[0.175,0.001],[-0.102,0.002],[-0.387,0.159],[0.014,0.024],[0.154,-0.003],[-0.062,0.095],[-0.007,-0.079],[-0.222,-0.174],[-0.44,0.012],[-0.022,0.025],[-0.087,0.115],[0.011,-0.031],[-0.075,0.242],[-0.174,-0.119],[0.375,-0.102],[0.148,0.175],[0.097,0.038],[0.145,-0.074],[-0.026,0.017],[0.061,0.103],[0.012,-0.406],[0.09,-0.012],[-0.025,0.015],[-0.22,0.096],[-0.013,-0.06],[-0.101,0.15],[0.007,0.387],[0.011,-0.213],[-0.136,0.189],[0,0.033],[0.146,-0.025],[-0.016,-0.13],[-0.137,0.384],[0.072,0.073],[-0.099,0.112],[-0.145,-0.154],[0.182,-0.106],[0.22,-0.168],[0.022,-0.42],[0.197,-0.216],[0.118,-0.226],[0.121,-0.128],[0.014,-0.088],[-0.035,0.143],[-0.246,0.437],[-0.175,-0.234],[-0.154,-0.092],[0.015,-0.164],[0.275,-0.164],[0.226,0.038],[0.108,0.398],[0.071,0.007],[-0.157,0.014],[0.053,0.132],[-0.153,0.152],[-0.019,0.111],[0.002,-0.396],[-0.058,0.11],[0.081,0.188],[0.032,-0.019],[0.042,-0.104],[0.104,-0.208],[0.405,-0.111],[0.034,0.045],[0.157,0.158],[-0.031,0.103],[0.015,-0.081],[0.045,0.142],[-0.435,0.052],[0.006,0.056],[-0.133,0.116],[0.081,-0.228],[0.205,0.21],[-0.058,-0.103],[-0.012,0.433],[0.018,0.162],[0.04,0.009],[-0.003,0.054],[-0.011,0.158],[0.041,-0.033],[0.403,-0.019],[-0.009,0.001],[-0.257,0.043],[-0.033,-0.125],[-0.171,0.217],[-0.034,-0.234],[-0.15,-0.407],[0.134,0.122],[-0.18,-0.141],[0.055,-0.191],[0.077,-0.137],[0.01,0.093],[-0.44,0.258],[0.172,-0.047],[-0.002,-0.082],[-0.081,-0.014],[-0.077,0.176],[0.082,-0.075],[0.398,0.134],[0.173,0.11],[-0.104,0.028],[-0.097,-0.007],[0.216,0.167],[-0.193,-0.053],[-0.037,-0.378],[-0.023,-0.082],[0.128,0.044],[-0.022,0.038],[0.005,0.077],[0.209,0.067],[0.047,0.42],[-0.108,-0.007],[-0.037,0.091],[-0.234,0.03],[-0.068,-0.081],[0.261,0.077],[0.435,0.038],[0.05,0.011],[0.238,0.021],[0.148,-0.03],[-0.01,-0.275],[0.043,0.046],[-0.036,-0.407],[-0.055,-0.127],[-0.011,-0.073],[0.154,0.182],[0.036,0.193],[0.014,0.004],[0.427,-0.056],[-0.099,0.172],[-0.039,0.167],[-0.026,-0.043],[0.019,-0.232],[-0.043,0.001],[-0.008,0.386],[-0.003,0.164],[0.091,0.003],[0.006,0.079],[-0.072,-0.064],[0.034,0.028],[-0.03,0.377],[-0.039,0.208],[0.019,0.041],[0.163,0.234],[-0.093,0.022],[0.177,-0.062],[0.436,-0.025],[-0.034,-0.011],[-0.096,0.027],[0.235,0.116],[-0.043,0.197],[0.069,0.085],[-0.411,-0.013],[0.148,-0.048],[-0.008,0.02],[-0.035,0.047],[-0.01,-0.073],[-0.103,-0.086],[0.002,0.435],[0.137,0.065],[0.041,-0.041],[0.164,0.063],[0.048,-0.053],[-0.024,0.104],[0.094,0.414],[0.091,-0.089],[-0.043,0.2],[-0.11,0.026],[-0.093,-0.028],[-0.09,0.107]]},{"id":"C3","raw":"chaiwala 😂 check the corutine and the rectifire for ₹8,950 before the covaraince test 🔥 QA_617 ✅ ","expected":"chaiwala 😂 check the coroutine and the rectifier for ₹8,950 before the covariance test 🔥 QA_617 ✅ ","required":false,"offsets":[[0.43,-0.282],[0.136,-0.007],[-0.157,-0.048],[-0.063,0.172],[-0.017,-0.165],[-0.243,-0.191],[-0.029,0.386],[0.067,-0.101],[0.249,0.219],[0.011,-0.084],[0.039,0.056],[0.211,0.146],[-0.399,-0.195],[-0.102,-0.184],[0.168,-0.218],[0.143,0.063],[-0.107,0.057],[-0.058,0.035],[-0.373,-0.008],[-0.198,-0.136],[0.13,-0.038],[-0.242,-0.074],[-0.179,0.045],[0.064,-0.136],[-0.404,0.22],[-0.111,0.19],[0.131,-0.024],[-0.012,-0.034],[-0.198,-0.153],[-0.025,0.057],[0.377,-0.007],[-0.045,0.087],[0.245,0.129],[0.129,-0.176],[0.01,-0.022],[0.08,0.143],[0.423,-0.052],[0.121,-0.061],[0.134,-0.051],[0.197,0.18],[0.025,0.187],[0.045,0.132],[0.397,0.151],[0.098,-0.174],[0.208,-0.055],[-0.095,-0.094],[-0.191,-0.092],[0.197,0.2],[0.422,0.021],[-0.066,0.074],[-0.173,-0.151],[-0.127,0.018],[-0.211,0.112],[-0.037,-0.183],[-0.409,0.16],[0.209,-0.167],[0.247,0.054],[-0.11,-0.257],[0.073,0.024],[0.013,-0.032],[-0.425,0.045],[-0.029,0.105],[0.124,0.032],[0.143,0.118],[0.084,-0.031],[-0.05,-0.057],[0.153,0.415],[-0.08,-0.015],[0.096,0.104],[0.107,-0.198],[0.064,-0.044],[-0.065,0.208],[-0.389,0.045],[0.085,0.057],[0.002,0.155],[0.039,0.183],[-0.016,-0.035],[0.023,-0.245],[-0.428,0.157],[0.238,0.2],[0.033,0.19],[0.008,-0.095],[0.157,-0.23],[0.007,-0.031],[0.055,0.421],[-0.12,-0.096],[0.073,-0.048],[-0.007,0.091],[0.082,-0.142],[0.236,-0.06],[-0.44,-0.073],[0.199,0.048],[0.136,-0.07],[0.226,0.001],[0.067,-0.094],[-0.073,-0.16],[-0.028,-0.403]]}]}
"""#
    private func dataset()throws->Hard17SpeedDataset {try JSONDecoder().decode(Hard17SpeedDataset.self,from:Data(datasetJSON.utf8))}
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
        print("SYNAPSE_HARD17_PACED seed=\(data.schedule.seed) intervals=\(data.schedule.intervals_ms) holdMS=\(data.schedule.hold_ms)")
        var sumChars=0,sumSeconds=0.0,sumEvents=0,exactLiterals=0,literalCount=0,exactCorrections=0,correctionCount=0,protectedWrong=0,geometryMistakes=0
        for (index,row) in all.enumerated() {
            let correcting=index>=data.literals.count
            let raw=Array(row.raw)
            XCTAssertEqual(row.offsets.count,raw.count)
            let missing=raw.filter{ c in
                !(c.isASCII && c.isLetter) && !pages.contains(where:{spec.keys(for:$0).contains{$0.label==String(c)}})
            }
            if !missing.isEmpty {
                print("SYNAPSE_HARD17_PACED case=\(row.id) UNSUPPORTED missing=\(missing)");continue
            }
            let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
            defer{defaults.removePersistentDomain(forName:suite)}
            let profile=LocalProfile(defaults)
            profile.value.correct=correcting;profile.value.learn=false
            profile.value.options.capitalize=false;profile.value.options.period=false
            profile.value.options.adapt=false
            let board=KeyboardViewController(),doc=Hard17SpeedProxy()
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
            print("SYNAPSE_HARD17_PACED case=\(row.id) raw_chars=\(raw.count) delivered_chars=\(nPrintable) modifier_events=\(nEvents-nPrintable) elapsed=\(elapsed) WPM=\(actualWPM) eventWPM=\(eventWPM) actualMeanDownIntervalMS=\(average) callback_p95_ms=\(p95) geometry_misses=\(mistakes) selected_distance=\(distance(selected,row.raw)) final_target_distance=\(distance(result,row.expected)) exact=\(good) required=\(row.required)")
            print("SYNAPSE_HARD17_PACED_TEXT \(row.id) raw=\(row.raw) selected=\(selected) intended=\(row.expected) actual=\(result)")
        }
        print("SYNAPSE_HARD17_PACED aggregate chars=\(sumChars) events=\(sumEvents) elapsed=\(sumSeconds) actualWPM=\(Double(sumChars)*12/sumSeconds) literals=\(exactLiterals)/\(literalCount) corrections=\(exactCorrections)/\(correctionCount) protected_wrong=\(protectedWrong) geometry_misses=\(geometryMistakes)")
    }

}
