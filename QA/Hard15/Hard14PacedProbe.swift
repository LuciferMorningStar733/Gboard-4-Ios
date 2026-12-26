import XCTest
import UIKit
@testable import GlassBoard

private struct Hard14SpeedDataset:Decodable {
    struct Schedule:Decodable {let seed:Int;let intervals_ms:[Double];let hold_ms:Double}
    struct Row:Decodable {let id:String;let raw:String;let expected:String;let required:Bool;let offsets:[[Double]]}
    let schedule:Schedule
    let literals:[Row]
    let corrections:[Row]
}
@MainActor
private final class Hard14SpeedProxy:NSObject,UITextDocumentProxy {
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
final class Hard14PacedProbe:XCTestCase {
    // Independent frozen holdout 14; injected callbacks, not
    // hardware touch sensing/actual haptic or screen-render timestamps.
    private let datasetJSON = #"""
{"schedule":{"seed":260098,"intervals_ms":[60,70,110,180,247],"mean_ms":133.4,"ideal_wpm":89.955,"hold_ms":22,"rotate_by_case_index":true,"offset_scale":"visible key width/height","mode_and_shift_offsets":[0,0]},"literals":[{"id":"L1","raw":"bhai hau kal subah scene kya hai arey nakko tension miyan abich kaam khatam karo lowkey the office wifi and the mqtt broker are working properly so check the firmware before the client arrives","expected":"bhai hau kal subah scene kya hai arey nakko tension miyan abich kaam khatam karo lowkey the office wifi and the mqtt broker are working properly so check the firmware before the client arrives","required":true,"offsets":[[-0.245,0.385],[-0.153,0.225],[-0.216,0.019],[0.229,0.127],[0.122,-0.066],[0.194,0.055],[-0.429,0.213],[-0.007,-0.034],[-0.115,0.001],[-0.1,-0.018],[-0.121,0.214],[-0.162,-0.044],[0.14,0.43],[-0.216,0.082],[0.013,-0.221],[-0.106,-0.051],[-0.073,-0.089],[0.273,-0.074],[0.025,-0.428],[0.021,-0.031],[0.154,0.067],[0.079,0.043],[0.185,-0.045],[0.154,-0.003],[0.226,-0.386],[-0.096,0.101],[0.1,0.142],[-0.254,-0.22],[-0.032,-0.183],[0.043,0.116],[0.083,-0.403],[0.106,0.172],[-0.133,0.215],[-0.008,0.162],[0.035,0.02],[0.215,0.166],[0.427,0.185],[0.08,-0.166],[0.156,0.253],[-0.039,0.17],[-0.076,-0.029],[-0.251,-0.154],[-0.066,-0.374],[-0.053,0.024],[-0.091,0.153],[-0.265,0.073],[-0.115,0.044],[0.038,-0.018],[-0.029,0.378],[-0.059,-0.262],[0.127,0.001],[-0.084,0.006],[0.275,0.039],[0.147,-0.001],[0.115,-0.389],[0.169,-0.103],[0.117,0.001],[0.022,0.102],[-0.147,0.012],[-0.011,0.189],[0.213,0.438],[0.28,-0.028],[-0.053,-0.004],[-0.075,-0.019],[-0.159,0],[0.095,-0.04],[0.103,-0.386],[-0.117,0.14],[0.075,-0.032],[0.159,0.156],[-0.193,0.037],[0.158,-0.067],[-0.401,-0.136],[0.182,0.045],[-0.044,0.071],[-0.021,-0.033],[0.054,0.226],[0.003,0.025],[0.431,0.008],[0.211,0.15],[0.183,-0.008],[-0.01,-0.007],[-0.257,0.212],[0.272,0.076],[0.14,-0.371],[0.068,0.153],[-0.085,-0.032],[0.055,0.053],[0.155,-0.023],[-0.011,-0.034],[-0.371,-0.008],[0.026,0.131],[0.052,0.15],[-0.189,0.045],[-0.083,-0.242],[0.181,-0.095],[0.407,-0.104],[0.108,0.041],[0.199,-0.156],[0.13,-0.079],[-0.025,-0.06],[-0.05,-0.084],[-0.394,0.177],[0.11,0.177],[-0.167,0.069],[0.124,0.001],[-0.188,-0.077],[-0.089,-0.031],[-0.395,0.085],[-0.072,0.198],[0.282,-0.202],[-0.091,0.065],[-0.021,0.025],[0.159,-0.127],[0.146,0.399],[-0.172,-0.007],[0.059,0.202],[0.101,-0.023],[0.055,0.034],[-0.181,0.052],[-0.024,-0.437],[0.019,-0.271],[0.012,0.091],[0.081,0.092],[-0.041,-0.045],[0.065,0.002],[-0.37,0.087],[0.16,-0.237],[-0.175,0.13],[0.08,-0.069],[-0.186,0.165],[0.114,0.023],[0.044,0.427],[0.165,0.048],[0.008,-0.105],[-0.112,0.113],[0.174,-0.058],[0.025,0.212],[-0.395,0.204],[-0.122,-0.029],[-0.231,0.151],[0.158,0.096],[-0.051,0.058],[0.168,-0.121],[-0.386,-0.111],[-0.005,0.001],[-0.018,-0.08],[0.177,-0.221],[-0.111,0.038],[-0.121,-0.133],[0.12,0.41],[-0.195,0.28],[-0.156,0.06],[0.205,-0.12],[-0.146,0.033],[-0.284,0.251],[0.372,0.121],[-0.135,-0.092],[0.008,-0.203],[-0.049,-0.013],[0.031,0.148],[-0.208,0.168],[0.22,0.392],[-0.148,0.158],[-0.083,-0.124],[0.106,-0.017],[-0.059,-0.118],[-0.099,-0.007],[0.114,0.383],[-0.058,0.015],[-0.095,0.052],[0.059,-0.151],[0.078,-0.145],[0.186,-0.007],[-0.04,0.435],[-0.075,0.029],[0.071,-0.03],[0.011,0.111],[-0.105,0.078],[-0.053,0.021],[0.399,-0.1],[0.01,0.087],[-0.096,-0.082],[-0.023,-0.025],[-0.008,0.07],[-0.09,-0.001],[0.199,0.385],[-0.056,-0.082],[0.014,0.1],[-0.156,0.083],[0.044,-0.231],[-0.02,0.033]]},{"id":"L2","raw":"Miyan kaiku tension? 16A RCBO, BLDC, USB-PD 65W, IPv6, QA_591, ₹2,450 + 18% GST. bhai idharich ruko; lmk at qa14@example.org, no cap. Inshallah kal scene set hai.","expected":"Miyan kaiku tension? 16A RCBO, BLDC, USB-PD 65W, IPv6, QA_591, ₹2,450 + 18% GST. bhai idharich ruko; lmk at qa14@example.org, no cap. Inshallah kal scene set hai.","required":true,"offsets":[[-0.387,-0.224],[0.07,0.181],[-0.061,-0.14],[-0.09,-0.067],[0.051,0.146],[0.002,-0.188],[0.125,0.416],[0.079,-0.03],[0.014,-0.116],[0.007,0.052],[0.116,-0.159],[-0.077,-0.199],[0.408,0.132],[0.092,-0.153],[0.001,0.162],[0.148,-0.148],[-0.089,0.061],[-0.148,-0.103],[0.383,-0.199],[0.109,-0.071],[-0.127,-0.056],[-0.025,0.054],[-0.048,-0.015],[0.163,0.096],[0.042,0.396],[-0.226,0.088],[-0.03,-0.1],[-0.135,0.078],[0.114,-0.004],[0.132,0.118],[0.375,-0.121],[-0.009,0.097],[0.152,-0.055],[0.241,0.067],[0.163,-0.047],[-0.054,0.121],[-0.158,-0.401],[-0.041,-0.147],[-0.025,-0.168],[0.153,0.017],[-0.076,-0.134],[0.123,0.145],[-0.176,-0.418],[-0.272,-0.057],[0.198,0.144],[-0.017,-0.009],[0.032,0.231],[0.083,-0.077],[-0.414,0.09],[-0.042,0.102],[-0.026,-0.123],[0.213,-0.024],[0.061,-0.049],[0.099,-0.043],[0.42,0.042],[-0.013,0.143],[0.049,-0.001],[-0.112,-0.114],[-0.054,-0.156],[0.117,0.015],[-0.042,0.386],[0.13,0.066],[-0.046,0.145],[0.083,0.228],[0.021,0.053],[-0.136,0.144],[0.387,-0.075],[0.133,-0.133],[0.018,-0.09],[0.01,-0.134],[0.202,-0.094],[0.153,-0.113],[-0.035,0.399],[-0.115,-0.119],[0.105,0.163],[0.09,0.114],[0.075,-0.112],[-0.093,-0.142],[0.375,-0.014],[0.075,-0.129],[-0.034,-0.043],[-0.055,0.056],[0.026,-0.049],[-0.053,0.12],[0.016,0.434],[-0.001,-0.249],[-0.026,0.261],[0.011,-0.086],[0.007,0.002],[-0.048,-0.046],[-0.008,0.431],[-0.004,-0.056],[0.031,-0.139],[-0.185,0.151],[0.044,0.218],[0.101,0.134],[-0.437,0.066],[0.194,0.123],[0.005,0.12],[-0.015,0.062],[-0.003,-0.096],[-0.015,-0.004],[-0.394,-0.035],[0.163,0.043],[-0.059,-0.231],[0.163,0],[0.038,-0.219],[-0.018,0.11],[0.175,-0.402],[-0.209,0.14],[-0.09,-0.183],[-0.067,-0.003],[-0.175,0.08],[0.062,-0.184],[-0.416,0.077],[0.119,0.163],[0.039,-0.118],[-0.217,0.138],[0.042,0.007],[-0.036,0.113],[-0.168,0.403],[0.152,-0.095],[-0.049,0.153],[0.053,-0.237],[-0.103,0.026],[-0.018,0.069],[-0.403,-0.068],[0.214,-0.09],[0.056,-0.184],[-0.215,-0.068],[0.092,-0.18],[0.01,0.123],[0.389,0.181],[-0.03,-0.065],[0.033,-0.189],[0.072,0.005],[0.135,0.096],[0.198,0.116],[-0.025,0.392],[-0.163,0.047],[-0.169,0.153],[0.26,-0.067],[0.1,0.116],[-0.143,-0.041],[0.392,-0.104],[-0.104,0.123],[0.049,-0.173],[-0.147,-0.075],[-0.061,0.11],[-0.043,-0.019],[0.027,0.405],[-0.162,0.135],[-0.225,-0.023],[0.107,-0.072],[0.023,0.136],[-0.012,0.071],[0.434,-0.098],[0.061,0.09],[0.12,0.11],[0.192,0.024],[0.138,0.152],[-0.05,-0.055]]},{"id":"L3","raw":"bro frfr this setup is goated 😂 bhai hau nakko tension 😎 quote ₹2,450 and 18% tax ✅ lmk when done 🙌","expected":"bro frfr this setup is goated 😂 bhai hau nakko tension 😎 quote ₹2,450 and 18% tax ✅ lmk when done 🙌","required":false,"offsets":[[-0.07,-0.419],[0.063,0.17],[-0.194,-0.103],[0.171,-0.048],[0.033,0.064],[0.052,0.25],[-0.005,0.428],[-0.068,-0.009],[0.084,-0.118],[-0.081,0.182],[-0.233,-0.066],[0.148,-0.001],[0.392,0.043],[0.009,0.076],[-0.249,-0.065],[0.147,0.096],[0.192,0.079],[0.036,-0.119],[0.236,-0.404],[-0.094,-0.059],[-0.034,-0.182],[0.062,0.058],[0.004,-0.096],[-0.01,0.018],[-0.022,0.405],[-0.011,-0.043],[0.188,-0.007],[-0.073,0.282],[-0.029,0.062],[0.067,0.126],[-0.425,-0.032],[0.239,0.108],[-0.175,-0.107],[-0.019,0.124],[0.2,-0.062],[0.147,-0.206],[0.378,-0.11],[-0.184,-0.157],[0.105,-0.088],[-0.077,-0.057],[-0.064,0.008],[-0.054,0.266],[-0.373,-0.068],[-0.107,0.235],[-0.197,-0.014],[-0.004,0.038],[0.129,0.229],[0.267,0.008],[-0.077,-0.4],[0.072,-0.011],[-0.08,0.102],[-0.056,0.029],[-0.011,-0.069],[0.116,0.162],[0.038,0.412],[-0.052,0.253],[0.019,-0.016],[0.219,-0.227],[-0.031,-0.065],[-0.024,0.119],[0.394,-0.072],[-0.068,-0.039],[0.069,-0.106],[0.236,-0.005],[0.072,-0.13],[-0.045,0.178],[0.003,0.383],[0.189,-0.064],[0.195,-0.085],[-0.001,-0.037],[0.066,0.025],[0.006,-0.036],[0.027,-0.438],[0.124,0.091],[0.097,0.046],[0.093,-0.065],[0.193,0.146],[0.008,-0.201],[-0.416,0.049],[-0.051,0.022],[-0.045,0.158],[0.104,0.089],[-0.12,-0.162],[-0.012,0.24],[-0.414,0.091],[0.013,0.05],[-0.115,-0.19],[-0.037,-0.157],[-0.17,0.043],[0.222,0.119],[0.399,0.025],[0.017,-0.062],[-0.081,0.004],[0.075,0.118],[-0.164,-0.067],[-0.027,0.054],[-0.399,0.083],[0.028,-0.076],[0.125,0.003]]}],"corrections":[{"id":"C1","raw":"bhai hau kal kaam khatam karo and check the inventroy for the new contrator because the product compatble list needs verfication before the final appoinment so pakka send the requiement without changing the ssl details ","expected":"bhai hau kal kaam khatam karo and check the inventory for the new contractor because the product compatible list needs verification before the final appointment so pakka send the requirement without changing the ssl details ","required":true,"offsets":[[-0.178,-0.421],[0.18,0.035],[-0.132,-0.061],[0.072,0.014],[-0.212,0.054],[-0.072,-0.044],[0.418,-0.207],[-0.108,0.013],[0.126,0.027],[-0.068,-0.211],[-0.098,0.16],[-0.021,-0.034],[-0.165,-0.418],[0.038,-0.036],[-0.09,0.021],[-0.135,0.064],[0.006,-0.022],[0.077,0.014],[0.419,-0.074],[0.055,0.109],[0.104,-0.078],[-0.053,0.085],[0,-0.049],[0.154,0.243],[0.036,-0.427],[-0.131,-0.196],[0.024,0.002],[-0.045,-0.187],[-0.092,0.274],[-0.002,-0.203],[0.393,-0.11],[-0.044,-0.09],[0.06,-0.226],[-0.009,-0.084],[-0.036,0.159],[-0.233,0.26],[0.396,-0.197],[0.01,-0.227],[0.093,-0.156],[0.013,0.027],[-0.045,0.076],[0.065,0.006],[-0.394,-0.096],[-0.121,-0.168],[-0.014,0.107],[0.217,-0.048],[0.124,-0.104],[0.086,0.074],[-0.102,-0.401],[0.081,-0.088],[-0.101,0.172],[0.171,-0.001],[0.01,0.09],[-0.232,-0.189],[-0.205,0.415],[-0.087,0.047],[-0.073,0.117],[0.082,-0.113],[-0.083,-0.079],[0.136,-0.097],[0.125,0.373],[-0.225,0.067],[0.181,-0.116],[-0.071,-0.084],[0.132,0.291],[-0.048,-0.004],[-0.128,-0.429],[0.076,-0.06],[0.137,0.007],[0.038,0.21],[-0.028,0.077],[0.005,0.023],[0.136,-0.406],[0.118,0.161],[-0.202,0.193],[-0.096,-0.189],[0.067,-0.024],[0.177,0.23],[0.373,0.006],[-0.002,0.126],[0.121,-0.072],[0.12,0.003],[-0.115,0.218],[-0.043,-0.23],[0.106,-0.414],[0.105,-0.134],[-0.001,-0.186],[0.123,-0.189],[-0.038,-0.078],[-0.029,0.218],[0.095,0.416],[0.125,-0.025],[0.02,-0.201],[-0.032,-0.233],[-0.149,0.022],[0.121,0.025],[0.013,-0.401],[-0.184,-0.071],[-0.213,0.077],[-0.097,0.256],[-0.125,0.083],[0.023,0.037],[-0.156,0.414],[-0.047,-0.103],[0.277,-0.099],[-0.003,-0.016],[0.048,-0.154],[-0.039,-0.214],[-0.027,-0.396],[-0.196,-0.139],[0.141,-0.029],[-0.139,-0.138],[-0.185,-0.153],[0,0.116],[-0.22,-0.392],[-0.082,0.066],[-0.016,0.049],[0.102,-0.05],[-0.034,0.055],[-0.026,0.035],[0.416,0.251],[0.237,-0.016],[-0.009,0.079],[0.14,0.085],[0.081,0.096],[-0.07,0.04],[0.386,0.022],[-0.06,0.078],[0.144,0.04],[-0.147,0.073],[0.201,0.007],[0.14,0.101],[-0.093,0.397],[0.019,-0.261],[-0.001,0.061],[0.087,-0.055],[0.061,0.13],[-0.085,0.06],[0.032,-0.379],[0.245,0.032],[-0.1,0.078],[-0.146,0.06],[-0.039,-0.045],[0.105,0.042],[-0.405,0.161],[-0.087,-0.08],[-0.014,0.075],[-0.025,0.188],[-0.028,-0.108],[-0.141,0.177],[-0.095,-0.431],[-0.052,0.085],[0.051,0.118],[0.011,-0.022],[-0.197,0.062],[-0.196,-0.064],[0.433,0.237],[-0.104,-0.15],[-0.254,0.064],[-0.018,-0.193],[-0.222,0.168],[0.109,0.019],[-0.156,0.399],[0.105,-0.159],[0.041,-0.011],[-0.194,-0.016],[0.218,0.085],[-0.067,0.204],[0.417,0.172],[-0.086,0.064],[-0.063,0.141],[-0.001,0.083],[0.046,-0.183],[0.174,-0.091],[-0.015,0.401],[0.066,-0.177],[-0.08,-0.018],[-0.04,-0.082],[0.136,-0.112],[-0.038,0.16],[0.394,-0.1],[0.072,0.106],[0.15,-0.026],[-0.222,0.107],[-0.193,0.145],[0.048,0.066],[-0.43,0.099],[0.073,0.202],[0.035,0.205],[0.139,-0.097],[-0.122,0.285],[0.13,0.177],[0.198,0.408],[-0.003,0.08],[-0.049,-0.199],[0.114,-0.008],[-0.127,0.129],[-0.112,-0.083],[-0.386,0.24],[-0.068,0.05],[0.057,0.062],[0.099,0.052],[0.143,-0.149],[0.051,0.189],[-0.139,0.378],[0.07,-0.068],[-0.083,0.239],[0.077,0.058],[0.232,-0.067],[0.16,-0.031],[-0.428,0.09],[0.047,0.107],[0.007,-0.041],[-0.123,-0.049],[0.169,0.121],[-0.045,-0.143],[-0.382,-0.198],[-0.006,0.112],[-0.021,0.147]]},{"id":"C2","raw":"arey nakko tension miyan idharich ruko lol lmk the actual descirption for ₹2,450 because QA_591 needs the new inspecton and the supply wholeslaer has to confirm the requiement before sending qa14@example.org the final report ","expected":"arey nakko tension miyan idharich ruko lol lmk the actual description for ₹2,450 because QA_591 needs the new inspection and the supply wholesaler has to confirm the requirement before sending qa14@example.org the final report ","required":true,"offsets":[[-0.37,-0.005],[-0.047,-0.275],[-0.003,0.065],[-0.194,0.084],[0.036,-0.203],[-0.245,-0.244],[-0.272,-0.39],[0.184,0.08],[-0.249,-0.116],[-0.013,0.198],[-0.074,0.053],[-0.125,-0.089],[-0.439,0.138],[0.122,0.102],[0.192,-0.054],[0.168,0.187],[0.254,0.026],[-0.042,-0.194],[-0.148,0.439],[-0.02,-0.181],[-0.136,0.137],[-0.045,-0.238],[0.227,-0.093],[0.205,0.123],[-0.384,0.196],[0.176,0.06],[-0.127,-0.047],[-0.022,-0.01],[-0.002,-0.043],[0.103,0.03],[-0.439,-0.203],[0.037,-0.013],[-0.125,-0.174],[0.138,0.151],[-0.02,-0.085],[0.072,-0.21],[-0.405,0.078],[0.022,0.012],[-0.034,-0.067],[-0.042,-0.099],[0.264,0.035],[0.074,-0.014],[0.374,-0.109],[-0.196,0.027],[0.112,-0.168],[-0.097,-0.099],[-0.016,0.061],[0.017,-0.023],[-0.416,0.106],[0.165,-0.028],[0.21,-0.224],[-0.035,0.107],[0.037,0.172],[0.131,-0.006],[-0.166,0.397],[-0.008,-0.057],[0.099,-0.134],[0.124,0.078],[-0.116,-0.123],[-0.014,-0.011],[-0.411,-0.022],[0.172,0.192],[-0.058,0.104],[-0.019,-0.011],[-0.256,0.08],[0.044,-0.234],[-0.193,-0.431],[-0.071,0.057],[-0.135,0.193],[0.248,0.085],[0.094,0.024],[0.158,0.077],[0.146,-0.381],[0.117,0.051],[-0.127,0.156],[-0.112,0.044],[-0.013,0.079],[0.177,-0.036],[0.402,-0.096],[-0.148,-0.049],[0.146,-0.056],[-0.092,0.258],[-0.238,0.039],[0.062,0.005],[0.374,-0.12],[-0.101,0.108],[0.076,0.134],[0.119,0.114],[-0.063,0.253],[-0.186,0.013],[-0.378,0.012],[-0.077,-0.19],[0.037,0.033],[-0.068,-0.044],[-0.026,-0.114],[-0.009,0.139],[0.383,0.124],[-0.285,0.138],[0.137,0.057],[0.202,-0.134],[0.103,-0.012],[0.043,-0.12],[0.107,-0.4],[0.08,0.163],[-0.087,-0.07],[0.021,0.038],[-0.023,-0.01],[0.011,0.226],[0.405,-0.066],[-0.005,0.134],[0.098,0.126],[0.082,-0.204],[-0.172,0.074],[-0.062,0.25],[-0.105,0.414],[0.015,0.119],[-0.021,-0.171],[0.089,0.2],[0.149,-0.082],[0.218,0.205],[-0.114,0.398],[0.095,-0.023],[0.075,-0.118],[-0.098,0.107],[0.208,-0.089],[0.078,0.213],[-0.124,-0.408],[0.093,-0.089],[-0.07,-0.032],[-0.06,-0.186],[-0.027,-0.064],[0.177,0.152],[-0.37,0.113],[-0.032,0.195],[-0.215,0.025],[0.01,0.157],[-0.048,0.119],[0.186,-0.054],[0.371,0.135],[0,0.206],[-0.204,-0.097],[-0.233,-0.091],[0.136,-0.061],[-0.196,0.208],[-0.388,0.106],[0.047,-0.245],[0.023,-0.072],[-0.027,-0.072],[-0.076,0.006],[-0.087,0.189],[-0.043,-0.387],[-0.166,-0.116],[-0.019,-0.044],[0.19,-0.162],[-0.09,0.068],[0.142,-0.288],[0.439,-0.064],[-0.012,-0.198],[-0.16,-0.176],[0.141,-0.238],[-0.059,0.166],[-0.046,0.107],[0.141,-0.378],[0.196,-0.052],[-0.022,0.091],[-0.018,-0.216],[-0.094,0.016],[0.018,0.082],[0.06,-0.415],[-0.026,0.033],[-0.231,-0.184],[0.104,0.127],[0.136,0.251],[-0.031,0.007],[-0.381,-0.128],[0.021,0.209],[0.137,0.119],[-0.06,0.011],[0.049,0.077],[-0.142,0.066],[-0.111,-0.4],[-0.045,0.065],[0.136,-0.139],[0.041,-0.144],[0.12,0.016],[-0.191,0.064],[-0.152,0.439],[-0.25,0.227],[-0.198,0.037],[0.007,-0.056],[0.125,-0.178],[-0.202,0.037],[0.406,-0.046],[-0.049,0.089],[-0.12,-0.099],[-0.093,0.111],[-0.006,-0.245],[-0.125,0.081],[0.142,-0.405],[-0.092,0.272],[0.207,0.227],[0.048,0.198],[0.172,0.017],[0.073,-0.204],[-0.393,-0.073],[-0.024,0.077],[-0.223,-0.015],[0.21,-0.036],[-0.146,0.009],[0.051,0.138],[-0.071,-0.423],[-0.201,-0.08],[0.045,-0.273],[-0.005,-0.081],[0.062,0.151],[-0.188,0.126],[0.068,0.435],[0.015,0.162],[-0.272,-0.22],[-0.127,0.034],[-0.17,-0.172],[-0.177,-0.19],[-0.386,0.195],[-0.032,-0.061],[0.037,-0.021]]},{"id":"C3","raw":"bro lowkey the verfication is pending 😂 miyan kaiku tension just check QA_591 and the replacemnet for ₹2,450 before kal subah 😎 ","expected":"bro lowkey the verification is pending 😂 miyan kaiku tension just check QA_591 and the replacement for ₹2,450 before kal subah 😎 ","required":false,"offsets":[[-0.069,0.4],[0.08,-0.122],[-0.104,0.119],[-0.008,0.178],[0.21,0.167],[-0.188,0.068],[0.201,-0.433],[-0.02,-0.016],[-0.236,-0.229],[0.022,0.079],[-0.032,-0.051],[0.191,0.16],[-0.414,-0.004],[-0.011,-0.054],[0.007,-0.053],[-0.029,-0.152],[-0.067,0.036],[-0.083,0.283],[-0.087,-0.421],[0.065,0.004],[-0.175,-0.013],[-0.131,0.008],[-0.104,0.1],[0.05,-0.006],[0.379,-0.032],[-0.029,-0.112],[-0.056,-0.017],[-0.117,-0.202],[-0.07,0.119],[0.004,0.096],[0.44,0.196],[0.093,-0.012],[0.041,0.11],[-0.116,-0.095],[0.119,-0.061],[0.054,-0.041],[-0.38,0.213],[-0.025,0.07],[-0.162,-0.163],[-0.152,0.053],[0.051,0.267],[-0.144,-0.031],[0.097,-0.438],[-0.257,-0.239],[-0.125,-0.055],[-0.165,-0.131],[-0.093,0.094],[-0.115,0.158],[-0.387,0.157],[0.242,0.038],[-0.059,0.057],[0.054,-0.034],[0.154,-0.102],[0.106,0.094],[-0.081,0.374],[-0.061,0.111],[0.064,0.148],[-0.034,0.091],[0.18,0.064],[-0.083,0.066],[0.156,-0.436],[-0.228,-0.099],[0.214,0.106],[0.054,-0.21],[-0.012,0.05],[-0.039,-0.045],[0.435,0.235],[0.026,0.079],[0.149,-0.029],[0.17,0.226],[-0.06,0.135],[-0.151,0.075],[-0.07,0.41],[-0.045,0.207],[0.13,-0.201],[-0.068,0.088],[-0.133,-0.112],[-0.051,0.215],[0.374,0.011],[0.044,-0.057],[0.173,-0.112],[0.049,-0.004],[0.002,0.211],[-0.084,-0.048],[0.376,0.23],[0.184,0.142],[-0.046,-0.031],[-0.153,0.137],[0.2,-0.147],[0.055,-0.05],[0.411,-0.147],[0.167,-0.035],[-0.066,0.037],[0.024,-0.034],[-0.164,-0.183],[-0.093,-0.245],[0.134,-0.415],[0.09,0.066],[-0.232,-0.017],[0.048,-0.108],[-0.141,0.098],[0.253,-0.148],[0.141,-0.415],[-0.123,-0.067],[0.022,0.083],[-0.239,0.045],[0.007,-0.075],[-0.243,-0.079],[0.142,-0.371],[-0.119,-0.171],[-0.019,-0.06],[-0.068,-0.099],[-0.273,-0.018],[-0.091,-0.145],[-0.437,-0.232],[-0.218,0.093],[0.024,-0.174],[-0.185,0.048],[0.077,0.002],[-0.084,-0.012],[-0.032,-0.394],[0.086,-0.155],[0.098,0.046],[0.017,-0.017],[0.037,-0.048],[-0.171,-0.007],[0.237,0.419],[0.044,0.198]]}]}
"""#
    private func dataset()throws->Hard14SpeedDataset {try JSONDecoder().decode(Hard14SpeedDataset.self,from:Data(datasetJSON.utf8))}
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
        print("SYNAPSE_HARD14_PACED seed=\(data.schedule.seed) intervals=\(data.schedule.intervals_ms) holdMS=\(data.schedule.hold_ms)")
        var sumChars=0,sumSeconds=0.0,sumEvents=0,exactLiterals=0,literalCount=0,exactCorrections=0,correctionCount=0,protectedWrong=0,geometryMistakes=0
        for (index,row) in all.enumerated() {
            let correcting=index>=data.literals.count
            let raw=Array(row.raw)
            XCTAssertEqual(row.offsets.count,raw.count)
            let missing=raw.filter{ c in
                !(c.isASCII && c.isLetter) && !pages.contains(where:{spec.keys(for:$0).contains{$0.label==String(c)}})
            }
            if !missing.isEmpty {
                print("SYNAPSE_HARD14_PACED case=\(row.id) UNSUPPORTED missing=\(missing)");continue
            }
            let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
            defer{defaults.removePersistentDomain(forName:suite)}
            let profile=LocalProfile(defaults)
            profile.value.correct=correcting;profile.value.learn=false
            profile.value.options.capitalize=false;profile.value.options.period=false
            profile.value.options.adapt=false
            let board=KeyboardViewController(),doc=Hard14SpeedProxy()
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
            print("SYNAPSE_HARD14_PACED case=\(row.id) raw_chars=\(raw.count) delivered_chars=\(nPrintable) modifier_events=\(nEvents-nPrintable) elapsed=\(elapsed) WPM=\(actualWPM) eventWPM=\(eventWPM) actualMeanDownIntervalMS=\(average) callback_p95_ms=\(p95) geometry_misses=\(mistakes) selected_distance=\(distance(selected,row.raw)) final_target_distance=\(distance(result,row.expected)) exact=\(good) required=\(row.required)")
            print("SYNAPSE_HARD14_PACED_TEXT \(row.id) raw=\(row.raw) selected=\(selected) intended=\(row.expected) actual=\(result)")
        }
        print("SYNAPSE_HARD14_PACED aggregate chars=\(sumChars) events=\(sumEvents) elapsed=\(sumSeconds) actualWPM=\(Double(sumChars)*12/sumSeconds) literals=\(exactLiterals)/\(literalCount) corrections=\(exactCorrections)/\(correctionCount) protected_wrong=\(protectedWrong) geometry_misses=\(geometryMistakes)")
    }

}
