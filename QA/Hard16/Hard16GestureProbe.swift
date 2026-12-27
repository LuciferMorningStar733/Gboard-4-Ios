import XCTest
import UIKit
@testable import GlassBoard
private struct Hard16Gesture:Decodable {
 let id:String;let duration_ms:Int;let required:Bool;let word:String;let after_tap:String;let expected:String;let swipeOffsets:[[Double]];let tapOffsets:[[Double]]
}
final class Hard16GestureProbe:XCTestCase {
 @MainActor func testTimedSwipeThenTaps() async throws {
  let data = #"""
[{"id":"G1","word":"colouring","after_tap":" now","expected":"colouring now","required":true,"swipeOffsets":[[0.025,-0.117],[0.002,0.085],[-0.138,0.048],[-0.066,0.02],[-0.068,-0.015],[-0.158,-0.094],[0.083,-0.064],[0.145,-0.04],[-0.084,-0.09]],"tapOffsets":[[0.025,-0.406],[-0.097,-0.054],[0.023,0.056],[-0.06,-0.029]],"duration_ms":540},{"id":"G2","word":"labelled","after_tap":" next","expected":"labelled next","required":true,"swipeOffsets":[[0.082,0.026],[0.074,0.01],[0.093,0.017],[0.061,-0.091],[0.098,-0.064],[0.026,0.12],[-0.046,0.008],[0.056,-0.056]],"tapOffsets":[[-0.112,0.421],[-0.13,-0.024],[0.043,0.052],[0.134,-0.173],[0.137,0.03]],"duration_ms":480},{"id":"G3","word":"signalling","after_tap":" bhai","expected":"signalling bhai","required":true,"swipeOffsets":[[0.065,-0.043],[-0.016,0.104],[0.029,-0.031],[-0.008,-0.027],[0.023,-0.141],[0.037,0.126],[0.008,0.046],[-0.093,-0.042],[0.066,-0.047],[-0.005,-0.052]],"tapOffsets":[[0.428,0.15],[0.057,-0.032],[-0.237,0.108],[0.014,0.111],[-0.072,0.08]],"duration_ms":600},{"id":"G4","word":"optimised","after_tap":" okay","expected":"optimised okay","required":true,"swipeOffsets":[[-0.035,-0.027],[-0.012,0.085],[0.005,0.039],[-0.038,-0.117],[0.017,-0.09],[-0.145,-0.006],[0.145,0.057],[0.034,-0.032],[0.073,-0.02]],"tapOffsets":[[-0.097,-0.437],[-0.096,-0.231],[0.062,0.2],[0.233,-0.098],[-0.011,-0.159]],"duration_ms":540},{"id":"G5","word":"initialised","after_tap":" ready","expected":"initialised ready","required":true,"swipeOffsets":[[-0.077,-0.103],[0.087,0.124],[-0.027,0.055],[0.121,-0.018],[-0.107,0.037],[0.083,0.029],[-0.04,-0.084],[0.045,0.097],[0.025,0.07],[0.043,0.044],[0.01,0.115]],"tapOffsets":[[0.44,-0.104],[0.113,-0.274],[-0.224,-0.19],[0.025,-0.117],[0.156,0.014],[0.003,-0.203]],"duration_ms":660},{"id":"G6","word":"aluminium","after_tap":" now","expected":"aluminium now","required":true,"swipeOffsets":[[0.058,-0.145],[0.037,-0.019],[0.078,-0.021],[-0.068,0.038],[0.095,0.048],[0.102,0.114],[-0.078,0.148],[-0.099,0.036],[0.142,0.01]],"tapOffsets":[[0.379,-0.007],[-0.11,-0.079],[0.137,0.184],[0.163,0.092]],"duration_ms":540},{"id":"G7","word":"manoeuvre","after_tap":" next","expected":"manoeuvre next","required":true,"swipeOffsets":[[0.014,-0.059],[0.115,0.101],[0.007,-0.034],[-0.086,0.008],[0.035,0.143],[-0.081,0.071],[0.09,0.009],[-0.009,-0.064],[0.059,0.109]],"tapOffsets":[[-0.371,-0.128],[0.036,-0.035],[-0.026,-0.094],[-0.065,-0.039],[0.109,-0.157]],"duration_ms":540},{"id":"G8","word":"counsellor","after_tap":" bhai","expected":"counsellor bhai","required":true,"swipeOffsets":[[0,-0.143],[0.041,0.036],[0.018,0.045],[-0.086,-0.057],[0.005,-0.019],[0.051,0.14],[-0.003,0.117],[-0.054,-0.04],[0.065,0.009],[-0.04,-0.006]],"tapOffsets":[[0.023,0.398],[-0.129,0.227],[-0.018,-0.001],[-0.141,-0.149],[0.184,-0.078]],"duration_ms":600},{"id":"G9","word":"neighborhood","after_tap":" okay","expected":"neighborhood okay","required":true,"swipeOffsets":[[-0.068,-0.08],[-0.129,-0.039],[-0.107,0.04],[0.15,-0.133],[-0.022,-0.15],[-0.056,-0.108],[-0.05,0.017],[0.026,0.002],[0.05,0.011],[-0.025,0.137],[0.072,0.123],[-0.152,0.056]],"tapOffsets":[[0.4,0.07],[0.117,0.002],[0.108,-0.111],[-0.063,-0.216],[-0.098,-0.06]],"duration_ms":720},{"id":"G10","word":"fiberboard","after_tap":" ready","expected":"fiberboard ready","required":true,"swipeOffsets":[[0,0.08],[0.076,-0.03],[0.017,0.088],[0.085,-0.001],[-0.014,-0.067],[-0.026,-0.026],[-0.106,0.093],[0.063,0.006],[0.034,0.094],[0.041,0.023]],"tapOffsets":[[-0.13,0.407],[0.07,-0.121],[-0.039,-0.134],[-0.205,-0.011],[0.05,-0.056],[-0.026,0.145]],"duration_ms":600},{"id":"G11","word":"labeled","after_tap":" now","expected":"labeled now","required":true,"swipeOffsets":[[0.053,-0.04],[0.04,0.052],[0.153,-0.076],[-0.022,0.168],[-0.009,0.035],[0.099,-0.057],[0.085,-0.019]],"tapOffsets":[[0.055,-0.418],[0.17,0.025],[0.107,0.119],[0.018,0.204]],"duration_ms":420},{"id":"G12","word":"signaling","after_tap":" next","expected":"signaling next","required":true,"swipeOffsets":[[0.036,0.073],[-0.008,-0.112],[0.011,0.063],[0.009,-0.068],[-0.067,0.172],[-0.087,0.132],[0.111,-0.026],[-0.032,0.097],[0.066,-0.062]],"tapOffsets":[[-0.005,-0.391],[-0.063,0.009],[-0.091,-0.029],[0.13,-0.225],[0.133,0.082]],"duration_ms":540},{"id":"G13","word":"optimized","after_tap":" bhai","expected":"optimized bhai","required":true,"swipeOffsets":[[0.005,-0.127],[0.129,-0.018],[0.144,-0.002],[-0.016,0.011],[-0.023,-0.035],[0.132,-0.008],[-0.021,-0.04],[-0.13,0.033],[-0.053,-0.001]],"tapOffsets":[[0.043,-0.432],[-0.166,-0.041],[-0.169,-0.074],[0.183,0.077],[0.141,0.081]],"duration_ms":540},{"id":"G14","word":"initialized","after_tap":" okay","expected":"initialized okay","required":true,"swipeOffsets":[[0.019,-0.014],[0.132,0.081],[-0.133,-0.018],[0.061,-0.045],[0.075,0.098],[0.041,-0.032],[-0.047,-0.145],[0.048,-0.024],[-0.041,0.083],[-0.007,-0.077],[-0.127,0.135]],"tapOffsets":[[0.134,0.418],[0.103,-0.141],[0.148,-0.039],[0.031,-0.112],[0.003,-0.013]],"duration_ms":660},{"id":"G15","word":"aluminum","after_tap":" ready","expected":"aluminum ready","required":true,"swipeOffsets":[[-0.133,0.12],[0.089,-0.058],[-0.056,-0.006],[-0.045,-0.053],[-0.033,0.085],[-0.029,-0.037],[0.059,0.113],[-0.038,0.013]],"tapOffsets":[[0.411,0.016],[0.098,-0.132],[0.159,0.074],[-0.068,-0.208],[-0.174,0.067],[-0.195,-0.038]],"duration_ms":480},{"id":"G16","word":"maneuver","after_tap":" now","expected":"maneuver now","required":true,"swipeOffsets":[[-0.025,0.027],[-0.097,-0.006],[0.017,-0.055],[0.118,0.109],[0.051,0.012],[0.129,-0.145],[-0.019,0.004],[-0.055,-0.039]],"tapOffsets":[[0.437,0.107],[0.157,0.056],[0.12,0.067],[-0.076,0.015]],"duration_ms":480},{"id":"G17","word":"bhaisaab","after_tap":" next","expected":"bhaisaab next","required":false,"swipeOffsets":[[0.019,0.104],[-0.002,-0.103],[-0.1,0.021],[0.043,0.032],[-0.105,0.036],[0.002,-0.143],[-0.146,-0.118],[-0.087,0.072]],"tapOffsets":[[-0.42,0.013],[0.124,0.113],[-0.054,-0.096],[-0.013,0.207],[-0.067,-0.183]],"duration_ms":480},{"id":"G18","word":"aajich","after_tap":" bhai","expected":"aajich bhai","required":false,"swipeOffsets":[[-0.048,-0.118],[0.053,-0.061],[0.02,0.07],[0.028,-0.105],[-0.09,-0.104],[0.089,0.111]],"tapOffsets":[[0.412,0.013],[0.015,0.124],[0.026,0.252],[0.057,0.049],[0.08,-0.026]],"duration_ms":360},{"id":"G19","word":"tawakkul","after_tap":" okay","expected":"tawakkul okay","required":false,"swipeOffsets":[[0.122,-0.009],[0.147,0.002],[0.017,0.009],[0.144,-0.165],[-0.051,-0.064],[-0.126,0.114],[-0.028,-0.045],[-0.049,-0.137]],"tapOffsets":[[0.376,0.043],[0.184,0.179],[-0.088,-0.231],[-0.072,-0.228],[0.091,-0.052]],"duration_ms":480},{"id":"G20","word":"ehtiyaat","after_tap":" ready","expected":"ehtiyaat ready","required":false,"swipeOffsets":[[0.031,0.001],[-0.156,-0.015],[-0.034,0.066],[-0.031,-0.015],[0.016,0.11],[-0.03,0.017],[0.158,0.008],[0.152,0.115]],"tapOffsets":[[-0.436,0.035],[-0.047,0.056],[-0.025,-0.257],[-0.046,0.005],[0.134,-0.088],[-0.083,0.058]],"duration_ms":480},{"id":"G21","word":"rizzler","after_tap":" now","expected":"rizzler now","required":false,"swipeOffsets":[[0.027,0.135],[-0.058,-0.103],[0.108,-0.089],[0.095,0.044],[-0.008,0.1],[0.065,0.135],[0.005,0.082]],"tapOffsets":[[-0.377,0.036],[-0.201,0.024],[0.121,0.262],[0.079,-0.043]],"duration_ms":420},{"id":"G22","word":"doomscroll","after_tap":" next","expected":"doomscroll next","required":false,"swipeOffsets":[[0.022,-0.084],[-0.036,0.021],[-0.067,-0.012],[-0.025,-0.038],[-0.036,-0.095],[0.026,-0.028],[0.124,0.068],[-0.016,-0.09],[-0.065,0.099],[-0.13,-0.05]],"tapOffsets":[[0.398,-0.055],[-0.009,-0.042],[-0.071,-0.044],[-0.057,-0.09],[0.116,-0.087]],"duration_ms":600}]
"""#
  let rows=try JSONDecoder().decode([Hard16Gesture].self,from:Data(data.utf8))
  let keys=LayoutSpec.loadBundled().keys(for:.letters)
  var exact=0,swipeExact=0,misses=0,tapExact=0
  for (idx,row) in rows.enumerated() {
   let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
   defer {defaults.removePersistentDomain(forName:suite)}
   let p=LocalProfile(defaults)
   p.value.swipe=true;p.value.correct=true;p.value.learn=false;p.value.options.capitalize=false;p.value.options.period=false
   let board=KeyboardViewController(),doc=Hard16GestureDocument()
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
   print("SYNAPSE_HARD16_GLIDE case=\(row.id) decoded=\(decoded) expected=\(row.expected) selected=\(selected) actual=\(doc.text) exact=\(good) tapsPreserved=\(tapsOK) durationMS=\(duration) required=\(row.required)")
  }
  print("SYNAPSE_HARD16_GLIDE total=\(rows.count) swipeExact=\(swipeExact) mixedExact=\(exact) tapsPreserved=\(tapExact) geometryMisses=\(misses)")
  XCTAssertEqual(misses,0,"No key geometry misses on within-hitbox offsets")
 }
}
@MainActor private final class Hard16GestureDocument:NSObject,UITextDocumentProxy {
 var text="";var documentIdentifier=UUID()
 var selectedText:String?{nil};var documentContextBeforeInput:String?{text};var documentContextAfterInput:String?{""}
 var documentInputMode:UITextInputMode?{nil};var hasText:Bool{!text.isEmpty};var returnKeyType:UIReturnKeyType = .default
 func insertText(_ value:String){text+=value};func deleteBackward(){if !text.isEmpty{text.removeLast()}}
 func adjustTextPosition(byCharacterOffset offset:Int){};func setMarkedText(_ markedText:String,selectedRange:NSRange){};func unmarkText(){}
}

