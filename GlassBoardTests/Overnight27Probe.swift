import XCTest
import UIKit
@testable import GlassBoard

@MainActor private final class Overnight27Document:NSObject,UITextDocumentProxy {
 var text="";var documentIdentifier=UUID()
 var documentContextBeforeInput:String?{text}
 var documentContextAfterInput:String?{""}
 var selectedText:String?{nil}
 var documentInputMode:UITextInputMode?{nil}
 var hasText:Bool{!text.isEmpty}
 var returnKeyType:UIReturnKeyType = .default
 func insertText(_ value:String){text+=value}
 func deleteBackward(){if !text.isEmpty{text.removeLast()}}
 func adjustTextPosition(byCharacterOffset offset:Int){}
 func setMarkedText(_ markedText:String,selectedRange:NSRange){}
 func unmarkText(){}
}
final class Overnight27Probe:XCTestCase {
 @MainActor func testRapidManualConsonantRecovery() async throws {
 let fixture = #"""
literal	shukriyaaa	shukriyaaa
manual	entropicallly	entropically
manual	unatttainability	unattainability
literal	queeeen	queeeen
manual	antidepresssant	antidepressant
manual	gluttted	glutted
literal	bruhhhhh	bruhhhhh
literal	aaaaagaya	aaaaagaya
manual	skimmming	skimming
literal	nahhhhiii	nahhhhiii
manual	narrratology	narratology
manual	carnasssial	carnassial
literal	duuuudeee	duuuudeee
literal	yaaaaallah	yaaaaallah
manual	chesssman	chessman
manual	dognappper	dognapper
manual	grafffito	graffito
manual	impuisssant	impuissant
manual	harnessser	harnesser
manual	electrolyticallly	electrolytically
literal	jhaaaakas	jhaaaakas
manual	pennnyroyal	pennyroyal
manual	asssumptive	assumptive
literal	khushiiii	khushiiii
literal	snazzzzy	snazzzzy
manual	landlubbber	landlubber
manual	patronymicallly	patronymically
manual	illlegible	illegible
manual	afffenpinscher	affenpinscher
manual	hypodermicallly	hypodermically
literal	masttttt	masttttt
literal	slowwwww	slowwwww
literal	arreeeyyy	arreeeyyy
literal	gennnnz	gennnnz
manual	regissseur	regisseur
manual	multiprocesssing	multiprocessing
manual	sasssaby	sassaby
literal	grrrrrind	grrrrrind
manual	annniversary	anniversary
literal	bhaaaiii	bhaaaiii
"""#
 let rows=fixture.split(separator:"\n").map{$0.split(separator:"\t").map(String.init)}
 XCTAssertEqual(rows.count,40)
 let keys=LayoutSpec.loadBundled().keys(for:.letters)
 var chars=0,timed=0.0,manualShown=0,manualChosen=0,literalCommits=0
 for (i,row) in rows.enumerated() {
  let suite=UUID().uuidString, defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
  defer {defaults.removePersistentDomain(forName:suite)}
  let p=LocalProfile(defaults)
  p.value.correct=true;p.value.learn=false;p.value.options.capitalize=false;p.value.options.period=false;p.value.options.mixed=true
  let doc=Overnight27Document(),board=KeyboardViewController()
  board.useTestDefaults(defaults);board.testProxy=doc;board.loadViewIfNeeded();board.waitForTestEngine()
  let canvas=board.testCanvas
  let raw=row[1],target=row[2],manual=row[0]=="manual"
  let prefix=manual ? "we examined " : "bhai kal "
  func reset() {
   doc.documentIdentifier=UUID();doc.text=prefix;board.textDidChange(nil)
  }
  func typeWord() async throws -> Double {
   var next=CACurrentMediaTime();let start=next
   for (j,c) in raw.enumerated() {
    let delta=next-CACurrentMediaTime();if delta>0{try await Task.sleep(nanoseconds:UInt64(delta*1e9))}
    canvas.frame=CGRect(x:0,y:0,width:428,height:248)
    let key=try XCTUnwrap(keys.first{$0.id=="char_"+String(c)})
    let frame=key.rect(in:canvas.bounds)
    let x=[0.31,-0.23,0.17,-0.32,0.11,0.25,-0.04][(i+j*2)%7]
    let y=[-0.28,0.16,0.28,-0.1,0.04,-0.32,0.18][(i*2+j)%7]
    let point=CGPoint(x:frame.midX+CGFloat(x)*frame.width,y:frame.midY+CGFloat(y)*frame.height)
    let actual=try XCTUnwrap(canvas.keyAt(point:point))
    XCTAssertEqual(actual.id,key.id)
    canvas.deliver(actual,at:point,contactMs:23);board.textDidChange(nil)
    next += [0.08,0.19,0.14,0.12,0.1367][(i+j)%5]
   }
   let delta=next-CACurrentMediaTime();if delta>0{try await Task.sleep(nanoseconds:UInt64(delta*1e9))}
   XCTAssertEqual(doc.text,prefix+raw)
   return CACurrentMediaTime()-start
  }
  func waitForTarget() async throws {
   for _ in 0..<120 {
    if board.testSuggestions.contains(where:{$0.word==target}) {return}
    try await Task.sleep(nanoseconds:5_000_000)
   }
   XCTFail("Expected manual target "+target+" from "+raw)
  }
  reset();timed += try await typeWord();chars += raw.count
  if manual {
   try await waitForTarget()
   XCTAssertTrue(board.testSuggestions.allSatisfy{!$0.autoApply})
   if board.testSuggestions.contains(where:{$0.word==target}) {manualShown+=1}
  }
  let space=try XCTUnwrap(keys.first{$0.id=="space"})
  board.canvasDidTapKey(space);board.textDidChange(nil)
  XCTAssertEqual(doc.text,prefix+raw+" ")
  if doc.text==prefix+raw+" " {literalCommits+=1}
  if manual {
   reset();_ = try await typeWord();try await waitForTarget()
   let choice=try XCTUnwrap(board.testStrip.first{$0.currentTitle==target})
   choice.sendActions(for:.touchUpInside)
   XCTAssertEqual(doc.text,prefix+target+" ")
   if doc.text==prefix+target+" " {manualChosen+=1}
   XCTAssertNil(LocalProfile(defaults).value.approvedFixes?[raw])
  }
  print("SYNAPSE_NIGHT27 row=\(i+1) kind=\(row[0]) raw=\(raw) target=\(target)")
 }
 print("SYNAPSE_NIGHT27 manualShown=\(manualShown)/24 manualChosen=\(manualChosen)/24 literalCommits=\(literalCommits)/40 wpm=\(Double(chars)*12/timed)")
 XCTAssertEqual(manualShown,24);XCTAssertEqual(manualChosen,24);XCTAssertEqual(literalCommits,40)
 }
}
