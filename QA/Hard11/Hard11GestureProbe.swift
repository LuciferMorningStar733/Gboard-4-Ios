import XCTest
import UIKit
@testable import GlassBoard
private struct Hard11Gesture:Decodable {
 let id:String;let word:String;let after_tap:String;let expected:String;let swipeOffsets:[[Double]];let tapOffsets:[[Double]]
}
final class Hard11GestureProbe:XCTestCase {
 @MainActor func testTimedSwipeThenTaps() async throws {
  let data = #"""
[{"id":"G1","word":"question","after_tap":" now","expected":"question now","swipeOffsets":[[0.025,0.006],[0.132,-0.021],[0.086,0.093],[-0.028,-0.081],[0.155,-0.044],[0.029,0.01],[-0.027,0.02],[-0.074,0.061]],"tapOffsets":[[0.143,-0.251],[-0.016,0.259],[-0.054,0],[-0.017,0.114]]},{"id":"G2","word":"consider","after_tap":" test","expected":"consider test","swipeOffsets":[[0.108,-0.014],[-0.001,-0.056],[0.059,-0.032],[0.053,-0.013],[-0.008,-0.007],[0.022,0.092],[0.027,-0.021],[0.019,0.016]],"tapOffsets":[[-0.073,0.128],[0.129,0.155],[-0.007,0.186],[0.046,0.093],[-0.06,-0.155]]},{"id":"G3","word":"frequency","after_tap":" okay","expected":"frequency okay","swipeOffsets":[[0.114,0.056],[0.013,0.021],[-0.13,-0.066],[0.083,0.021],[-0.051,-0.001],[-0.056,0.012],[0.022,-0.033],[0.07,0.042],[0.09,0.025]],"tapOffsets":[[0.031,-0.126],[0.158,0.062],[-0.147,0.151],[-0.185,-0.131],[0.143,0.062]]},{"id":"G4","word":"shipment","after_tap":" next","expected":"shipment next","swipeOffsets":[[-0.004,-0.027],[0.064,-0.009],[-0.134,0.035],[-0.015,-0.04],[-0.12,-0.05],[0.025,0.023],[-0.045,0.012],[0.12,0.025]],"tapOffsets":[[-0.005,-0.194],[-0.203,-0.039],[-0.112,0.031],[0.062,0.056],[-0.04,0.009]]},{"id":"G5","word":"sequence","after_tap":" all","expected":"sequence all","swipeOffsets":[[0.034,-0.121],[0.111,-0.022],[-0.055,-0.038],[0.008,-0.092],[-0.039,0.038],[-0.073,-0.039],[0.142,0.032],[-0.068,-0.059]],"tapOffsets":[[0.107,-0.007],[-0.074,0.139],[-0.104,0.213],[0.189,-0.07]]},{"id":"G6","word":"storage","after_tap":" ready","expected":"storage ready","swipeOffsets":[[-0.059,-0.138],[0.042,-0.092],[-0.024,-0.014],[0.031,-0.126],[-0.081,-0.106],[0.145,-0.015],[0.023,0.118]],"tapOffsets":[[-0.016,-0.232],[-0.063,-0.147],[-0.108,-0.08],[0.035,-0.191],[0.027,-0.043],[-0.147,0.042]]},{"id":"G7","word":"warehouse","after_tap":" now","expected":"warehouse now","swipeOffsets":[[0.138,-0.099],[0.124,0.015],[-0.074,-0.011],[0.026,0],[0.009,-0.066],[0.135,0.042],[0.042,-0.009],[0.056,0.015],[-0.022,-0.074]],"tapOffsets":[[0.054,0.03],[0.204,-0.107],[-0.038,-0.195],[-0.104,0.093]]},{"id":"G8","word":"network","after_tap":" test","expected":"network test","swipeOffsets":[[0.034,-0.092],[-0.118,0.042],[0.037,-0.051],[-0.042,-0.105],[0.026,-0.021],[-0.098,0.025],[0.006,-0.027]],"tapOffsets":[[-0.006,0.165],[-0.126,-0.186],[0.072,-0.028],[0.09,-0.2],[-0.019,0.031]]},{"id":"G9","word":"compatible","after_tap":" okay","expected":"compatible okay","swipeOffsets":[[-0.075,0.053],[-0.004,-0.029],[-0.01,-0.021],[-0.106,-0.105],[-0.119,-0.102],[0.002,-0.111],[-0.012,0.016],[0.077,0.08],[0.041,0.047],[-0.072,0.035]],"tapOffsets":[[0.255,-0.128],[-0.128,-0.022],[-0.049,-0.078],[0.245,0.073],[-0.156,-0.229]]},{"id":"G10","word":"certificate","after_tap":" next","expected":"certificate next","swipeOffsets":[[0.001,-0.08],[0.061,0.06],[-0.039,-0.108],[-0.095,-0.029],[0.001,-0.001],[-0.024,0.075],[-0.033,-0.016],[-0.102,0.068],[-0.044,-0.087],[0.006,-0.149],[-0.027,0.069]],"tapOffsets":[[-0.014,-0.134],[-0.069,0.162],[0.004,-0.14],[-0.194,-0.084],[-0.208,0.157]]},{"id":"G11","word":"available","after_tap":" all","expected":"available all","swipeOffsets":[[-0.086,0.01],[-0.086,-0.049],[-0.06,0.031],[0.029,0.048],[0.062,0.004],[0.015,-0.069],[-0.072,0.076],[-0.03,0.028],[0.097,-0.105]],"tapOffsets":[[-0.005,0.115],[0.158,-0.114],[-0.052,-0.094],[0.032,-0.268]]},{"id":"G12","word":"equipment","after_tap":" ready","expected":"equipment ready","swipeOffsets":[[-0.005,0.041],[-0.12,0.064],[-0.033,-0.05],[0.028,0.107],[0.002,-0.122],[-0.053,-0.005],[-0.052,-0.007],[0.117,0.108],[-0.065,0]],"tapOffsets":[[-0.077,-0.009],[0.02,0.103],[-0.068,-0.066],[0.018,0.008],[0.155,0.001],[-0.093,-0.176]]},{"id":"G13","word":"measurement","after_tap":" now","expected":"measurement now","swipeOffsets":[[0.101,0.049],[0.005,0.011],[-0.018,0.005],[0.096,-0.107],[-0.074,0.11],[-0.041,-0.083],[-0.09,-0.045],[-0.032,-0.01],[-0.032,-0.051],[-0.089,-0.065],[0.041,0.127]],"tapOffsets":[[0.119,0.15],[0.084,-0.045],[0.211,0.037],[0.035,0.132]]},{"id":"G14","word":"environment","after_tap":" test","expected":"environment test","swipeOffsets":[[0.028,0.086],[-0.029,0.139],[0.01,0.085],[-0.012,0.125],[-0.048,-0.036],[0.068,-0.004],[-0.018,0.059],[0.002,-0.003],[-0.004,-0.018],[-0.024,0.046],[-0.121,0.111]],"tapOffsets":[[0.167,-0.032],[-0.095,-0.086],[-0.036,0.052],[0.008,0.119],[0.027,-0.198]]},{"id":"G15","word":"register","after_tap":" okay","expected":"register okay","swipeOffsets":[[-0.082,0.089],[0.107,-0.047],[-0.095,0.116],[-0.072,0.052],[-0.058,-0.036],[-0.126,-0.015],[0.026,-0.101],[-0.006,0.13]],"tapOffsets":[[-0.252,-0.013],[0.178,-0.215],[0.026,0.035],[-0.09,0.188],[0.018,-0.179]]},{"id":"G16","word":"correct","after_tap":" next","expected":"correct next","swipeOffsets":[[-0.064,-0.014],[0.059,0.019],[-0.034,-0.116],[-0.115,-0.107],[-0.048,0.051],[0.146,0.037],[-0.087,-0.026]],"tapOffsets":[[0.127,0.172],[-0.059,0.094],[-0.055,0.123],[0.097,-0.064],[-0.113,0.219]]},{"id":"G17","word":"application","after_tap":" all","expected":"application all","swipeOffsets":[[0.065,-0.039],[-0.065,0.036],[-0.007,0.013],[-0.092,-0.07],[0.019,-0.058],[0.118,-0.012],[0.002,0.116],[-0.046,-0.12],[-0.015,0.11],[-0.01,0.021],[-0.026,0]],"tapOffsets":[[-0.09,0.017],[0.149,0.178],[-0.133,0.01],[-0.073,-0.026]]},{"id":"G18","word":"electrical","after_tap":" ready","expected":"electrical ready","swipeOffsets":[[-0.1,-0.077],[-0.011,-0.064],[-0.025,-0.028],[-0.102,-0.074],[0.004,-0.029],[0.089,-0.083],[0.098,0.008],[0.014,-0.09],[-0.09,0.035],[-0.032,0.05]],"tapOffsets":[[-0.191,0.004],[-0.172,-0.005],[0.099,0.108],[-0.189,-0.092],[0.155,0.033],[0.058,-0.065]]},{"id":"G19","word":"conductor","after_tap":" now","expected":"conductor now","swipeOffsets":[[-0.025,-0.03],[-0.088,0.001],[-0.089,-0.118],[0.056,-0.005],[-0.055,-0.135],[-0.072,0.008],[-0.003,-0.127],[-0.026,0.114],[-0.06,-0.06]],"tapOffsets":[[0.109,0.051],[-0.165,-0.011],[0.083,0.132],[0.004,0.101]]},{"id":"G20","word":"schedule","after_tap":" test","expected":"schedule test","swipeOffsets":[[0.087,-0.031],[0.099,0.023],[-0.109,0.066],[-0.014,0.129],[-0.043,-0.047],[0.079,0.058],[-0.023,0.129],[-0.063,0.014]],"tapOffsets":[[0.061,0.13],[0.084,0.167],[0.163,0.102],[-0.018,0.103],[-0.23,-0.061]]},{"id":"G21","word":"bright","after_tap":" okay","expected":"bright okay","swipeOffsets":[[0.01,-0.071],[-0.118,-0.058],[0.112,0.041],[0.012,-0.016],[-0.01,0.012],[0.024,0.063]],"tapOffsets":[[0.001,-0.238],[0.007,-0.013],[-0.115,0.133],[0.092,-0.007],[-0.096,0.179]]},{"id":"G22","word":"customer","after_tap":" next","expected":"customer next","swipeOffsets":[[0.032,-0.106],[-0.071,-0.01],[0.021,-0.05],[-0.075,-0.024],[-0.133,0.017],[0.101,-0.018],[-0.084,0.027],[-0.009,0.135]],"tapOffsets":[[-0.198,0.093],[0.069,-0.175],[0.071,0.213],[0.006,-0.003],[0.026,0.134]]},{"id":"G23","word":"package","after_tap":" all","expected":"package all","swipeOffsets":[[-0.026,0.067],[0.113,-0.015],[0.016,0.053],[0.1,-0.034],[0.034,0.069],[-0.03,0.078],[0.012,-0.007]],"tapOffsets":[[-0.036,-0.1],[-0.013,-0.13],[0.177,-0.216],[-0.061,0.111]]},{"id":"G24","word":"quality","after_tap":" ready","expected":"quality ready","swipeOffsets":[[0.013,-0.007],[-0.039,-0.001],[-0.047,0.011],[-0.099,-0.005],[-0.131,0.084],[-0.027,0.086],[-0.09,-0.077]],"tapOffsets":[[-0.078,0.052],[0.036,-0.161],[0.073,-0.059],[0.122,0.018],[-0.076,0.027],[0.081,0.107]]}]
"""#
  let rows=try JSONDecoder().decode([Hard11Gesture].self,from:Data(data.utf8))
  let keys=LayoutSpec.loadBundled().keys(for:.letters)
  var exact=0,swipeExact=0,misses=0,tapExact=0
  for (idx,row) in rows.enumerated() {
   let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
   defer {defaults.removePersistentDomain(forName:suite)}
   let p=LocalProfile(defaults)
   p.value.swipe=true;p.value.correct=true;p.value.learn=false;p.value.options.capitalize=false;p.value.options.period=false
   let board=KeyboardViewController(),doc=Hard11GestureDocument()
   board.useTestDefaults(defaults);board.testProxy=doc;board.loadViewIfNeeded();board.waitForTestEngine()
   let canvas=board.testCanvas;canvas.frame=CGRect(x:0,y:0,width:428,height:248)
   let route=try zip(row.word,row.swipeOffsets).map{ c,off -> CGPoint in
    let key=try XCTUnwrap(keys.first{$0.id=="char_"+String(c)})
    return CGPoint(x:key.cx+CGFloat(off[0])*key.w,y:key.cy+CGFloat(off[1])*key.h)
   }
   var points=[try XCTUnwrap(route.first)]
   for (a,b) in zip(route,route.dropFirst()) {for f:CGFloat in [0.15,0.38,0.82,1.0] {points.append(CGPoint(x:a.x+(b.x-a.x)*f,y:a.y+(b.y-a.y)*f))}}
   let duration=Double(max(250,min(1800,120*row.word.count)))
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
   print("SYNAPSE_HARD11_GLIDE case=\(row.id) decoded=\(decoded) expected=\(row.expected) selected=\(selected) actual=\(doc.text) exact=\(good) tapsPreserved=\(tapsOK) durationMS=\(duration)")
  }
  print("SYNAPSE_HARD11_GLIDE total=\(rows.count) swipeExact=\(swipeExact) mixedExact=\(exact) tapsPreserved=\(tapExact) geometryMisses=\(misses)")
  XCTAssertEqual(misses,0,"No key geometry misses on within-hitbox offsets")
 }
}
@MainActor private final class Hard11GestureDocument:NSObject,UITextDocumentProxy {
 var text="";var documentIdentifier=UUID()
 var selectedText:String?{nil};var documentContextBeforeInput:String?{text};var documentContextAfterInput:String?{""}
 var documentInputMode:UITextInputMode?{nil};var hasText:Bool{!text.isEmpty};var returnKeyType:UIReturnKeyType = .default
 func insertText(_ value:String){text+=value};func deleteBackward(){if !text.isEmpty{text.removeLast()}}
 func adjustTextPosition(byCharacterOffset offset:Int){};func setMarkedText(_ markedText:String,selectedRange:NSRange){};func unmarkText(){}
}

