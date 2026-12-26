import XCTest
import UIKit
@testable import GlassBoard
@MainActor private final class Overnight22Document:NSObject,UITextDocumentProxy {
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
final class Overnight22Probe:XCTestCase {
 @MainActor func testFreshMatchedTimedWords() async throws {
 let tsv = #"""
english	she borrowed the	stapller	stapler
english	please fetch a	teaspon	teaspoon
english	they replaced the	doorknbo	doorknob
english	the river is	shalow	shallow
english	we packed the	rucksakc	rucksack
english	the pavement became	slipery	slippery
english	she folded the	handkercheif	handkerchief
english	they built a wooden	bookshelff	bookshelf
english	the bakery sold a	croissnat	croissant
english	the child was	starteld	startled
english	please repair the	fauctet	faucet
english	the route has a	roundbaout	roundabout
english	her answer sounded	reassruing	reassuring
english	they crossed the	footbirdge	footbridge
english	we watched the	firewroks	fireworks
english	his suitcase is	overweigth	overweight
english	the committee will	adjorun	adjourn
english	the artist drew a	silhouete	silhouette
english	please keep the	dustpna	dustpan
english	the fish are	flourshing	flourishing
english	our neighbour is a	veterinairan	veterinarian
english	the bus was	overcorwded	overcrowded
english	she bought a	trampolnie	trampoline
english	the student studied	archaeolgy	archaeology
technical-clear	we measured the	photocurrrent	photocurrent
technical-clear	the signal uses a	demodluator	demodulator
technical-clear	we designed an	oscilltaor	oscillator
technical-clear	use a calibrated	densitomter	densitometer
technical-clear	the array records	interferomtery	interferometry
technical-clear	the crystal exhibits	birefringnce	birefringence
technical-clear	the antenna has	polariztaion	polarization
technical-clear	the battery cell undergoes	delithiatoin	delithiation
technical-clear	the kernel handles	preemptoin	preemption
technical-clear	the software implements	provisoining	provisioning
technical-clear	the switch uses	multiplexng	multiplexing
technical-clear	the test checks	hysteressis	hysteresis
technical-clear	the plate undergoes	passivatoin	passivation
technical-clear	the screen supports	ditherign	dithering
technical-clear	the apparatus has a	manomter	manometer
technical-clear	the motor uses	commutaiton	commutation
technical-clear	the optics need	collimaiton	collimation
technical-clear	we use	asynchronuos	asynchronous
technical-clear	the buffer supports	interleavign	interleaving
technical-clear	we checked the	refractivtiy	refractivity
technical-protected	the software exposes	websocketting	websocketting
technical-protected	the board supports	microstrip	microstrip
technical-protected	the measurement is	elastography	elastography
technical-protected	the instrument reads	spectroradiometry	spectroradiometry
technical-protected	the material is	antiferromagnetic	antiferromagnetic
technical-protected	we study	triboelectricity	triboelectricity
technical-protected	the device supports	sputtering	sputtering
technical-protected	the battery chemistry is	praseodymium	praseodymium
technical-protected	the compound is	polytetrafluoroethylene	polytetrafluoroethylene
technical-protected	the optic uses	polychromator	polychromator
technical-protected	the firmware has	watchpoints	watchpoints
technical-protected	the database uses	tombstoning	tombstoning
hinglish	kal thoda	ghabraana	ghabraana
hinglish	bhai usko	sametlo	sametlo
hinglish	aaj toh	phursat	phursat
hinglish	yeh kaam	niptaana	niptaana
hinglish	aap bas	padhlo	padhlo
hinglish	isko thoda	ghumaao	ghumaao
hinglish	kal milke	suljhaayenge	suljhaayenge
hinglish	mera bhai	ziddi	ziddi
hinglish	yeh sab	uljhan	uljhan
hinglish	aaj ghar ka	khaana	khaana
hinglish	mujhe bilkul	thakaan	thakaan
hinglish	bhai zara	sambhaal	sambhaal
dakhani	miyan yeh	khaiku	khaiku
dakhani	arey bhai	barabarich	barabarich
dakhani	wo to	aisich	aisich
dakhani	aaj udhar	kidharich	kidharich
dakhani	miyan zara	baitho	baitho
dakhani	apun ko	ichcha	ichcha
dakhani	arre bhai	haukaa	haukaa
dakhani	ab toh	chupich	chupich
dakhani	kya karre	miyanji	miyanji
dakhani	arey thoda	khajoor	khajoor
roman-urdu	har waqt	rawaiya	rawaiya
roman-urdu	iska bohot	ehtaraam	ehtaraam
roman-urdu	yeh pura	afsana	afsana
roman-urdu	dil ki	pareshani	pareshani
roman-urdu	yeh ek	nishaani	nishaani
roman-urdu	ab toh	masroofiyat	masroofiyat
roman-urdu	mera pura	tajarba	tajarba
roman-urdu	bahut zaroori	ehmiyat	ehmiyat
roman-urdu	yeh dil ki	arzoo	arzoo
roman-urdu	unse kaafi	mulaqaat	mulaqaat
roman-urdu	sabki alag	shikayat	shikayat
roman-urdu	mujhe itni	hairaani	hairaani
genz	that was so	unserious	unserious
genz	its giving	girlboss	girlboss
genz	bro got	ratioing	ratioing
genz	his comment is	based	based
genz	the stream is	bussin	bussin
genz	that outfit is	aestheticcore	aestheticcore
genz	bro just	mogged	mogged
genz	we need	lockin	lockin
genz	she is	girlfailing	girlfailing
genz	the whole thread is	cloutchasing	cloutchasing
"""#
 let excluded:Set<String>=["birefringnce","interleavign","kidharich","baitho","pareshani","masroofiyat","shikayat"]
 let rows=tsv.split(separator:"\n").map{$0.split(separator:"\t").map(String.init)}
 XCTAssertEqual(rows.count,100)
 let local19=[["prior-local","kal","chaltey","chaltey"],["prior-local","kal","bhejna","bhejna"],["prior-local","kal","hauu","hauu"],["prior-local","kal","miyaa","miyaa"]]
 let spec=LayoutSpec.loadBundled(),keys=spec.keys(for:.letters)
 var sum=0,measuredTime=0.0
 for (i,row) in (rows+local19).enumerated() {
  XCTAssertEqual(row.count,4)
  let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
  defer {defaults.removePersistentDomain(forName:suite)}
  let p=LocalProfile(defaults)
  p.value.correct=true;p.value.learn=false;p.value.swipe=true;p.value.options.capitalize=false;p.value.options.period=false;p.value.options.adapt=false
  let board=KeyboardViewController(),doc=Overnight22Document()
  board.useTestDefaults(defaults);board.testProxy=doc;board.loadViewIfNeeded();board.waitForTestEngine()
  doc.text=row[1]+" ";board.textDidChange(nil)
  let prefix=doc.text,canvas=board.testCanvas
  var selected="",next=CACurrentMediaTime(),start=next
  for (j,c) in (row[2]+" ").enumerated() {
   let delta=next-CACurrentMediaTime();if delta>0{try await Task.sleep(nanoseconds:UInt64(delta*1e9))}
   canvas.frame=CGRect(x:0,y:0,width:428,height:248)
   let intended=try XCTUnwrap(keys.first{$0.id==(c==" " ? "space":"char_"+String(c))})
   let frame=intended.rect(in:canvas.bounds)
   // Deterministic, different off-centre samples within the intended touch zone.
   let x=[-0.29,-0.13,0.28,0.09,-0.21,0.32,0.0][(i+j*3)%7]
   let y=[0.25,-0.12,0.06,-0.29,0.15,0.32,-0.03][(i*2+j)%7]
   let point=CGPoint(x:frame.midX+CGFloat(x)*frame.width,y:frame.midY+CGFloat(y)*frame.height)
   let actual=try XCTUnwrap(canvas.keyAt(point:point))
   selected += actual.label
   if c==" " {XCTAssertEqual(doc.text,prefix+row[2],"Raw output must match intended before boundary")}
   canvas.deliver(actual,at:point,contactMs:23);board.textDidChange(nil)
   next += [0.09,0.18,0.12,0.15,0.1267][(i+j)%5]
  }
  let elapsed=CACurrentMediaTime()-start
  let committed=String(doc.text.dropFirst(prefix.count)).trimmingCharacters(in:.whitespacesAndNewlines)
  let prefixOK=doc.text.hasPrefix(prefix)
  XCTAssertTrue(prefixOK)
  print("SYNAPSE_NIGHT22 i=\(i+1) category=\(row[0]) raw=\(row[2]) target=\(row[3]) committed=\(committed) selected=\(selected) exact=\(committed==row[3]) fresh=\(!excluded.contains(row[2]) && i<100) elapsed=\(elapsed)")
  sum+=row[2].count;measuredTime+=elapsed
 }
 print("SYNAPSE_NIGHT22 chars=\(sum) timedSeconds=\(measuredTime) wpm=\(Double(sum)*12/measuredTime)")
 }
}
