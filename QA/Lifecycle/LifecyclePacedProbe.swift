import XCTest
import UIKit
@testable import GlassBoard

private struct LifecycleSpeedDataset:Decodable {
    struct Schedule:Decodable {let seed:Int;let intervals_ms:[Double];let hold_ms:Double}
    struct Row:Decodable {let id:String;let raw:String;let expected:String;let required:Bool;let offsets:[[Double]]}
    let schedule:Schedule
    let literals:[Row]
    let corrections:[Row]
}
@MainActor
private final class LifecycleSpeedProxy:NSObject,UITextDocumentProxy {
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
final class LifecyclePacedProbe:XCTestCase {
    // Independent dataset at immutable c3d60afa1; injected callbacks, not
    // hardware touch sensing/actual haptic or screen-render timestamps.
    private let datasetJSON = #"""
{"schedule":{"seed":260094,"intervals_ms":[60,70,110,180,247],"mean_ms":133.4,"ideal_wpm":89.955,"hold_ms":22,"rotate_by_case_index":true,"offset_scale":"visible key width/height","mode_and_shift_offsets":[0,0]},"literals":[{"id":"L1","raw":"bhai kal subah meeting hai so keep the draft ready and do not alter the names in the report please check the configuration and the telemetry before handing over the test results because the team needs a reliable record of every change","expected":"bhai kal subah meeting hai so keep the draft ready and do not alter the names in the report please check the configuration and the telemetry before handing over the test results because the team needs a reliable record of every change","required":true,"offsets":[[0.399,-0.074],[-0.059,-0.082],[-0.102,0.096],[-0.2,0.047],[0.026,0.237],[-0.03,0.005],[-0.103,-0.031],[-0.418,-0.002],[0.122,-0.136],[-0.224,-0.133],[0.011,0.03],[0.07,0.147],[-0.097,0.114],[-0.04,0.017],[0.009,-0.426],[0.075,-0.179],[0.01,-0.118],[0.128,-0.17],[0.074,-0.04],[0.272,-0.03],[0.023,-0.128],[0.389,0.063],[0.012,0.077],[-0.116,-0.079],[0.09,-0.027],[0.137,0.053],[0.102,-0.198],[-0.14,0.16],[-0.377,0.062],[-0.15,-0.135],[-0.104,0.037],[0.133,-0.017],[-0.006,0.056],[0.136,-0.1],[0.031,0.129],[-0.118,0.414],[0.074,-0.052],[-0.026,-0.077],[0.099,0.117],[0.125,-0.092],[0.157,0.143],[0.225,0.174],[-0.416,0.032],[-0.036,0.098],[-0.03,-0.073],[-0.069,0.017],[-0.033,-0.036],[-0.021,-0.166],[0.04,0.019],[0.403,0.237],[0.003,0.009],[-0.021,-0.016],[-0.115,-0.088],[0.051,0.2],[-0.209,0.108],[0.078,-0.095],[0.085,0.371],[0.114,0.136],[-0.152,-0.057],[0.095,-0.237],[0.161,-0.03],[-0.165,-0.034],[-0.125,0.074],[0.421,0.054],[-0.009,-0.077],[-0.053,0.087],[0.135,0.092],[-0.059,0.137],[0.069,0.09],[-0.23,-0.147],[-0.385,-0.119],[-0.038,-0.003],[-0.098,-0.043],[0.041,-0.119],[0.025,-0.066],[0.018,0.12],[0.002,0.098],[0.082,-0.377],[0.178,-0.252],[-0.232,-0.074],[0.113,0.04],[-0.111,-0.212],[-0.08,0.026],[-0.148,-0.015],[0.116,-0.396],[-0.089,-0.226],[0.149,0.12],[-0.262,0.098],[0.026,-0.051],[-0.038,0],[0.072,-0.07],[0.203,-0.429],[-0.168,-0.046],[0.106,0.156],[-0.155,0.04],[0.006,-0.121],[-0.247,-0.077],[-0.057,0.221],[-0.222,0.392],[0.027,0.164],[-0.15,-0.14],[0.109,-0.234],[-0.189,0.01],[0.025,0.172],[-0.056,-0.075],[0.392,0.03],[0.056,-0.036],[-0.028,-0.009],[-0.11,0.023],[-0.01,-0.075],[-0.036,-0.002],[-0.027,0.112],[0.422,-0.008],[0.228,0.076],[-0.194,-0.025],[0.237,0.169],[0.196,-0.145],[0.016,0.047],[0.072,-0.263],[-0.418,0.1],[-0.004,0.117],[0.021,-0.048],[-0.128,0.151],[-0.202,-0.056],[-0.173,-0.093],[-0.016,0.032],[0.127,0.402],[-0.018,0.053],[-0.16,0.059],[0.071,0.009],[0.178,0.204],[-0.076,0.084],[-0.055,0.149],[-0.398,0.128],[0.008,-0.128],[-0.093,-0.082],[0.034,0.075],[0.018,0.05],[0.025,-0.119],[-0.107,-0.126],[0.205,-0.419],[0.111,0.123],[-0.069,-0.155],[0.045,-0.08],[0.005,-0.124],[-0.057,-0.145],[0.115,0.072],[-0.09,0.409],[-0.081,0.1],[-0.028,-0.214],[-0.007,-0.064],[-0.051,0.112],[0.117,-0.066],[0.118,0.244],[-0.033,0.387],[0.023,0.021],[-0.072,0.078],[0.197,-0.134],[0.007,0.074],[-0.018,0.268],[0.182,0.151],[0.387,-0.157],[0.064,0.178],[-0.084,0.221],[-0.031,0.16],[0.079,-0.179],[-0.206,0.038],[-0.206,-0.132],[0.023,0.39],[-0.005,-0.022],[-0.072,-0.032],[0.011,0.024],[0.045,0.113],[-0.077,-0.046],[0.215,-0.098],[-0.189,-0.424],[-0.1,0.045],[0.123,0.032],[-0.158,-0.023],[-0.083,0.182],[-0.122,0.246],[0.272,-0.134],[0,0.396],[0.127,0.021],[-0.05,0.024],[-0.169,0.225],[-0.009,0.124],[0.162,-0.039],[-0.047,0.077],[-0.171,0.379],[-0.063,0.153],[0.049,-0.171],[0.044,0.163],[0.027,-0.261],[-0.177,-0.111],[-0.014,0.018],[-0.393,0.126],[-0.208,-0.138],[-0.057,0.133],[0.077,0.089],[-0.043,0.065],[-0.215,0.217],[0.177,-0.002],[0.391,-0.201],[-0.123,-0.05],[-0.152,-0.11],[0.068,-0.029],[0.127,-0.083],[-0.036,-0.156],[0.04,-0.083],[0.404,-0.126],[0.233,-0.099],[-0.144,-0.214],[0.021,-0.003],[0.052,-0.018],[-0.206,-0.03],[-0.08,-0.14],[-0.034,-0.381],[0.076,0.199],[-0.032,-0.093],[0.086,-0.204],[-0.032,-0.06],[-0.134,-0.053],[-0.178,0.099],[0.396,0.02],[-0.045,-0.037],[0.012,-0.214],[-0.009,-0.191],[0.115,0.011],[0.097,-0.017],[0.082,-0.106],[0.398,-0.121],[-0.097,-0.038],[0.159,0.028]]},{"id":"L2","raw":"warehouse team: check the 16A socket, spare fuse, ₹2,380 quote and 12% reserve; reference QA_094, demo+qa@example.org, /docs/build_4 and https://example.org/qa. Keep the identifiers unchanged, and note the final version as v4.2","expected":"warehouse team: check the 16A socket, spare fuse, ₹2,380 quote and 12% reserve; reference QA_094, demo+qa@example.org, /docs/build_4 and https://example.org/qa. Keep the identifiers unchanged, and note the final version as v4.2","required":true,"offsets":[[-0.006,-0.395],[0.019,0.003],[0.075,-0.232],[-0.127,-0.118],[0.04,-0.038],[0.12,0.02],[-0.015,-0.158],[0.03,-0.426],[-0.026,0.03],[-0.021,0.053],[0.11,0.152],[0.15,-0.257],[0.037,-0.187],[0.16,-0.01],[-0.41,0.19],[-0.043,-0.175],[0.018,0.027],[-0.047,-0.109],[0.008,0.017],[-0.1,0.073],[-0.047,-0.12],[0.394,-0.013],[-0.011,-0.014],[0.143,0.005],[0.003,-0.045],[-0.028,-0.131],[-0.032,0.088],[0.008,0.226],[-0.397,-0.013],[-0.105,-0.133],[-0.051,0.191],[0.093,-0.153],[-0.065,-0.141],[0.003,-0.077],[0.185,0.145],[-0.071,-0.407],[-0.034,-0.226],[-0.204,-0.139],[-0.11,-0.005],[-0.016,-0.256],[0.138,0.077],[-0.098,-0.112],[-0.149,0.417],[-0.026,0.064],[0.095,0.192],[0.107,0.031],[0.044,0.138],[-0.229,-0.193],[-0.025,0.083],[0.007,-0.406],[-0.026,-0.203],[0.026,0.051],[-0.123,0.064],[0.157,-0.014],[0.005,-0.031],[0.036,0.09],[0.403,-0.01],[0.014,0.05],[0.043,0.062],[-0.064,0.051],[0.017,-0.124],[-0.067,0.224],[-0.061,-0.138],[0.415,-0.07],[-0.081,-0.047],[0.176,0.05],[0.137,-0.093],[-0.027,-0.085],[-0.109,0.035],[0.193,-0.043],[0.005,-0.39],[0.024,-0.171],[0.075,0.096],[0.167,0.099],[0.171,0.088],[-0.066,0.012],[-0.123,0.207],[0.087,0.411],[-0.021,0.093],[-0.059,-0.132],[0.13,-0.138],[0.087,0.047],[-0.045,0.048],[-0.191,0.099],[-0.422,-0.022],[-0.037,0.123],[0.024,0.144],[0.069,0.111],[0.063,0.192],[0.14,-0.169],[-0.19,0.047],[-0.407,0.176],[0.083,-0.016],[0.199,0.09],[0.02,0.128],[0.013,-0.15],[0.014,-0.016],[0.106,0.006],[-0.04,0.426],[0.001,-0.086],[0.081,0.068],[-0.07,-0.056],[0.012,0.188],[-0.02,-0.069],[0.159,0.017],[-0.047,-0.371],[0.193,0.012],[0.051,-0.219],[0.133,0.236],[0.049,0.115],[-0.106,0.021],[0.127,-0.144],[-0.389,0.184],[-0.052,-0.238],[0.117,-0.035],[0.127,0.087],[0.127,0.131],[-0.146,0.102],[-0.085,-0.03],[0.068,-0.41],[0.223,-0.013],[-0.068,-0.08],[-0.075,-0.058],[-0.016,-0.243],[0.118,0.212],[0.077,0.091],[0.065,0.406],[0.185,-0.113],[-0.039,-0.057],[-0.017,0.23],[0.008,0.041],[0.028,-0.018],[-0.138,0.132],[0.137,0.395],[0.038,0.154],[-0.146,0.025],[0.033,0.175],[0.091,-0.013],[0.095,0.106],[0.099,0.05],[0.003,0.371],[-0.031,-0.121],[0.132,-0.06],[0.023,-0.08],[-0.016,-0.213],[0.09,0.242],[-0.048,-0.172],[-0.084,0.409],[-0.235,0.19],[0.184,-0.174],[0.054,-0.148],[-0.066,-0.109],[-0.008,-0.192],[0.028,0.111],[-0.387,-0.152],[-0.058,-0.036],[0.115,0.101],[0.018,0.009],[-0.014,0.258],[-0.063,-0.021],[0.052,-0.155],[0.145,0.372],[-0.083,-0.007],[-0.023,0.155],[0.071,-0.077],[0.097,-0.131],[-0.084,-0.115],[0.019,-0.03],[0.399,-0.079],[0.102,0.041],[0.132,-0.072],[-0.091,0.098],[-0.027,-0.033],[-0.181,-0.008],[-0.169,0],[-0.384,-0.021],[-0.175,-0.107],[0.001,0.139],[0.05,0.061],[-0.046,-0.05],[-0.058,0.037],[-0.028,0.031],[-0.12,-0.426],[-0.184,-0.053],[-0.134,0.073],[-0.106,0.09],[0.221,-0.154],[0.069,-0.184],[-0.095,0.191],[0.405,-0.141],[0.015,0.14],[-0.256,-0.01],[0.153,0.271],[-0.035,0.052],[0.132,-0.021],[-0.013,-0.143],[-0.391,0.123],[0.129,-0.02],[-0.037,-0.035],[-0.195,-0.113],[-0.08,0.007],[-0.02,0.082],[0.136,0.05],[0.064,-0.406],[-0.065,-0.225],[-0.015,-0.063],[0.021,0.2],[-0.04,0.093],[-0.021,0.105],[-0.057,-0.08],[0.127,-0.417],[-0.144,0.146],[0.064,0.074],[-0.093,0.048],[0.201,0.215],[0.057,0.027],[-0.069,0.246],[0.1,-0.388],[-0.204,-0.024],[-0.086,0.059],[-0.04,0.014],[0.037,-0.203],[0.055,-0.082],[0.029,-0.06],[-0.416,0.108],[-0.063,-0.019],[0.09,0.031]]}],"corrections":[{"id":"C1","raw":"please arrange the equipmnt and check the avaialble stock before the maintenace team arrives because the office needs an immedate replacment and we must update the delivery note before closing the store this evening ","expected":"please arrange the equipment and check the available stock before the maintenance team arrives because the office needs an immediate replacement and we must update the delivery note before closing the store this evening ","required":true,"offsets":[[0.38,0.239],[-0.07,0.033],[-0.141,0.012],[0.208,-0.077],[-0.067,-0.039],[-0.248,-0.006],[0.004,-0.07],[0.384,-0.001],[0.04,-0.012],[0.098,-0.146],[0.073,0.258],[0.099,-0.044],[0.004,0.149],[-0.051,-0.213],[0.375,0.132],[-0.169,0.054],[0.005,-0.25],[0.106,0.213],[-0.056,0.044],[0.014,-0.136],[-0.048,-0.041],[0.017,0.388],[0.163,0.025],[0.103,-0.14],[-0.1,0.167],[-0.041,0.085],[0.051,-0.139],[-0.157,0.114],[0.375,-0.118],[0.129,-0.239],[0.02,-0.096],[-0.082,-0.057],[0.179,-0.061],[-0.053,0.117],[-0.052,0.016],[-0.082,0.407],[-0.215,0.095],[-0.23,-0.016],[-0.023,0.126],[0.071,-0.083],[-0.098,0.095],[0.02,0.011],[0.39,-0.15],[0.149,-0.171],[-0.085,0.02],[-0.03,0.057],[0.033,0.001],[-0.01,0.159],[0.065,-0.117],[-0.411,0.1],[-0.119,-0.03],[-0.128,0.061],[0.096,0.141],[0.115,0.203],[-0.191,-0.008],[0,-0.028],[0.392,0.082],[0.125,-0.12],[0.061,-0.018],[0.106,0.023],[0.001,-0.09],[-0.008,-0.24],[-0.067,-0.209],[-0.036,0.421],[-0.18,0.018],[-0.049,0.002],[-0.137,-0.075],[-0.098,0.148],[-0.002,0.012],[0.099,0.103],[-0.377,-0.014],[-0.09,0.077],[-0.141,-0.023],[0.071,0.19],[-0.257,0.002],[-0.198,0.048],[-0.11,0.068],[0.392,0.069],[-0.196,0.052],[-0.234,-0.212],[0.014,-0.04],[-0.064,0.072],[-0.194,0.156],[-0.074,0.107],[0.035,-0.402],[0.033,-0.195],[-0.007,0.064],[-0.012,-0.13],[0.043,0.071],[0.174,-0.197],[0.202,-0.235],[-0.183,0.415],[-0.168,-0.219],[0.079,-0.041],[-0.041,0.138],[0.156,-0.106],[-0.078,0.212],[-0.168,0.207],[0.416,0.132],[0.204,-0.044],[0.029,0.081],[0.054,0.083],[-0.232,-0.142],[-0.153,0.21],[-0.136,0.07],[0.026,0.372],[0.071,0.073],[0.083,-0.066],[-0.113,0.242],[-0.096,0.118],[-0.015,-0.018],[-0.172,0.004],[-0.026,-0.384],[0.169,-0.151],[0.051,0.149],[0.132,0.084],[-0.166,0.015],[-0.034,0.01],[-0.056,0.075],[-0.415,0.056],[0.011,-0.029],[0.183,0.045],[-0.211,-0.174],[-0.003,0.099],[-0.071,0.255],[-0.197,-0.227],[0.109,-0.383],[0.276,0.027],[-0.031,0.046],[0.151,0.074],[-0.006,0.072],[0.158,0],[-0.04,-0.093],[0.423,-0.216],[-0.149,0.034],[-0.061,0.029],[-0.015,-0.045],[0.187,-0.159],[-0.027,0.094],[0.048,0.197],[-0.089,0.389],[0.147,0.024],[0.143,-0.14],[0.089,0.162],[-0.022,0.04],[0.086,-0.112],[0.011,0.078],[-0.066,0.381],[0.009,0.19],[0.052,-0.084],[-0.104,-0.201],[0.046,-0.157],[-0.028,-0.244],[0.138,-0.029],[-0.125,-0.393],[0.183,0.04],[0.047,0.184],[-0.204,-0.091],[-0.112,0.052],[0.061,0.148],[0.152,-0.088],[-0.407,-0.002],[0.047,0.057],[-0.166,-0.098],[-0.018,-0.069],[-0.195,-0.187],[0.048,-0.109],[-0.184,0.006],[0.208,0.372],[-0.011,-0.094],[-0.048,0.069],[-0.044,0.194],[-0.066,0.015],[-0.194,0.033],[-0.171,0.08],[0.034,0.428],[0.152,0.119],[0.106,0.028],[-0.154,-0.204],[-0.141,0.177],[-0.011,-0.046],[0.074,-0.178],[0.063,0.415],[-0.239,-0.028],[0.207,0.188],[-0.045,-0.034],[-0.072,-0.109],[-0.03,0.009],[0.074,-0.041],[0.06,0.385],[-0.017,-0.12],[-0.047,0.11],[0.197,0.002],[0,-0.173],[0.114,0.046],[-0.026,0.021],[0.419,-0.028],[-0.07,-0.008],[-0.09,-0.022],[0.074,-0.012],[0.022,0.253],[0.21,0.159],[-0.108,-0.117],[0.109,0.379],[-0.05,0.036],[0.034,-0.004],[-0.118,-0.097],[0.071,-0.026],[0.12,0.071],[-0.124,0.101],[0.422,-0.108],[0.072,0.2],[-0.205,-0.233],[0.213,-0.083],[0.031,0.071],[0.044,0.058]]},{"id":"C2","raw":"haan yaar kal subah tak the final quotion for ₹3,450 should be ready; check QA_094 and 16A items with the actual specfication before sharing demo+qa@example.org and the revised availabilty list to the team for their aproval ","expected":"haan yaar kal subah tak the final quotation for ₹3,450 should be ready; check QA_094 and 16A items with the actual specification before sharing demo+qa@example.org and the revised availability list to the team for their approval ","required":true,"offsets":[[0.008,0.409],[-0.036,-0.006],[0.153,-0.271],[0.027,-0.019],[-0.004,0.215],[-0.028,-0.108],[0.078,-0.236],[-0.403,-0.208],[0.05,0.084],[0.003,0.075],[0.054,-0.109],[-0.073,0.083],[-0.119,-0.19],[-0.082,-0.004],[-0.136,-0.385],[0.096,0.057],[0.056,-0.039],[0.049,0.029],[0.069,-0.158],[0.083,-0.032],[0.005,-0.027],[0.404,0.055],[0.063,0.007],[-0.077,-0.099],[-0.136,0.095],[0.022,-0.204],[0.022,-0.007],[0.027,0.072],[-0.409,0.196],[0.22,-0.14],[0.025,0.007],[0.21,-0.168],[-0.026,-0.056],[-0.159,0.001],[-0.126,0.25],[0.019,0.423],[0.096,0.112],[0.04,0.111],[0.043,0.169],[-0.054,0.068],[0.037,-0.238],[-0.142,-0.154],[-0.221,0.373],[-0.182,0.08],[-0.052,-0.112],[-0.001,-0.104],[0.099,0.212],[-0.046,-0.12],[0.06,0.094],[0.395,-0.123],[-0.036,-0.056],[0.056,0.208],[-0.012,0.131],[-0.1,-0.07],[0.052,0.055],[0.016,0.062],[0.252,0.392],[0,-0.089],[-0.108,0.209],[0.084,0.049],[0.114,0.051],[-0.165,0.026],[-0.012,-0.066],[0.054,-0.377],[-0.071,-0.074],[0.011,-0.06],[-0.128,0.153],[0.009,0.066],[-0.049,0.134],[-0.046,-0.045],[0.21,-0.376],[-0.046,0.158],[-0.028,-0.001],[0.071,0.072],[0.03,0.14],[0.148,0.036],[-0.053,0.054],[-0.002,-0.371],[-0.038,-0.101],[0.052,0.016],[-0.047,0.214],[0.223,-0.064],[-0.141,0.052],[0.056,-0.02],[0.013,-0.384],[0.117,-0.159],[0.242,0.104],[0.044,-0.057],[0.013,0.238],[-0.05,-0.128],[-0.095,-0.074],[-0.406,-0.075],[0.067,0.11],[-0.04,-0.024],[-0.182,0.143],[0.032,-0.042],[-0.243,0.008],[0.135,-0.021],[0.421,0.203],[0.053,0.044],[-0.234,-0.061],[-0.012,0.091],[-0.186,-0.076],[-0.012,-0.062],[-0.036,0.074],[-0.427,0.025],[-0.196,-0.189],[-0.016,-0.091],[0.035,-0.023],[0.136,-0.05],[0.097,0.011],[-0.018,-0.035],[-0.422,-0.154],[-0.061,-0.082],[0.092,-0.055],[0.196,0.008],[0.062,0.092],[-0.034,-0.147],[0.08,-0.095],[-0.084,0.401],[-0.145,-0.176],[0.024,-0.21],[-0.035,-0.134],[0.072,0.26],[-0.114,-0.162],[-0.018,0.233],[0.003,-0.411],[0.131,0.059],[0.01,-0.009],[-0.106,-0.141],[0.124,0.019],[-0.075,-0.124],[-0.011,-0.069],[-0.389,0.061],[0.096,-0.199],[-0.022,0.163],[-0.127,-0.074],[0.085,0.103],[-0.136,-0.098],[0.201,-0.069],[-0.049,-0.407],[-0.158,-0.08],[0.058,-0.04],[-0.109,-0.17],[0.156,-0.119],[-0.113,0.002],[0.095,0.131],[0.027,0.38],[0.118,-0.127],[0.06,0.062],[0.105,0.159],[0.009,0.048],[-0.071,0.114],[0.199,0.104],[-0.019,0.375],[0.12,-0.051],[0.079,-0.15],[0.097,-0.197],[-0.173,-0.068],[0.079,0.007],[0.031,-0.198],[0.153,0.388],[0.059,-0.036],[0.205,-0.112],[0.007,-0.133],[-0.129,0.014],[-0.188,-0.17],[0.078,-0.003],[0.006,-0.385],[-0.043,-0.041],[0.142,0.073],[-0.23,0.051],[-0.122,-0.177],[0.134,-0.019],[0.023,0.142],[-0.005,-0.424],[0.116,0.045],[-0.068,0.055],[-0.199,-0.111],[-0.115,0.055],[0.158,-0.148],[0.225,0.084],[-0.427,-0.054],[0.057,0.058],[-0.041,0.098],[0.065,0.012],[-0.127,0.125],[-0.107,-0.111],[0.11,-0.003],[0.39,-0.147],[0.073,-0.075],[-0.23,0.057],[-0.075,0.175],[-0.079,0.178],[-0.063,-0.04],[-0.054,-0.007],[-0.429,-0.121],[0.011,0.223],[-0.038,0.118],[-0.085,0.079],[0.069,0.03],[-0.145,-0.026],[-0.137,0.007],[-0.392,-0.14],[0.224,-0.008],[-0.012,0.022],[-0.046,-0.101],[0.125,0.177],[0.06,0.001],[0.198,0.01],[0.114,-0.424],[0.151,0.089],[0.102,-0.189],[0.012,0.111],[-0.003,-0.144],[0.014,0.199],[-0.14,0.024],[-0.392,-0.067],[-0.076,0.055],[-0.159,-0.14],[0.055,0.216],[-0.082,0.026],[0.031,-0.169],[0.033,-0.17]]}]}
"""#
    private func dataset()throws->LifecycleSpeedDataset {try JSONDecoder().decode(LifecycleSpeedDataset.self,from:Data(datasetJSON.utf8))}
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
        print("SYNAPSE_LIFECYCLE_PACED seed=\(data.schedule.seed) intervals=\(data.schedule.intervals_ms) holdMS=\(data.schedule.hold_ms)")
        var sumChars=0,sumSeconds=0.0,sumEvents=0,exactLiterals=0,literalCount=0,exactCorrections=0,correctionCount=0,protectedWrong=0,geometryMistakes=0
        for (index,row) in all.enumerated() {
            let correcting=index>=data.literals.count
            let raw=Array(row.raw)
            XCTAssertEqual(row.offsets.count,raw.count)
            let missing=raw.filter{ c in
                !(c.isASCII && c.isLetter) && !pages.contains(where:{spec.keys(for:$0).contains{$0.label==String(c)}})
            }
            if !missing.isEmpty {
                print("SYNAPSE_LIFECYCLE_PACED case=\(row.id) UNSUPPORTED missing=\(missing)");continue
            }
            let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
            defer{defaults.removePersistentDomain(forName:suite)}
            let profile=LocalProfile(defaults)
            profile.value.correct=correcting;profile.value.learn=false
            profile.value.options.capitalize=false;profile.value.options.period=false
            profile.value.options.adapt=false
            let board=KeyboardViewController(),doc=LifecycleSpeedProxy()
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
            print("SYNAPSE_LIFECYCLE_PACED case=\(row.id) raw_chars=\(raw.count) delivered_chars=\(nPrintable) modifier_events=\(nEvents-nPrintable) elapsed=\(elapsed) WPM=\(actualWPM) eventWPM=\(eventWPM) actualMeanDownIntervalMS=\(average) callback_p95_ms=\(p95) geometry_misses=\(mistakes) selected_distance=\(distance(selected,row.raw)) final_target_distance=\(distance(result,row.expected)) exact=\(good) required=\(row.required)")
            print("SYNAPSE_LIFECYCLE_PACED_TEXT \(row.id) raw=\(row.raw) selected=\(selected) intended=\(row.expected) actual=\(result)")
        }
        print("SYNAPSE_LIFECYCLE_PACED aggregate chars=\(sumChars) events=\(sumEvents) elapsed=\(sumSeconds) actualWPM=\(Double(sumChars)*12/sumSeconds) literals=\(exactLiterals)/\(literalCount) corrections=\(exactCorrections)/\(correctionCount) protected_wrong=\(protectedWrong) geometry_misses=\(geometryMistakes)")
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
            let board=KeyboardViewController(),doc=LifecycleSpeedProxy()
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
            print("SYNAPSE_LIFECYCLE_PACED overlap case=\(row.id) chars=\(raw.count) WPM=\(Double(raw.count)*12/seconds) selected_exact=\(selected==row.raw) actual_exact=\(doc.text==row.raw)")
        }
        print("SYNAPSE_LIFECYCLE_PACED overlap aggregate reversed-lift-pairs=\(pairs) chars=\(chars) exact_passages=\(correct) WPM=\(Double(chars)*12/max(0.001,elapsed))")
    }
}
