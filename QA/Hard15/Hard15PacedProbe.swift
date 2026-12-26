import XCTest
import UIKit
@testable import GlassBoard

private struct Hard15SpeedDataset:Decodable {
    struct Schedule:Decodable {let seed:Int;let intervals_ms:[Double];let hold_ms:Double}
    struct Row:Decodable {let id:String;let raw:String;let expected:String;let required:Bool;let offsets:[[Double]]}
    let schedule:Schedule
    let literals:[Row]
    let corrections:[Row]
}
@MainActor
private final class Hard15SpeedProxy:NSObject,UITextDocumentProxy {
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
final class Hard15PacedProbe:XCTestCase {
    // Independent frozen holdout 15; injected callbacks, not
    // hardware touch sensing/actual haptic or screen-render timestamps.
    private let datasetJSON = #"""
{"schedule":{"seed":260099,"intervals_ms":[60,70,110,180,247],"mean_ms":133.4,"ideal_wpm":89.955,"hold_ms":22,"rotate_by_case_index":true,"offset_scale":"visible key width/height","mode_and_shift_offsets":[0,0]},"literals":[{"id":"L1","raw":"miyan hao arey nako tension kaiko itna bolra hai bhai khallas karra kaam fatafat the wireguard tunnel and the filesystem are stable and the team says this sidequest is pure brainrot but tomorrow apna sukoon","expected":"miyan hao arey nako tension kaiko itna bolra hai bhai khallas karra kaam fatafat the wireguard tunnel and the filesystem are stable and the team says this sidequest is pure brainrot but tomorrow apna sukoon","required":true,"offsets":[[-0.217,-0.415],[-0.026,0.078],[-0.017,0.073],[0.115,0.221],[-0.005,0.004],[-0.049,0.067],[0.401,-0.026],[0.089,0.17],[-0.102,-0.112],[0.235,-0.138],[-0.08,-0.19],[-0.146,-0.095],[0.406,0.017],[-0.049,-0.074],[0.129,0.08],[-0.002,0.21],[-0.094,-0.079],[0.232,0.103],[-0.214,0.41],[-0.194,-0.146],[0.115,-0.082],[-0.006,-0.011],[-0.147,-0.151],[-0.001,-0.133],[-0.042,0.381],[-0.001,0.229],[0.172,0.172],[-0.049,-0.112],[-0.1,-0.021],[-0.056,-0.119],[0.131,-0.403],[-0.138,-0.127],[0.033,-0.101],[0.038,-0.084],[-0.127,0.043],[0.198,0.035],[0.402,0.02],[0.032,-0.108],[0.028,-0.143],[-0.149,0.022],[0.011,-0.097],[-0.169,-0.17],[0.439,-0.186],[-0.114,-0.243],[-0.028,-0.035],[-0.033,0.041],[0.108,0.076],[-0.094,-0.137],[0.42,-0.092],[0.018,0.105],[0.158,-0.018],[0.005,0.165],[0.092,0.065],[0.122,0.099],[0.2,0.436],[0.117,0.065],[-0.218,0.282],[-0.136,0.114],[-0.151,-0.101],[-0.079,-0.034],[-0.054,0.393],[-0.12,-0.019],[-0.081,-0.002],[-0.002,0.083],[0.085,-0.03],[0.012,0.149],[-0.088,0.39],[-0.02,0.162],[0.058,0.046],[0.081,-0.002],[-0.048,0.149],[-0.151,-0.069],[0.43,-0.235],[0.02,-0.098],[-0.087,0.013],[-0.278,0.012],[0.234,0.034],[0.075,0.276],[0.404,-0.184],[-0.197,-0.158],[-0.09,-0.063],[-0.169,0.031],[-0.017,0.084],[0.127,0.023],[0.115,0.373],[0.053,0.186],[0.093,0.103],[0.083,0.077],[0.118,0.178],[-0.069,-0.097],[-0.404,0.133],[0.27,-0.015],[-0.052,-0.146],[-0.097,0.054],[0.079,-0.011],[0.097,-0.178],[-0.125,-0.44],[-0.118,-0.031],[-0.171,0.07],[-0.025,-0.053],[0.032,-0.25],[0.16,-0.112],[0.05,-0.409],[-0.093,-0.054],[-0.057,-0.079],[0.164,0.009],[-0.157,0.158],[-0.042,0.264],[0.432,-0.259],[-0.186,-0.106],[-0.134,-0.088],[-0.241,-0.13],[-0.122,-0.066],[-0.169,0.078],[-0.422,0.003],[0.196,-0.032],[-0.196,0.2],[0.126,-0.174],[-0.018,-0.181],[0.117,0.135],[0.058,-0.433],[0.01,0.198],[0.034,-0.046],[0.196,-0.033],[0.088,-0.005],[-0.183,0.082],[0.381,0.002],[0.111,0.049],[0.161,-0.053],[0.214,0.019],[0.101,0.065],[0.103,0.048],[0.212,0.383],[-0.092,0.146],[-0.053,0.152],[0.02,-0.117],[-0.08,-0.1],[0.215,-0.219],[0.406,-0.183],[-0.023,-0.199],[-0.123,0.2],[0.062,-0.106],[-0.097,-0.008],[0.171,-0.078],[0.44,0.083],[0.229,0.207],[-0.027,-0.106],[0.052,-0.095],[0.013,-0.142],[-0.184,-0.127],[-0.269,-0.439],[0.065,-0.147],[-0.164,-0.159],[-0.115,-0.006],[0.045,-0.2],[-0.072,0.045],[0.037,0.425],[0.158,-0.155],[-0.086,0.238],[-0.221,0.188],[-0.053,-0.171],[-0.004,0.217],[-0.002,0.38],[-0.055,0.112],[0.027,-0.045],[0.202,0.015],[0.136,0.208],[-0.061,0.151],[-0.381,-0.122],[0.216,0.063],[-0.098,0.002],[0.241,0.138],[-0.077,-0.116],[0.004,0.05],[-0.05,-0.399],[0.173,-0.107],[-0.039,0.214],[-0.103,-0.077],[0.096,-0.167],[-0.066,-0.155],[-0.438,-0.07],[-0.125,-0.047],[-0.15,0.138],[-0.101,0.086],[-0.054,-0.052],[-0.175,-0.171],[0.219,-0.387],[0.021,0.006],[-0.07,-0.129],[0.169,-0.014],[0.198,-0.219],[0.097,0.146],[0.433,0.165],[0.097,-0.061],[-0.245,0.011],[-0.172,-0.12],[0.193,0.233],[0.164,0.273],[-0.438,0.036],[-0.034,-0.123],[-0.015,0.013],[-0.183,-0.071],[0.036,-0.02],[-0.19,-0.166],[-0.433,0.037],[0.242,-0.069]]},{"id":"L2","raw":"MiyaaN: check USB4v2, RFC_8446, QA_615, AES256, ₹4,890 and 12.5% reserve; tmux + WireGuard, localhost:8080, /var/log, qa615@example.org. bro istg this sidequest is canon; Allah ki barkat.","expected":"MiyaaN: check USB4v2, RFC_8446, QA_615, AES256, ₹4,890 and 12.5% reserve; tmux + WireGuard, localhost:8080, /var/log, qa615@example.org. bro istg this sidequest is canon; Allah ki barkat.","required":true,"offsets":[[0.378,0.089],[-0.086,0.025],[-0.091,-0.193],[-0.011,-0.028],[-0.218,-0.012],[0.014,0.233],[-0.081,0.422],[0.113,0.079],[-0.029,-0.213],[-0.288,0.242],[-0.047,0.251],[-0.035,0.251],[0.001,-0.395],[0.014,-0.086],[0.119,-0.156],[0.193,-0.211],[0.225,0.201],[0.054,0.046],[0.404,0.206],[0.053,0.06],[0.007,-0.263],[0.08,0.105],[-0.068,0.069],[-0.156,-0.134],[0.211,-0.439],[-0.209,0.079],[-0.078,0.02],[-0.012,-0.271],[0.077,0.008],[-0.216,-0.013],[0.422,-0.079],[-0.242,0],[-0.086,0.091],[0.057,0.038],[0.011,0],[-0.042,0.081],[-0.022,0.435],[0.016,0.01],[0.011,0.249],[-0.044,-0.149],[0.153,0.092],[0.028,0.085],[-0.087,-0.387],[0.115,0.074],[0.01,0.08],[0.121,0.078],[0.153,-0.111],[0.211,0.03],[-0.41,-0.064],[0.235,0.163],[0.119,-0.089],[0.023,-0.018],[-0.065,0.102],[-0.051,-0.205],[-0.238,-0.435],[-0.045,-0.134],[-0.155,0.002],[0.087,0.02],[0.154,0.186],[-0.044,-0.082],[0.109,-0.406],[-0.222,-0.01],[0.092,0.044],[-0.159,0.149],[-0.05,-0.012],[0.124,-0.121],[0.17,0.409],[-0.049,-0.059],[0.056,-0.133],[0.013,-0.201],[0.042,-0.079],[0.275,-0.079],[-0.204,0.416],[0.031,0.146],[-0.052,-0.016],[-0.253,-0.046],[0.08,-0.113],[0.073,0.004],[0.417,0.042],[-0.066,0.052],[-0.056,0.196],[-0.073,0.044],[-0.031,0.036],[-0.072,-0.076],[-0.111,-0.42],[-0.087,-0.147],[0.199,0.079],[0.067,-0.08],[-0.15,-0.2],[0.191,-0.058],[0.101,-0.435],[0.02,-0.143],[-0.096,0.081],[0.206,0.06],[-0.137,-0.225],[-0.14,-0.071],[-0.399,0.026],[0.157,-0.251],[0.056,-0.137],[-0.013,-0.165],[0.083,0.135],[0.122,0.134],[0.025,-0.382],[0.039,0.016],[-0.084,-0.081],[0.064,-0.135],[-0.028,-0.029],[-0.001,0.076],[-0.437,0.126],[-0.041,-0.029],[0.046,0.25],[-0.246,0.033],[0.079,0.099],[-0.103,0.096],[0.433,-0.164],[0.096,0.114],[-0.069,-0.193],[-0.077,0.215],[0.019,-0.083],[0.132,-0.114],[0.377,0.072],[-0.189,-0.057],[-0.225,-0.053],[-0.092,0.077],[0.164,0.229],[0.007,-0.008],[-0.068,0.379],[-0.064,-0.168],[0.025,0.004],[0.014,0.013],[0.037,0.157],[0.047,-0.036],[0.394,-0.122],[0.058,-0.089],[0.149,-0.232],[0.032,0.214],[-0.06,0.068],[0.012,-0.043],[0.404,-0.169],[0.199,0.135],[-0.113,-0.197],[0.155,0.178],[0.167,-0.242],[-0.158,0.017],[-0.204,0.372],[0.102,-0.141],[-0.007,-0.204],[0.11,0],[0.029,-0.224],[0.025,0.02],[-0.035,0.438],[-0.034,-0.018],[-0.059,-0.066],[0.103,-0.151],[-0.168,-0.168],[0.028,-0.187],[-0.246,0.402],[0.009,-0.069],[0.016,0.202],[-0.059,-0.091],[0.058,0.072],[-0.016,-0.218],[0.418,-0.222],[-0.032,-0.074],[-0.182,-0.147],[0.114,0.026],[0.02,-0.008],[0.159,0.086],[-0.254,0.378],[0.049,0.028],[0.07,0.039],[0.182,-0.065],[-0.082,0.03],[0.004,-0.024],[0.237,-0.403],[0.068,-0.112],[0.177,-0.21],[-0.078,-0.094],[0.011,-0.146],[0.219,-0.093],[-0.216,0.378],[-0.229,-0.041],[-0.1,-0.025],[-0.024,-0.015],[0.002,0.242],[0.076,0.137],[-0.374,0.136]]},{"id":"L3","raw":"miyan nako 😂 sidequest complete 🔥 qa_615 ₹4,890 ✅ bro istg 🙌 subhanallah 🙂","expected":"miyan nako 😂 sidequest complete 🔥 qa_615 ₹4,890 ✅ bro istg 🙌 subhanallah 🙂","required":false,"offsets":[[-0.208,-0.385],[-0.184,0.279],[0.012,0.034],[-0.122,-0.165],[-0.09,-0.074],[-0.074,0.241],[-0.426,0.1],[-0.138,0.024],[0.012,-0.172],[-0.035,0.06],[0.1,-0.188],[-0.085,0.037],[0.154,-0.422],[0.066,-0.162],[-0.148,-0.071],[-0.023,0.001],[0.22,-0.055],[-0.167,-0.038],[-0.092,0.373],[-0.025,0.023],[-0.123,0.063],[-0.158,0.12],[0.133,0.075],[0.013,0.077],[0.415,0.011],[0.075,0.038],[0.138,-0.155],[0.01,0.204],[-0.023,0.015],[0.057,-0.144],[0.435,0.064],[0.036,-0.032],[-0.227,-0.104],[0.098,0.134],[-0.061,0.258],[-0.16,-0.004],[0.386,0.121],[-0.099,-0.231],[-0.029,-0.139],[0.145,-0.028],[-0.033,-0.122],[0.059,0.017],[0.386,-0.014],[-0.175,-0.096],[0.179,-0.218],[0.056,-0.186],[0.159,0.017],[-0.094,-0.053],[0.42,-0.067],[-0.111,0.119],[0.084,0.134],[0.052,0.231],[0.018,0.072],[-0.004,0.077],[-0.033,0.415],[-0.087,0.134],[0.01,0.191],[-0.059,-0.193],[0.105,0.056],[0.136,-0.025],[-0.373,0.058],[0.136,0.117],[-0.102,-0.051],[0.113,-0.011],[0.178,-0.032],[-0.084,0.075],[0.164,0.436],[0.076,0.071],[-0.11,-0.091],[0.19,0.17],[0.136,0.142],[0.021,0.119],[-0.412,-0.039],[0.086,-0.087]]}],"corrections":[{"id":"C1","raw":"miyan hao arey nako tension bhai kaiko bolra hai the freind needs the new semphore and the synchonization test becuase the backtraking routine is slow so we shoudl finish the assigment before tomrrow ","expected":"miyan hao arey nako tension bhai kaiko bolra hai the friend needs the new semaphore and the synchronization test because the backtracking routine is slow so we should finish the assignment before tomorrow ","required":true,"offsets":[[0.09,-0.434],[-0.261,0.096],[0.056,-0.131],[0.028,0.003],[-0.171,0.196],[0.205,-0.104],[-0.177,0.419],[-0.164,-0.03],[0.02,-0.027],[0.054,-0.128],[0.209,-0.238],[-0.171,-0.057],[0.379,0.03],[0.105,0.104],[-0.046,-0.02],[0.02,0.176],[-0.214,0.063],[-0.08,0.189],[0.431,-0.075],[0.212,0.155],[0.047,-0.23],[0.248,0.06],[-0.083,-0.018],[-0.064,-0.164],[0.379,-0.086],[0.122,0.206],[-0.073,-0.167],[-0.081,-0.003],[-0.041,0.062],[0.019,-0.059],[-0.408,0.087],[-0.064,-0.193],[-0.055,0.13],[-0.072,-0.204],[0.198,-0.124],[-0.264,-0.065],[-0.172,0.419],[-0.138,-0.027],[-0.267,0.214],[0.117,-0.065],[-0.23,0.008],[0.006,-0.01],[0.39,0.086],[-0.04,0.174],[0.001,-0.075],[0.119,-0.135],[-0.137,-0.033],[0.126,0.036],[-0.147,-0.415],[-0.113,0.01],[0.008,-0.01],[0.185,-0.049],[0.08,-0.096],[0.095,0.011],[-0.415,-0.036],[0.101,0.046],[0.053,0.225],[0.079,-0.052],[-0.148,-0.202],[-0.217,0.025],[0.01,-0.402],[0.085,-0.144],[0.059,-0.067],[-0.165,-0.032],[-0.156,-0.034],[-0.022,0.066],[-0.173,-0.439],[-0.031,0.096],[-0.018,-0.165],[0.006,0.091],[-0.048,-0.059],[-0.081,-0.197],[-0.038,0.383],[-0.113,-0.037],[0.134,-0.115],[-0.077,0.021],[0.268,0.026],[0.099,-0.037],[-0.155,0.384],[0.195,0.17],[-0.023,-0.014],[0.037,-0.048],[-0.105,-0.142],[0.165,-0.01],[0.388,0.236],[0.061,-0.108],[-0.027,0],[-0.093,0.085],[-0.004,0.191],[-0.025,0.174],[0.065,-0.395],[-0.041,-0.021],[0.213,-0.032],[-0.036,0.049],[-0.142,0.041],[-0.026,0.234],[-0.416,-0.166],[0.045,-0.087],[0.146,0.022],[0.111,0.231],[0.175,0.075],[0.132,-0.001],[-0.399,0.228],[0.053,0.095],[0.029,0.249],[-0.011,0.035],[-0.138,-0.079],[-0.237,0.103],[-0.039,0.379],[-0.045,0.109],[0.081,-0.09],[0.163,-0.091],[0.066,-0.117],[-0.034,0.128],[-0.214,0.387],[0.008,-0.039],[-0.149,0.155],[0.042,0.055],[-0.035,-0.185],[-0.037,-0.027],[0.374,0.09],[0.205,-0.174],[0.275,-0.123],[0.114,-0.053],[0.105,0.088],[-0.025,-0.038],[-0.029,0.433],[-0.024,0.062],[0.042,0.103],[0.006,-0.074],[-0.108,-0.09],[-0.152,-0.019],[-0.386,0.024],[0.037,0.001],[0.2,0.094],[-0.077,-0.072],[-0.157,0.013],[-0.014,-0.199],[0,-0.43],[0.217,0.192],[0.021,-0.204],[-0.054,-0.243],[0.069,0.156],[0.08,0.073],[-0.398,-0.118],[-0.074,-0.027],[-0.067,0.149],[0.019,0.222],[-0.109,-0.085],[-0.05,0.151],[-0.134,0.421],[-0.198,-0.102],[-0.024,-0.201],[0.166,-0.122],[-0.003,-0.15],[0.176,-0.094],[-0.047,-0.391],[0.145,0.227],[0.077,0.122],[-0.053,-0.168],[-0.027,-0.091],[-0.034,0.005],[0.044,-0.413],[0.174,-0.108],[0.007,0.084],[0.063,-0.006],[-0.001,-0.059],[0.052,-0.002],[0.413,-0.005],[0.056,0.152],[-0.008,0.01],[-0.081,-0.065],[0.032,0.058],[-0.086,-0.063],[-0.04,-0.41],[0.032,-0.031],[-0.104,-0.09],[-0.087,0.147],[-0.195,-0.185],[-0.059,0.06],[-0.422,-0.118],[0.018,-0.059],[0.076,-0.048],[-0.014,-0.016],[-0.047,-0.11],[0.096,-0.121],[-0.018,0.437],[0.113,-0.113],[-0.259,-0.175],[0.031,-0.048],[-0.02,-0.015],[-0.033,-0.076],[-0.019,-0.393],[0.04,0.115],[-0.024,0.029],[0.029,0.142],[-0.167,-0.073],[-0.042,0.246],[-0.435,0.189],[0.19,0.021]]},{"id":"C2","raw":"bro istg this sidequest is brainrot miyan khallas karra kaam check QA_615 and ₹4,890 because the deserializaton and the repilcation logs for qa615@example.org need a new aggreement before the interveiw tomorrow ","expected":"bro istg this sidequest is brainrot miyan khallas karra kaam check QA_615 and ₹4,890 because the deserialization and the replication logs for qa615@example.org need a new agreement before the interview tomorrow ","required":true,"offsets":[[0.395,-0.016],[-0.162,-0.152],[0.141,-0.159],[-0.034,-0.081],[0.023,-0.118],[0.104,-0.056],[0.381,0.161],[-0.012,0.032],[0.149,-0.07],[-0.059,0.031],[0.002,0.187],[0.094,-0.051],[0.404,0.048],[0.008,-0.021],[0.248,-0.04],[-0.03,-0.047],[0.067,-0.236],[-0.198,-0.122],[0.027,0.382],[-0.129,0.045],[0.213,0.198],[0.086,-0.087],[-0.036,-0.017],[0.002,0.041],[0.008,0.439],[-0.16,0.071],[-0.018,-0.216],[0.237,-0.209],[0.173,-0.037],[0.187,0.061],[-0.235,-0.379],[-0.025,0.076],[0.17,-0.151],[0.113,-0.002],[0.156,-0.015],[-0.009,0.081],[-0.042,-0.409],[0.024,-0.056],[0.146,-0.026],[0.124,-0.079],[0.17,0.118],[0.154,-0.019],[-0.379,-0.092],[0.089,-0.151],[0.059,0.087],[-0.127,-0.021],[0.12,0.051],[-0.206,-0.089],[0.414,0.191],[0.009,0.007],[0.026,-0.152],[-0.053,-0.007],[0.249,0.195],[-0.067,0.03],[0.381,0.065],[-0.113,-0.038],[0.206,0.017],[-0.032,0.131],[0.003,-0.136],[-0.075,-0.232],[0.005,0.436],[-0.043,0.136],[0.029,0.123],[-0.129,-0.023],[0.011,0.18],[-0.225,0.069],[0.005,0.384],[-0.027,-0.184],[0.048,-0.132],[0.024,-0.003],[0.004,0.169],[-0.038,-0.094],[0.434,-0.14],[-0.022,0.021],[-0.073,-0.045],[-0.133,0.024],[-0.199,-0.008],[-0.102,-0.182],[0.395,0.05],[-0.089,0.116],[0.049,0.142],[-0.007,0.226],[0.046,0.047],[0.014,0.153],[0.09,0.371],[-0.152,0.073],[-0.158,-0.016],[0.169,0.102],[-0.081,0.157],[0.112,0.067],[-0.043,-0.383],[0.048,0.069],[-0.059,-0.072],[0.148,0.166],[-0.059,0.07],[0.138,0.009],[-0.025,0.408],[0.029,0.073],[0.122,-0.116],[0.141,-0.036],[-0.026,-0.065],[-0.107,-0.07],[-0.413,0.148],[0.083,-0.078],[-0.172,-0.015],[0.039,0.251],[0.009,-0.115],[0.003,0.139],[0.057,0.397],[0.072,0.127],[0.022,0.154],[0.262,0.099],[-0.205,-0.023],[0.034,-0.071],[0.08,0.413],[0.171,-0.122],[0.117,0.01],[0.024,0.242],[0.004,0.002],[-0.004,0.081],[0.071,-0.44],[-0.085,0.179],[0.001,-0.191],[0.043,0.086],[0.009,-0.112],[0.162,0.047],[-0.01,-0.412],[-0.037,-0.07],[-0.062,-0.064],[-0.028,0.134],[-0.092,-0.073],[0.018,0.082],[0.064,-0.375],[-0.19,0.02],[0.198,0.165],[-0.031,-0.263],[0.07,0.133],[0.019,-0.186],[-0.088,-0.4],[0.016,-0.148],[-0.123,0.149],[0.011,-0.034],[0.052,0.077],[-0.079,0.072],[-0.026,-0.397],[0.117,0.102],[0.171,-0.178],[-0.002,-0.036],[0.06,0.003],[0.16,-0.146],[0.408,-0.11],[-0.124,0.154],[0.097,-0.034],[-0.15,0.037],[0.013,0.162],[0.016,-0.107],[-0.026,-0.404],[-0.203,0.078],[-0.005,-0.117],[0.226,-0.015],[-0.059,-0.131],[-0.224,-0.019],[-0.379,-0.012],[0.08,0.099],[-0.11,0.221],[0.069,0.025],[0.222,-0.219],[-0.116,-0.097],[-0.393,0.005],[-0.103,-0.105],[-0.013,-0.062],[-0.071,0.229],[0.023,0.062],[0.083,0.084],[0.137,0.426],[0.202,0.025],[0.149,0.245],[0.003,0.092],[0.207,-0.15],[-0.211,0.086],[0.014,0.418],[0.035,0.192],[0.253,-0.176],[-0.233,-0.019],[-0.088,0.085],[0.09,-0.137],[0.078,0.39],[0.189,0.124],[0.228,-0.162],[-0.201,-0.007],[0.205,-0.006],[0.155,0.008],[0.197,0.389],[0.133,0.074],[0.022,0.081],[-0.174,0.019],[0.122,0.002],[-0.05,0.144],[0.262,0.425],[0.163,0.286],[0.019,0.001],[-0.243,-0.108],[0.051,-0.011],[0.075,0.108],[0.43,0.24],[-0.225,-0.009],[0.147,0.1],[-0.228,-0.161],[-0.089,-0.078],[0.014,-0.202],[0.39,0.034]]},{"id":"C3","raw":"miyan nako 😂 check the repilcation logs before tomrrow 🔥 quote ₹4,890 ✅ bhai subhanallah 🙌 ","expected":"miyan nako 😂 check the replication logs before tomorrow 🔥 quote ₹4,890 ✅ bhai subhanallah 🙌 ","required":false,"offsets":[[0.434,-0.188],[0.179,0.077],[-0.09,0.035],[0.118,0.032],[-0.061,0.087],[-0.166,0.029],[-0.113,-0.411],[-0.005,-0.025],[-0.043,-0.052],[0.145,0.082],[-0.141,-0.094],[-0.14,0.035],[-0.439,-0.185],[0.018,0.004],[0.055,-0.011],[0.002,-0.182],[-0.194,-0.204],[0.02,-0.072],[0.058,0.395],[0.147,0.124],[0.113,-0.196],[0.108,0.032],[-0.017,0.138],[-0.104,0.136],[0.391,0.072],[0.011,-0.11],[0.001,0.091],[-0.045,-0.063],[-0.089,0.122],[-0.153,-0.048],[0.097,-0.438],[-0.094,-0.053],[-0.278,-0.075],[-0.185,0.021],[0.004,0.095],[0.146,0.132],[-0.236,-0.393],[0.059,0.188],[0.152,0.191],[-0.037,0.086],[0.123,-0.051],[0.056,0.112],[0.409,0.075],[0.109,-0.05],[-0.174,-0.217],[0.185,0.146],[-0.019,-0.081],[-0.018,0.002],[0.162,0.439],[0.017,-0.003],[0.178,-0.118],[-0.054,-0.136],[0.057,0.183],[0.262,-0.275],[0.057,-0.421],[0.171,-0.19],[-0.116,-0.121],[-0.244,0.101],[0.077,-0.102],[-0.023,-0.11],[-0.007,-0.409],[-0.007,-0.012],[0.04,-0.087],[-0.012,-0.033],[0.1,0.029],[-0.144,-0.233],[-0.431,0.032],[0.189,0.259],[0.065,-0.105],[0.065,-0.076],[-0.158,-0.119],[-0.019,-0.013],[-0.418,0.229],[0.19,0.065],[0.092,0.053],[-0.196,0.003],[0.028,0.155],[-0.084,0.027],[0.056,-0.413],[-0.181,-0.186],[0.081,-0.17],[0.045,-0.089],[-0.007,-0.101],[0.111,0.031],[-0.056,0.434],[-0.149,0.139],[0.115,-0.016],[0.027,-0.065],[-0.055,-0.024],[-0.18,-0.193],[0.403,-0.17]]}]}
"""#
    private func dataset()throws->Hard15SpeedDataset {try JSONDecoder().decode(Hard15SpeedDataset.self,from:Data(datasetJSON.utf8))}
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
        print("SYNAPSE_HARD15_PACED seed=\(data.schedule.seed) intervals=\(data.schedule.intervals_ms) holdMS=\(data.schedule.hold_ms)")
        var sumChars=0,sumSeconds=0.0,sumEvents=0,exactLiterals=0,literalCount=0,exactCorrections=0,correctionCount=0,protectedWrong=0,geometryMistakes=0
        for (index,row) in all.enumerated() {
            let correcting=index>=data.literals.count
            let raw=Array(row.raw)
            XCTAssertEqual(row.offsets.count,raw.count)
            let missing=raw.filter{ c in
                !(c.isASCII && c.isLetter) && !pages.contains(where:{spec.keys(for:$0).contains{$0.label==String(c)}})
            }
            if !missing.isEmpty {
                print("SYNAPSE_HARD15_PACED case=\(row.id) UNSUPPORTED missing=\(missing)");continue
            }
            let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
            defer{defaults.removePersistentDomain(forName:suite)}
            let profile=LocalProfile(defaults)
            profile.value.correct=correcting;profile.value.learn=false
            profile.value.options.capitalize=false;profile.value.options.period=false
            profile.value.options.adapt=false
            let board=KeyboardViewController(),doc=Hard15SpeedProxy()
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
            print("SYNAPSE_HARD15_PACED case=\(row.id) raw_chars=\(raw.count) delivered_chars=\(nPrintable) modifier_events=\(nEvents-nPrintable) elapsed=\(elapsed) WPM=\(actualWPM) eventWPM=\(eventWPM) actualMeanDownIntervalMS=\(average) callback_p95_ms=\(p95) geometry_misses=\(mistakes) selected_distance=\(distance(selected,row.raw)) final_target_distance=\(distance(result,row.expected)) exact=\(good) required=\(row.required)")
            print("SYNAPSE_HARD15_PACED_TEXT \(row.id) raw=\(row.raw) selected=\(selected) intended=\(row.expected) actual=\(result)")
        }
        print("SYNAPSE_HARD15_PACED aggregate chars=\(sumChars) events=\(sumEvents) elapsed=\(sumSeconds) actualWPM=\(Double(sumChars)*12/sumSeconds) literals=\(exactLiterals)/\(literalCount) corrections=\(exactCorrections)/\(correctionCount) protected_wrong=\(protectedWrong) geometry_misses=\(geometryMistakes)")
    }

}
