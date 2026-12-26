import XCTest
import UIKit
@testable import GlassBoard
private struct Hard17Gesture:Decodable {
 let id:String;let duration_ms:Int;let required:Bool;let word:String;let after_tap:String;let expected:String;let swipeOffsets:[[Double]];let tapOffsets:[[Double]]
}
final class Hard17GestureProbe:XCTestCase {
 @MainActor func testTimedSwipeThenTaps() async throws {
  let data = #"""
[{"id":"G1","word":"photography","after_tap":" now","expected":"photography now","required":true,"swipeOffsets":[[-0.034,0.002],[-0.02,0],[0.084,-0.139],[-0.135,0.142],[-0.03,-0.003],[0.058,0.07],[0.091,0],[-0.084,0.033],[-0.072,0.126],[-0.081,0.072],[-0.013,-0.006]],"tapOffsets":[[-0.169,0.083],[0.006,0.217],[-0.17,0.063],[0.006,-0.097]],"duration_ms":638},{"id":"G2","word":"documentary","after_tap":" next","expected":"documentary next","required":true,"swipeOffsets":[[0.002,-0.078],[0.085,0.015],[-0.073,-0.085],[-0.008,-0.046],[-0.015,-0.028],[0.115,-0.068],[-0.056,0.057],[0.12,0.001],[-0.024,0.047],[-0.103,0.067],[-0.02,0.145]],"tapOffsets":[[0.204,0.035],[-0.072,0.026],[-0.054,-0.223],[-0.015,0.087],[0.065,0.169]],"duration_ms":638},{"id":"G3","word":"animation","after_tap":" bhai","expected":"animation bhai","required":true,"swipeOffsets":[[0.07,-0.062],[-0.055,-0.049],[0.007,0.02],[-0.062,0.115],[0.094,0.029],[-0.027,0.032],[-0.067,-0.121],[-0.048,-0.005],[-0.074,0.11]],"tapOffsets":[[-0.078,0.081],[-0.182,-0.057],[0.099,-0.058],[-0.103,0.181],[0.093,0.046]],"duration_ms":522},{"id":"G4","word":"audience","after_tap":" okay","expected":"audience okay","required":true,"swipeOffsets":[[-0.019,-0.009],[0.073,-0.073],[0.034,0.082],[0.029,0.029],[-0.025,0.123],[-0.06,0.011],[0.027,0.11],[0.003,0.136]],"tapOffsets":[[-0.099,-0.215],[-0.086,-0.019],[-0.101,-0.004],[0.251,-0.163],[0.09,0.016]],"duration_ms":464},{"id":"G5","word":"performance","after_tap":" ready","expected":"performance ready","required":true,"swipeOffsets":[[-0.061,-0.021],[-0.02,-0.074],[0.161,-0.09],[-0.091,-0.054],[0.049,-0.107],[0.019,-0.096],[0.006,0.018],[0.037,-0.058],[0.11,0.121],[0.067,0.102],[-0.149,-0.012]],"tapOffsets":[[-0.064,0.097],[0.007,-0.164],[0.134,0.176],[0.246,0.062],[0.194,0.216],[0.003,0.224]],"duration_ms":638},{"id":"G6","word":"orchestra","after_tap":" now","expected":"orchestra now","required":true,"swipeOffsets":[[-0.029,0.005],[0.051,-0.081],[-0.087,-0.068],[0.011,-0.123],[-0.117,-0.057],[-0.004,-0.043],[-0.054,0.006],[0.104,0.112],[0.047,-0.017]],"tapOffsets":[[-0.036,-0.052],[-0.139,0.132],[0.199,0.124],[0.014,0.082]],"duration_ms":522},{"id":"G7","word":"concert","after_tap":" next","expected":"concert next","required":true,"swipeOffsets":[[0.015,-0.06],[-0.026,-0.067],[0.046,-0.1],[-0.124,-0.072],[-0.035,0.028],[-0.14,0.051],[-0.087,0.018]],"tapOffsets":[[0.173,0.17],[0.048,-0.039],[-0.141,0.052],[0.053,0.158],[-0.169,-0.002]],"duration_ms":406},{"id":"G8","word":"presentation","after_tap":" bhai","expected":"presentation bhai","required":true,"swipeOffsets":[[0.029,-0.003],[0.156,-0.014],[0.043,0.1],[-0.034,0.041],[-0.102,0.041],[0.124,-0.035],[-0.044,0.04],[0.114,0.076],[0.044,-0.061],[-0.113,-0.048],[-0.025,0.007],[0.02,0.042]],"tapOffsets":[[0.079,-0.107],[0.063,0.019],[-0.127,0.183],[-0.041,0.198],[0.161,0.15]],"duration_ms":696},{"id":"G9","word":"costume","after_tap":" okay","expected":"costume okay","required":true,"swipeOffsets":[[0.067,0.093],[-0.075,0.139],[0.128,0.031],[-0.118,-0.025],[0.107,0],[-0.113,0.007],[-0.068,-0.158]],"tapOffsets":[[0.251,-0.026],[0.064,-0.129],[-0.049,-0.023],[0.148,-0.262],[0.134,-0.071]],"duration_ms":406},{"id":"G10","word":"wardrobe","after_tap":" ready","expected":"wardrobe ready","required":true,"swipeOffsets":[[0.004,-0.159],[-0.134,-0.082],[0.038,-0.105],[0.03,0.011],[0.005,0.099],[-0.139,0.113],[0.036,0.069],[-0.046,0.007]],"tapOffsets":[[-0.153,-0.171],[-0.153,0.083],[-0.108,-0.052],[-0.122,0.066],[0.157,0.213],[-0.098,0.003]],"duration_ms":464},{"id":"G11","word":"creative","after_tap":" now","expected":"creative now","required":true,"swipeOffsets":[[0.013,0.017],[-0.102,-0.096],[0.097,-0.132],[-0.103,0.071],[-0.082,0],[0.087,-0.063],[0.063,-0.028],[0.029,0.027]],"tapOffsets":[[-0.217,-0.11],[0.013,0.203],[-0.097,-0.095],[-0.038,-0.028]],"duration_ms":464},{"id":"G12","word":"illustration","after_tap":" next","expected":"illustration next","required":true,"swipeOffsets":[[-0.103,0.024],[0.096,-0.092],[-0.066,-0.008],[0.011,0.017],[-0.099,0.148],[0.056,-0.092],[-0.018,-0.008],[0.12,-0.026],[-0.103,0.149],[-0.079,-0.018],[0.064,-0.052],[-0.025,-0.024]],"tapOffsets":[[-0.211,0.025],[0.048,0.11],[0.024,0],[-0.011,0.072],[0.112,0.053]],"duration_ms":696},{"id":"G13","word":"coroutine","after_tap":" bhai","expected":"coroutine bhai","required":false,"swipeOffsets":[[-0.071,0.001],[0.037,-0.146],[0.053,-0.098],[-0.027,-0.136],[-0.038,0.007],[-0.045,0.021],[0.015,0.014],[-0.012,-0.041],[-0.009,0.162]],"tapOffsets":[[0.157,-0.013],[-0.193,-0.053],[0.059,0.163],[0.151,0],[-0.241,0.026]],"duration_ms":522},{"id":"G14","word":"allocator","after_tap":" okay","expected":"allocator okay","required":false,"swipeOffsets":[[-0.072,0.048],[-0.118,-0.069],[0.014,-0.066],[0.097,-0.176],[0.015,-0.024],[-0.002,-0.025],[0.005,-0.031],[0.041,0.034],[0.051,-0.05]],"tapOffsets":[[-0.098,0.059],[0.195,-0.214],[-0.008,-0.032],[-0.002,-0.137],[-0.121,-0.189]],"duration_ms":522},{"id":"G15","word":"transceiver","after_tap":" ready","expected":"transceiver ready","required":false,"swipeOffsets":[[0.013,0.004],[0.126,-0.158],[0.025,0.06],[-0.073,-0.085],[-0.048,-0.053],[0.072,-0.089],[0.118,-0.07],[0.01,-0.059],[-0.053,0.013],[-0.005,0.018],[-0.113,-0.011]],"tapOffsets":[[-0.1,0.003],[-0.185,0.002],[0.029,-0.191],[-0.031,-0.002],[0.076,0.021],[0.053,-0.162]],"duration_ms":638},{"id":"G16","word":"rectifier","after_tap":" now","expected":"rectifier now","required":false,"swipeOffsets":[[-0.151,-0.039],[-0.102,-0.114],[-0.005,0.1],[-0.022,0.013],[0.01,0.038],[-0.046,0.084],[0.136,0.031],[-0.002,-0.092],[0.022,0.053]],"tapOffsets":[[-0.01,0.108],[-0.143,-0.127],[-0.019,-0.054],[-0.008,-0.123]],"duration_ms":522},{"id":"G17","word":"covariance","after_tap":" next","expected":"covariance next","required":false,"swipeOffsets":[[0.087,0.142],[-0.041,0.014],[0.145,-0.061],[-0.106,0.045],[-0.028,-0.043],[0.146,0.148],[0.055,0.013],[0.049,0.035],[0.106,-0.052],[0.053,-0.115]],"tapOffsets":[[-0.126,-0.197],[0.087,-0.082],[0.044,0.06],[-0.204,0.194],[0.004,-0.079]],"duration_ms":580},{"id":"G18","word":"optocoupler","after_tap":" bhai","expected":"optocoupler bhai","required":false,"swipeOffsets":[[0.017,0.076],[-0.044,-0.013],[0.004,-0.166],[0.063,0.129],[-0.03,0.038],[0.04,0.078],[-0.013,-0.01],[0.054,0.099],[0.054,0.003],[-0.016,0.023],[0.066,0.133]],"tapOffsets":[[-0.124,0.06],[-0.088,-0.065],[0.159,0.023],[-0.124,0.23],[-0.104,0.095]],"duration_ms":638},{"id":"G19","word":"chaiwala","after_tap":" okay","expected":"chaiwala okay","required":false,"swipeOffsets":[[-0.095,0.04],[0.035,-0.011],[0.084,-0.121],[0.133,0.009],[0.057,-0.026],[-0.012,-0.039],[0.118,0.008],[-0.059,-0.029]],"tapOffsets":[[0.256,-0.073],[-0.013,-0.003],[0.049,0.084],[-0.09,-0.153],[-0.033,0.116]],"duration_ms":464},{"id":"G20","word":"qeemat","after_tap":" ready","expected":"qeemat ready","required":false,"swipeOffsets":[[0.053,0.025],[0.078,-0.035],[0.059,-0.043],[0.114,0.137],[0.139,0.154],[0.011,0.103]],"tapOffsets":[[0.108,-0.105],[0.072,-0.038],[-0.047,0.199],[0.229,-0.068],[-0.082,-0.059],[-0.175,-0.022]],"duration_ms":348}]
"""#
  let rows=try JSONDecoder().decode([Hard17Gesture].self,from:Data(data.utf8))
  let keys=LayoutSpec.loadBundled().keys(for:.letters)
  var exact=0,swipeExact=0,misses=0,tapExact=0
  for (idx,row) in rows.enumerated() {
   let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
   defer {defaults.removePersistentDomain(forName:suite)}
   let p=LocalProfile(defaults)
   p.value.swipe=true;p.value.correct=true;p.value.learn=false;p.value.options.capitalize=false;p.value.options.period=false
   let board=KeyboardViewController(),doc=Hard17GestureDocument()
   board.useTestDefaults(defaults);board.testProxy=doc;board.loadViewIfNeeded();board.waitForTestEngine()
   let canvas=board.testCanvas;canvas.frame=CGRect(x:0,y:0,width:428,height:248)
   let route=try zip(row.word,row.swipeOffsets).map{ c,off -> CGPoint in
    let key=try XCTUnwrap(keys.first{$0.id=="char_"+String(c)})
    return CGPoint(x:key.cx+CGFloat(off[0])*key.w,y:key.cy+CGFloat(off[1])*key.h)
   }
   var points=[try XCTUnwrap(route.first)]
   for (a,b) in zip(route,route.dropFirst()) {for f:CGFloat in [0.15,0.38,0.82,1.0] {points.append(CGPoint(x:a.x+(b.x-a.x)*f,y:a.y+(b.y-a.y)*f))}}
   let duration=Double(row.duration_ms)
   let times=points.indices.map{duration*pow(Double($0)/Double(max(1,points.count-1)),1.31)}
   board.canvasDidCommitSwipe(points:points,durationMs:duration,times:times,aspect:0.62)
   try await Task.sleep(nanoseconds:650_000_000)
   let decoded=doc.text;if decoded==row.word{swipeExact+=1}
   var selected="",next=CACurrentMediaTime()
   for (i,c) in row.after_tap.enumerated(){
    let delta=next-CACurrentMediaTime();if delta>0{try await Task.sleep(nanoseconds:UInt64(delta*1e9))}
    canvas.frame=CGRect(x:0,y:0,width:428,height:248)
    let planned=try XCTUnwrap(keys.first{$0.id==(c==" " ? "space":"char_"+String(c))})
    let frame=planned.rect(in:canvas.bounds),off=row.tapOffsets[i]
    let point=CGPoint(x:frame.midX+CGFloat(off[0])*frame.width,y:frame.midY+CGFloat(off[1])*frame.height)
    let actual=try XCTUnwrap(canvas.keyAt(point:point));if actual.id != planned.id{misses+=1}
    selected += actual.label
    try await Task.sleep(nanoseconds:22_000_000)
    canvas.deliver(actual,at:point);board.textDidChange(nil)
    next += [60,70,110,180,247][(idx+i)%5]/1000.0
   }
   let good=doc.text==row.expected;if good{exact+=1}
   let tapsOK=doc.text==decoded+row.after_tap;if tapsOK{tapExact+=1}
   print("SYNAPSE_HARD17_GLIDE case=\(row.id) decoded=\(decoded) expected=\(row.expected) selected=\(selected) actual=\(doc.text) exact=\(good) tapsPreserved=\(tapsOK) durationMS=\(duration) required=\(row.required)")
  }
  print("SYNAPSE_HARD17_GLIDE total=\(rows.count) swipeExact=\(swipeExact) mixedExact=\(exact) tapsPreserved=\(tapExact) geometryMisses=\(misses)")
  XCTAssertEqual(misses,0,"No key geometry misses on within-hitbox offsets")
 }
}
@MainActor private final class Hard17GestureDocument:NSObject,UITextDocumentProxy {
 var text="";var documentIdentifier=UUID()
 var selectedText:String?{nil};var documentContextBeforeInput:String?{text};var documentContextAfterInput:String?{""}
 var documentInputMode:UITextInputMode?{nil};var hasText:Bool{!text.isEmpty};var returnKeyType:UIReturnKeyType = .default
 func insertText(_ value:String){text+=value};func deleteBackward(){if !text.isEmpty{text.removeLast()}}
 func adjustTextPosition(byCharacterOffset offset:Int){};func setMarkedText(_ markedText:String,selectedRange:NSRange){};func unmarkText(){}
}

