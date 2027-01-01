import XCTest
import UIKit
@testable import GlassBoard

@MainActor
private final class Document: NSObject, UITextDocumentProxy {
    var text = ""
    var right = ""
    var selectedText: String?
    var documentIdentifier = UUID()
    var reportsLater = false
    var buffered:String?
    var unavailable=false
    var limit:Int?
    var contextReads=0
    var onContextRead:(()->Void)?
    var documentContextBeforeInput:String? {
        contextReads+=1
        onContextRead?()
        if unavailable {return nil}
        let value=buffered ?? text
        if let limit {return String(value.suffix(limit))}
        return value
    }
    func acknowledge() { buffered = nil }
    var documentContextAfterInput:String? { right }
    var documentInputMode:UITextInputMode? { nil }
    var hasText:Bool { !text.isEmpty }
    var returnKeyType:UIReturnKeyType = .search
    var keyboardType:UIKeyboardType = .default
    var autocorrectionType:UITextAutocorrectionType = .default
    var isSecureTextEntry=false
    var textContentType:UITextContentType! = nil
    func insertText(_ value:String) {
        if reportsLater { buffered = text }
        text += value
        onInsert?(value)
    }
    var onInsert:((String)->Void)?
    var onDelete:(()->Void)?
    func deleteBackward() {
        if !text.isEmpty { text.removeLast() }
        onDelete?()
    }
    func adjustTextPosition(byCharacterOffset offset:Int) {
        let value = text + right
        let position = min(value.count,max(0,text.count+offset))
        text = String(value.prefix(position))
        right = String(value.dropFirst(position))
    }
    func setMarkedText(_ markedText:String, selectedRange:NSRange) {}
    func unmarkText() {}
}

final class Integration: XCTestCase {
    @MainActor func testRecycledTouchWhileFirstThumbHeld() {
        let a=NSObject(), b=NSObject()
        let first=ObjectIdentifier(a), next=ObjectIdentifier(b)
        let sequence=TapSequence()
        var output=[Int]()
        sequence.begin(first)
        for i in 1...100 {
            sequence.begin(next)
            sequence.finish(next) { output.append(i) }
        }
        XCTAssertTrue(output.isEmpty)
        sequence.finish(first) { output.append(0) }
        sequence.begin(next)
        sequence.finish(next) { output.append(101) }
        XCTAssertEqual(output,Array(0...101))
        sequence.begin(first)
        sequence.begin(next)
        sequence.finish(next) { output.append(102) }
        sequence.finish(first)
        XCTAssertEqual(output.last,102)
    }

    @MainActor func testRapidOverlapRevokesProvisionalGlide() throws {
        let a=NSObject(), b=NSObject(), c=NSObject()
        let first=ObjectIdentifier(a), second=ObjectIdentifier(b), third=ObjectIdentifier(c)
        let spec=LayoutSpec.loadBundled()
        let canvas=KeyboardCanvasView(spec:spec)
        let keys=spec.keys(for:.letters)
        let q=try XCTUnwrap(keys.first{$0.id=="char_q"})
        let w=try XCTUnwrap(keys.first{$0.id=="char_w"})
        // A smooth 120 ms loop across just one adjacent key can pass the
        // existing motion gate even in a typing burst. UIKit may report the
        // second thumb landing only after this provisional swipe is visible.
        let route=[q,w,q]
        var points=[CGPoint]()
        for (start,end) in zip(route,route.dropFirst()) {
            for i in 0..<4 {
                let t=CGFloat(i)/4
                points.append(CGPoint(x:start.cx+(end.cx-start.cx)*t,y:start.cy+(end.cy-start.cy)*t))
            }
        }
        points.append(CGPoint(x:q.cx,y:q.cy))
        XCTAssertTrue(canvas.isSwipe(points,durationMs:120,multi:false,key:q,burst:true))
        var rollover=TouchRollover<ObjectIdentifier>()
        rollover.establish(first)
        XCTAssertTrue(rollover.beginOverlap([first,second],establishedStart:1,at:1.13))
        XCTAssertNil(rollover.establishedGlide)
        XCTAssertTrue(rollover.contains(first))
        XCTAssertTrue(rollover.contains(second))
        XCTAssertFalse(canvas.isSwipe(points,durationMs:140,multi:rollover.contains(first),key:q,burst:true))
        // Later movement or a third finger must not revive this false glide.
        rollover.establish(first)
        XCTAssertNil(rollover.establishedGlide)
        XCTAssertFalse(rollover.beginOverlap([first,second,third],establishedStart:nil,at:1.4))
        XCTAssertTrue(rollover.contains(first))
        // End in reverse order, as with alternating thumbs. Insert each
        // original key once, in touch-down order, not a decoded ghost word.
        let sequence=TapSequence()
        var output=""
        sequence.begin(first); sequence.begin(second); sequence.begin(third)
        XCTAssertTrue(rollover.finish(third)); sequence.finish(third) { output+="e" }
        XCTAssertTrue(rollover.finish(second)); sequence.finish(second) { output+="w" }
        XCTAssertTrue(output.isEmpty)
        XCTAssertTrue(rollover.finish(first)); sequence.finish(first) { output+="q" }
        XCTAssertEqual(output,"qwe")

        // The original key can be recycled as a fresh gesture; no stale
        // overlap flags. A deliberate longer swipe may finish before a tap.
        XCTAssertFalse(rollover.contains(first))
        rollover.establish(first)
        XCTAssertFalse(rollover.beginOverlap([first,second],establishedStart:2,at:2.35))
        XCTAssertEqual(rollover.establishedGlide,first)
        XCTAssertFalse(rollover.finish(first))
        XCTAssertTrue(rollover.finish(second))
        rollover.establish(first)
        rollover.clear()
        XCTAssertNil(rollover.establishedGlide)
        XCTAssertFalse(rollover.contains(first))
    }

    @MainActor func testPercentAndPreservedSymbolAlternates() throws {
        let spec=LayoutSpec.loadBundled()
        let primary=spec.keys(for:.symbols), secondary=spec.keys(for:.symbols2)
        let percent=try XCTUnwrap(primary.first{$0.id=="symbol__"})
        let underscore=try XCTUnwrap(secondary.first{$0.id=="symbol_Δ"})
        let five=try XCTUnwrap(primary.first{$0.id=="digit_5"})
        let two=try XCTUnwrap(primary.first{$0.id=="digit_2"})
        XCTAssertEqual(percent.label,"%")
        XCTAssertEqual(underscore.label,"_")
        XCTAssertEqual(Options.quickHolds[five.label],"%")
        XCTAssertEqual(Options.quickHolds[percent.label],"_")
        XCTAssertEqual(Options.quickHolds[underscore.label],"Δ")
        // Existing imported arrangements retain the exact slot IDs/widths.
        XCTAssertTrue(KeyArrangement(primary).valid(primary))
        XCTAssertTrue(KeyArrangement(secondary).valid(secondary))
        XCTAssertTrue(spec.keys(for:.numpad).contains{$0.label=="%"})
        let suite=UUID().uuidString
        let defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer {defaults.removePersistentDomain(forName:suite)}
        let board=KeyboardViewController(), doc=Document()
        board.testProxy=doc
        board.useTestDefaults(defaults)
        board.loadViewIfNeeded()
        board.testCanvas.page = .symbols
        board.canvasDidTapKey(two)
        board.canvasDidTapKey(five)
        board.canvasDidTapKey(percent)
        XCTAssertEqual(doc.text,"25%")
        board.canvasDidLongPressKey(five,accent:try XCTUnwrap(Options.quickHolds[five.label]))
        board.canvasDidLongPressKey(percent,accent:try XCTUnwrap(Options.quickHolds[percent.label]))
        board.testCanvas.page = .symbols2
        board.canvasDidTapKey(underscore)
        board.canvasDidLongPressKey(underscore,accent:try XCTUnwrap(Options.quickHolds[underscore.label]))
        XCTAssertEqual(doc.text,"25%%__Δ")
    }

    @MainActor func testFastLiteralPathUsesTwoContextReadsAndKeepsStripStable() throws {
        let suite=UUID().uuidString
        let defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer {defaults.removePersistentDomain(forName:suite)}
        let profile=LocalProfile(defaults)
        profile.value.options.capitalize=true
        let board=KeyboardViewController(),doc=Document()
        board.useTestDefaults(defaults)
        board.testProxy=doc
        board.loadViewIfNeeded()
        board.waitForTestEngine()
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        func tap(_ c:Character)throws {
            board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id=="char_"+String(c)}))
        }
        // The first character may need a capitalization/context check. Once
        // inside an acknowledged word each tap reads before and after exactly
        // once; the old path also read capitalization and the same cursor again.
        try tap("n")
        for c in "etwork" {
            doc.contextReads=0
            try tap(c)
            XCTAssertEqual(doc.contextReads,2,"Duplicate proxy context read during the in-word literal path")
        }
        XCTAssertEqual(doc.text.lowercased(),"network")
        XCTAssertEqual(board.testStrip.count,3)
        let before=board.testCandidateStyleUpdates
        board.testRerenderCandidates()
        board.testRerenderCandidates()
        XCTAssertEqual(board.testCandidateStyleUpdates,before,"Identical candidate appearance should not invalidate UIKit styles")
        // The strip is still active and its actual targets survive the cache.
        XCTAssertTrue(board.testStrip.contains{$0.currentTitle=="Network" || $0.currentTitle=="network"})
        // Host context mutations still take the slow, safe path.
        doc.documentIdentifier=UUID()
        doc.text="unrelated "
        try tap("x")
        XCTAssertEqual(doc.text.lowercased(),"unrelated x")
    }

    func testInputLatencyAggregationIsBoundedAndBackwardCompatible()throws {
        var first=InputLatencyCounts(), second=InputLatencyCounts()
        first.add(.feedback,ms:2)
        first.add(.feedback,ms:20)
        first.add(.feedback,ms:.nan)
        first.add(.feedback,ms:-1)
        second.add(.feedback,ms:60)
        second.add(.proxyInsert,ms:5)
        first.recordEchoMatch(true)
        second.recordEchoMatch(false)
        first.merge(second)
        let feedback=try XCTUnwrap(first.stages[InputLatencyStage.feedback.rawValue])
        XCTAssertEqual(feedback.samples,3)
        XCTAssertEqual(feedback.overFrame,2)
        XCTAssertEqual(feedback.over50ms,1)
        XCTAssertEqual(feedback.peakMs,60)
        XCTAssertEqual(feedback.meanMs,82.0/3.0,accuracy:0.001)
        XCTAssertEqual(first.echoChecks,2)
        XCTAssertEqual(first.echoMatches,1)
        XCTAssertTrue(first.valid)
        let old=LocalCounts()
        XCTAssertNil(try JSONDecoder().decode(LocalCounts.self,from:JSONEncoder().encode(old)).inputLatency)
        var updated=old;updated.inputLatency=first
        XCTAssertEqual(LocalCounts.read(updated.export)?.inputLatency,first)
        var invalid=first
        invalid.stages["unknown"]=LatencyBucket()
        updated.inputLatency=invalid
        XCTAssertNil(LocalCounts.read(updated.export))
    }

    func testExtensionMemorySamplingAggregatesAndRejectsMalformedImports() throws {
        let mb:UInt64=1024*1024
        var first=ExtensionMemoryCounts(osVersion:"26.2",simulator:true)
        first.add(.typing,rss:18*mb,footprint:12*mb)
        first.add(.emojiGIF,rss:26*mb,footprint:22*mb)
        first.add(.emojiGIF,rss:0,footprint:0)  // failed task_info is not a sample
        var second=ExtensionMemoryCounts(osVersion:"26.2",simulator:true)
        second.add(.typing,rss:20*mb,footprint:13*mb)
        second.add(.emojiGIF,rss:24*mb,footprint:19*mb)
        first.merge(second)
        XCTAssertTrue(first.valid)
        let typing=try XCTUnwrap(first.stages[ExtensionMemoryStage.typing.rawValue])
        XCTAssertEqual(typing.samples,2)
        XCTAssertEqual(typing.lastRSS,20*mb)
        XCTAssertEqual(typing.peakFootprint,13*mb)
        let drawer=try XCTUnwrap(first.stages[ExtensionMemoryStage.emojiGIF.rawValue])
        XCTAssertEqual(drawer.samples,2)
        XCTAssertEqual(drawer.lastRSS,24*mb)
        XCTAssertEqual(drawer.peakRSS,26*mb)
        XCTAssertEqual(drawer.peakFootprint,22*mb)
        let old=LocalCounts()
        XCTAssertNil(try JSONDecoder().decode(LocalCounts.self,from:JSONEncoder().encode(old)).extensionMemory)
        var data=old;data.extensionMemory=first
        XCTAssertEqual(LocalCounts.read(data.export)?.extensionMemory,first)
        var bad=first
        bad.stages["not-an-extension-stage"]=ExtensionMemoryBucket()
        data.extensionMemory=bad
        XCTAssertNil(LocalCounts.read(data.export))
        var invalid=drawer;invalid.lastRSS=invalid.peakRSS+1
        bad=first;bad.stages[ExtensionMemoryStage.emojiGIF.rawValue]=invalid
        data.extensionMemory=bad
        XCTAssertNil(LocalCounts.read(data.export))
        // Do not mix simulator and device/OS evidence in an imported report.
        var device=ExtensionMemoryCounts(osVersion:"27.2.1",simulator:false)
        device.add(.typing,rss:19*mb,footprint:14*mb)
        first.merge(device)
        XCTAssertEqual(first,device)
    }

    @MainActor func testSupersededRankingDoesNotRunStaleMainCallback()async {
        let engine=OfflineEngineWrapper()
        _ = engine.suggestSync(token:"ready")
        var results=[String]()
        engine.suggestAsync(token:"typing") { _ in results.append("superseded") }
        // Drain the worker without yielding Main: its first callback is queued
        // but not yet able to execute. A newer input invalidates that callback.
        _ = engine.suggestSync(token:"ready")
        engine.suggestAsync(token:"network") { _ in results.append("current") }
        _ = engine.suggestSync(token:"ready")
        for _ in 0..<50 {
            if !results.isEmpty {break}
            try? await Task.sleep(nanoseconds:5_000_000)
        }
        XCTAssertEqual(results,["current"])
    }

    @MainActor func testSearchSelectionDuringDeleteAndMemoryWarning() throws {
        let suite=UUID().uuidString
        let isolated=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer {isolated.removePersistentDomain(forName:suite)}
        let doc=Document(), board=KeyboardViewController()
        board.testProxy=doc
        board.useTestDefaults(isolated)
        board.loadViewIfNeeded()
        board.waitForTestEngine()
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        func tap(_ id:String) throws {
            board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id==id}))
            board.textDidChange(nil)
        }
        doc.onDelete = { [weak board] in board?.selectionDidChange(nil) }
        for i in 0..<40 {
            doc.documentIdentifier=UUID()
            doc.text=""
            board.textDidChange(nil)
            try tap("char_c"); try tap("char_h"); try tap("char_r")
            XCTAssertEqual(doc.text.lowercased(),"chr")
            doc.selectedText=doc.text
            board.selectionDidChange(nil)
            doc.selectedText=nil
            board.selectionDidChange(nil)
            try tap("char_o")
            if i==20 {board.didReceiveMemoryWarning()}
            try tap("backspace")
            XCTAssertEqual(doc.text.lowercased(),"chr")
            try tap("char_m")
            XCTAssertEqual(doc.text.lowercased(),"chrm")
        }
        XCTAssertFalse(board.testCanvas.usesSystemGlass)
        XCTAssertEqual(board.testCanvas.returnKeyType,.search)
    }

    @MainActor func testBusyDecoderDoesNotBlockSpace() {
        let worker=OfflineEngineWrapper()
        _ = worker.suggestSync(token:"ready")
        let gate=DispatchSemaphore(value:0)
        defer {gate.signal()}
        worker.holdWorkerForTest(gate)
        let start=CACurrentMediaTime()
        XCTAssertNil(worker.boundaryCandidate(token:"typing",previous:""))
        // The background worker remains blocked. A completed typo still
        // receives its correction from the independent read-only path.
        XCTAssertEqual(worker.boundaryCandidate(token:"recieve",previous:"did")?.word,"receive")
        XCTAssertLessThan(CACurrentMediaTime()-start,0.15)
    }

    @MainActor func testComposeAndRecovery() throws {
        let suite=UUID().uuidString
        let store=UserDefaults(suiteName:suite)!
        let file=FileManager.default.temporaryDirectory.appendingPathComponent(suite)
        defer {store.removePersistentDomain(forName:suite);try? FileManager.default.removeItem(at:file)}
        let first=LocalProfile(store,snapshot:file)
        let second=LocalProfile(store,snapshot:file)
        first.value.preset = .tall
        first.value.theme = .violet
        first.value.fine = -11
        first.value.options.radius=13
        first.value.confirmChoice("keybaord","keyboard")
        XCTAssertNil(first.value.approvedFixes)
        first.value.confirmChoice("keybaord","keyboard")
        second.reload()
        XCTAssertEqual(second.value.approvedFixes?["keybaord"],"keyboard")
        store.removePersistentDomain(forName:suite)
        let restored=LocalProfile(store,snapshot:file)
        XCTAssertEqual(restored.value.theme,.violet)
        XCTAssertEqual(restored.value.preset,.tall)
        XCTAssertEqual(restored.value.fine,-11)
        XCTAssertEqual(restored.value.options.radius,13)
        XCTAssertNil(restored.value.approvedFixes)
        let doc=Document()
        doc.selectedText=String(repeating:"hello yaar ",count:300)
        let snap=try XCTUnwrap(SelectionSnapshot(doc,revision:0))
        XCTAssertTrue(GeminiFixService.safeSelection(snap.text))
        XCTAssertNotEqual(snap,try XCTUnwrap(SelectionSnapshot(doc,revision:1)))
        doc.selectedText="other text"
        XCTAssertNotEqual(snap,SelectionSnapshot(doc,revision:0))
        for unsafe in ["OTP 123456","password hello",String(repeating:"a",count:40)] {
            XCTAssertFalse(GeminiFixService.safeSelection(unsafe))
            XCTAssertFalse(LocalClipboardStore.saveable(unsafe))
        }
        XCTAssertTrue(LocalClipboardStore.saveable("copy this phrase"))
        let draft=TranslationDraft(target:.english,valid:{false})
        draft.edit("hello")
        draft.edit("OTP 123456")
        XCTAssertTrue(draft.output.isEmpty)
        XCTAssertTrue(draft.hint.contains("Omit"))
    }
    func testLearningRestoresAndRejects() {
        let name = UUID().uuidString
        let store = UserDefaults(suiteName:name)!
        defer { store.removePersistentDomain(forName:name) }
        let profile = LocalProfile(store)
        for _ in 0..<3 { profile.value.observe("GachibowliX",after:"in") }
        profile.value.rejected["teh"] = "the"
        let copy = LocalProfile(store)
        XCTAssertEqual(copy.value.words["GachibowliX"],3)
        XCTAssertEqual(copy.value.next("in"),["GachibowliX"])
        let engine = OfflineEngineWrapper()
        engine.configure(copy.value)
        XCTAssertFalse(engine.suggestSync(token:"teh",prevWord:"on").first?.autoApply == true)
        copy.value.clear()
        XCTAssertTrue(LocalProfile(store).value.words.isEmpty)
        XCTAssertTrue(copy.restore(profile.encoded()))
        XCTAssertFalse(copy.restore("bad data"))
    }

    @MainActor func testClipboardAndEmoji() throws {
        let suite = UUID().uuidString
        let defaults = UserDefaults(suiteName:suite)!
        defer { defaults.removePersistentDomain(forName:suite) }
        let store = LocalClipboardStore(defaults:defaults)
        XCTAssertNil(store.captureSystemPasteboardOnTap(hasFullAccess:false))
        store.saveText("hello",pinned:true)
        store.saveText("temporary")
        let image = UIGraphicsImageRenderer(size:CGSize(width:16,height:16)).image { ctx in
            UIColor.red.setFill()
            ctx.fill(CGRect(x:0,y:0,width:16,height:16))
        }
        let clip = try XCTUnwrap(store.saveImage(image))
        XCTAssertNotNil(LocalClipboardStore(defaults:defaults).thumbnail(clip))
        XCTAssertFalse(store.copyImageToPasteboard(clip,hasFullAccess:false))
        let future = LocalClipboardStore(defaults:defaults,now:{ Date().addingTimeInterval(86405) })
        XCTAssertEqual(future.loadSnippets().compactMap { $0.text },["hello"])
        XCTAssertNil(store.loadImage(for:clip))
        XCTAssertTrue(EmojiCatalog.quickCategories.flatMap { $0.emojis }.contains("🇮🇳"))
        XCTAssertTrue(UnicodeEmojiLibrary(version:151).entries.contains{$0.e=="🇮🇳"})
    }

    @MainActor func testControllerWithSyntheticProxy() async throws {
        let doc = Document()
        let board = KeyboardViewController()
        board.testProxy = doc
        let testSuite = UUID().uuidString
        let isolated = UserDefaults(suiteName:testSuite)!
        defer { isolated.removePersistentDomain(forName:testSuite) }
        board.useTestDefaults(isolated)
        board.loadViewIfNeeded()
        let spec = LayoutSpec.loadBundled()
        let canvas = board.testCanvas
        canvas.returnKeyType = .search
        func tap(_ id:String) {
            guard let key = spec.keys(for:canvas.page).first(where:{ $0.id == id }) else { XCTFail(id); return }
            board.canvasDidTapKey(key)
        }
        func shot(_ name:String,height:CGFloat) {
            board.view.frame = CGRect(x:0,y:0,width:428,height:height)
            board.view.setNeedsLayout()
            board.view.layoutIfNeeded()
            let image = UIGraphicsImageRenderer(bounds:board.view.bounds).image { ctx in
                board.view.layer.render(in:ctx.cgContext)
            }
            let item = XCTAttachment(image:image)
            item.name = "Hosted controller, synthetic proxy — " + name
            item.lifetime = .keepAlways
            add(item)
        }
        for mode in KeyboardPage.allCases {
            canvas.page = mode
            for size in [CGSize(width:428,height:248), CGSize(width:820,height:192)] {
                canvas.frame = CGRect(origin:.zero,size:size)
                for key in spec.keys(for:mode) {
                    let rect = key.rect(in:canvas.bounds)
                    for x in [rect.minX+0.2,rect.midX,rect.maxX-0.2] {
                        XCTAssertEqual(canvas.keyAt(point:CGPoint(x:x,y:rect.midY))?.id,key.id)
                    }
                }
            }
        }
        canvas.page = .letters
        shot("Compact",height:248)
        doc.selectedText="could you help me improve this message"
        board.selectionDidChange(nil)
        XCTAssertTrue(board.view.subviews.flatMap { $0.subviews }.contains { $0.accessibilityIdentifier == "synapse.dismiss" })
        let tools=board.view.subviews.flatMap { $0.subviews }.compactMap { $0 as? UIStackView }.first
        XCTAssertEqual(tools?.arrangedSubviews.compactMap{ ($0 as? UIButton)?.currentTitle }.prefix(3).map{$0},["Enhance","Professional","Geeky 🤓"])
        shot("Enhance",height:248)
        doc.selectedText=nil
        board.selectionDidChange(nil)
        board.view.subviews.flatMap { $0.subviews }.compactMap { $0 as? UIStackView }.first?.arrangedSubviews.first.map { ($0 as? UIButton)?.sendActions(for:.touchUpInside) }
        board.selectForTest(.height)
        board.resize(to:280)
        shot("Resize",height:280)
        board.saveResize()
        shot("Letters",height:280)
        tap("mode_symbols")
        shot("Symbols",height:280)
        tap("symbol_₹"); tap("sym_quest"); tap("mode_numpad")
        shot("Pad",height:280)
        tap("space"); tap("num_0"); tap("return_action")
        XCTAssertEqual(doc.text,"₹? 0\n")
        tap("mode_letters")
        doc.text = "on "
        for c in "teh" { tap("char_"+String(c)) }
        for _ in 0..<150 {
            if board.testSuggestions.first?.autoApply == true { break }
            try await Task.sleep(nanoseconds:20_000_000)
        }
        shot("Typing",height:280)
        tap("space")
        XCTAssertEqual(doc.text,"on the ")
        tap("backspace")
        XCTAssertEqual(doc.text,"on teh ")
        for c in "recieve" { tap("char_"+String(c)) }
        try await Task.sleep(nanoseconds:100_000_000)
        doc.text = "moved elsewhere"
        tap("space")
        XCTAssertEqual(doc.text,"moved elsewhere ")
        let start = CACurrentMediaTime()
        for _ in 0..<50 { tap("char_a"); tap("char_l") }
        XCTAssertTrue(doc.text.hasSuffix(String(repeating:"al",count:50)))
        print("Synthetic delegate to proxy ms/tap", (CACurrentMediaTime()-start)*10)
        canvas.returnKeyType = .default
        tap("return_action")
        XCTAssertTrue(doc.text.hasSuffix("\n"))
    }
}

private final class OfflineStub: URLProtocol {
    override class func canInit(with request:URLRequest) -> Bool { true }
    override class func canonicalRequest(for request:URLRequest) -> URLRequest { request }
    override func startLoading() {
        if request.value(forHTTPHeaderField:"x-goog-api-key") == "quota" {
            let response = HTTPURLResponse(url:request.url!,statusCode:429,httpVersion:nil,headerFields:nil)!
            client?.urlProtocol(self,didReceive:response,cacheStoragePolicy:.notAllowed)
            client?.urlProtocolDidFinishLoading(self)
        } else { client?.urlProtocol(self,didFailWithError:URLError(.notConnectedToInternet)) }
    }
    override func stopLoading() {}
}
final class NetworkGuards:XCTestCase {
    func testQuotaAndNetwork() async {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [OfflineStub.self]
        let service = GeminiFixService(session:URLSession(configuration:config))
        for (token,expected) in [("quota",GeminiFixError.quotaExceeded429),("offline",GeminiFixError.noNetwork)] {
            do { _ = try await service.discoverAvailableModels(apiKey:token); XCTFail() }
            catch { XCTAssertEqual(error as? GeminiFixError,expected) }
        }
        do { _ = try await TranslateService().translate(text:"hello",target:.hindi,hasFullAccess:false); XCTFail() }
        catch { XCTAssertEqual(error as? GeminiFixError,.noNetwork) }
        XCTAssertFalse(GeminiFixService.permitted("OTP 123456"))
        XCTAssertFalse(GeminiFixService.permitted("password"))
        XCTAssertNil(RelayConfig.decode("http://invalid"))
    }
}

final class LayoutEditorTests:XCTestCase {
    @MainActor func testEditorAndSwipe() throws {
        let spec = LayoutSpec.loadBundled()
        let fresh = Profile()
        let name = UUID().uuidString
        let defaults = UserDefaults(suiteName:name)!
        defer { defaults.removePersistentDomain(forName:name) }
        let model = LocalProfile(defaults)
        model.value.preset = .reference
        model.value.fine = 13
        for page in KeyboardPage.allCases {
            let slots = spec.keys(for:page)
            var edit = KeyArrangement(slots)
            XCTAssertEqual(edit.rendered(slots),slots)
            let from = try XCTUnwrap(slots.firstIndex { $0.id == (page == .letters ? "char_h":"backspace") })
            let to = try XCTUnwrap(slots.firstIndex { $0.id == (page == .letters ? "char_q":"space") })
            edit.order.swapAt(from,to)
            edit.adjust(to,by:0.01,slots:slots)
            XCTAssertTrue(edit.valid(slots))
            var layouts = model.value.customKeys ?? [:]
            layouts[page.rawValue] = edit
            model.value.customKeys = layouts
            let restored = LocalProfile(defaults)
            XCTAssertEqual(restored.value,model.value)
            let layout = spec.arranged(restored.value.customKeys)
            let canvas = KeyboardCanvasView(spec:layout)
            canvas.page = page
            let key = layout.keys(for:page)[to]
            for width:CGFloat in [428,820] {
                let height = spec.resolvedHeight(preset:.reference,fineOffsetPt:13,isLandscape:width>500)
                XCTAssertEqual(height,width>500 ? 228.54 : 293,accuracy:0.01)
                canvas.frame = CGRect(x:0,y:0,width:width,height:height)
                XCTAssertEqual(canvas.keyAt(point:CGPoint(x:key.cx*width,y:key.cy*height))?.id,slots[from].id)
            }
            edit.order[to] = edit.order[from]
            XCTAssertFalse(edit.valid(slots))
            XCTAssertEqual(edit.rendered(slots),slots)
            XCTAssertEqual(spec.arranged(fresh.customKeys).keys(for:page),slots)
        }
        let engine = OfflineEngineWrapper()
        let keys = spec.arranged(model.value.customKeys).keys(for:.letters)
        engine.setLetterCenters(keys)
        let path = try "hello".map { char -> CGPoint in
            let key = try XCTUnwrap(keys.first { $0.label == String(char) })
            return CGPoint(x:key.cx,y:key.cy)
        }
        XCTAssertEqual(engine.decodeSwipeSync(points:path,durationMs:330).first?.word,"hello")
    }
}

final class ResizeTests:XCTestCase {
    @MainActor func testTransientFullScreenToCompactWithoutTyping() throws {
        let spec = LayoutSpec.loadBundled()
        let canvas = KeyboardCanvasView(spec:spec)
        for page in KeyboardPage.allCases {
            canvas.page = page
            for (width,height) in [(428,926),(428,248),(820,192),(428,344),(428,224),(428,248)] {
                canvas.frame = CGRect(x:0,y:0,width:CGFloat(width),height:CGFloat(height))
                canvas.layoutIfNeeded()
                let caps = canvas.subviews.compactMap { $0 as? KeycapView }.filter { !$0.isHidden }
                XCTAssertEqual(caps.count,spec.keys(for:page).count)
                for (key,cap) in zip(spec.keys(for:page),caps) {
                    XCTAssertEqual(cap.keyID,key.id)
                    let rect = key.rect(in:canvas.bounds)
                    XCTAssertEqual(cap.frame.midY,rect.midY,accuracy:0.01)
                    XCTAssertEqual(cap.frame.midX,rect.midX,accuracy:0.01)
                    XCTAssertEqual(cap.title.contentMode,.redraw)
                    XCTAssertEqual(cap.icon.contentMode,.scaleAspectFit)
                    XCTAssertEqual(cap.title.transform,.identity)
                    XCTAssertEqual(cap.icon.bounds.height,cap.icon.bounds.width,accuracy:0.01)
                    if height == 248 && key.id.hasPrefix("char_") {
                        XCTAssertGreaterThanOrEqual(cap.title.font.pointSize,20)
                    }
                }
            }
            let format = UIGraphicsImageRendererFormat()
            format.scale = 3
            let image = UIGraphicsImageRenderer(bounds:canvas.bounds,format:format).image { ctx in
                UIColor(red:0.11,green:0.12,blue:0.15,alpha:1).setFill()
                ctx.fill(canvas.bounds)
                canvas.layer.render(in:ctx.cgContext)
            }
            let shot = XCTAttachment(image:image)
            shot.name = "Resized canvas — " + page.rawValue
            shot.lifetime = .keepAlways
            add(shot)
        }
    }
}

final class WordBoundaryTests:XCTestCase {
    @MainActor func testImmediateBoundariesAndDelayedHost() throws {
        for delayed in [false,true] {
            let suite = UUID().uuidString
            let defaults = UserDefaults(suiteName:suite)!
            defer { defaults.removePersistentDomain(forName:suite) }
            let board = KeyboardViewController()
            let doc = Document()
            doc.reportsLater = delayed
            board.testProxy = doc
            board.useTestDefaults(defaults)
            board.loadViewIfNeeded()
            let keys = LayoutSpec.loadBundled().keys(for:.letters)
            func tap(_ id:String) {
                guard let key = keys.first(where:{ $0.id == id }) else { XCTFail(id); return }
                board.canvasDidTapKey(key)
                doc.acknowledge()
                board.textDidChange(nil)
            }
            func type(_ word:String) {
                for c in word { tap("char_"+String(c)) }
            }
            // No sleeps, no yield to an async candidate callback, even on cold start.
            type("teh")
            XCTAssertEqual(doc.text,"teh")
            tap("space")
            XCTAssertEqual(doc.text,"the ")
            tap("backspace")
            XCTAssertEqual(doc.text,"teh ")
            type("teh"); tap("space")
            XCTAssertEqual(doc.text,"teh teh ")
            type("recieve"); tap("punct_comma")
            XCTAssertEqual(doc.text,"teh teh receive,")
            tap("space")
            type("dont"); tap("space")
            XCTAssertTrue(doc.text.hasSuffix("don't "))
            board.waitForTestEngine()
            type("mesage"); tap("space")
            XCTAssertTrue(doc.text.hasSuffix("message "))
            for (literal,expected) in [("sugestion","suggestion"),("corection","correction"),("setings","settings"),("diferent","different")] {
                type(literal); tap("space")
                XCTAssertTrue(doc.text.hasSuffix(expected+" "),literal)
            }
            type("recieve")
            doc.text = "another place recieve"
            tap("space")
            XCTAssertEqual(doc.text,"another place recieve ")
            doc.text = "user@"
            type("recieve"); tap("space")
            XCTAssertEqual(doc.text,"user@recieve ")
            doc.text = ""
            type("haan"); tap("space"); type("yaar"); tap("space")
            XCTAssertEqual(doc.text,"haan yaar ")
        }
    }
    @MainActor func testOffAndPinned() throws {
        for disabled in [false,true] {
            let suite = UUID().uuidString
            let defaults = UserDefaults(suiteName:suite)!
            defer { defaults.removePersistentDomain(forName:suite) }
            let local = LocalProfile(defaults)
            if disabled { local.value.correct = false }
            else { local.value.words["teh"] = 3; local.value.pins.insert("teh") }
            let board = KeyboardViewController()
            let doc = Document()
            board.testProxy = doc
            board.useTestDefaults(defaults)
            board.loadViewIfNeeded()
            let keys = LayoutSpec.loadBundled().keys(for:.letters)
            for id in ["char_t","char_e","char_h","space"] {
                board.canvasDidTapKey(try XCTUnwrap(keys.first { $0.id == id }))
            }
            XCTAssertEqual(doc.text,"teh ")
        }
    }
}

final class GlideTests: XCTestCase {
    @MainActor func testLoopsAndHapticPreferences() async throws {
        let suite = UUID().uuidString
        let defaults = UserDefaults(suiteName:suite)!
        defer { defaults.removePersistentDomain(forName:suite) }
        let local = LocalProfile(defaults)
        local.value.hapticStrength = 0
        XCTAssertEqual(LocalProfile(defaults).value.hapticStrength,0)
        let board = KeyboardViewController()
        let doc = Document()
        board.testProxy = doc
        board.useTestDefaults(defaults)
        board.loadViewIfNeeded()
        board.waitForTestEngine()
        let canvas = board.testCanvas
        XCTAssertEqual(canvas.hapticStrength,0)
        let keys = LayoutSpec.loadBundled().keys(for:.letters)
        for word in ["lol","test","wow","mom"] {
            let route = try word.map { c in try XCTUnwrap(keys.first { $0.id == "char_"+String(c) }) }
            let points = route.map { CGPoint(x:$0.cx,y:$0.cy) }
            let start = route[0]
            let p = points[0]
            XCTAssertFalse(canvas.isSwipe([p,CGPoint(x:p.x+0.02,y:p.y),p],durationMs:190,multi:false,key:start))
            XCTAssertFalse(canvas.isSwipe(points,durationMs:150,multi:true,key:start))
            XCTAssertFalse(canvas.isSwipe(points,durationMs:30,multi:false,key:start))
            canvas.swipeEnabled = false
            XCTAssertFalse(canvas.isSwipe(points,durationMs:190,multi:false,key:start))
            canvas.swipeEnabled = true
            XCTAssertTrue(canvas.isSwipe(points,durationMs:190,multi:false,key:start))
            let original = doc.text
            canvas.delegate?.canvasDidCommitSwipe(points:points,durationMs:190)
            for _ in 0..<200 {
                if doc.text != original { break }
                try await Task.sleep(nanoseconds:10_000_000)
            }
            XCTAssertEqual(doc.text,original + (original.isEmpty ? "" : " ") + word)
        }
        board.canvasDidTapKey(try XCTUnwrap(keys.first { $0.id == "backspace" }))
        XCTAssertEqual(doc.text,"lol test wow")
    }
}

final class AppearanceTests: XCTestCase {
    @MainActor func testThemesAndGeometry() throws {
        let suite = UUID().uuidString
        let store = UserDefaults(suiteName:suite)!
        defer { store.removePersistentDomain(forName:suite) }
        let local = LocalProfile(store)
        local.value.glass = false
        XCTAssertEqual(LocalProfile(store).value.activeTheme,.dark)
        let spec = LayoutSpec.loadBundled()
        let frame = CGRect(x:0,y:0,width:428,height:248)
        for theme in KeyboardTheme.allCases {
            local.value.theme = theme
            local.value.glassStrength = 0.82
            XCTAssertTrue(local.restore(local.encoded()))
            let board = KeyboardViewController()
            // A hosted simulator is not an extension with a jetsam budget.
            // Inject advisory values for deterministic appearance assertions.
            board.testMemoryHeadroom = 64 * 1024 * 1024
            board.testThermalState = .nominal
            board.testProxy = Document()
            board.useTestDefaults(store)
            board.loadViewIfNeeded()
            let canvas = board.testCanvas
            XCTAssertEqual(canvas.theme,theme)
            XCTAssertEqual(canvas.glassStrength,0.82)
            board.view.frame = frame
            board.view.setNeedsLayout()
            board.view.layoutIfNeeded()
            for key in spec.keys(for:.letters) {
                XCTAssertEqual(canvas.keyAt(point:CGPoint(x:key.cx*canvas.bounds.width,y:key.cy*canvas.bounds.height))?.id,key.id)
            }
            let image = UIGraphicsImageRenderer(bounds:frame).image { ctx in
                theme.base.setFill()
                ctx.fill(frame)
                board.view.layer.render(in:ctx.cgContext)
            }
            let shot = XCTAttachment(image:image)
            shot.name = "Hosted layer — " + theme.rawValue
            shot.lifetime = .keepAlways
            add(shot)
        }
        local.value.glassStrength = 1.3
        XCTAssertFalse(local.restore(local.encoded()))
    }

    @MainActor func testMemoryFallbackAndRecoveryPreserveTheme() throws {
        let suite = UUID().uuidString
        let store = try XCTUnwrap(UserDefaults(suiteName:suite))
        defer { store.removePersistentDomain(forName:suite) }
        let local = LocalProfile(store)
        local.value.theme = .graphite
        local.value.glassStrength = 0.82
        XCTAssertTrue(local.restore(local.encoded()))
        let board = KeyboardViewController()
        board.testProxy = Document()
        board.testThermalState = .nominal
        board.testMemoryHeadroom = 0
        board.useTestDefaults(store)
        board.loadViewIfNeeded()
        XCTAssertEqual(board.testCanvas.theme, .graphite)
        XCTAssertEqual(board.testCanvas.glassStrength, 0)
        board.testMemoryHeadroom = 64 * 1024 * 1024
        board.viewWillAppear(false)
        XCTAssertEqual(board.testCanvas.glassStrength, 0.82)
        board.didReceiveMemoryWarning()
        XCTAssertEqual(board.testCanvas.glassStrength, 0)
        board.testMemoryHeadroom = 4 * 1024 * 1024
        board.viewWillAppear(false)
        XCTAssertEqual(board.testCanvas.glassStrength, 0)
        board.testMemoryHeadroom = 64 * 1024 * 1024
        board.viewWillAppear(false)
        XCTAssertEqual(board.testCanvas.glassStrength, 0.82)
        XCTAssertEqual(LocalProfile(store).value.glassStrength, 0.82)
    }

    @MainActor func testSliderLimitsAndImpactStyles() {
        for theme in KeyboardTheme.allCases {
            func alpha(_ strength:Double,_ reduced:Bool = false,_ high:Bool = false) -> CGFloat {
                KeycapPalette.resolved(theme:theme,strength:strength,reduced:reduced,high:high).regularFill.cgColor.alpha
            }
            XCTAssertEqual(alpha(0),1)
            XCTAssertEqual(alpha(1,true),1)
            XCTAssertEqual(alpha(1,false,true),1)
            if theme.isGlass {
                XCTAssertLessThan(alpha(1),alpha(0.5))
                XCTAssertLessThan(alpha(0.5),alpha(0))
            } else { XCTAssertEqual(alpha(1),1) }
        }
        XCTAssertNil(KeyboardCanvasView.impactStyle(0))
        XCTAssertEqual(KeyboardCanvasView.impactStyle(0.2),.light)
        XCTAssertEqual(KeyboardCanvasView.impactStyle(0.6),.medium)
        XCTAssertEqual(KeyboardCanvasView.impactStyle(1),.heavy)
    }
}

final class CursorTests:XCTestCase {
    @MainActor func testSpaceHoldMovesAndReleases() async throws {
        let board = KeyboardViewController()
        let doc = Document()
        board.testProxy = doc
        board.loadViewIfNeeded()
        let canvas = board.testCanvas
        canvas.frame = CGRect(x:0,y:0,width:428,height:248)
        let id = ObjectIdentifier(doc)
        let space = try XCTUnwrap(LayoutSpec.loadBundled().keys(for:.letters).first { $0.id == "space" })
        let start = CGPoint(x:210,y:220)
        canvas.simulateSpaceDown(id,at:start,key:space)
        XCTAssertFalse(canvas.endSpace(id))
        board.canvasDidTapKey(space)
        XCTAssertEqual(doc.text," ")
        doc.text = "abcde\nfgh"
        doc.right = "ij"
        let unchanged = doc.text + doc.right
        canvas.simulateSpaceDown(id,at:start,key:space)
        try await Task.sleep(nanoseconds:510_000_000)
        canvas.dragCursor(to:CGPoint(x:198,y:220))
        XCTAssertEqual(doc.text,"abcde\nf")
        canvas.dragCursor(to:CGPoint(x:198,y:186))
        XCTAssertEqual(doc.text,"a")
        canvas.dragCursor(to:CGPoint(x:210,y:186))
        XCTAssertEqual(doc.text,"abc")
        canvas.dragCursor(to:CGPoint(x:210,y:220))
        XCTAssertEqual(doc.text,"abcde\nfgh")
        XCTAssertTrue(canvas.endSpace(id))
        canvas.dragCursor(to:.zero)
        XCTAssertEqual(doc.text,"abcde\nfgh")
        XCTAssertEqual(doc.text+doc.right,unchanged)
    }
}

final class InlineReviewTests:XCTestCase {
    @MainActor func testReviewedWordAndMovedCursor() throws {
        let suite = UUID().uuidString
        let store = UserDefaults(suiteName:suite)!
        defer { store.removePersistentDomain(forName:suite) }
        let doc = Document()
        let board = KeyboardViewController()
        board.testProxy = doc
        board.useTestDefaults(store)
        board.loadViewIfNeeded()
        doc.text = "my defaukt "
        let opening = CursorStamp(id:doc.documentIdentifier,before:doc.text,after:"")
        XCTAssertEqual(FixExcerpt.make(opening,phrase:false),"defaukt ")
        XCTAssertEqual(FixExcerpt.make(opening,phrase:true),"my defaukt ")
        let preview = GeminiFixPreview(original:"defaukt ",suggested:"default",modelUsed:"stub",contextFingerprint:"stub")
        doc.text = "moved"
        XCTAssertFalse(board.applyReviewedFix(preview,opening:opening,remember:true))
        XCTAssertEqual(doc.text,"moved")
        doc.text = opening.before
        XCTAssertTrue(board.applyReviewedFix(preview,opening:opening,remember:true))
        XCTAssertEqual(doc.text,"my default ")
        XCTAssertEqual(LocalProfile(store).value.approvedFixes?["defaukt"],"default")
        XCTAssertFalse(board.applyReviewedFix(preview,opening:opening,remember:true))
    }
    @MainActor func testInterruptedReviewedFixDoesNotRememberWrongHostText() throws {
        let suite=UUID().uuidString
        let store=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer{store.removePersistentDomain(forName:suite)}
        let doc=Document(),board=KeyboardViewController()
        board.testProxy=doc
        board.useTestDefaults(store)
        board.loadViewIfNeeded()
        doc.text="my defaukt "
        let opening=CursorStamp(id:doc.documentIdentifier,before:doc.text,after:"")
        let preview=GeminiFixPreview(original:"defaukt ",suggested:"default",modelUsed:"stub",contextFingerprint:"stub")
        doc.onInsert={ [weak doc] _ in doc?.text="unrelated default " }
        XCTAssertFalse(board.applyReviewedFix(preview,opening:opening,remember:true))
        XCTAssertNil(LocalProfile(store).value.approvedFixes?["defaukt"])
        XCTAssertEqual(doc.text,"unrelated default ")
    }

    func testBlockedSnippetsAndOfflineFix() {
        for text in ["password hello","OTP hello","test@host.com","secret word","number123","https://example.com","a_b","API key here"] {
            let stamp = CursorStamp(id:UUID(),before:text,after:"")
            XCTAssertNil(FixExcerpt.make(stamp,phrase:false))
            XCTAssertNil(FixExcerpt.make(stamp,phrase:true))
        }
        let engine = OfflineEngineWrapper()
        let guess = engine.suggestSync(token:"defaukt",prevWord:"the")
        XCTAssertEqual(guess.first?.word,"default")
        XCTAssertTrue(guess.first?.autoApply == true)
        XCTAssertFalse(Profile.validFix("Ameerpet","ameerpet"))
        XCTAssertFalse(Profile.validFix("hiiii","hi"))
    }
}

final class RedlineTests:XCTestCase {
    func testPresetsAndHeat() {
        var p=Profile()
        p.options.radius=12
        p.choose(.phone)
        let spec=LayoutSpec.loadBundled()
        let collapsed=p.layout(spec)
        XCTAssertFalse(collapsed.keys(for:.letters).contains{$0.kind=="digit"})
        XCTAssertEqual(collapsed.keys(for:.symbols),spec.keys(for:.symbols))
        p.choose(.mine)
        XCTAssertEqual(p.options.radius,12)
        XCTAssertEqual(p.layout(spec).keys(for:.letters),spec.keys(for:.letters))
        XCTAssertFalse(p.options.allowsGlass(.serious))
        p.options.warm=true
        XCTAssertTrue(p.options.allowsGlass(.serious))
        XCTAssertFalse(p.options.allowsGlass(.critical))
        p.options.hue=0.75
        p.resetStyle()
        XCTAssertEqual(p.options.hue,0.75)
    }
    func testMapThresholdAndIsolation() throws {
        var map=LocalCounts()
        let tap=TapPoint(id:"char_d",x:0.55,y:0.12)
        map.accept(Array(repeating:tap,count:29))
        XCTAssertEqual(map.offset(space:false),.zero)
        map.accept([tap])
        XCTAssertEqual(map.offset(space:false).x,CGFloat(1)/3,accuracy:0.001)
        XCTAssertEqual(map.offset(space:true),.zero)
        let data=try JSONEncoder().encode(map)
        XCTAssertEqual(try JSONDecoder().decode(LocalCounts.self,from:data).keys["char_d"]?.count,30)
    }
    @MainActor func testTypingOptions() throws {
        let suite=UUID().uuidString
        let defaults=UserDefaults(suiteName:suite)!
        defer { defaults.removePersistentDomain(forName:suite) }
        let profile=LocalProfile(defaults)
        profile.value.options.period=true
        profile.value.options.undo=false
        profile.value.options.click=true
        profile.value.shortcuts=["omw":"on my way"]
        let doc=Document(),board=KeyboardViewController()
        board.useTestDefaults(defaults)
        board.testProxy=doc
        board.loadViewIfNeeded()
        board.testCanvas.canClick=true
        XCTAssertTrue(board.testCanvas.enableInputClicksWhenVisible)
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        func type(_ s:String) throws {
            for ch in s {
                let id=ch==" " ? "space" : "char_"+String(ch)
                board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id==id}))
            }
        }
        try type("omw  ")
        XCTAssertEqual(doc.text,"on my way. ")
        try type("teh ")
        board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id=="backspace"}))
        XCTAssertEqual(doc.text,"on my way. the")
        let backup=StyleFile(profile.value)
        XCTAssertTrue(profile.restore(backup.code))
        XCTAssertNil(profile.value.shortcuts)
        XCTAssertTrue(profile.value.options.period)
    }
}

extension RedlineTests {
    func testProviderGuards() async {
        let service=GeminiFixService(account:UUID().uuidString)
        do { _=try await service.deepL("hello",to:.hindi,consent:true,access:false);XCTFail() }
        catch { XCTAssertEqual(error as? GeminiFixError,.disclosureNotAccepted) }
        do { _=try await service.transcribe(Data([1]),approved:false);XCTFail() }
        catch { XCTAssertEqual(error as? GeminiFixError,.disclosureNotAccepted) }
        do { _=try await service.searchGIF("hello",access:false);XCTFail() }
        catch { XCTAssertEqual(error as? GeminiFixError,.disclosureNotAccepted) }
        do { _=try await service.searchGIF("hello",access:true);XCTFail() }
        catch { XCTAssertEqual(error as? GeminiFixError,.missingCredentials) }
        XCTAssertFalse(GIFResult.allowed(URL(string:"https://media.giphy.com.example.org/foo")!))
        XCTAssertTrue(GIFResult.allowed(URL(string:"https://media.giphy.com/foo")!))
    }
    @MainActor func testCalibratedHit() throws {
        let spec=LayoutSpec.loadBundled()
        let canvas=KeyboardCanvasView(spec:spec)
        canvas.frame=CGRect(x:0,y:0,width:428,height:280)
        let original=Metrics.shared.value
        defer {Metrics.shared.value=original}
        var map=LocalCounts()
        map.accept(Array(repeating:TapPoint(id:"char_w",x:0.3,y:0),count:35))
        Metrics.shared.value=try XCTUnwrap(LocalCounts.read(map.export))
        let e=try XCTUnwrap(spec.keys(for:.letters).first{$0.id=="char_e"})
        let r=e.rect(in:canvas.bounds)
        let near=CGPoint(x:r.minX+1,y:r.midY)
        XCTAssertEqual(canvas.calibrated(near)?.id,"char_e")
        canvas.options.adapt=true
        XCTAssertEqual(canvas.calibrated(near)?.id,"char_w")
        XCTAssertEqual(canvas.calibrated(CGPoint(x:r.minX+r.width*0.2,y:r.midY))?.id,"char_e")
        XCTAssertEqual(canvas.calibrated(CGPoint(x:r.midX,y:r.midY))?.id,"char_e")
    }

    @MainActor func testLearnedLetterOffsetCannotBecomePunctuation() throws {
        let spec=LayoutSpec.loadBundled(),canvas=KeyboardCanvasView(spec:spec)
        let original=Metrics.shared.value
        defer {Metrics.shared.value=original}
        var counts=LocalCounts()
        // Strong, consistent upward bias on both thumbs reaches the next row.
        for id in ["char_z","char_m"] {
            counts.accept(Array(repeating:TapPoint(id:id,x:0,y:-0.33),count:40))
        }
        Metrics.shared.value=try XCTUnwrap(LocalCounts.read(counts.export))
        canvas.options.adapt=true
        for height in [CGFloat(248),280,312] {
            canvas.frame=CGRect(x:0,y:0,width:428,height:height)
            for (id,punct) in [("char_z","punct_comma"),("char_m","punct_period")] {
                let key=try XCTUnwrap(spec.keys(for:.letters).first{$0.id==id})
                let punctuation=try XCTUnwrap(spec.keys(for:.letters).first{$0.id==punct})
                let r=key.rect(in:canvas.bounds)
                let point=CGPoint(x:r.midX,y:r.maxY-0.01)
                let bias=Metrics.shared.value.correction(for:id,left:key.cx<0.5,leftKeys:Set(spec.keys(for:.letters).filter{$0.cx<0.5}.map{$0.id}))
                XCTAssertEqual(canvas.keyAt(point:point)?.id,id)
                XCTAssertEqual(canvas.keyAt(point:CGPoint(x:point.x-bias.x*r.width,y:point.y-bias.y*r.height))?.id,punct,
                               "Pre-fix redirection must genuinely reach the punctuation key")
                XCTAssertEqual(canvas.calibrated(point)?.id,id)
                let pr=punctuation.rect(in:canvas.bounds)
                XCTAssertEqual(canvas.calibrated(CGPoint(x:pr.midX,y:pr.midY))?.id,punct)
                let space=try XCTUnwrap(spec.keys(for:.letters).first{$0.id=="space"}).rect(in:canvas.bounds)
                XCTAssertEqual(canvas.calibrated(CGPoint(x:space.maxX-0.01,y:space.midY))?.id,"space")
            }
        }
    }
}

extension NetworkGuards {
    func testGeminiPaste() throws {
        let suffix=String(repeating:"n",count:36)
        let dotted="AQ."+String(repeating:"c",count:260)+"_-."
            + suffix+"=="
        for input in [dotted,"AIza"+suffix,"opaque-"+suffix] {
            XCTAssertTrue(try GeminiFixService.parseGeminiKey("\u{feff} \n\""+input+"\"\r\n\u{200B}")==input)
        }
        for invalid in ["","short","AQ.…"+suffix,"AIza***"+suffix,"AQ."+suffix+"\r\nInjected: value",
                        "https://example.com/"+suffix,"GEMINI_API_KEY="+suffix,"Bearer "+suffix,String(repeating:"a",count:4200)] {
            XCTAssertThrowsError(try GeminiFixService.parseGeminiKey(invalid))
        }
    }
}

extension RedlineTests {
    func testJoinedPhraseAndOrdinaryTypos() {
        let e=OfflineEngineWrapper()
        for (typed,wanted) in [("eveeytime","every time"),("uodates","updates"),("remembr","remember"),("autocorect","autocorrect")] {
            let item=e.suggestSync(token:typed).first
            XCTAssertEqual(item?.word,wanted)
            XCTAssertTrue(item?.autoApply==true)
        }
    }
    @MainActor func testPeriodCapitalizationAndLinks() throws {
        let suite=UUID().uuidString
        let store=UserDefaults(suiteName:suite)!
        defer {store.removePersistentDomain(forName:suite)}
        let profile=LocalProfile(store)
        profile.value.options.capitalize=true
        let doc=Document(),board=KeyboardViewController()
        board.useTestDefaults(store);board.testProxy=doc;board.loadViewIfNeeded()
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        func type(_ text:String) throws {
            for c in text {
                let id=c==" " ? "space" : (c=="." ? "punct_period" : "char_"+String(c))
                board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id==id}))
            }
        }
        try type("teh.")
        XCTAssertEqual(doc.text,"Teh.")
        try type(" ")
        XCTAssertEqual(doc.text,"The. ")
        board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id=="backspace"}))
        XCTAssertEqual(doc.text,"Teh. ")
        doc.text="open "
        try type("recieve.com ")
        XCTAssertEqual(doc.text,"open recieve.com ")
        try type("recieve.")
        doc.text="elsewhere"
        try type(" ")
        XCTAssertEqual(doc.text,"elsewhere ")
    }

    @MainActor func testStableStripAndNextWord() async throws {
        let doc=Document(),board=KeyboardViewController()
        let suite=UUID().uuidString
        let store=UserDefaults(suiteName:suite)!
        defer {store.removePersistentDomain(forName:suite)}
        board.useTestDefaults(store);board.testProxy=doc;board.loadViewIfNeeded()
        board.waitForTestEngine()
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        func tap(_ id:String) throws {board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id==id}))}
        try tap("char_t")
        let center=try XCTUnwrap(board.testStrip.dropFirst().first)
        try tap("char_e");try tap("char_h")
        for _ in 0..<100 {
            if center.currentTitle=="the"{break}
            try await Task.sleep(nanoseconds:10_000_000)
        }
        XCTAssertTrue(board.testStrip[1]===center)
        XCTAssertEqual(center.currentTitle,"the")
        XCTAssertEqual(board.testStrip[0].currentTitle,"teh")
        try tap("space")
        XCTAssertEqual(doc.text,"the ")
        for c in "thank" {try tap("char_"+String(c))}
        try tap("space")
        for _ in 0..<100 {
            if board.testSuggestions.contains(where:{$0.word=="you"}){break}
            try await Task.sleep(nanoseconds:10_000_000)
        }
        XCTAssertEqual(doc.text,"the thank ")
        let next=try XCTUnwrap(board.testStrip.first{$0.currentTitle=="you"})
        next.sendActions(for:.touchUpInside)
        XCTAssertEqual(doc.text,"the thank you ")
    }
}
private final class RewriteStub:URLProtocol {
    override class func canInit(with request:URLRequest)->Bool {true}
    override class func canonicalRequest(for request:URLRequest)->URLRequest {request}
    override func startLoading(){
        let url=request.url!
        let json:String
        if url.path.hasSuffix("/models"){
            json = #"{"models":[{"name":"models/flash-test","supportedGenerationMethods":["generateContent"]}]}"#
        } else {
            json = #"{"candidates":[{"finishReason":"STOP","content":{"parts":[{"thought":true,"text":"not output"},{"text":"Hello, "},{"text":"world! 🤓"}]}}]}"#
        }
        client?.urlProtocol(self,didReceive:HTTPURLResponse(url:url,statusCode:200,httpVersion:nil,headerFields:nil)!,cacheStoragePolicy:.notAllowed)
        client?.urlProtocol(self,didLoad:Data(json.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading(){}
}

extension Integration {
    @MainActor func testSpaceBeforeFinalEcho() async throws {
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        for moved in [false,true] {
            let doc=Document(),board=KeyboardViewController()
            let name=UUID().uuidString
            let defaults=UserDefaults(suiteName:name)!
            defer {defaults.removePersistentDomain(forName:name)}
            board.useTestDefaults(defaults)
            board.testProxy=doc
            board.loadViewIfNeeded()
            for id in ["char_t","char_e","char_h","space"] {
                if id=="char_h" {doc.reportsLater=true}
                board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id==id}))
            }
            XCTAssertEqual(doc.text,"teh ")
            doc.acknowledge()
            if moved {doc.text="other teh "}
            try await Task.sleep(nanoseconds:40_000_000)
            XCTAssertEqual(doc.text,moved ? "other teh " : "the ")
        }
    }
    func testLongSelectionAgainstSimulatedProvider() async throws {
        let cfg=URLSessionConfiguration.ephemeral
        cfg.protocolClasses=[RewriteStub.self]
        let service=GeminiFixService(session:URLSession(configuration:cfg))
        service.isEnabled=true
        service.freeTierDisclosureAccepted=true
        do {
            _ = try await service.requestFix(.init(snippet:"zetro • zetrox",contextFingerprint:"swipe"),
                                             overrideKey:UUID().uuidString,action:"Swipe repair")
            XCTFail("A multiword response cannot replace a swipe")
        } catch GeminiFixError.invalidResponse {}
        let message=String(repeating:"hello freinds i need help ",count:140)
        for tone in ["Geeky","Professional","Enhance"]{
            let result=try await service.requestFix(.init(snippet:message,contextFingerprint:"selection"),overrideKey:UUID().uuidString,action:tone)
            XCTAssertEqual(result.suggested,"Hello, world! 🤓")
            XCTAssertEqual(result.original,message)
        }
    }
}

final class LiquidGlassTests:XCTestCase {
    @MainActor func testUnifiedPillsAndGeometry() throws {
        guard #available(iOS 26.0,*) else {throw XCTSkip("Liquid Glass needs iOS 26")}
        let spec=LayoutSpec.loadBundled()
        let canvas=KeyboardCanvasView(spec:spec)
        canvas.theme = .graphite
        canvas.glassStrength=1
        canvas.frame=CGRect(x:0,y:0,width:428,height:248)
        canvas.layoutIfNeeded()
        XCTAssertFalse(canvas.layer.drawsAsynchronously)
        XCTAssertFalse(canvas.layer.shouldRasterize)
        for finish in [Finish.clear,.frosted] {
            canvas.options.finish=finish
            for page in KeyboardPage.allCases {
                canvas.page=page
                for size in [CGSize(width:428,height:248),CGSize(width:820,height:192),CGSize(width:428,height:344)] {
                    canvas.frame=CGRect(origin:.zero,size:size)
                    canvas.layoutIfNeeded()
                    let keys=spec.keys(for:page)
                    XCTAssertFalse(canvas.subviews.contains{$0 is UIVisualEffectView})
                    let caps=canvas.subviews.compactMap{$0 as? KeycapView}.filter{!$0.isHidden}
                    XCTAssertEqual(caps.count,keys.count)
                    let image=UIGraphicsImageRenderer(bounds:canvas.bounds).image { _ in canvas.draw(canvas.bounds) }
                    let data=try XCTUnwrap(image.cgImage)
                    for (key,cap) in zip(keys,caps){
                        let frame=key.rect(in:canvas.bounds)
                        XCTAssertEqual(cap.frame.midX,frame.midX,accuracy:0.01)
                        XCTAssertEqual(cap.frame.midY,frame.midY,accuracy:0.01)
                        XCTAssertEqual(canvas.keyAt(point:CGPoint(x:frame.midX,y:frame.midY))?.id,key.id)
                        var pixel=[UInt8](repeating:0,count:4)
                        let point=CGRect(x:floor(frame.midX*image.scale),y:floor(frame.midY*image.scale),width:1,height:1)
                        let sample=try XCTUnwrap(data.cropping(to:point))
                        pixel.withUnsafeMutableBytes { (buf:UnsafeMutableRawBufferPointer) in
                            let ctx=CGContext(data:buf.baseAddress,width:1,height:1,bitsPerComponent:8,bytesPerRow:4,
                                space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)
                            ctx?.draw(sample,in:CGRect(x:0,y:0,width:1,height:1))
                        }
                        XCTAssertGreaterThan(pixel[3],0,key.id)
                    }
                    canvas.shiftState=1
                    canvas.layoutIfNeeded()
                }
            }
        }
        canvas.glassStrength=0
        canvas.layoutIfNeeded()
        XCTAssertFalse(canvas.usesSystemGlass)
        canvas.glassStrength=1
        canvas.options.finish = .drawn
        canvas.layoutIfNeeded()
        XCTAssertFalse(canvas.usesSystemGlass)
        canvas.options.finish = .clear
        canvas.theme = .dark
        canvas.layoutIfNeeded()
        XCTAssertFalse(canvas.usesSystemGlass)
    }

    @MainActor func testWindowGlassPreview() async throws {
        guard #available(iOS 26.0,*) else {throw XCTSkip("Needs iOS 26")}
        let name=UUID().uuidString
        let defaults=UserDefaults(suiteName:name)!
        defer {defaults.removePersistentDomain(forName:name)}
        let profile=LocalProfile(defaults)
        let scene=try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap{$0 as? UIWindowScene}.first)
        let window=UIWindow(windowScene:scene)
        let root=UIViewController()
        window.rootViewController=root
        window.windowLevel = .alert
        window.isHidden=false
        defer {window.isHidden=true}
        for theme in [KeyboardTheme.graphite,.frost] {
            profile.value.theme=theme
            profile.value.options.finish = theme.isLight ? .frosted : .clear
            profile.value.glassStrength=1
            root.view.backgroundColor=theme.base
            let board=KeyboardViewController()
            board.testProxy=Document()
            board.useTestDefaults(defaults)
            root.addChild(board)
            board.view.frame=CGRect(x:0,y:200,width:428,height:248)
            root.view.addSubview(board.view)
            board.didMove(toParent:root)
            root.view.layoutIfNeeded()
            try await Task.sleep(nanoseconds:650_000_000)
            let image=UIGraphicsImageRenderer(bounds:board.view.bounds).image { _ in
                root.view.drawHierarchy(in:root.view.bounds.offsetBy(dx:0,dy:-200),afterScreenUpdates:true)
            }
            let item=XCTAttachment(image:image)
            item.name="Window preview "+theme.rawValue
            item.lifetime = .keepAlways
            add(item)
            board.willMove(toParent:nil)
            board.view.removeFromSuperview()
            board.removeFromParent()
        }
    }
}

final class FastTapTests:XCTestCase {
    @MainActor func testTapDriftAndRealStrokes() throws {
        let spec=LayoutSpec.loadBundled()
        let canvas=KeyboardCanvasView(spec:spec)
        let keys=spec.keys(for:.letters).filter{$0.id.hasPrefix("char_")}
        XCTAssertEqual(keys.count,26)
        let punctuation=spec.keys(for:.letters).filter{$0.id.hasPrefix("punct_")}
        XCTAssertEqual(punctuation.count,2)
        for key in punctuation {
            let path=[CGPoint(x:key.cx,y:key.cy),CGPoint(x:0.3,y:0.571),CGPoint(x:0.8,y:0.409)]
            XCTAssertFalse(canvas.isSwipe(path,durationMs:320,multi:false,key:key))
        }
        XCTAssertFalse(canvas.beginsInBurst(at:1))
        for i in 1...200 {
            let key=keys[i%keys.count]
            let burst=canvas.beginsInBurst(at:1+Double(i)*0.085)
            XCTAssertTrue(burst)
            let a=CGPoint(x:key.cx,y:key.cy)
            let dx:CGFloat = i%2==0 ? -0.11 : 0.11
            let drift=[a,CGPoint(x:a.x+dx/2,y:a.y),CGPoint(x:a.x+dx,y:a.y)]
            for ms in [78.0,110,140,165] {
                XCTAssertFalse(canvas.isSwipe(drift,durationMs:ms,multi:false,key:key,burst:burst))
            }
        }
        XCTAssertFalse(canvas.beginsInBurst(at:19))
        let k=try XCTUnwrap(keys.first{$0.id=="char_q"})
        let q=CGPoint(x:k.cx,y:k.cy)
        let w=CGPoint(x:q.x+0.098,y:q.y)
        let e=CGPoint(x:q.x+0.196,y:q.y)
        XCTAssertFalse(canvas.isSwipe([q,w,w],durationMs:250,multi:false,key:k))
        XCTAssertFalse(canvas.isSwipe([q,w,e],durationMs:120,multi:false,key:k,burst:true))
        XCTAssertTrue(canvas.isSwipe([q,w,e],durationMs:120,multi:false,key:k))
        XCTAssertTrue(canvas.isSwipe([q,w,e],durationMs:165,multi:false,key:k,burst:true))
        XCTAssertFalse(canvas.isSwipe([q,w,e],durationMs:300,multi:true,key:k))
        XCTAssertTrue(canvas.isSwipe([q,w,q],durationMs:190,multi:false,key:k,burst:true))
    }
}

final class PowerTests:XCTestCase {
    func testMixedAndMath(){
        XCTAssertEqual(PocketMath.solve("8+6*2"),"20")
        XCTAssertEqual(PocketMath.solve("100*18%"),"18")
        XCTAssertEqual(PocketMath.solve("-0.5*8"),"-4")
        XCTAssertNil(PocketMath.solve("4/0"))
        XCTAssertNil(PocketMath.solve("3+"))
        XCTAssertEqual(MixedWords.candidates("repu","").first,"meeting")
        XCTAssertEqual(MixedWords.candidates("ela","un").first,"unnaru")
        XCTAssertEqual(MixedWords.candidates("kya","h").first,"haal")
        XCTAssertTrue(MixedWords.keep.contains("ameerpet"))
    }
    @MainActor func testDragCancelCommitAndStale() throws {
        let board=KeyboardViewController()
        let doc=Document()
        board.testProxy=doc
        board.loadViewIfNeeded()
        doc.text="hello bhai repu "
        board.canvasDeleteDrag(-1,commit:false)
        board.canvasDeleteDrag(2,commit:false)
        board.canvasDeleteDrag(0,commit:true)
        XCTAssertEqual(doc.text,"hello bhai repu ")
        board.canvasDeleteDrag(-1,commit:false)
        board.canvasDeleteDrag(2,commit:true)
        XCTAssertEqual(doc.text,"hello ")
        board.canvasDeleteDrag(-1,commit:false)
        doc.text="different"
        board.canvasDeleteDrag(1,commit:true)
        XCTAssertEqual(doc.text,"different")
        let canvas=board.testCanvas
        canvas.frame=CGRect(x:0,y:0,width:428,height:248)
        let key=try XCTUnwrap(LayoutSpec.loadBundled().keys(for:.letters).first{$0.label=="q"})
        canvas.options.flickSymbols=true
        XCTAssertEqual(canvas.flick(key,dx:2,dy:32,ms:120,burst:false),"%")
        XCTAssertNil(canvas.flick(key,dx:2,dy:32,ms:120,burst:true))
    }
    @MainActor func testFitAndPreferences() throws {
        let marks=[CGPoint(x:0.068,y:0.3),CGPoint(x:0.932,y:0.3),CGPoint(x:0.11,y:0.4),CGPoint(x:0.2,y:0.5),CGPoint(x:0.5,y:0.6)]
        let fit=try XCTUnwrap(ImportedGeometry.measure(marks))
        XCTAssertNil(ImportedGeometry.measure(Array(marks.reversed())))
        let suite=UUID().uuidString
        let defaults=UserDefaults(suiteName:suite)!
        defer {defaults.removePersistentDomain(forName:suite)}
        let profile=LocalProfile(defaults)
        profile.value.options.cursorStep=10
        profile.value.options.quiet=true
        profile.value.words["Bava"]=4
        XCTAssertTrue(profile.restore(fit.code))
        let p=LocalProfile(defaults).value
        XCTAssertEqual(p.geometry,fit)
        XCTAssertEqual(p.options.cursorStep,10)
        XCTAssertEqual(p.options.quiet,true)
        XCTAssertEqual(p.words["Bava"],4)
        let keys=p.layout(LayoutSpec.loadBundled()).keys(for:.letters)
        for old in LayoutSpec.loadBundled().keys(for:.letters) where old.id.hasPrefix("punct_") {
            let new=try XCTUnwrap(keys.first{$0.id==old.id})
            XCTAssertEqual(new.cx,old.cx)
            XCTAssertEqual(new.w,old.w)
        }
        for key in keys {
            XCTAssertGreaterThanOrEqual(key.x,0)
            XCTAssertLessThanOrEqual(key.x+key.w,1.001)
        }
        XCTAssertEqual(try XCTUnwrap(keys.first{$0.label=="a"}).cx,0.11,accuracy:0.001)
    }
    func testClipGroupsAndTime() throws {
        let suite=UUID().uuidString
        let defaults=UserDefaults(suiteName:suite)!
        defer {defaults.removePersistentDomain(forName:suite)}
        var now=Date()
        let store=LocalClipboardStore(defaults:defaults,now:{now})
        store.hours=6
        store.saveText("Hyderabad")
        let item=try XCTUnwrap(store.loadSnippets().first)
        store.move(item.id,to:"Work")
        XCTAssertTrue(LocalClipboardStore.matches(try XCTUnwrap(store.loadSnippets().first),"Work","HYD"))
        store.saveText("keep",pinned:true)
        now=now.addingTimeInterval(7*3600)
        XCTAssertEqual(store.loadSnippets().compactMap{$0.text},["keep"])
    }
}


extension Integration {
    @MainActor func testResizeBoundsSaveCancelAndReload() throws {
        let name=UUID().uuidString
        let defaults=try XCTUnwrap(UserDefaults(suiteName:name))
        defer {defaults.removePersistentDomain(forName:name)}
        let board=KeyboardViewController()
        board.useTestDefaults(defaults)
        board.testProxy=Document()
        board.loadViewIfNeeded()
        board.view.frame=CGRect(x:0,y:0,width:428,height:248)
        func saved()->CGFloat {
            let p=LocalProfile(defaults).value
            return p.preset.baseHeightPt+p.fine
        }
        for (input,wanted) in [(202,224),(273,273),(359,344)] {
            board.selectForTest(.height)
            board.resize(to:CGFloat(input))
            board.saveResize()
            XCTAssertEqual(saved(),CGFloat(wanted))
            XCTAssertTrue(board.testCanvas.isUserInteractionEnabled)
        }
        board.selectForTest(.height)
        board.resize(to:256)
        board.cancelResize()
        XCTAssertEqual(saved(),344)
        XCTAssertEqual(HeightPreset.allCases.count,3)
    }

    @MainActor func testRollingContextSuggestionsAndStableSpace() async throws {
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        for limit in [14,24,96] {
            let name=UUID().uuidString
            let defaults=try XCTUnwrap(UserDefaults(suiteName:name))
            defer {defaults.removePersistentDomain(forName:name)}
            let doc=Document(),board=KeyboardViewController()
            board.useTestDefaults(defaults)
            board.testProxy=doc
            board.loadViewIfNeeded()
            board.waitForTestEngine()
            doc.limit=limit
            let intro=String(repeating:"a longer sentence ",count:18)+"correct isn't "
            doc.text=intro
            func tap(_ id:String) throws {
                board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id==id}))
                board.textDidChange(nil)
            }
            for c in "perfwct" {try tap("char_"+String(c))}
            for _ in 0..<100 {
                if board.testSuggestions.contains(where:{$0.word=="perfect"}) {break}
                try await Task.sleep(nanoseconds:5_000_000)
            }
            XCTAssertTrue(board.testStrip.contains{$0.currentTitle=="perfect"})
            if limit==14 {
                try tap("space")
                XCTAssertEqual(doc.text,intro+"perfwct ")
            } else {
                try tap("space")
                XCTAssertEqual(doc.text,intro+"perfect ")
            }
        }
    }

    @MainActor func testFastPathsVersusThumbRolls() throws {
        let spec=LayoutSpec.loadBundled()
        let canvas=KeyboardCanvasView(spec:spec)
        let keys=spec.keys(for:.letters)
        for word in ["hello","test","typing","world","swipe","keyboard","phone","quick","lol"] {
            let route=try word.map { letter in try XCTUnwrap(keys.first{$0.id=="char_"+String(letter)}) }
            var points=[CGPoint]()
            for (a,b) in zip(route,route.dropFirst()) {
                for i in 0..<4 {
                    let t=CGFloat(i)/4
                    points.append(CGPoint(x:a.cx+(b.cx-a.cx)*t,y:a.cy+(b.cy-a.cy)*t))
                }
            }
            let end=try XCTUnwrap(route.last)
            points.append(CGPoint(x:end.cx,y:end.cy))
            XCTAssertTrue(canvas.isSwipe(points,durationMs:103,multi:false,key:route[0],burst:true),word)
            XCTAssertFalse(canvas.isSwipe(points,durationMs:103,multi:true,key:route[0],burst:true),word)
        }
        for key in keys where key.id.hasPrefix("char_") {
            for sign:CGFloat in [-1,1] {
                let drift=(0...9).map { i in CGPoint(x:key.cx+sign*CGFloat(i)*0.019,y:key.cy) }
                for ms in [65.0,110,150,180,230] {
                    XCTAssertFalse(canvas.isSwipe(drift,durationMs:ms,multi:false,key:key,burst:true))
                }
            }
        }
    }
}


extension Integration {
    @MainActor func testApostropheAutomaticUndoChoicesAndLearning() throws {
        let name=UUID().uuidString
        let defaults=try XCTUnwrap(UserDefaults(suiteName:name))
        defer {defaults.removePersistentDomain(forName:name)}
        let doc=Document()
        let board=KeyboardViewController()
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        board.useTestDefaults(defaults)
        board.testProxy=doc
        board.loadViewIfNeeded()
        func tap(_ id:String) throws {
            board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id==id}))
            board.textDidChange(nil)
        }
        func type(_ word:String) throws {
            for c in word {try tap("char_"+String(c))}
            try tap("space")
        }
        doc.limit=24
        doc.text=String(repeating:"a long message ",count:12)+"it "
        let intro=doc.text
        try type("shoudnt")
        XCTAssertEqual(doc.text,intro+"shouldn't ")
        try tap("backspace")
        XCTAssertEqual(doc.text,intro+"shoudnt ")
        XCTAssertEqual(board.testSuggestions.map{$0.word},["shoudnt","shouldn't","should not"])
        XCTAssertEqual(LocalProfile(defaults).value.rejected["shoudnt"],"shouldn't")
        try type("shoudnt")
        XCTAssertEqual(doc.text,intro+"shoudnt shoudnt ")
        for (literal,result) in [("isnt","isn't"),("shouldnt","shouldn't"),("woudnt","wouldn't"),("coudnt","couldn't"),("shouldve","should've"),("doesnt","doesn't"),("arent","aren't"),("theyre","they're"),("youll","you'll")] {
            let prefix=doc.text
            try type(literal)
            XCTAssertEqual(doc.text,prefix+result+" ")
        }
        try type("wasnt")
        try tap("backspace")
        let choice=try XCTUnwrap(board.testStrip.first{$0.currentTitle=="was not"})
        choice.sendActions(for:.touchUpInside)
        XCTAssertTrue(doc.text.hasSuffix("you'll was not "))
        try type("havent")
        try tap("backspace")
        doc.text="do not touch this "
        board.testStrip.first{$0.currentTitle=="haven't"}?.sendActions(for:.touchUpInside)
        XCTAssertEqual(doc.text,"do not touch this ")
    }
}

extension GlideTests {
    @MainActor func testChatSwipeCaseContractionsAndUndo() async throws {
        let suite=UUID().uuidString
        let defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer {defaults.removePersistentDomain(forName:suite)}
        let local=LocalProfile(defaults)
        local.value.options.capitalize=true
        let board=KeyboardViewController()
        let doc=Document()
        board.testProxy=doc
        board.useTestDefaults(defaults)
        board.loadViewIfNeeded()
        board.waitForTestEngine()
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        for (letters,expected) in [("dayum","Dayum"),("idk","idk"),("wasnt","wasn't")] {
            doc.text=letters=="dayum" ? "" : "see "
            board.textDidChange(nil)
            let prefix=doc.text
            let route=try letters.map { c in try XCTUnwrap(keys.first{$0.id=="char_"+String(c)}) }
            var path=[CGPoint]()
            for (a,b) in zip(route,route.dropFirst()) {
                path.append(CGPoint(x:a.cx,y:a.cy))
                path.append(CGPoint(x:(a.cx+b.cx)/2,y:(a.cy+b.cy)/2))
            }
            let last=try XCTUnwrap(route.last)
            path.append(CGPoint(x:last.cx,y:last.cy))
            XCTAssertTrue(board.testCanvas.isSwipe(path,durationMs:105,multi:false,key:route[0],burst:true))
            board.canvasDidCommitSwipe(points:path,durationMs:105)
            for _ in 0..<200 {
                if doc.text != prefix {break}
                try await Task.sleep(nanoseconds:5_000_000)
            }
            XCTAssertEqual(doc.text,prefix+expected)
            XCTAssertEqual(board.testSuggestions.first?.word,expected)
            board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id=="backspace"}))
            XCTAssertEqual(doc.text,prefix)
        }
    }
}

extension Integration {
    @MainActor func testLagAcrossMultipleLetters() async throws {
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        for scenario in 0...4 {
            let doc=Document(), board=KeyboardViewController()
            let suite=UUID().uuidString
            let defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
            defer { defaults.removePersistentDomain(forName:suite) }
            board.useTestDefaults(defaults)
            board.testProxy=doc
            board.loadViewIfNeeded()
            board.waitForTestEngine()
            doc.unavailable=scenario != 0
            doc.reportsLater=scenario == 0
            for c in "perfwct" {
                board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id=="char_"+String(c)}))
                board.textDidChange(nil)
            }
            for _ in 0..<100 {
                if board.testSuggestions.contains(where:{$0.word=="perfect"}) {break}
                try await Task.sleep(nanoseconds:5_000_000)
            }
            XCTAssertTrue(board.testStrip.contains{$0.currentTitle=="perfect"},"mode \(scenario)")
            doc.reportsLater=false
            doc.acknowledge()
            doc.unavailable=scenario == 2
            if scenario==3 { doc.documentIdentifier=UUID() }
            if scenario==4 { doc.right="elsewhere" }
            board.textDidChange(nil)
            board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id=="space"}))
            XCTAssertEqual(doc.text,scenario<2 ? "perfect " : "perfwct ")
        }
    }

    @MainActor func testFeedbackLifecycle() throws {
        let canvas=KeyboardCanvasView(spec:LayoutSpec.loadBundled())
        let window=UIWindow(frame:CGRect(x:0,y:0,width:428,height:300))
        window.addSubview(canvas)
        canvas.hapticStrength=0.6
        let first=try XCTUnwrap(canvas.testImpact)
        canvas.pulse()
        XCTAssertTrue(first === canvas.testImpact)
        canvas.suspendFeedback()
        XCTAssertNil(canvas.testImpact)
        XCTAssertFalse(canvas.usesSystemGlass)
        canvas.resumeFeedback()
        let next=try XCTUnwrap(canvas.testImpact)
        XCTAssertFalse(first === next)
        canvas.hapticStrength=0
        canvas.resumeFeedback()
        XCTAssertNil(canvas.testImpact)
    }
}

extension Integration {
    func testExplicitGeminiSelectionGate() {
        for tone in ["Enhance","Professional","Geeky"] {
            var gate=SelectionSendGate()
            XCTAssertTrue(gate.take(tone,sample:"edit this",consent:true,access:true,ready:true,current:true))
            XCTAssertFalse(gate.take(tone,sample:"edit this",consent:true,access:true,ready:true,current:true))
        }
        for (tone,text,consent,access,ready,current) in [
            ("Enhance","help",false,true,true,true),
            ("Enhance","help",true,false,true,true),
            ("Enhance","help",true,true,false,true),
            ("Enhance","help",true,true,true,false),
            ("Geeky","otp 123456",true,true,true,true),
            ("Professional","password",true,true,true,true),
            ("Swipe repair","help",true,true,true,true),
            ("Translate","help",true,true,true,true)
        ] {
            var gate=SelectionSendGate()
            XCTAssertFalse(gate.take(tone,sample:text,consent:consent,access:access,ready:ready,current:current))
        }
    }
    @MainActor func testSpaceForThumbSlipsAndImmediateUndo() throws {
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        let name=UUID().uuidString
        let defaults=try XCTUnwrap(UserDefaults(suiteName:name))
        defer {defaults.removePersistentDomain(forName:name)}
        let doc=Document(), board=KeyboardViewController()
        board.useTestDefaults(defaults)
        board.testProxy=doc
        board.loadViewIfNeeded()
        func tap(_ id:String) throws {
            board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id==id}))
            board.textDidChange(nil)
        }
        for (prev,typed,target) in [("gemini","aftrr","after"),("or","latrr","later"),("do","nevrr","never"),("much","bettrr","better")] {
            doc.text=prev+" "
            board.textDidChange(nil)
            for c in typed {try tap("char_"+String(c))}
            try tap("space")
            XCTAssertEqual(doc.text,prev+" "+target+" ")
            try tap("backspace")
            XCTAssertEqual(doc.text,prev+" "+typed+" ")
        }
    }
}

extension Integration {
    @MainActor func testWritingKeyboardAndPrivacy() throws {
        let doc=Document(),board=KeyboardViewController(),model=WritingDraft()
        let name=UUID().uuidString
        let defaults=try XCTUnwrap(UserDefaults(suiteName:name))
        defer {defaults.removePersistentDomain(forName:name)}
        doc.text="Local message"
        board.useTestDefaults(defaults)
        board.testProxy=doc
        board.loadViewIfNeeded()
        board.useWritingDraftForTest(model)
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        for key in ["char_a","char_s","char_k","space","char_x","backspace"] {
            board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id==key}))
        }
        XCTAssertEqual(model.input,"ask ")
        XCTAssertEqual(doc.text,"Local message")
        model.attach("Please confirm the start date.")
        let payload=try XCTUnwrap(model.payload())
        XCTAssertFalse(payload.contains(doc.text))
        let parts=try JSONSerialization.jsonObject(with:Data(payload.utf8)) as? [String:String]
        XCTAssertEqual(parts,["instruction":"ask","reference":"Please confirm the start date."])
        model.attach("OTP 123456")
        XCTAssertTrue(model.reference.isEmpty)
        model.edit("password is private")
        XCTAssertNil(model.payload())
        let snap=try XCTUnwrap(WritingOrigin(doc,revision:1))
        XCTAssertNotEqual(snap,WritingOrigin(doc,revision:2))
        doc.documentIdentifier=UUID()
        XCTAssertNotEqual(snap,WritingOrigin(doc,revision:1))
        doc.selectedText="Local"
        XCTAssertNil(WritingOrigin(doc,revision:1))
    }

    @MainActor func testWritingInsertsOnceAndRejectsStaleReplies() async throws {
        for mode in ["insert","stale","cancel","edit","denied"] {
            let cfg=URLSessionConfiguration.ephemeral
            cfg.protocolClasses=[RewriteStub.self]
            let model=WritingDraft(service:GeminiFixService(session:URLSession(configuration:cfg)))
            model.edit("Reply professionally asking about the joining date")
            model.attach("We would like to offer you the role.")
            var checks=0
            model.valid={checks+=1;return mode != "stale" || checks<3}
            var inserted=[String]()
            model.insert={inserted.append($0)}
            model.write(consent:mode != "denied",overrideKey:UUID().uuidString)
            if mode=="insert" {model.write(consent:true,overrideKey:UUID().uuidString)}
            if mode=="cancel" {model.cancel()}
            if mode=="edit" {model.edit("New instructions")}
            for _ in 0..<150 {
                if !model.busy {break}
                try await Task.sleep(nanoseconds:10_000_000)
            }
            XCTAssertFalse(model.busy)
            XCTAssertEqual(inserted,mode=="insert" ? ["Hello, world! 🤓"] : [],mode)
            if mode=="stale" {XCTAssertTrue(model.error.contains("Nothing inserted"))}
        }
    }
}

extension Integration {
    @MainActor func testLoadedProfileStabilityAndPunctuation() throws {
        let doc=Document(),board=KeyboardViewController(),spec=LayoutSpec.loadBundled()
        let suite=UUID().uuidString
        let store=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer {store.removePersistentDomain(forName:suite)}
        let local=LocalProfile(store)
        local.value.words["tge"]=9
        local.value.words["aftrr"]=5
        local.value.pins.insert("aftrr")
        board.useTestDefaults(store)
        board.testProxy=doc
        board.loadViewIfNeeded()
        board.waitForTestEngine()
        func tap(_ id:String) throws {
            let key=try XCTUnwrap(spec.keys(for:board.testCanvas.page).first{$0.id==id})
            board.canvasDidTapKey(key)
            board.textDidChange(nil)
        }
        func type(_ input:String) throws {
            for c in input {try tap("char_"+String(c))}
        }
        doc.text="checked "
        try type("tge")
        XCTAssertEqual(board.testStrip[1].currentTitle,"the")
        XCTAssertEqual(board.testStrip[1].buttonType,.custom)
        try tap("space")
        XCTAssertEqual(doc.text,"checked the ")
        try tap("backspace")
        XCTAssertEqual(doc.text,"checked tge ")
        try type("tge");try tap("space")
        XCTAssertEqual(doc.text,"checked tge tge ")
        try type("aftrr");try tap("space")
        XCTAssertTrue(doc.text.hasSuffix("aftrr "))
        try type("rihht");try tap("mode_symbols");try tap("sym_quest")
        XCTAssertTrue(doc.text.hasSuffix("right?"))
        try tap("backspace")
        XCTAssertTrue(doc.text.hasSuffix("rihht?"))
        try tap("mode_letters")
        doc.text="my "
        board.textDidChange(nil)
        let clean="current spelling is correct even when typing quickly on android"
        for word in clean.split(separator:" ") {
            try type(String(word));try tap("space")
        }
        XCTAssertEqual(doc.text,"my "+clean+" ")
    }
    func testPlaceSuggestionsAndCompoundTails() {
        XCTAssertEqual(MixedWords.nearbyPlace("Amweepey"),"Ameerpet")
        XCTAssertEqual(MixedWords.nearbyPlace("sanatgnagaf"),"Sanathnagar")
        XCTAssertNil(MixedWords.nearbyPlace("Hyderabad"))
        XCTAssertEqual(MixedWords.extraLetterPlace("sanathanagar"),"Sanathnagar")
        XCTAssertNil(MixedWords.extraLetterPlace("sanathnagar"))
        let compound=CursorStamp(id:UUID(),before:"a mid-sentwnce",after:"")
        XCTAssertTrue(compound.compoundTail("sentwnce"))
        XCTAssertFalse(compound.permits("sentwnce"))
        XCTAssertFalse(CursorStamp(id:UUID(),before:"foo.bar-exam",after:"").compoundTail("exam"))
    }
}

final class SynapseLearningTests:XCTestCase {
    func testOppositeOffsetsDoNotCancel() throws {
        var map=LocalCounts()
        let sides:Set<String> = ["char_w","char_e"]
        for _ in 0..<40 {
            map.accept([TapPoint(id:"char_w",x:0.23,y:0.08),TapPoint(id:"char_o",x:-0.22,y:0.14)])
        }
        let saved=try XCTUnwrap(LocalCounts.read(map.export))
        XCTAssertGreaterThan(saved.correction(for:"char_e",left:true,leftKeys:sides).x,0.20)
        XCTAssertLessThan(saved.correction(for:"char_o",left:false,leftKeys:sides).x,-0.20)
        XCTAssertEqual(LocalCounts().correction(for:"char_w",left:true,leftKeys:sides),.zero)
    }
    func testRomanHindiContext() {
        XCTAssertTrue(MixedWords.preserves("karunga",after:"main"))
        XCTAssertTrue(MixedWords.preserves("yaaar",after:"haan"))
        XCTAssertTrue(MixedWords.preserves("dekhunga",after:"kal"))
        XCTAssertTrue(MixedWords.preserves("milta",after:"kal"))
        XCTAssertTrue(MixedWords.preserves("dekhlo",after:"bhai"))
        XCTAssertFalse(MixedWords.preserves("milta",after:"the"))
        XCTAssertFalse(MixedWords.preserves("dekhlo",after:"please"))
        XCTAssertTrue(MixedWords.preserves("arree",after:"arey"))
        XCTAssertFalse(MixedWords.preserves("arree",after:"the"))
        XCTAssertFalse(MixedWords.preserves("arree",after:"are"))
        XCTAssertFalse(MixedWords.preserves("perfwct",after:"the"))
        XCTAssertFalse(MixedWords.preserves("perfwct",after:"bhai"))
    }
    @MainActor func testFastTraceAndSingleJump() throws {
        let spec=LayoutSpec.loadBundled()
        let board=KeyboardCanvasView(spec:spec)
        board.swipeEnabled=true
        let keys=spec.keys(for:.letters)
        let route=try ["q","e","t","u"].map { id in try XCTUnwrap(keys.first{$0.id=="char_"+id}) }
        let path=route.map{CGPoint(x:$0.cx,y:$0.cy)}
        XCTAssertTrue(board.isSwipe(path,durationMs:88,multi:false,key:route[0],burst:true))
        var slip=path
        slip[1].x=path[0].x+0.01
        slip[2].x=path[0].x+0.02
        XCTAssertFalse(board.isSwipe(slip,durationMs:88,multi:false,key:route[0],burst:true))
    }
}

extension Integration {
    @MainActor func testDecodeAndImmediateInputOrdering() async throws {
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        let defaults=try XCTUnwrap(UserDefaults(suiteName:UUID().uuidString))
        let board=KeyboardViewController(), doc=Document()
        doc.text="see "
        board.testProxy=doc
        board.useTestDefaults(defaults)
        board.loadViewIfNeeded()
        board.waitForTestEngine()
        let x=try XCTUnwrap(keys.first{$0.id=="char_x"})
        let space=try XCTUnwrap(keys.first{$0.id=="space"})
        let delete=try XCTUnwrap(keys.first{$0.id=="backspace"})
        let points=try "hello".map { letter -> CGPoint in
            let k=try XCTUnwrap(keys.first{$0.id=="char_"+String(letter)})
            return CGPoint(x:k.cx,y:k.cy)
        }
        // Deliver without yielding the main actor so the decoder cannot
        // possibly finish its insertion before the second event.
        board.canvasDidCommitSwipe(points:points,durationMs:125)
        board.canvasDidCommitSwipe(points:points,durationMs:125)
        board.canvasDidTapKey(space)
        board.canvasDidTapKey(x)
        for _ in 0..<200 {
            if doc.text.hasSuffix("x") { break }
            try await Task.sleep(nanoseconds:5_000_000)
        }
        XCTAssertEqual(doc.text,"see hello hello x")
        board.canvasDidCommitSwipe(points:points,durationMs:125)
        board.canvasDidTapKey(delete)
        board.canvasDidTapKey(space)
        for _ in 0..<200 {
            if doc.text.hasSuffix(" ") {break}
            try await Task.sleep(nanoseconds:5_000_000)
        }
        XCTAssertEqual(doc.text,"see hello hello x ")
        board.canvasDidCommitSwipe(points:[],durationMs:100)
        board.canvasDidTapKey(x)
        for _ in 0..<200 {
            if doc.text.hasSuffix("x") {break}
            try await Task.sleep(nanoseconds:5_000_000)
        }
        XCTAssertEqual(doc.text,"see hello hello x x")
        board.canvasDidCommitSwipe(points:points,durationMs:125)
        board.canvasDidTapKey(x)
        doc.documentIdentifier=UUID()
        doc.text="different field"
        board.textDidChange(nil)
        board.waitForTestEngine()
        try await Task.sleep(nanoseconds:80_000_000)
        XCTAssertEqual(doc.text,"different field")
    }
}

extension Integration {
    @MainActor func testManualJoinAndUndo() async throws {
        let suite=UUID().uuidString
        let defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer {defaults.removePersistentDomain(forName:suite)}
        let board=KeyboardViewController(), doc=Document()
        doc.text="a perf "
        board.testProxy=doc
        board.useTestDefaults(defaults)
        board.loadViewIfNeeded()
        board.waitForTestEngine()
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        for letter in "wct" {
            board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id=="char_"+String(letter)}))
        }
        for _ in 0..<200 {
            if board.testSuggestions.contains(where:{$0.replacesSuffix != nil}) {break}
            try await Task.sleep(nanoseconds:5_000_000)
        }
        XCTAssertEqual(doc.text,"a perf wct")
        let fix=try XCTUnwrap(board.testStrip.first{$0.currentTitle=="perfect"})
        fix.sendActions(for:.touchUpInside)
        XCTAssertEqual(doc.text,"a perfect ")
        board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id=="backspace"}))
        XCTAssertEqual(doc.text,"a perf wct ")
    }
}

extension Integration {
    @MainActor func testDismissResizeAndStaleController() throws {
        let suite=UUID().uuidString
        let defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer {defaults.removePersistentDomain(forName:suite)}
        let stale=LocalProfile(defaults)
        let board=KeyboardViewController()
        board.useTestDefaults(defaults)
        board.testProxy=Document()
        board.loadViewIfNeeded()
        board.view.frame=CGRect(x:0,y:0,width:428,height:248)
        board.selectForTest(.height)
        board.resize(to:320)
        board.viewWillDisappear(false)
        stale.value.options.radius=13
        board.viewWillAppear(false)
        let saved=LocalProfile(defaults).value
        XCTAssertEqual(saved.preset.baseHeightPt+saved.fine,320)
        XCTAssertTrue(board.view.constraints.contains{$0.firstAttribute == .height && $0.constant == 320 && $0.isActive})
    }

    @MainActor func testWrappedDiagonalAndPreferredColumn() {
        let board=KeyboardViewController(), doc=Document()
        board.testProxy=doc
        board.loadViewIfNeeded()
        board.view.frame=CGRect(x:0,y:0,width:428,height:248)
        let full=String(repeating:"alpha beta gamma ",count:15)+"abc"
        doc.text=full
        board.canvasCursorBegan()
        board.canvasCursorMoved(columns:0,lines:-1)
        XCTAssertLessThan(doc.text.count,full.count)
        board.canvasCursorMoved(columns:0,lines:1)
        XCTAssertEqual(doc.text,full)
        doc.text="abcdef\nx\nabc"
        doc.right="def"
        board.canvasCursorBegan()
        board.canvasCursorMoved(columns:1,lines:-1)
        XCTAssertEqual(doc.text,"abcdef\nx")
        board.canvasCursorMoved(columns:0,lines:-1)
        XCTAssertEqual(doc.text,"abcd")
        board.canvasCursorMoved(columns:-2,lines:2)
        XCTAssertEqual(doc.text,"abcdef\nx\nab")
    }
}

extension Integration {
    @MainActor func testResumeAndContinueSuggestions() async throws {
        let name=UUID().uuidString
        let store=try XCTUnwrap(UserDefaults(suiteName:name))
        defer {store.removePersistentDomain(forName:name)}
        let doc=Document(),board=KeyboardViewController()
        board.useTestDefaults(store)
        board.testProxy=doc
        doc.text="thank "
        board.loadViewIfNeeded()
        board.viewWillAppear(false)
        for _ in 0..<100 {
            if board.testSuggestions.contains(where:{$0.word=="you"}) {break}
            try await Task.sleep(nanoseconds:10_000_000)
        }
        let pick=try XCTUnwrap(board.testStrip.first{$0.currentTitle=="you"})
        pick.sendActions(for:.touchUpInside)
        XCTAssertEqual(doc.text,"thank you ")
        XCTAssertEqual(board.testSuggestions.count,3)
        board.viewWillDisappear(false)
        doc.text="xyzqvzz "
        board.viewWillAppear(false)
        board.waitForTestEngine()
        try await Task.sleep(nanoseconds:30_000_000)
        XCTAssertEqual(board.testSuggestions.count,3)
        board.viewWillDisappear(false)
        doc.text="a recieve"
        board.viewWillAppear(false)
        XCTAssertFalse(board.testSuggestions.isEmpty)
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id=="space"}))
        XCTAssertEqual(doc.text,"a recieve ")
        XCTAssertFalse(board.testSuggestions.isEmpty)
        board.viewWillDisappear(false)
        doc.selectedText="recieve"
        board.viewWillAppear(false)
        XCTAssertTrue(board.testSuggestions.isEmpty)
    }
}

extension Integration {
    @MainActor func testDeleteKeepsLiveCandidates() throws {
        let name=UUID().uuidString
        let store=try XCTUnwrap(UserDefaults(suiteName:name))
        defer {store.removePersistentDomain(forName:name)}
        let doc=Document(),board=KeyboardViewController()
        board.useTestDefaults(store)
        board.testProxy=doc
        board.loadViewIfNeeded()
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        func tap(_ id:String) throws {
            board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id==id}))
        }
        for ch in "definetel" {try tap("char_"+String(ch))}
        let center=try XCTUnwrap(board.testStrip.dropFirst().first)
        for _ in 0..<5 {
            try tap("backspace")
            XCTAssertEqual(board.testStrip.count,3)
            XCTAssertTrue(board.testStrip.dropFirst().first === center)
            XCTAssertTrue(board.testSuggestions.contains{$0.word==doc.text})
        }
        XCTAssertEqual(doc.text,"defi")
    }

    @MainActor func testSingleResourceBundleAndTimedSwipe() throws {
        let root=try XCTUnwrap(Bundle.main.builtInPlugInsURL)
        let plugin=root.appendingPathComponent("GlassBoardKeyboard.appex")
        XCTAssertFalse(FileManager.default.fileExists(atPath:Bundle.main.bundleURL.appendingPathComponent("swipe-model.bin").path))
        XCTAssertTrue(FileManager.default.fileExists(atPath:plugin.appendingPathComponent("swipe-model.bin").path))
        let engine=OfflineEngineWrapper()
        XCTAssertEqual(engine.suggestSync(token:"",prevWord:"thank").first?.word,"you")
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        let route=try "screen".map { ch in try XCTUnwrap(keys.first{$0.id=="char_"+String(ch)}) }
        var points=[CGPoint](), times=[Double]()
        for (a,b) in zip(route,route.dropFirst()) {
            for i in 0..<12 {
                let t=CGFloat(i)/12
                points.append(CGPoint(x:a.cx+(b.cx-a.cx)*t,y:a.cy+(b.cy-a.cy)*t))
                times.append(Double(times.count)*5.0)
            }
        }
        let first=engine.decodeSwipeSync(points:points,durationMs:300,times:times,aspect:0.62)
        XCTAssertFalse(first.isEmpty)
        engine.trimMemory()
        let second=engine.decodeSwipeSync(points:points,durationMs:300,times:times,aspect:0.62)
        XCTAssertEqual(first.map{$0.word},second.map{$0.word})
    }
}

private final class TransientIdentity: NSObject {
    @objc var documentIdentifier: NSUUID?
}
private final class MalformedIdentity: NSObject {
    @objc var documentIdentifier: NSString { "invalid" }
}
final class IdentityTests: XCTestCase {
    @MainActor func testInvalidProxyDoesNotBridge() {
        XCTAssertNil(KeyboardViewController.safeID(NSObject()))
        XCTAssertNil(KeyboardViewController.safeID(MalformedIdentity()))
    }
    @MainActor func testRepeatedIdentityLossPreservesEveryByte() throws {
        let proxy=TransientIdentity()
        let id=try XCTUnwrap(UUID(uuidString:"01234567-89AB-CDEF-FEDC-BA9876543210"))
        for _ in 0..<100 {
            proxy.documentIdentifier=id as NSUUID
            XCTAssertEqual(KeyboardViewController.safeID(proxy),id)
            proxy.documentIdentifier=nil
            XCTAssertNil(KeyboardViewController.safeID(proxy))
        }
    }
    @MainActor func testTransientAndEmptyProxy() {
        let proxy=TransientIdentity()
        XCTAssertNil(KeyboardViewController.safeID(proxy))
        let doc=Document()
        XCTAssertEqual(KeyboardViewController.safeID(doc),doc.documentIdentifier)
        XCTAssertNil(KeyboardViewController.safeID(nil))
        proxy.documentIdentifier=NSUUID()
        XCTAssertNotNil(KeyboardViewController.safeID(proxy))
        proxy.documentIdentifier=nil
        XCTAssertNil(KeyboardViewController.safeID(proxy))
    }
}

final class SwipeMemoryTests: XCTestCase {
    func testExplicitChoicesOnlyAndReset() throws {
        var profile=Profile()
        profile.choseSwipe("make","major")
        XCTAssertNil(profile.overrideForSwipe("make"))
        profile.choseSwipe("Make","major")
        let encoded=try JSONEncoder().encode(profile)
        profile=try JSONDecoder().decode(Profile.self,from:encoded)
        XCTAssertEqual(profile.overrideForSwipe("make"),"major")
        profile.rejected["make"]="major"
        XCTAssertNil(profile.overrideForSwipe("make"))
        profile.rejected.removeAll()
        profile.learn=false
        XCTAssertNil(profile.overrideForSwipe("make"))
        profile.clear()
        XCTAssertNil(profile.swipeChoices)
    }
    func testAtomicLearningReload() throws {
        let name=UUID().uuidString
        let defaults=try XCTUnwrap(UserDefaults(suiteName:name))
        let url=FileManager.default.temporaryDirectory.appendingPathComponent(name)
        defer {
            defaults.removePersistentDomain(forName:name)
            try? FileManager.default.removeItem(at:url.appendingPathExtension("learning"))
        }
        let first=LocalProfile(defaults,snapshot:url)
        first.value.observe("kirrak",after:"haan",explicit:true)
        first.value.rejected["make"]="major"
        defaults.removePersistentDomain(forName:name)
        let restored=LocalProfile(defaults,snapshot:url)
        XCTAssertEqual(restored.value.words["kirrak"],3)
        XCTAssertEqual(restored.value.rejected["make"],"major")
    }
}

final class HandoffTests:XCTestCase {
    @MainActor func testNoFieldReadsDuringPresentationAndRapidDismissal() async throws {
        let board=KeyboardViewController(),doc=Document()
        let suite=UUID().uuidString
        let defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer {defaults.removePersistentDomain(forName:suite)}
        board.useTestDefaults(defaults)
        board.testRequiresAppearance=true
        board.testProxy=doc
        board.loadViewIfNeeded()
        board.view.frame=CGRect(x:0,y:0,width:428,height:926)
        board.view.layoutIfNeeded()
        XCTAssertLessThanOrEqual(board.testCanvas.bounds.height,344.01)
        for n in 0..<60 {
            doc.documentIdentifier=UUID()
            doc.text="thank "
            board.viewWillAppear(false)
            board.selectionDidChange(nil)
            board.textDidChange(nil)
            XCTAssertNil(board.testIdentity)
            board.viewDidAppear(false)
            if n%10==0 {board.didReceiveMemoryWarning()}
            board.viewWillDisappear(false)
            board.viewDidDisappear(false)
            XCTAssertNil(board.testIdentity)
            board.textDidChange(nil)
        }
        try await Task.sleep(nanoseconds:50_000_000)
        XCTAssertEqual(doc.contextReads,0)
        XCTAssertTrue(board.testSuggestions.isEmpty)
        board.viewWillAppear(false)
        board.viewDidAppear(false)
        try await Task.sleep(nanoseconds:60_000_000)
        XCTAssertEqual(board.testIdentity,doc.documentIdentifier)
        XCTAssertGreaterThan(doc.contextReads,0)
        XCTAssertFalse(board.testSuggestions.isEmpty)
        board.viewWillDisappear(false)
    }

    @MainActor func testSwitchDuringCorrectionLeavesNewDocumentAlone() throws {
        let board=KeyboardViewController(),first=Document(),next=Document()
        let suite=UUID().uuidString
        let defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer {defaults.removePersistentDomain(forName:suite)}
        board.useTestDefaults(defaults)
        board.testProxy=first
        board.loadViewIfNeeded()
        next.text="private"
        first.onDelete={ [weak board] in
            board?.testProxy=next
            board?.selectionDidChange(nil)
            board?.textDidChange(nil)
        }
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        for id in ["char_t","char_e","char_h","space"] {
            board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id==id}))
        }
        XCTAssertEqual(first.text,"te")
        XCTAssertEqual(next.text,"private")
    }

    @MainActor func testSameUUIDCursorMoveDuringCorrectionStopsRemainingDeletes() throws {
        let board=KeyboardViewController(),doc=Document()
        let suite=UUID().uuidString
        let defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer{defaults.removePersistentDomain(forName:suite)}
        let profile=LocalProfile(defaults)
        profile.value.correct=true
        profile.value.options.capitalize=false
        board.useTestDefaults(defaults)
        board.testProxy=doc
        board.loadViewIfNeeded()
        doc.text="please "
        doc.onDelete={ [weak doc] in
            doc?.text="unrelated"
            doc?.right=" moved cursor"
        }
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        for id in ["char_t","char_e","char_h","space"] {
            board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id==id}))
        }
        XCTAssertEqual(doc.text,"unrelated")
        XCTAssertEqual(doc.right," moved cursor")
        XCTAssertNil(LocalProfile(defaults).value.words["the"])
    }

    @MainActor func testCorrectionAcceptsKnownDelayedAndRollingContextEchoes() throws {
        let board=KeyboardViewController(),doc=Document()
        let suite=UUID().uuidString
        let defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer{defaults.removePersistentDomain(forName:suite)}
        let profile=LocalProfile(defaults)
        profile.value.correct=true
        profile.value.options.capitalize=false
        board.useTestDefaults(defaults)
        board.testProxy=doc
        board.loadViewIfNeeded()
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        for delayed in [true,false] {
            doc.documentIdentifier=UUID()
            doc.text="a deliberately long visible context "
            let prefix=doc.text
            doc.right=""
            doc.limit=delayed ? nil:20
            doc.acknowledge()
            doc.onDelete=nil;doc.onInsert=nil
            board.textDidChange(nil)
            for id in ["char_t","char_e","char_h"] {
                board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id==id}))
            }
            if delayed {
                let echo=doc.text
                doc.onDelete={ [weak doc] in doc?.buffered=echo }
                doc.onInsert={ [weak doc] _ in doc?.acknowledge() }
            }
            board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id=="space"}))
            XCTAssertEqual(doc.text,prefix+"the ")
        }
    }

    @MainActor func testUndoneCorrectionDoesNotTrainWhenSameUUIDHostReplacesText() throws {
        let suite=UUID().uuidString
        let defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer{defaults.removePersistentDomain(forName:suite)}
        let profile=LocalProfile(defaults)
        profile.value.correct=true
        profile.value.learn=true
        profile.value.options.capitalize=false
        let board=KeyboardViewController(),doc=Document()
        board.useTestDefaults(defaults)
        board.testProxy=doc
        board.loadViewIfNeeded()
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        func tap(_ id:String)throws{board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id==id}))}
        doc.text="please "
        for id in ["char_t","char_e","char_h","space"] {try tap(id)}
        XCTAssertEqual(doc.text,"please the ")
        doc.onInsert={ [weak doc] value in if value.hasSuffix(" ") {doc?.text="other teh "} }
        try tap("backspace")
        XCTAssertEqual(doc.text,"other teh ")
        XCTAssertNil(LocalProfile(defaults).value.rejected["teh"])
    }

    @MainActor func testDelayedUndoMemoryAcknowledgedBeforeNextLiteralWithoutCallback() throws {
        let suite=UUID().uuidString
        let defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer{defaults.removePersistentDomain(forName:suite)}
        let profile=LocalProfile(defaults)
        profile.value.correct=true
        profile.value.learn=true
        profile.value.options.capitalize=false
        let board=KeyboardViewController(),doc=Document()
        board.useTestDefaults(defaults)
        board.testProxy=doc
        board.loadViewIfNeeded()
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        func tap(_ id:String)throws{board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id==id}))}
        doc.text="please "
        for id in ["char_t","char_e","char_h","space"] {try tap(id)}
        XCTAssertEqual(doc.text,"please the ")
        doc.reportsLater=true
        try tap("backspace")
        XCTAssertEqual(doc.text,"please teh ")
        XCTAssertNil(LocalProfile(defaults).value.rejected["teh"],"No learning until the host echo acknowledges")
        doc.acknowledge()
        doc.reportsLater=false
        // No textDidChange callback: the next literal sees the exact ack.
        try tap("char_t")
        XCTAssertEqual(LocalProfile(defaults).value.rejected["teh"],"the")
        for id in ["char_e","char_h","space"] {try tap(id)}
        XCTAssertEqual(doc.text,"please teh teh ")
    }

    @MainActor func testDelayedUndoMemoryCancelledWhenSameUUIDChangesOrNextEditIntervenes() throws {
        for intervene in [false,true] {
            let suite=UUID().uuidString
            let defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
            defer{defaults.removePersistentDomain(forName:suite)}
            let profile=LocalProfile(defaults)
            profile.value.correct=true
            profile.value.learn=true
            profile.value.options.capitalize=false
            let board=KeyboardViewController(),doc=Document()
            board.useTestDefaults(defaults);board.testProxy=doc;board.loadViewIfNeeded()
            let keys=LayoutSpec.loadBundled().keys(for:.letters)
            func tap(_ id:String)throws{board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id==id}))}
            doc.text="please "
            for id in ["char_t","char_e","char_h","space"] {try tap(id)}
            doc.reportsLater=true
            try tap("backspace")
            XCTAssertEqual(doc.text,"please teh ")
            XCTAssertNil(LocalProfile(defaults).value.rejected["teh"])
            if intervene {
                // The host still has the old echo when another real key arrives.
                try tap("char_a")
            } else {doc.text="unrelated teh "}
            doc.acknowledge();doc.reportsLater=false
            board.textDidChange(nil)
            XCTAssertNil(LocalProfile(defaults).value.rejected["teh"],"An interrupted acknowledgement must not train")
        }
    }

    @MainActor func testInterruptedSwipeAndRepeatDoNotFollowNewApp() async throws {
        let board=KeyboardViewController(),doc=Document()
        board.testProxy=doc
        board.loadViewIfNeeded()
        board.viewWillAppear(false)
        board.viewDidAppear(false)
        let letters=LayoutSpec.loadBundled().keys(for:.letters)
        let points=try "screen".map { c -> CGPoint in
            let k=try XCTUnwrap(letters.first{$0.id=="char_"+String(c)})
            return CGPoint(x:k.cx,y:k.cy)
        }
        board.canvasDidCommitSwipe(points:points,durationMs:500)
        board.viewWillDisappear(false)
        board.canvasDidRequestRepeatBackspace()
        let next=Document()
        next.text="unrelated"
        board.testProxy=next
        board.viewWillAppear(false)
        board.viewDidAppear(false)
        try await Task.sleep(nanoseconds:120_000_000)
        XCTAssertEqual(next.text,"unrelated")
        XCTAssertTrue(doc.text.isEmpty)
        board.viewWillDisappear(false)
    }

    @MainActor func testEncodedClipboardBoundariesAndPreview() throws {
        let suite=UUID().uuidString
        let defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer {defaults.removePersistentDomain(forName:suite)}
        let store=LocalClipboardStore(defaults:defaults)
        defer {store.loadSnippets().forEach {store.deleteItem(id:$0.id)}}
        XCTAssertNil(store.saveEncodedImage(Data("not a picture".utf8)))
        XCTAssertNil(store.saveEncodedImage(Data(count:4_000_001)))
        let format=UIGraphicsImageRendererFormat()
        format.scale=1
        let source=UIGraphicsImageRenderer(size:CGSize(width:320,height:700),format:format).pngData { ctx in
            UIColor.red.setFill()
            ctx.fill(CGRect(x:0,y:0,width:320,height:700))
        }
        let saved=try XCTUnwrap(store.saveEncodedImage(source))
        XCTAssertTrue(saved.imageFilename?.hasSuffix(".png")==true)
        let preview=try XCTUnwrap(store.thumbnail(saved))
        XCTAssertLessThanOrEqual(preview.size.height,200)
    }

    func testBadNativeRequestSizes() {
        let engine=OfflineEngineWrapper()
        XCTAssertTrue(engine.suggestSync(token:"ok",maxOut:-1).isEmpty)
        XCTAssertTrue(engine.decodeSwipeSync(points:[.zero,.zero,.zero],durationMs:100,maxOut:Int.max).isEmpty)
        XCTAssertTrue(engine.decodeSwipeSync(points:Array(repeating:.zero,count:2049),durationMs:100).isEmpty)
    }
}

extension Integration {
    func testMappedAndMissingIndexAutomaticCorrectionSafety() throws {
        let missing=OfflineEngineWrapper(lexiconPath:"/nonexistent/synapse-qa-lexicon.tsv")
        missing.setFlags(autocorrect:true,swipe:true,learning:true)
        for word in ["form","then"] {
            let candidates=missing.suggestSync(token:word,prevWord:"the")
            XCTAssertFalse(candidates.isEmpty)
            XCTAssertTrue(candidates.allSatisfy{!$0.autoApply},
                          "Incomplete lexicon cannot authorise automatic edits")
        }
        let full=OfflineEngineWrapper()
        for (context,word) in [("apk","abd"),("definitely","dint"),("the","form"),("and","then")] {
            let first=try XCTUnwrap(full.suggestSync(token:word,prevWord:context).first)
            XCTAssertEqual(first.word,word)
            XCTAssertFalse(first.autoApply)
        }
        let ambiguous=full.suggestSync(token:"bahi")
        XCTAssertEqual(ambiguous.first?.word,"bahi")
        XCTAssertTrue(ambiguous.allSatisfy{!$0.autoApply})
        XCTAssertTrue(ambiguous.contains{$0.word=="bhai"})
        XCTAssertTrue(ambiguous.contains{$0.word=="abhi"})
        for word in ["maket","pacel","sevice"] {
            let first=try XCTUnwrap(full.suggestSync(token:word).first)
            XCTAssertFalse(first.autoApply)
        }
        for (word,target) in [("tyoinh","typing"),("suoer","super")] {
            let first=try XCTUnwrap(full.suggestSync(token:word).first)
            XCTAssertEqual(first.word,target)
            XCTAssertTrue(first.autoApply)
        }
    }
}

extension Integration {
    @MainActor func testTypographicQuoteHoldsPreserveStraightPunctuation() throws {
        let spec=LayoutSpec.loadBundled(),symbols=spec.keys(for:.symbols)
        let apostrophe=try XCTUnwrap(symbols.first{$0.label=="'"})
        let quotation=try XCTUnwrap(symbols.first{$0.label=="\""})
        XCTAssertEqual(Options.quoteHolds["'"],["’","‘"])
        XCTAssertEqual(Options.quoteHolds["\""],["“","”"])
        for hold in [0.22,0.42,0.85] {
            let threshold=hold*1000
            XCTAssertNil(Options.quoteAlternate("'",heldMilliseconds:threshold-1,thresholdSeconds:hold))
            XCTAssertEqual(Options.quoteAlternate("'",heldMilliseconds:threshold,thresholdSeconds:hold),"’")
            XCTAssertEqual(Options.quoteAlternate("'",heldMilliseconds:threshold+280,thresholdSeconds:hold),"‘")
            XCTAssertEqual(Options.quoteAlternate("\"",heldMilliseconds:threshold+40,thresholdSeconds:hold),"“")
            XCTAssertEqual(Options.quoteAlternate("\"",heldMilliseconds:threshold+300,thresholdSeconds:hold),"”")
        }
        XCTAssertNil(Options.quoteAlternate("5",heldMilliseconds:1000,thresholdSeconds:0.42))
        XCTAssertNil(Options.quoteAlternate("'",heldMilliseconds:.nan,thresholdSeconds:0.42))
        XCTAssertEqual(Options.quickHolds["5"],"%")
        XCTAssertEqual(Options.quickHolds["%"],"_")
        let suite=UUID().uuidString
        let defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer{defaults.removePersistentDomain(forName:suite)}
        let board=KeyboardViewController(),doc=Document()
        board.useTestDefaults(defaults);board.testProxy=doc;board.loadViewIfNeeded()
        let canvas=board.testCanvas;canvas.page = .symbols
        canvas.frame=CGRect(x:0,y:0,width:428,height:248)
        canvas.layoutSubviews()
        let elements=try XCTUnwrap(canvas.accessibilityElements)
        let actions=elements.compactMap{$0 as? UIAccessibilityElement}.flatMap{$0.accessibilityCustomActions ?? []}.map{$0.name}
        for variant in ["’","‘","“","”","%","_"] {XCTAssertTrue(actions.contains("Type "+variant))}
        board.canvasDidTapKey(apostrophe);board.canvasDidTapKey(quotation)
        for variant in ["’","‘"] {board.canvasDidLongPressKey(apostrophe,accent:variant)}
        for variant in ["“","”"] {board.canvasDidLongPressKey(quotation,accent:variant)}
        XCTAssertEqual(doc.text,"'\"’‘“”")
    }
}

extension Integration {
    @MainActor func testAdditionalCommonSymbolHoldsAndSmileysEntry() throws {
        // The normal tap labels, prior timing sequence and existing percent/
        // underscore alternatives must not change.
        XCTAssertEqual(Options.quickHolds["/"],"\\")
        XCTAssertEqual(Options.quickHolds["+"],"±")
        XCTAssertEqual(Options.quickHolds["5"],"%")
        XCTAssertEqual(Options.quickHolds["%"],"_")
        XCTAssertEqual(Options.quickHolds["_"],"Δ")
        XCTAssertEqual(Options.periodHolds,["...",",","?","!","…"])
        for (index,symbol) in Options.periodHolds.enumerated() {
            XCTAssertEqual(Options.periodAlternate(heldMilliseconds:420.1+Double(index)*280,thresholdSeconds:0.42),symbol)
        }
        XCTAssertNil(Options.periodAlternate(heldMilliseconds:419,thresholdSeconds:0.42))
        XCTAssertNil(Options.periodAlternate(heldMilliseconds:.infinity,thresholdSeconds:0.42))
        XCTAssertEqual(Options.periodAlternate(heldMilliseconds:3000,thresholdSeconds:0.42),"…")
        let spec=LayoutSpec.loadBundled(),symbols=spec.keys(for:.symbols)
        let slash=try XCTUnwrap(symbols.first{$0.label=="/"})
        let plus=try XCTUnwrap(symbols.first{$0.label=="+"})
        let period=try XCTUnwrap(symbols.first{$0.label=="."})
        let suite=UUID().uuidString
        let defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer{defaults.removePersistentDomain(forName:suite)}
        let board=KeyboardViewController(),doc=Document()
        board.useTestDefaults(defaults);board.testProxy=doc;board.loadViewIfNeeded()
        let canvas=board.testCanvas;canvas.page = .symbols
        canvas.frame=CGRect(x:0,y:0,width:428,height:248);canvas.layoutSubviews()
        let actions=(canvas.accessibilityElements ?? []).compactMap{$0 as? UIAccessibilityElement}.flatMap{$0.accessibilityCustomActions ?? []}.map{$0.name}
        for label in ["\\","±","…","...",",","?","!","’","‘","“","”","%","_"]{XCTAssertTrue(actions.contains("Type "+label))}
        board.canvasDidTapKey(slash);board.canvasDidTapKey(plus);board.canvasDidTapKey(period)
        board.canvasDidLongPressKey(slash,accent:try XCTUnwrap(Options.quickHolds[slash.label]))
        board.canvasDidLongPressKey(plus,accent:try XCTUnwrap(Options.quickHolds[plus.label]))
        board.canvasDidLongPressKey(period,accent:try XCTUnwrap(Options.periodAlternate(heldMilliseconds:1541,thresholdSeconds:0.42)))
        XCTAssertEqual(doc.text,"/+.\\±…")
        // Appended only, preserving existing smileys order and every prior
        // category. Actual UI emoji selection is a separate device check.
        let smileys=try XCTUnwrap(EmojiCatalog.quickCategories.first{$0.name=="Smileys"})
        XCTAssertEqual(smileys.emojis.first,"😂")
        XCTAssertEqual(smileys.emojis.suffix(2).first,"🤩")
        XCTAssertEqual(smileys.emojis.last,"🙂")
        XCTAssertTrue(EmojiCatalog.quickCategories.flatMap{$0.emojis}.contains("✅"))
        XCTAssertTrue(EmojiCatalog.quickCategories.flatMap{$0.emojis}.contains("⚡"))
    }
}

extension Integration {
    @MainActor func testAttestedLiteralProtectionAndReviewedUserOverride() throws {
        let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer{defaults.removePersistentDomain(forName:suite)}
        let local=LocalProfile(defaults)
        local.value.correct=true
        local.value.learn=false
        local.value.options.capitalize=false
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        let doc=Document()
        let board=KeyboardViewController()
        board.useTestDefaults(defaults);board.testProxy=doc;board.loadViewIfNeeded();board.waitForTestEngine()
        let canvas=board.testCanvas
        func tap(_ id:String)throws {
            canvas.frame=CGRect(x:0,y:0,width:428,height:248)
            let k=try XCTUnwrap(keys.first{$0.id==id})
            let point=CGPoint(x:k.cx*canvas.bounds.width,y:k.cy*canvas.bounds.height)
            canvas.deliver(try XCTUnwrap(canvas.keyAt(point:point)),at:point);board.textDidChange(nil)
        }
        func type(_ word:String)throws {
            for c in word {try tap("char_"+String(c))}
            try tap("space")
        }
        for word in ["receivable","ambience","multiline","artefact","acidemia"]{
            doc.documentIdentifier=UUID();doc.text="the ";board.textDidChange(nil)
            try type(word)
            XCTAssertEqual(doc.text,"the "+word+" ")
        }
        // Recreate the keyboard as a real profile reload; the explicit
        // reviewed mapping overrides attestation, but undo still rejects it.
        let reviewed=LocalProfile(defaults)
        reviewed.value.rememberFix("receivable","receivables")
        board.useTestDefaults(defaults)
        doc.documentIdentifier=UUID();doc.text="all ";board.textDidChange(nil)
        try type("receivable")
        XCTAssertEqual(doc.text,"all receivables ")
        try tap("backspace")
        XCTAssertEqual(doc.text,"all receivable ")
        // With learning explicitly disabled, undo restores the raw text
        // but must not persist a new rejection into the user's profile.
        XCTAssertNil(LocalProfile(defaults).value.rejected["receivable"])
        // Test the persisted rejection separately with learning enabled,
        // as required by the existing privacy setting.
        let learning=LocalProfile(defaults)
        learning.value.learn=true
        board.useTestDefaults(defaults)
        doc.documentIdentifier=UUID();doc.text="all ";board.textDidChange(nil)
        try type("receivable")
        XCTAssertEqual(doc.text,"all receivables ")
        try tap("backspace")
        XCTAssertEqual(doc.text,"all receivable ")
        XCTAssertEqual(LocalProfile(defaults).value.rejected["receivable"],"receivables")
        try type("receivable")
        XCTAssertEqual(doc.text,"all receivable receivable ")
        // A fresh controller/profile reload must preserve the rejection.
        let restored=LocalProfile(defaults)
        XCTAssertEqual(restored.value.rejected["receivable"],"receivables")
    }
}

extension Integration {
    @MainActor func testShortCuratedLiteralAndExplicitReviewOverride() throws {
        let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer{defaults.removePersistentDomain(forName:suite)}
        let data=LocalProfile(defaults)
        data.value.correct=true;data.value.learn=true;data.value.options.capitalize=false
        let doc=Document(),board=KeyboardViewController()
        board.useTestDefaults(defaults);board.testProxy=doc;board.loadViewIfNeeded()
        let canvas=board.testCanvas,keys=LayoutSpec.loadBundled().keys(for:.letters)
        func tap(_ label:String)throws {
            canvas.frame=CGRect(x:0,y:0,width:428,height:248)
            let key=try XCTUnwrap(keys.first{$0.id==label})
            let point=CGPoint(x:key.cx*canvas.bounds.width,y:key.cy*canvas.bounds.height)
            canvas.deliver(try XCTUnwrap(canvas.keyAt(point:point)),at:point);board.textDidChange(nil)
        }
        func type(_ word:String)throws{
            for ch in word{try tap("char_"+String(ch))}
            try tap("space")
        }
        // First literal arrives before the explicit engine wait.
        doc.text="the ";board.textDidChange(nil);try type("fopen")
        XCTAssertEqual(doc.text,"the fopen ")
        board.waitForTestEngine()
        for word in ["const","mimo","oomf","ikr","bitrate","fibres","hemorrhages","pasteuriser","virtualisation","containerisation","institutionalisation"] {
            doc.documentIdentifier=UUID();doc.text="the ";board.textDidChange(nil)
            try type(word);XCTAssertEqual(doc.text,"the "+word+" ")
        }
        let reviewed=LocalProfile(defaults)
        reviewed.value.rememberFix("fopen","open")
        board.useTestDefaults(defaults)
        doc.documentIdentifier=UUID();doc.text="the ";board.textDidChange(nil)
        try type("fopen");XCTAssertEqual(doc.text,"the open ")
        try tap("backspace");XCTAssertEqual(doc.text,"the fopen ")
        XCTAssertEqual(LocalProfile(defaults).value.rejected["fopen"],"open")
    }
}

extension Integration {
    @MainActor func testManualAttestedTechnicalSuggestionDoesNotAutoCommit() async throws {
        let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer {defaults.removePersistentDomain(forName:suite)}
        let local=LocalProfile(defaults)
        local.value.correct=true;local.value.learn=false;local.value.options.capitalize=false
        local.value.options.mixed=false
        let doc=Document(),board=KeyboardViewController()
        board.useTestDefaults(defaults);board.testProxy=doc;board.loadViewIfNeeded();board.waitForTestEngine()
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        func tap(_ id:String)throws {
            board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id==id}));board.textDidChange(nil)
        }
        func type(_ word:String)throws {for c in word {try tap("char_"+String(c))}}
        func waitFor(_ word:String) async throws {
            for _ in 0..<100 {
                if board.testSuggestions.contains(where:{$0.word==word}) {return}
                try await Task.sleep(nanoseconds:5_000_000)
            }
            XCTFail("Expected manual suggestion "+word)
        }
        for (raw,target) in [("electtroplating","electroplating"),("connnectivity","connectivity")] {
            doc.documentIdentifier=UUID();doc.text="the ";board.textDidChange(nil)
            try type(raw);try await waitFor(target)
            XCTAssertTrue(board.testSuggestions.allSatisfy{!$0.autoApply})
            try tap("space")
            XCTAssertEqual(doc.text,"the "+raw+" ")
            doc.documentIdentifier=UUID();doc.text="the ";board.textDidChange(nil)
            try type(raw);try await waitFor(target)
            let choice=try XCTUnwrap(board.testStrip.first{$0.currentTitle==target})
            choice.sendActions(for:.touchUpInside)
            XCTAssertEqual(doc.text,"the "+target+" ")
            XCTAssertNil(LocalProfile(defaults).value.approvedFixes?[raw])
        }
    }
}

extension GlideTests {
    @MainActor func testExistingMixedSwipeWordsAndFollowingTap() async throws {
        let suite=UUID().uuidString, defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer {defaults.removePersistentDomain(forName:suite)}
        let local=LocalProfile(defaults)
        local.value.swipe=true;local.value.correct=true;local.value.learn=false
        local.value.options.capitalize=false;local.value.options.period=false
        let board=KeyboardViewController(),doc=Document()
        board.testProxy=doc;board.useTestDefaults(defaults);board.loadViewIfNeeded();board.waitForTestEngine()
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        let rows:[(String,String,Double,[CGPoint],[Double])]=[
            ("bagunnara","haan",576, [CGPoint(x:0.604383469,y:0.722136617),CGPoint(x:0.512723207,y:0.684873044),CGPoint(x:0.415160358,y:0.649481356),CGPoint(x:0.310102403,y:0.614864469),CGPoint(x:0.210705861,y:0.580182374),CGPoint(x:0.161282212,y:0.55549705),CGPoint(x:0.194899321,y:0.54886657),CGPoint(x:0.274099886,y:0.551712155),CGPoint(x:0.361102343,y:0.558620453),CGPoint(x:0.44255513,y:0.563714802),CGPoint(x:0.5042274,y:0.556630492),CGPoint(x:0.541401863,y:0.53324455),CGPoint(x:0.567079186,y:0.498283207),CGPoint(x:0.595814228,y:0.457575083),CGPoint(x:0.623626471,y:0.418020934),CGPoint(x:0.642839432,y:0.407137573),CGPoint(x:0.654336691,y:0.444283843),CGPoint(x:0.662803233,y:0.510016441),CGPoint(x:0.670167983,y:0.580294132),CGPoint(x:0.677963853,y:0.644217908),CGPoint(x:0.685103297,y:0.688227057),CGPoint(x:0.689994991,y:0.702316523),CGPoint(x:0.694548905,y:0.702195823),CGPoint(x:0.698884726,y:0.704198003),CGPoint(x:0.702024758,y:0.706703424),CGPoint(x:0.677306533,y:0.699776411),CGPoint(x:0.595750093,y:0.677512407),CGPoint(x:0.475768626,y:0.644927979),CGPoint(x:0.345471233,y:0.606404662),CGPoint(x:0.22416234,y:0.571551204),CGPoint(x:0.154699221,y:0.541754067),CGPoint(x:0.163162217,y:0.510356963),CGPoint(x:0.211153626,y:0.476449132),CGPoint(x:0.262845039,y:0.438874334),CGPoint(x:0.311742604,y:0.402607501),CGPoint(x:0.333735913,y:0.38692528),CGPoint(x:0.309525669,y:0.404611498),CGPoint(x:0.261043668,y:0.442878127),CGPoint(x:0.209049597,y:0.483581454),CGPoint(x:0.158282071,y:0.519019246),CGPoint(x:0.11308229,y:0.554049551)], [0,13.6800003,27.3600006,44.6399994,59.0400009,72,85.6800003,99.3600006,116.639999,131.040001,144,157.68,171.360001,188.639999,203.040001,216,229.68,243.360001,260.639999,275.040001,288,301.68,315.360001,332.639999,347.040001,360,373.68,387.360001,404.639999,419.040001,432,445.68,459.360001,476.639999,491.040001,504,517.68,531.360001,548.639999,563.040001,576]),
            ("cheppu","yaar",360, [CGPoint(x:0.409887463,y:0.74620223),CGPoint(x:0.443455935,y:0.714733541),CGPoint(x:0.479701638,y:0.678380489),CGPoint(x:0.520211816,y:0.643423378),CGPoint(x:0.557867289,y:0.609212875),CGPoint(x:0.566399097,y:0.573625743),CGPoint(x:0.525609016,y:0.538655877),CGPoint(x:0.456475496,y:0.50411576),CGPoint(x:0.382844508,y:0.469346344),CGPoint(x:0.313429415,y:0.434827238),CGPoint(x:0.298263252,y:0.407760441),CGPoint(x:0.381990075,y:0.398166537),CGPoint(x:0.52575779,y:0.39798668),CGPoint(x:0.680704236,y:0.39466089),CGPoint(x:0.824289739,y:0.391211361),CGPoint(x:0.920872569,y:0.391474366),CGPoint(x:0.952412367,y:0.393558562),CGPoint(x:0.954786837,y:0.393187523),CGPoint(x:0.956578732,y:0.389785767),CGPoint(x:0.95689261,y:0.389047325),CGPoint(x:0.941406786,y:0.392559826),CGPoint(x:0.896387815,y:0.396390676),CGPoint(x:0.833680153,y:0.397506535),CGPoint(x:0.76744318,y:0.398411691),CGPoint(x:0.706097126,y:0.402217776),CGPoint(x:0.649372578,y:0.405377001)], [0,13.6800003,27.3600006,44.6399994,59.0400009,72,85.6800003,99.3600006,116.639999,131.040001,144,157.68,171.360001,188.639999,203.040001,216,229.68,243.360001,260.639999,275.040001,288,301.68,315.360001,332.639999,347.040001,360])
        ]
        for (word,context,duration,points,times) in rows {
            doc.documentIdentifier=UUID();doc.text=context+" ";board.textDidChange(nil)
            board.canvasDidCommitSwipe(points:points,durationMs:duration,times:times,aspect:0.62)
            for _ in 0..<240 {
                if doc.text != context+" " {break}
                try await Task.sleep(nanoseconds:5_000_000)
            }
            XCTAssertEqual(doc.text,context+" "+word)
            board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id=="space"}))
            board.textDidChange(nil)
            board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id=="char_n"}))
            board.textDidChange(nil)
            XCTAssertEqual(doc.text,context+" "+word+" n")
        }
    }
}

extension Integration {
    @MainActor func testLiteralReleaseWindowMatchesGestureMinimums() throws {
        let spec=LayoutSpec.loadBundled(), canvas=KeyboardCanvasView(spec:spec)
        canvas.frame=CGRect(x:0,y:0,width:428,height:248)
        var options=Options();options.flickSymbols=true
        canvas.options=options
        let key=try XCTUnwrap(spec.keys(for:.letters).first{$0.id=="char_q"})
        let route=[CGPoint(x:0.06,y:0.41),CGPoint(x:0.20,y:0.42),CGPoint(x:0.40,y:0.43),CGPoint(x:0.65,y:0.46)]
        for ms in [0.0,1,22,45,59.999] {
            XCTAssertTrue(KeyboardCanvasView.literalBeforeGestureWindow(ms))
            XCTAssertFalse(canvas.isSwipe(route,durationMs:ms,multi:false,key:key,burst:false))
            XCTAssertNil(canvas.flick(key,dx:0,dy:32,ms:ms,burst:false))
        }
        for ms in [-1.0,60,65,155,220,Double.nan,Double.infinity] {
            XCTAssertFalse(KeyboardCanvasView.literalBeforeGestureWindow(ms))
        }
    }
}

extension Integration {
    @MainActor func testMixedSwipePreferenceDisablesExtraVocabulary() throws {
        let engine=OfflineEngineWrapper()
        var p=Profile()
        p.learn=false;p.options.mixed=false
        let points:[CGPoint]=[CGPoint(x:0.317542344,y:0.557267845),CGPoint(x:0.41869235,y:0.532858074),CGPoint(x:0.528437555,y:0.505808115),CGPoint(x:0.64712131,y:0.47404927),CGPoint(x:0.758597553,y:0.443560719),CGPoint(x:0.803861618,y:0.432709217),CGPoint(x:0.736995697,y:0.451870024),CGPoint(x:0.608267248,y:0.484768152),CGPoint(x:0.470638812,y:0.520303845),CGPoint(x:0.340169549,y:0.554571748),CGPoint(x:0.261679113,y:0.569472313),CGPoint(x:0.265768409,y:0.555077553),CGPoint(x:0.31251958,y:0.522270441),CGPoint(x:0.365157157,y:0.483196795),CGPoint(x:0.414979994,y:0.447909057),CGPoint(x:0.466884732,y:0.4273853),CGPoint(x:0.53276068,y:0.420772433),CGPoint(x:0.60988307,y:0.418503523),CGPoint(x:0.694331884,y:0.418123126),CGPoint(x:0.774999797,y:0.416778922),CGPoint(x:0.828723848,y:0.414545536),CGPoint(x:0.847040236,y:0.415846676),CGPoint(x:0.849399447,y:0.415921271),CGPoint(x:0.849788785,y:0.41324985),CGPoint(x:0.851131737,y:0.41412425),CGPoint(x:0.847117066,y:0.433180302),CGPoint(x:0.82872647,y:0.48016873),CGPoint(x:0.801179111,y:0.546193004),CGPoint(x:0.770867169,y:0.618947208),CGPoint(x:0.742323577,y:0.685583651),CGPoint(x:0.717571914,y:0.743686914)]
        let times:[Double]=[0,13.6800003,27.3600006,44.6399994,59.0400009,72,85.6800003,99.3600006,116.639999,131.040001,144,157.68,171.360001,188.639999,203.040001,216,229.68,243.360001,260.639999,275.040001,288,301.68,315.360001,332.639999,347.040001,360,373.68,387.360001,404.639999,419.040001,432]
        engine.configure(p)
        let disabled=engine.decodeSwipeSync(points:points,durationMs:432,prevWord:"mujhe",times:times,aspect:0.62)
        XCTAssertFalse(disabled.contains{$0.word=="dostoon"})
        p.options.mixed=true
        engine.configure(p)
        let enabled=engine.decodeSwipeSync(points:points,durationMs:432,prevWord:"mujhe",times:times,aspect:0.62)
        XCTAssertEqual(enabled.first?.word,"dostoon")
    }
}

extension Integration {
    @MainActor func testInterruptedExplicitCorrectionDoesNotTrainProfile() throws {
        let suite=UUID().uuidString
        let defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer {defaults.removePersistentDomain(forName:suite)}
        let local=LocalProfile(defaults)
        local.value.learn=true
        local.value.correct=true
        local.value.options.capitalize=false
        local.value.options.mixed=false
        let board=KeyboardViewController(),first=Document(),next=Document()
        board.useTestDefaults(defaults)
        board.testProxy=first
        board.loadViewIfNeeded()
        board.waitForTestEngine()
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        func typeAndChoose(_ doc:Document)throws {
            board.testProxy=doc
            doc.documentIdentifier=UUID()
            doc.text="please "
            board.textDidChange(nil)
            for letter in "teh" {
                board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id=="char_"+String(letter)}))
            }
            let choice=try XCTUnwrap(board.testStrip.first{$0.currentTitle=="the"})
            choice.sendActions(for:.touchUpInside)
        }
        next.text="unrelated"
        first.onDelete={ [weak board] in
            board?.testProxy=next
            board?.selectionDidChange(nil)
            board?.textDidChange(nil)
        }
        try typeAndChoose(first)
        XCTAssertEqual(next.text,"unrelated")
        XCTAssertNil(LocalProfile(defaults).value.pendingChoices?["teh"])
        XCTAssertNil(LocalProfile(defaults).value.approvedFixes?["teh"])
        first.onDelete=nil
        // Same document identity is not enough: the host changed its text
        // synchronously at the final boundary while retaining its UUID.
        first.onInsert={ [weak first] value in
            if value.hasSuffix(" ") {first?.text="interrupted "}
        }
        try typeAndChoose(first)
        XCTAssertEqual(first.text,"interrupted ")
        XCTAssertNil(LocalProfile(defaults).value.pendingChoices?["teh"])
        XCTAssertNil(LocalProfile(defaults).value.approvedFixes?["teh"])
        first.onInsert=nil
        try typeAndChoose(first)
        XCTAssertEqual(first.text,"please the ")
        XCTAssertEqual(LocalProfile(defaults).value.pendingChoices?["teh"],"the")
        XCTAssertNil(LocalProfile(defaults).value.approvedFixes?["teh"])
        try typeAndChoose(first)
        XCTAssertEqual(first.text,"please the ")
        XCTAssertEqual(LocalProfile(defaults).value.approvedFixes?["teh"],"the")
    }
}

extension Integration {
    @MainActor func testEmojiDrawerInsertsCompleteSequencesWithoutLearning() throws {
        let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer{defaults.removePersistentDomain(forName:suite)}
        let board=KeyboardViewController(),doc=Document(),other=Document()
        board.useTestDefaults(defaults)
        board.testProxy=doc
        board.loadViewIfNeeded()
        doc.text="hi "
        board.textDidChange(nil)
        board.selectForTest(.emoji)
        let id=doc.documentIdentifier
        let library=UnicodeEmojiLibrary(version:170)
        for emoji in ["👨🏽‍💻","🇮🇳","1️⃣","🏳️‍🌈","❤️","🫶"] {
            XCTAssertEqual(library.search(emoji),[emoji])
            board.testInsertDrawerText(emoji,document:id)
        }
        XCTAssertEqual(doc.text,"hi 👨🏽‍💻🇮🇳1️⃣🏳️‍🌈❤️🫶")
        XCTAssertTrue(LocalProfile(defaults).value.words.isEmpty)
        other.text="untouched"
        board.testProxy=other
        board.testInsertDrawerText("😂",document:id)
        XCTAssertEqual(other.text,"untouched")
    }
}

extension Integration {
    @MainActor func testExplicitShellContextProtectsColdWarmAndManualChoices() async throws {
        let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer {defaults.removePersistentDomain(forName:suite)}
        let local=LocalProfile(defaults)
        local.value.correct=true;local.value.learn=true;local.value.options.capitalize=false
        local.value.options.mixed=false
        let doc=Document(),board=KeyboardViewController()
        board.useTestDefaults(defaults);board.testProxy=doc;board.loadViewIfNeeded()
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        func tap(_ id:String)throws {
            board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id==id}));board.textDidChange(nil)
        }
        func type(_ word:String)throws {for c in word {try tap("char_"+String(c))}}
        func start(_ prefix:String) {
            doc.documentIdentifier=UUID();doc.text=prefix;board.textDidChange(nil)
        }
        // "dont" is a cold hardcoded contraction, not a special CLI word.
        start("sudo ");try type("dont");try tap("space")
        XCTAssertEqual(doc.text,"sudo dont ")
        board.waitForTestEngine()
        for prefix in ["doas ","nohup ","user@host:~$ ","$ ","sudo -u root ","sudo -- "] {
            start(prefix);try type("dont")
            for _ in 0..<30 {
                if board.testSuggestions.contains(where:{$0.word=="don't"}) {break}
                try await Task.sleep(nanoseconds:5_000_000)
            }
            XCTAssertTrue(board.testSuggestions.allSatisfy{!$0.autoApply})
            try tap("space");XCTAssertEqual(doc.text,prefix+"dont ")
        }
        XCTAssertNil(LocalProfile(defaults).value.words["dont"])
        start("sudo ");try type("dont")
        for _ in 0..<100 {
            if board.testSuggestions.contains(where:{$0.word=="don't"}) {break}
            try await Task.sleep(nanoseconds:5_000_000)
        }
        let manual=try XCTUnwrap(board.testStrip.first{$0.currentTitle=="don't"})
        manual.sendActions(for:.touchUpInside)
        XCTAssertEqual(doc.text,"sudo don't ")
        for prefix in ["please run ","the command ","an exec ","which ","we use ","$ 9\n"] {
            start(prefix);try type("dont");try tap("space")
            XCTAssertEqual(doc.text,prefix+"don't ")
        }
        // Explicit user review still takes precedence over the automatic guard.
        let reviewed=LocalProfile(defaults)
        // Reviewed profile mappings accept alphabetic words only; a
        // contraction is supported as a manual alternative above, not as
        // a stored approved mapping.
        reviewed.value.rememberFix("receivable","receivables")
        XCTAssertEqual(reviewed.value.approvedFixes?["receivable"],"receivables")
        board.useTestDefaults(defaults)
        start("sudo ");try type("receivable");try tap("space")
        XCTAssertEqual(doc.text,"sudo receivables ")
    }
}

// Hosted edit-proxy tests exercise the same touch-down, ordered-release,
// timer and controller paths used by UIKit; they do not fabricate UITouch
// events or claim physical-device coverage.
final class ContactScopeTests:XCTestCase {
    @MainActor private func rig(learn:Bool=false,period:Bool=false,correct:Bool=false)throws->(KeyboardViewController,Document,UserDefaults,String) {
        let suite=UUID().uuidString
        let defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        let local=LocalProfile(defaults)
        local.value.learn=learn
        local.value.correct=correct
        local.value.options.capitalize=false
        local.value.options.period=period
        local.value.options.adapt=false
        let board=KeyboardViewController(),doc=Document()
        board.useTestDefaults(defaults)
        board.testProxy=doc
        board.loadViewIfNeeded()
        board.testCanvas.frame=CGRect(x:0,y:0,width:428,height:248)
        return (board,doc,defaults,suite)
    }

    @MainActor private func key(_ id:String)throws->KeySpec {
        try XCTUnwrap(LayoutSpec.loadBundled().keys(for:.letters).first{$0.id==id})
    }

    @MainActor private func down(_ canvas:KeyboardCanvasView,_ id:ObjectIdentifier,_ key:KeySpec,_ time:Double) {
        canvas.simulateContactDown(id,key:key,at:CGPoint(x:key.cx*canvas.bounds.width,y:key.cy*canvas.bounds.height),timestamp:time)
    }

    @MainActor func testQuickPeriodUsesContactTimeRatherThanOrderedDeliveryTime() throws {
        let space=try key("space")
        for (interval,firstDuration,secondDuration,wanted) in [
            (0.18,250.0,50.0,"hello. "),
            (0.52,50.0,50.0,"hello  "),
            (0.18,500.0,50.0,"hello  "),
            (0.18,50.0,500.0,"hello  ")
        ] {
            let (board,doc,defaults,suite)=try rig(period:true)
            defer{defaults.removePersistentDomain(forName:suite)}
            doc.text="hello"
            let a=NSObject(),b=NSObject(),one=ObjectIdentifier(a),two=ObjectIdentifier(b)
            let canvas=board.testCanvas
            down(canvas,one,space,1)
            down(canvas,two,space,1+interval)
            canvas.simulateContactUp(two,durationMs:secondDuration)
            XCTAssertEqual(doc.text,"hello")
            canvas.simulateContactUp(one,durationMs:firstDuration)
            XCTAssertEqual(doc.text,wanted,"Ordered delivery must not manufacture a rapid double tap")
        }
    }

    @MainActor func testQuickPeriodRequiresAcknowledgedNewSpace() throws {
        let space=try key("space")
        for delayed in [true,false] {
            let (board,doc,defaults,suite)=try rig(period:true)
            defer{defaults.removePersistentDomain(forName:suite)}
            doc.text="hello "
            doc.reportsLater=delayed
            if !delayed {
                // A same-UUID host rewrite, not acknowledgement of this space.
                doc.onInsert={ [weak doc] _ in
                    doc?.text="elsewhere "
                    doc?.onInsert=nil
                }
            }
            let a=NSObject(),b=NSObject(),one=ObjectIdentifier(a),two=ObjectIdentifier(b)
            let canvas=board.testCanvas
            down(canvas,one,space,1)
            canvas.simulateContactUp(one)
            down(canvas,two,space,1.15)
            canvas.simulateContactUp(two)
            XCTAssertEqual(doc.text,delayed ? "hello   " : "elsewhere  ")
            XCTAssertFalse(doc.text.contains("."),"Neither an old echo nor an unrelated host rewrite authorizes punctuation")
        }
    }

    @MainActor func testQuickPeriodTimingSurvivesPendingSwipeQueue() async throws {
        for (interval,suffix) in [(0.18,". "),(0.52,"  ")] {
            let (board,doc,defaults,suite)=try rig(period:true)
            defer{defaults.removePersistentDomain(forName:suite)}
            board.waitForTestEngine()
            try swipeScreen(board)
            let space=try key("space"),canvas=board.testCanvas
            let r=space.rect(in:canvas.bounds),point=CGPoint(x:r.midX,y:r.midY)
            // Main actor cannot finish the async decoder before these two
            // separately timed physical actions enter its pending queue.
            canvas.deliver(space,at:point,contactMs:50,startedAt:10)
            canvas.deliver(space,at:point,contactMs:50,startedAt:10+interval)
            XCTAssertTrue(doc.text.isEmpty)
            for _ in 0..<80 {
                if doc.text.hasSuffix(suffix) {break}
                try await Task.sleep(nanoseconds:25_000_000)
            }
            XCTAssertTrue(doc.text.hasSuffix(suffix))
            XCTAssertTrue(doc.text.dropLast(suffix.count).last?.isLetter==true)
        }
    }

    @MainActor func testQuickPeriodPreservesAcknowledgedContractionAndExplicitDot() throws {
        let (board,doc,defaults,suite)=try rig(period:true,correct:true)
        defer{defaults.removePersistentDomain(forName:suite)}
        board.waitForTestEngine()
        doc.text="he "
        for c in "hasnt" {board.canvasDidTapKey(try key("char_"+String(c)))}
        let space=try key("space"),canvas=board.testCanvas
        let r=space.rect(in:canvas.bounds),point=CGPoint(x:r.midX,y:r.midY)
        canvas.deliver(space,at:point,contactMs:50,startedAt:20)
        XCTAssertEqual(doc.text,"he hasn't ")
        canvas.deliver(space,at:point,contactMs:50,startedAt:20.18)
        XCTAssertEqual(doc.text,"he hasn't. ")
        for c in "rom" {board.canvasDidTapKey(try key("char_"+String(c)))}
        board.canvasDidTapKey(try key("punct_period"))
        for c in "files" {board.canvasDidTapKey(try key("char_"+String(c)))}
        canvas.deliver(space,at:point,contactMs:50,startedAt:22)
        XCTAssertTrue(doc.text.hasSuffix("rom.files "),"Explicit filename punctuation is never converted to a space")
    }

    @MainActor func testQuickPeriodNeverRearmsFromOneEditLateSpaceStreak() throws {
        let (board,doc,defaults,suite)=try rig(period:true)
        defer {defaults.removePersistentDomain(forName:suite)}
        doc.text="hello"
        doc.reportsLater=true
        let space=try key("space"),canvas=board.testCanvas
        let r=space.rect(in:canvas.bounds),point=CGPoint(x:r.midX,y:r.midY)
        for i in 0..<4 {
            canvas.deliver(space,at:point,contactMs:50,startedAt:10+Double(i)*0.12)
            XCTAssertEqual(doc.text,"hello"+String(repeating:" ",count:i+1))
        }
        // A genuine new letter ends the ambiguous streak. Acknowledged
        // short spaces after it must retain the intentional gesture.
        doc.acknowledge();doc.reportsLater=false
        board.canvasDidTapKey(try key("char_x"))
        canvas.deliver(space,at:point,contactMs:50,startedAt:12)
        canvas.deliver(space,at:point,contactMs:50,startedAt:12.15)
        XCTAssertEqual(doc.text,"hello    x. ")
    }

    @MainActor func testUnconfirmedSpaceStreakDoesNotCrossDocument() throws {
        let (board,doc,defaults,suite)=try rig(period:true)
        defer {defaults.removePersistentDomain(forName:suite)}
        doc.text="hello";doc.reportsLater=true
        let space=try key("space"),canvas=board.testCanvas
        let r=space.rect(in:canvas.bounds),point=CGPoint(x:r.midX,y:r.midY)
        canvas.deliver(space,at:point,contactMs:50,startedAt:10)
        XCTAssertEqual(doc.text,"hello ")
        let next=Document();next.text="new"
        board.testProxy=next
        board.textDidChange(nil)
        canvas.deliver(space,at:point,contactMs:50,startedAt:11)
        canvas.deliver(space,at:point,contactMs:50,startedAt:11.15)
        XCTAssertEqual(next.text,"new. ")
        XCTAssertEqual(doc.text,"hello ")
    }

    @MainActor func testQuickPeriodDoesNotRewriteLiteralFieldAndExplicitShellSpaces() throws {
        for (prefix,kind,secure) in [
            ("sudo apt",UIKeyboardType.default,false),
            ("$ git status",.default,false),
            ("user@host:path$ git status",.default,false),
            ("example",.URL,false),
            ("username",.emailAddress,false),
            ("secret",.default,true)
        ] {
            let (board,doc,defaults,suite)=try rig(period:true)
            defer {defaults.removePersistentDomain(forName:suite)}
            doc.text=prefix
            doc.keyboardType=kind
            doc.isSecureTextEntry=secure
            let space=try key("space"),canvas=board.testCanvas
            let r=space.rect(in:canvas.bounds),point=CGPoint(x:r.midX,y:r.midY)
            canvas.deliver(space,at:point,contactMs:50,startedAt:10)
            canvas.deliver(space,at:point,contactMs:50,startedAt:10.15)
            XCTAssertEqual(doc.text,prefix+"  ","Literal context retains both explicitly tapped spaces")
        }
    }

    @MainActor func testLearnedWordEvictionRetiresNativeStateButKeepsExplicitRejection() throws {
        for keepCaseVariant in [false,true] {
            let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
            defer{defaults.removePersistentDomain(forName:suite)}
            let local=LocalProfile(defaults)
            local.value.learn=true
            local.value.correct=false
            local.value.options.capitalize=false
            local.value.options.mixed=false
            local.value.options.period=false
            let victim="zzqlearned"
            var words=[victim:3]
            if keepCaseVariant {words["ZZQLearned"]=4}
            for i in 0..<(512-words.count) {
                let letters=[i/676,(i/26)%26,i%26].map{String(UnicodeScalar(97+$0)!)}.joined()
                words["wzcache"+letters]=4
            }
            XCTAssertEqual(words.count,512)
            local.value.words=words
            local.value.rejected[victim]="zzqother"
            local.value.swipeChoices=[victim:Profile.Override(replacement:"other",count:2)]
            let board=KeyboardViewController(),doc=Document()
            board.useTestDefaults(defaults);board.testProxy=doc;board.loadViewIfNeeded()
            board.waitForTestEngine()
            XCTAssertTrue(board.testNativeSuggestions("zzqlearn").contains{$0.word.lowercased()==victim})
            for c in "zzqfresh" {board.canvasDidTapKey(try key("char_"+String(c)))}
            board.canvasDidTapKey(try key("space"))
            XCTAssertEqual(doc.text,"zzqfresh ")
            board.waitForTestEngine()
            let persisted=LocalProfile(defaults).value
            XCTAssertEqual(persisted.words.count,512)
            XCTAssertNil(persisted.words[victim])
            XCTAssertEqual(persisted.words["zzqfresh"],1)
            XCTAssertEqual(persisted.rejected[victim],"zzqother")
            XCTAssertEqual(persisted.swipeChoices?[victim]?.replacement,"other")
            let after=board.testNativeSuggestions("zzqlearn")
            if keepCaseVariant {
                XCTAssertEqual(persisted.words["ZZQLearned"],4)
                XCTAssertTrue(after.contains{$0.word.lowercased()==victim})
            }else{
                XCTAssertFalse(after.contains{$0.word.lowercased()==victim})
            }
            // An explicit delete remains different from automatic eviction.
            var removed=persisted
            removed.remove(victim)
            XCTAssertNil(removed.rejected[victim])
            XCTAssertNil(removed.swipeChoices?[victim])
        }
    }

    @MainActor func testOrderedReleaseRevalidatesAfterSynchronousUnannouncedSwitch() throws {
        let (board,first,defaults,suite)=try rig()
        defer{defaults.removePersistentDomain(forName:suite)}
        let next=Document(); next.text="unrelated"
        let a=NSObject(),b=NSObject()
        let one=ObjectIdentifier(a),two=ObjectIdentifier(b),canvas=board.testCanvas
        let t=try key("char_t"),h=try key("char_h")
        down(canvas,one,t,1.0)
        down(canvas,two,h,1.02)
        canvas.simulateContactUp(two)
        XCTAssertTrue(first.text.isEmpty)
        first.onInsert={ [weak board] _ in board?.testProxy=next }
        canvas.simulateContactUp(one)
        XCTAssertEqual(first.text,"t")
        XCTAssertEqual(next.text,"unrelated","A previously released thumb cannot enter a different field")
        down(canvas,two,h,2.0)
        canvas.simulateContactUp(two)
        XCTAssertEqual(next.text,"unrelatedh","A genuinely new contact must work immediately")
    }

    @MainActor func testSilentSwitchNewThumbAndOldCancellationDoNotPoisonRepeat() throws {
        let (board,first,defaults,suite)=try rig()
        defer{defaults.removePersistentDomain(forName:suite)}
        first.text="old"
        let next=Document();next.text="xyz"
        let a=NSObject(),b=NSObject(),one=ObjectIdentifier(a),two=ObjectIdentifier(b)
        let canvas=board.testCanvas
        down(canvas,one,try key("char_a"),1.0)
        board.testProxy=next
        down(canvas,two,try key("backspace"),1.03)
        canvas.simulateContactCancellation(one)
        canvas.simulateRepeat(two)
        canvas.simulateContactUp(two)
        XCTAssertEqual(first.text,"old")
        XCTAssertEqual(next.text,"xy")
        // A second, unannounced field switch while a backspace is still down.
        down(canvas,one,try key("backspace"),2.0)
        canvas.simulateRepeat(one)
        XCTAssertEqual(next.text,"x")
        board.testProxy=first
        canvas.simulateRepeat(one)
        canvas.simulateContactUp(one)
        XCTAssertEqual(first.text,"old","The stale repeat and lift must both be inert")
    }

    @MainActor func testDelayedFieldCallbackPreservesNewContact() async throws {
        let (board,first,defaults,suite)=try rig()
        defer{defaults.removePersistentDomain(forName:suite)}
        board.testRequiresAppearance=true
        board.viewWillAppear(false);board.viewDidAppear(false)
        defer{board.viewWillDisappear(false)}
        try await Task.sleep(nanoseconds:50_000_000)
        let next=Document();next.text="new"
        let a=NSObject(),b=NSObject(),one=ObjectIdentifier(a),two=ObjectIdentifier(b)
        let canvas=board.testCanvas
        down(canvas,one,try key("char_a"),1.0)
        board.testProxy=next
        down(canvas,two,try key("char_b"),1.03)
        // UIKit delivers its field-change callback after the new finger down.
        board.selectionDidChange(nil);board.textDidChange(nil)
        canvas.simulateContactUp(one)
        canvas.simulateContactUp(two)
        XCTAssertTrue(first.text.isEmpty)
        XCTAssertEqual(next.text,"newb")
    }

    @MainActor func testRapidReverseLiftRecycledContactsAndRepeatedDelete() throws {
        let (board,doc,defaults,suite)=try rig()
        defer{defaults.removePersistentDomain(forName:suite)}
        let canvas=board.testCanvas,a=NSObject(),b=NSObject(),one=ObjectIdentifier(a),two=ObjectIdentifier(b)
        let t=try key("char_t"),h=try key("char_h"),back=try key("backspace")
        for i in 0..<60 {
            let now=Double(i)*0.10+1
            down(canvas,one,t,now)
            down(canvas,two,h,now+0.02)
            canvas.simulateContactUp(two)
            canvas.simulateContactUp(one)
        }
        XCTAssertEqual(doc.text,String(repeating:"th",count:60))
        // Recycle one touch repeatedly while the other is held. This also
        // verifies that cancelled head slots release valid later actions.
        down(canvas,one,t,8.0)
        for i in 0..<10 {
            down(canvas,two,h,8.01+Double(i)*0.03)
            canvas.simulateContactUp(two)
        }
        canvas.simulateContactCancellation(one)
        XCTAssertEqual(doc.text,String(repeating:"th",count:60)+String(repeating:"h",count:10))
        doc.text="abcdef"
        board.textDidChange(nil)
        down(canvas,one,back,10.0)
        canvas.simulateRepeat(one)
        down(canvas,two,back,10.5)
        canvas.simulateContactUp(two)
        canvas.simulateContactUp(one)
        XCTAssertEqual(doc.text,"abcd","A repeated first delete must not repeat again on lift")
    }

    @MainActor func testTrackpadHoldAndDragDoNotCrossSilentFieldChange() async throws {
        let (board,first,defaults,suite)=try rig()
        defer{defaults.removePersistentDomain(forName:suite)}
        let next=Document(),a=NSObject(),one=ObjectIdentifier(a)
        first.text="abcdef";next.text="uvwxyz"
        let canvas=board.testCanvas
        let start=CGPoint(x:200,y:220),space=try key("space")
        canvas.simulateSpaceDown(one,at:start,key:space)
        try await Task.sleep(nanoseconds:510_000_000)
        board.testProxy=next
        canvas.dragCursor(to:CGPoint(x:170,y:200))
        canvas.simulateContactUp(one)
        XCTAssertEqual(first.text,"abcdef")
        XCTAssertEqual(next.text,"uvwxyz")
        XCTAssertTrue(next.right.isEmpty)
        // A switch before the hold timer fires is guarded too.
        canvas.simulateSpaceDown(one,at:start,key:space)
        board.testProxy=first
        try await Task.sleep(nanoseconds:510_000_000)
        canvas.dragCursor(to:CGPoint(x:170,y:200))
        XCTAssertEqual(first.text,"abcdef")
        XCTAssertTrue(first.right.isEmpty)
    }

    @MainActor func testImplicitLearningRequiresAcknowledgedBoundaryAndNoInterveningEdit() async throws {
        let (board,doc,defaults,suite)=try rig(learn:true)
        defer{defaults.removePersistentDomain(forName:suite)}
        let next=Document()
        func prepare(_ word:String)throws {
            board.testProxy=doc
            doc.documentIdentifier=UUID()
            doc.text="please "
            doc.right=""
            doc.reportsLater=false
            doc.acknowledge()
            doc.onInsert=nil
            board.textDidChange(nil)
            for c in word {board.canvasDidTapKey(try key("char_"+String(c)))}
            XCTAssertEqual(doc.text,"please "+word)
        }
        let space=try key("space")
        try prepare("kavro")
        doc.onInsert={ [weak board] value in if value==" " {board?.testProxy=next} }
        board.canvasDidTapKey(space)
        XCTAssertNil(LocalProfile(defaults).value.words["kavro"])
        XCTAssertTrue(next.text.isEmpty)
        try prepare("kavro")
        doc.onInsert={ [weak doc] value in if value==" " {doc?.text="unrelated kavro "} }
        board.canvasDidTapKey(space)
        XCTAssertNil(LocalProfile(defaults).value.words["kavro"],"Same UUID and matching word are not enough")
        try prepare("kavro")
        board.canvasDidTapKey(space)
        XCTAssertEqual(LocalProfile(defaults).value.words["kavro"],1)
        try prepare("zemro")
        doc.reportsLater=true
        board.canvasDidTapKey(space)
        XCTAssertNil(LocalProfile(defaults).value.words["zemro"])
        doc.acknowledge()
        doc.reportsLater=false
        try await Task.sleep(nanoseconds:100_000_000)
        XCTAssertEqual(LocalProfile(defaults).value.words["zemro"],1)
        try prepare("tavro")
        doc.reportsLater=true
        board.canvasDidTapKey(space)
        doc.acknowledge()
        doc.reportsLater=false
        board.canvasDidTapKey(try key("char_a"))
        try await Task.sleep(nanoseconds:100_000_000)
        XCTAssertNil(LocalProfile(defaults).value.words["tavro"],"The delayed learning ticket expires on the next edit")
    }

    @MainActor private func swipeScreen(_ board:KeyboardViewController)throws {
        let points=try "screen".map{ c -> CGPoint in
            let k=try key("char_"+String(c))
            return CGPoint(x:k.cx,y:k.cy)
        }
        board.canvasDidCommitSwipe(points:points,durationMs:500)
    }

    @MainActor func testSwipeInsertionSwitchClearsOldResultAndQueuedKeys() async throws {
        let (board,doc,defaults,suite)=try rig()
        defer{defaults.removePersistentDomain(forName:suite)}
        board.waitForTestEngine()
        let next=Document();next.text="new"
        doc.onInsert={ [weak board] _ in board?.testProxy=next }
        try swipeScreen(board)
        board.canvasDidTapKey(try key("char_a"))
        for _ in 0..<40 {
            if !doc.text.isEmpty {break}
            try await Task.sleep(nanoseconds:25_000_000)
        }
        XCTAssertFalse(doc.text.isEmpty)
        XCTAssertEqual(next.text,"new")
        board.canvasDidTapKey(try key("char_b"))
        XCTAssertEqual(next.text,"newb","A stale swipe must not create an extra leading space")
    }

    @MainActor func testSameUUIDSwipeInsertionMutationDropsOldQueue() async throws {
        let (board,doc,defaults,suite)=try rig()
        defer{defaults.removePersistentDomain(forName:suite)}
        board.waitForTestEngine()
        doc.onInsert={ [weak doc] _ in doc?.text="replacement" }
        try swipeScreen(board)
        board.canvasDidTapKey(try key("char_a"))
        for _ in 0..<40 {
            if !doc.text.isEmpty {break}
            try await Task.sleep(nanoseconds:25_000_000)
        }
        XCTAssertEqual(doc.text,"replacement")
        doc.onInsert=nil
        board.canvasDidTapKey(try key("char_b"))
        XCTAssertEqual(doc.text,"replacementb","No stale swipe gap after same-UUID mutation")
    }

    @MainActor func testSameUUIDGapMutationStopsTrailingLiteral() async throws {
        let (board,doc,defaults,suite)=try rig()
        defer{defaults.removePersistentDomain(forName:suite)}
        board.waitForTestEngine()
        try swipeScreen(board)
        for _ in 0..<40 {
            if !doc.text.isEmpty {break}
            try await Task.sleep(nanoseconds:25_000_000)
        }
        XCTAssertFalse(doc.text.isEmpty)
        doc.onInsert={ [weak doc] value in if value==" " {doc?.text="replacement"} }
        board.canvasDidTapKey(try key("char_a"))
        XCTAssertEqual(doc.text,"replacement")
        doc.onInsert=nil
        board.canvasDidTapKey(try key("char_b"))
        XCTAssertEqual(doc.text,"replacementb")
    }

    @MainActor func testQueuedLiteralMutationInvalidatesRemainingReleasedKeys() async throws {
        let (board,doc,defaults,suite)=try rig()
        defer{defaults.removePersistentDomain(forName:suite)}
        board.waitForTestEngine()
        doc.onInsert={ [weak doc] value in if value=="a" {doc?.text="replacement"} }
        try swipeScreen(board)
        board.canvasDidTapKey(try key("char_a"))
        board.canvasDidTapKey(try key("char_b"))
        for _ in 0..<40 {
            if doc.text.hasPrefix("replacement") {break}
            try await Task.sleep(nanoseconds:25_000_000)
        }
        XCTAssertEqual(doc.text,"replacement")
        doc.onInsert=nil
        board.canvasDidTapKey(try key("char_c"))
        XCTAssertEqual(doc.text,"replacementc")
    }

    @MainActor func testQueuedBoundaryMutationInvalidatesRemainingReleasedKey() async throws {
        let (board,doc,defaults,suite)=try rig()
        defer{defaults.removePersistentDomain(forName:suite)}
        board.waitForTestEngine()
        doc.onInsert={ [weak doc] value in if value==" " {doc?.text="replacement"} }
        try swipeScreen(board)
        board.canvasDidTapKey(try key("space"))
        board.canvasDidTapKey(try key("char_a"))
        for _ in 0..<40 {
            if doc.text.hasPrefix("replacement") {break}
            try await Task.sleep(nanoseconds:25_000_000)
        }
        XCTAssertEqual(doc.text,"replacement")
        doc.onInsert=nil
        board.canvasDidTapKey(try key("char_b"))
        XCTAssertEqual(doc.text,"replacementb")
    }

    @MainActor func testDelayedSwipeEchoAndNewKeyPreserveQueueOrder() async throws {
        let (board,doc,defaults,suite)=try rig()
        defer{defaults.removePersistentDomain(forName:suite)}
        board.waitForTestEngine()
        let b=try key("char_b")
        doc.reportsLater=true
        var swipe=""
        doc.onInsert={ [weak doc,weak board] value in
            guard let doc,doc.reportsLater else{return}
            swipe=value
            DispatchQueue.main.async {
                doc.acknowledge();doc.reportsLater=false
                board?.textDidChange(nil)
                board?.canvasDidTapKey(b)
            }
        }
        try swipeScreen(board)
        board.canvasDidTapKey(try key("char_a"))
        for _ in 0..<60 {
            if doc.text.hasSuffix(" ab") {break}
            try await Task.sleep(nanoseconds:25_000_000)
        }
        XCTAssertFalse(swipe.isEmpty)
        XCTAssertEqual(doc.text,swipe+" ab")
    }

    @MainActor func testDelayedSwipeGapEchoKeepsNewTokenSeparate() async throws {
        let (board,doc,defaults,suite)=try rig()
        defer{defaults.removePersistentDomain(forName:suite)}
        board.waitForTestEngine()
        try swipeScreen(board)
        for _ in 0..<40 {
            if !doc.text.isEmpty {break}
            try await Task.sleep(nanoseconds:25_000_000)
        }
        let swipe=doc.text
        XCTAssertFalse(swipe.isEmpty)
        doc.reportsLater=true
        board.canvasDidTapKey(try key("char_a"))
        XCTAssertEqual(doc.text,swipe+" a")
        doc.acknowledge();doc.reportsLater=false;board.textDidChange(nil)
        board.canvasDidTapKey(try key("char_b"))
        XCTAssertEqual(doc.text,swipe+" ab")
    }

    @MainActor func testSwitchOnImplicitSwipeGapStopsTrailingLiteral() async throws {
        let (board,doc,defaults,suite)=try rig()
        defer{defaults.removePersistentDomain(forName:suite)}
        board.waitForTestEngine()
        try swipeScreen(board)
        for _ in 0..<40 {
            if !doc.text.isEmpty {break}
            try await Task.sleep(nanoseconds:25_000_000)
        }
        let swiped=doc.text
        XCTAssertFalse(swiped.isEmpty)
        let next=Document();next.text="new"
        doc.onInsert={ [weak board] value in if value==" " {board?.testProxy=next} }
        board.canvasDidTapKey(try key("char_a"))
        XCTAssertEqual(doc.text,swiped+" ")
        XCTAssertEqual(next.text,"new")
        board.canvasDidTapKey(try key("char_b"))
        XCTAssertEqual(next.text,"newb")
    }
}

// User-reported negative contractions on an already-used keyboard. A fresh
// profile alone could not exercise the historical implicit-learned guard.
extension Integration {
    @MainActor func testNegativeContractionsWithLegacyCountsAndExplicitKeeps() throws {
        let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer {defaults.removePersistentDomain(forName:suite)}
        let forms=[("hasnt","hasn't"),("wasnt","wasn't"),("isnt","isn't"),
                   ("dont","don't"),("doesnt","doesn't"),("didnt","didn't"),
                   ("couldnt","couldn't"),("wouldnt","wouldn't"),("shouldnt","shouldn't"),
                   ("havent","haven't"),("hadnt","hadn't"),("arent","aren't"),
                   ("werent","weren't"),("neednt","needn't"),("mustnt","mustn't"),("mightnt","mightn't")]
        let local=LocalProfile(defaults)
        local.value.correct=true;local.value.learn=true
        local.value.options.capitalize=false;local.value.options.mixed=true
        for (raw,_) in forms {local.value.words[raw]=7}
        local.value.words["cant"]=7;local.value.words["wont"]=7
        local.value.pins.insert("neednt")
        local.value.rejected["mustnt"]="mustn't"
        let doc=Document(),board=KeyboardViewController()
        board.useTestDefaults(defaults);board.testProxy=doc;board.loadViewIfNeeded()
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        func tap(_ id:String)throws {
            board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id==id}))
            board.textDidChange(nil)
        }
        func entry(_ input:String,prefix:String)throws->String {
            doc.documentIdentifier=UUID();doc.text=prefix
            board.textDidChange(nil)
            for c in input {try tap("char_"+String(c))}
            try tap("space")
            return doc.text
        }
        for warm in [false,true] {
            if warm {board.waitForTestEngine()}
            for (raw,corrected) in forms {
                let target=["neednt","mustnt"].contains(raw) ? raw:corrected
                XCTAssertEqual(try entry(raw,prefix:"it really "),"it really "+target+" ")
            }
            XCTAssertEqual(try entry("cant",prefix:"the "),"the cant ")
            XCTAssertEqual(try entry("wont",prefix:"his "),"his wont ")
            XCTAssertEqual(try entry("wasnt",prefix:"sudo "),"sudo wasnt ")
            XCTAssertEqual(try entry("hasnt",prefix:"config."),"config.hasnt ")
            XCTAssertEqual(try entry("isnt",prefix:"https://site."),"https://site.isnt ")
        }
        XCTAssertEqual(LocalProfile(defaults).value.words["hasnt"],7,"Do not erase learned data")
        XCTAssertTrue(LocalProfile(defaults).value.pins.contains("neednt"))
        XCTAssertEqual(LocalProfile(defaults).value.rejected["mustnt"],"mustn't")
    }

    @MainActor func testNegativeContractionsDuringFastRollingHostEcho() async throws {
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        for scenario in 0..<4 {
            let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
            defer {defaults.removePersistentDomain(forName:suite)}
            let local=LocalProfile(defaults)
            local.value.correct=true;local.value.options.capitalize=false
            let doc=Document(),board=KeyboardViewController()
            board.useTestDefaults(defaults);board.testProxy=doc;board.loadViewIfNeeded()
            doc.limit=24
            doc.text="a deliberately long chat message it "
            let prefix=doc.text
            func tap(_ id:String)throws {
                board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id==id}))
            }
            for c in "wasn" {try tap("char_"+String(c))}
            doc.reportsLater=true
            try tap("char_t")
            if scenario==0 {
                // Space makes the final letter and separator immediately
                // visible before the following key comes off the canvas.
                doc.onInsert={ [weak doc] value in
                    if value==" " {doc?.acknowledge();doc?.reportsLater=false}
                }
            }
            try tap("space")
            if scenario==0 {
                XCTAssertEqual(doc.text,prefix+"wasn't ")
                try tap("char_a")
                XCTAssertEqual(doc.text,prefix+"wasn't a")
            } else {
                XCTAssertEqual(doc.text,prefix+"wasnt ")
                doc.acknowledge();doc.reportsLater=false
                if scenario==2 {doc.text="unrelated visible prefix wasnt "}
                if scenario==3 {doc.documentIdentifier=UUID();doc.text=prefix+"wasnt "}
                await Task.yield()
                try await Task.sleep(nanoseconds:40_000_000)
                XCTAssertEqual(doc.text,scenario==1 ? prefix+"wasn't " :
                    (scenario==2 ? "unrelated visible prefix wasnt ":prefix+"wasnt "))
            }
        }
    }
}

extension Integration {
    func testFoldedRejectionsReplaceAtCapacityAndRestoreExactly() throws {
        let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer{defaults.removePersistentDomain(forName:suite)}
        let local=LocalProfile(defaults)
        local.value.options.mixed=false
        local.value.rejected=["sta":"stan","Sta":"start"]
        for i in 0..<510 {
            let suffix=[i/676,(i/26)%26,i%26].map{String(UnicodeScalar(97+$0)!)}.joined()
            local.value.rejected["zzq"+suffix]="other"
        }
        XCTAssertEqual(local.value.rejected.count,512)
        XCTAssertTrue(local.hasRejection("STA"))
        XCTAssertFalse(local.hasRejection("unlisted"))
        let live=OfflineEngineWrapper()
        live.configure(local.value)
        func snapshot(_ worker:OfflineEngineWrapper,_ raw:String)->[String] {
            worker.suggestSync(token:raw,maxOut:8).map{"\($0.word)|\($0.score.bitPattern)|\($0.autoApply)"}
        }
        XCTAssertFalse(live.suggestSync(token:"sta",maxOut:8).contains{$0.word=="stan" || $0.word=="start"})
        XCTAssertTrue(local.value.recordRejectedCorrection("sta","stay"))
        XCTAssertFalse(local.value.recordRejectedCorrection("sta","stay"))
        XCTAssertFalse(local.value.recordRejectedCorrection("newword","another"))
        XCTAssertEqual(local.value.rejected.count,512)
        XCTAssertEqual(local.value.rejectionCorrections(for:"STA"),["start","stay"])
        live.replaceRejections(typed:"sta",corrections:local.value.rejectionCorrections(for:"sta"))
        let restored=OfflineEngineWrapper()
        restored.configure(LocalProfile(defaults).value)
        for raw in ["sta","Sta","start","he","hasnt"] {
            XCTAssertEqual(snapshot(live,raw),snapshot(restored,raw),raw)
        }
        let choices=live.suggestSync(token:"sta",maxOut:8)
        XCTAssertTrue(choices.contains{$0.word=="stan"})
        XCTAssertFalse(choices.contains{$0.word=="stay" || $0.word=="start"})
        // Explicit reviewed fix removes only its stored spelling; remaining
        // case variants survive and must still suppress the native candidate.
        XCTAssertEqual(local.value.rememberFix("sta ","station"),"sta")
        live.replaceRejections(typed:"sta",corrections:local.value.rejectionCorrections(for:"sta"))
        XCTAssertEqual(local.value.rejectionCorrections(for:"STA"),["start"])
        XCTAssertTrue(local.hasRejection("sta"))
        restored.configure(LocalProfile(defaults).value)
        XCTAssertEqual(snapshot(live,"sta"),snapshot(restored,"sta"))
        XCTAssertFalse(live.suggestSync(token:"sta",maxOut:8).contains{$0.word=="start"})
        local.value.learn=false
        live.setFlags(autocorrect:true,swipe:true,learning:false)
        local.value.rejected["Sta"]=nil
        live.replaceRejections(typed:"sta",corrections:local.value.rejectionCorrections(for:"sta"))
        restored.configure(LocalProfile(defaults).value)
        XCTAssertFalse(local.hasRejection("STA"))
        XCTAssertEqual(snapshot(live,"sta"),snapshot(restored,"sta"))
        XCTAssertTrue(live.suggestSync(token:"sta",maxOut:8).contains{$0.word=="start"})
        // Rejected swipe overrides are also casefolded; alternate target
        // choices remain available, rather than unconditionally disabling learning.
        var p=Profile()
        p.swipeChoices=["sta":Profile.Override(replacement:"stay",count:3)]
        p.rejected["Sta"]="STAY"
        XCTAssertNil(p.overrideForSwipe("sta"))
        p.rejected["Sta"]="start"
        XCTAssertEqual(p.overrideForSwipe("sta"),"stay")
    }

    @MainActor func testReviewedFixClearsLiveRejectionWithoutRestart() throws {
        let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer{defaults.removePersistentDomain(forName:suite)}
        let local=LocalProfile(defaults)
        local.value.options.mixed=false
        local.value.rejected=["defaukt":"default","sta":"start"]
        let doc=Document(),board=KeyboardViewController()
        board.useTestDefaults(defaults);board.testProxy=doc;board.loadViewIfNeeded()
        board.waitForTestEngine()
        XCTAssertFalse(board.testNativeSuggestions("defaukt").contains{$0.autoApply})
        doc.text="my defaukt "
        let opening=CursorStamp(id:doc.documentIdentifier,before:doc.text,after:"")
        let review=GeminiFixPreview(original:"defaukt ",suggested:"default",modelUsed:"stub",contextFingerprint:"stub")
        XCTAssertTrue(board.applyReviewedFix(review,opening:opening,remember:true))
        XCTAssertEqual(doc.text,"my default ")
        let stored=LocalProfile(defaults).value
        XCTAssertNil(stored.rejected["defaukt"])
        XCTAssertEqual(stored.rejected["sta"],"start")
        let fresh=OfflineEngineWrapper()
        fresh.setLetterCenters(stored.layout(LayoutSpec.loadBundled()).keys(for:.letters))
        fresh.configure(stored)
        func digest(_ items:[SuggestionItem])->[String] {
            items.map{"\($0.word)|\($0.score.bitPattern)|\($0.autoApply)"}
        }
        for raw in ["defaukt","sta"]{
            XCTAssertEqual(digest(board.testNativeSuggestions(raw)),digest(fresh.suggestSync(token:raw)),raw)
        }
        XCTAssertEqual(board.testNativeSuggestions("defaukt").first?.word,"default")
    }

    @MainActor func testFoldedRejectionProtectsColdAndWarmContractions() throws {
        let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer{defaults.removePersistentDomain(forName:suite)}
        let local=LocalProfile(defaults)
        local.value.options.capitalize=false
        local.value.options.mixed=false
        local.value.rejected=["Hasnt":"hasn't","WASNT":"wasn't","IsNt":"isn't"]
        let doc=Document(),board=KeyboardViewController()
        board.useTestDefaults(defaults);board.testProxy=doc;board.loadViewIfNeeded()
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        func tap(_ id:String)throws{
            board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id==id}))
            board.textDidChange(nil)
        }
        for warm in [false,true] {
            if warm {board.waitForTestEngine()}
            for (raw,target) in [("hasnt","hasnt"),("wasnt","wasnt"),("isnt","isnt"),("didnt","didn't")] {
                doc.documentIdentifier=UUID();doc.text="it really "
                board.textDidChange(nil)
                for c in raw {try tap("char_"+String(c))}
                try tap("space")
                XCTAssertEqual(doc.text,"it really "+target+" ",raw)
            }
        }
    }
}

// UIKit traits may change while a host reuses its document UUID and cursor.
// Keep the new field literal without disabling explicit keys or normal typing.
extension ContactScopeTests {
    @MainActor func testSameDocumentSensitiveTraitsCancelAutoCorrectionAndShortcuts() throws {
        let (board,doc,defaults,suite)=try rig(learn:true,period:true,correct:true)
        defer{defaults.removePersistentDomain(forName:suite)}
        let local=LocalProfile(defaults)
        local.value.shortcuts=["omw":"on my way"]
        board.useTestDefaults(defaults)
        let id=doc.documentIdentifier
        func type(_ word:String)throws {
            for c in word {board.canvasDidTapKey(try key("char_"+String(c)))}
        }
        for (trait,secure) in [(UITextContentType.oneTimeCode,false),(.password,false),
                              (.newPassword,false),(.creditCardNumber,false),(.creditCardSecurityCode,false),
                              (.creditCardExpiration,false),(.creditCardExpirationMonth,false),(.creditCardExpirationYear,false),(.username,false),
                              (.emailAddress,false),(.telephoneNumber,false),(.URL,false),
                              (.oneTimeCode,true)] {
            doc.textContentType=nil;doc.isSecureTextEntry=false;doc.text="it "
            board.textDidChange(nil)
            try type("hasnt")
            XCTAssertEqual(doc.text,"it hasnt")
            // No text/selection callback and no UUID change.
            doc.textContentType=trait;doc.isSecureTextEntry=secure
            board.canvasDidTapKey(try key("space"))
            XCTAssertEqual(doc.documentIdentifier,id)
            XCTAssertEqual(doc.text,"it hasnt ","Sensitive trait \(trait.rawValue)")
            XCTAssertTrue(board.testSuggestions.isEmpty)
            XCTAssertFalse(board.testCanvas.swipeEnabled)
            doc.contextReads=0
            try type("omw")
            board.canvasDidTapKey(try key("space"))
            XCTAssertEqual(doc.text,"it hasnt omw ")
            XCTAssertEqual(doc.contextReads,0,"Protected literal taps do not inspect surrounding text")
            XCTAssertTrue(board.testSuggestions.isEmpty)
            XCTAssertNil(LocalProfile(defaults).value.words["hasnt"])
            XCTAssertNil(LocalProfile(defaults).value.words["omw"])
        }
        // Returning to ordinary prose restores normal behaviour, not the
        // previously protected token or an old ranking revision.
        doc.text="it ";doc.textContentType=nil;doc.isSecureTextEntry=false
        board.textDidChange(nil)
        try type("hasnt")
        board.canvasDidTapKey(try key("space"))
        XCTAssertEqual(doc.text,"it hasn't ")
        XCTAssertTrue(board.testCanvas.swipeEnabled)
    }

    @MainActor func testSensitiveTraitDuringDelayedPeriodAndUndoKeepsLiteral() throws {
        let (board,doc,defaults,suite)=try rig(learn:true,period:true,correct:true)
        defer{defaults.removePersistentDomain(forName:suite)}
        func tap(_ id:String)throws{board.canvasDidTapKey(try key(id))}
        func type(_ word:String)throws {for c in word {try tap("char_"+String(c))}}
        doc.text="it "
        try type("hasnt")
        board.canvasDidTapKey(try key("punct_period"))
        XCTAssertEqual(doc.text,"it hasnt.")
        doc.textContentType = .oneTimeCode
        try tap("space")
        XCTAssertEqual(doc.text,"it hasnt. ")
        XCTAssertTrue(board.testSuggestions.isEmpty)
        // Explicit backspace is still literal, not an automatic restore.
        try tap("backspace")
        XCTAssertEqual(doc.text,"it hasnt.")
        doc.text="it ";doc.textContentType=nil
        board.textDidChange(nil)
        try type("hasnt");try tap("space")
        XCTAssertEqual(doc.text,"it hasn't ")
        doc.isSecureTextEntry=true
        try tap("backspace")
        XCTAssertEqual(doc.text,"it hasn't")
        XCTAssertTrue(board.testSuggestions.isEmpty)
    }

    @MainActor func testSameDocumentSensitiveTraitDropsOldSwipeQueueButKeepsFreshKeys() async throws {
        let (board,doc,defaults,suite)=try rig(learn:true,correct:true)
        defer{defaults.removePersistentDomain(forName:suite)}
        board.waitForTestEngine()
        let gate=DispatchSemaphore(value:0)
        board.holdTestEngine(gate)
        defer{gate.signal()} // Release even if a test fixture throws.
        try swipeScreen(board)
        board.canvasDidTapKey(try key("char_a"))
        XCTAssertEqual(doc.text,"","Old key should still be queued")
        let id=doc.documentIdentifier
        doc.textContentType = .oneTimeCode
        board.canvasDidTapKey(try key("char_b")) // fresh key in new policy
        XCTAssertEqual(doc.text,"b")
        XCTAssertEqual(doc.documentIdentifier,id)
        XCTAssertFalse(board.testCanvas.swipeEnabled)
        gate.signal()
        try await Task.sleep(nanoseconds:300_000_000)
        board.waitForTestEngine()
        try await Task.sleep(nanoseconds:50_000_000)
        XCTAssertEqual(doc.text,"b","Late swipe must never cross the same-UUID trait change")
        XCTAssertTrue(board.testSuggestions.isEmpty)
        XCTAssertNil(LocalProfile(defaults).value.words["screen"])
        board.canvasDidTapKey(try key("char_c"))
        XCTAssertEqual(doc.text,"bc")
    }

    @MainActor func testSensitiveTraitDuringAutoDeleteStopsReplacementInNewPolicy() throws {
        let (board,doc,defaults,suite)=try rig(learn:true,correct:true)
        defer{defaults.removePersistentDomain(forName:suite)}
        doc.text="it "
        for c in "hasnt" {board.canvasDidTapKey(try key("char_"+String(c)))}
        var deletes=0,inserts=[String]()
        doc.onDelete={ [weak doc] in
            deletes+=1
            if deletes==1 {doc?.textContentType = .password}
        }
        doc.onInsert={inserts.append($0)}
        board.canvasDidTapKey(try key("space"))
        // The host already acknowledged the first deletion before the
        // policy changed; never finish a reconstructed word in that field.
        XCTAssertEqual(deletes,1)
        XCTAssertTrue(inserts.isEmpty)
        XCTAssertEqual(doc.text,"it hasn")
        doc.onDelete=nil;doc.onInsert=nil
        board.canvasDidTapKey(try key("char_x"))
        XCTAssertEqual(doc.text,"it hasnx")
        XCTAssertTrue(board.testSuggestions.isEmpty)
    }
}


extension ContactScopeTests {
    @MainActor func testHeldTouchDoesNotCrossSameDocumentTraitTransition() throws {
        let (board,doc,defaults,suite)=try rig(correct:true)
        defer{defaults.removePersistentDomain(forName:suite)}
        let canvas=board.testCanvas
        let a=NSObject(),b=NSObject(),c=NSObject(),d=NSObject()
        let ida=ObjectIdentifier(a),idb=ObjectIdentifier(b),idc=ObjectIdentifier(c),idd=ObjectIdentifier(d)
        let original=doc.documentIdentifier
        down(canvas,ida,try key("char_a"),1.0)
        doc.textContentType = .oneTimeCode
        canvas.simulateContactUp(ida)
        XCTAssertEqual(doc.text,"")
        XCTAssertEqual(doc.documentIdentifier,original)
        down(canvas,idb,try key("char_b"),2.0)
        canvas.simulateContactUp(idb)
        XCTAssertEqual(doc.text,"b")
        down(canvas,idc,try key("char_c"),3.0)
        doc.textContentType=nil
        canvas.simulateContactUp(idc)
        XCTAssertEqual(doc.text,"b")
        down(canvas,idd,try key("char_d"),4.0)
        canvas.simulateContactUp(idd)
        XCTAssertEqual(doc.text,"bd")
        let e=NSObject(),f=NSObject()
        let ide=ObjectIdentifier(e),idf=ObjectIdentifier(f)
        doc.keyboardType = .URL
        down(canvas,ide,try key("char_e"),5.0)
        doc.textContentType = .oneTimeCode
        canvas.simulateContactUp(ide)
        XCTAssertEqual(doc.text,"bd","Literal URL and sensitive OTP scopes are also distinct")
        down(canvas,idf,try key("char_f"),6.0)
        canvas.simulateContactUp(idf)
        XCTAssertEqual(doc.text,"bdf")
    }
}

extension ContactScopeTests {
    @MainActor func testStaleSuggestionButtonCannotInsertIntoNewSensitiveTrait() throws {
        let (board,doc,defaults,suite)=try rig(learn:true,correct:true)
        defer{defaults.removePersistentDomain(forName:suite)}
        doc.text="it "
        for c in "hasnt" {board.canvasDidTapKey(try key("char_"+String(c)))}
        let old=try XCTUnwrap(board.testStrip.first{$0.currentTitle=="hasn't"})
        doc.textContentType = .oneTimeCode
        old.sendActions(for:.touchUpInside)
        XCTAssertEqual(doc.text,"it hasnt")
        XCTAssertTrue(board.testSuggestions.isEmpty)
        XCTAssertNil(LocalProfile(defaults).value.words["hasnt"])
        board.canvasDidTapKey(try key("space"))
        XCTAssertEqual(doc.text,"it hasnt ")
    }
}

extension ContactScopeTests {
    @MainActor func testSensitiveLiteralBackspaceAccentAndTrackpadDoNotReadContext() throws {
        let (board,doc,defaults,suite)=try rig(learn:true,period:true,correct:true)
        defer{defaults.removePersistentDomain(forName:suite)}
        doc.text="sample"
        doc.textContentType = .creditCardSecurityCode
        doc.contextReads=0
        board.textDidChange(nil)
        board.canvasDidTapKey(try key("space"))
        board.canvasDidTapKey(try key("backspace"))
        board.canvasDidRequestRepeatBackspace()
        board.canvasDidLongPressKey(try key("char_e"),accent:"é")
        board.canvasCursorBegan()
        board.canvasCursorMoved(columns:0,lines:1)
        XCTAssertEqual(doc.text,"samplé")
        XCTAssertEqual(doc.contextReads,0)
        XCTAssertTrue(board.testSuggestions.isEmpty)
        XCTAssertTrue(LocalProfile(defaults).value.words.isEmpty)
    }

    @MainActor func testTraitTransitionCancelsUnattachedWritingDraftBeforeFreshProtectedTap() throws {
        let (board,doc,defaults,suite)=try rig(learn:true,correct:true)
        defer{defaults.removePersistentDomain(forName:suite)}
        let model=WritingDraft()
        model.edit("old draft")
        board.useWritingDraftForTest(model)
        XCTAssertTrue(board.testHasDraft)
        doc.text="safe "
        doc.textContentType = .oneTimeCode
        board.canvasDidTapKey(try key("char_x"))
        XCTAssertFalse(board.testHasDraft)
        XCTAssertEqual(model.input,"old draft")
        XCTAssertEqual(doc.text,"safe x")
        board.canvasDidLongPressKey(try key("char_e"),accent:"é")
        XCTAssertEqual(doc.text,"safe xé")
    }

    @MainActor func testSensitiveTransitionInvalidatesOldDrawerCallbackAndAllowsFreshExplicitEmoji() throws {
        let (board,doc,defaults,suite)=try rig(learn:true,correct:true)
        defer{defaults.removePersistentDomain(forName:suite)}
        board.selectForTest(.emoji)
        let ticket=board.testDrawerTicket
        let id=doc.documentIdentifier
        doc.textContentType = .oneTimeCode
        board.testInsertDrawerText("😂",document:id,ticket:ticket)
        XCTAssertEqual(doc.text,"")
        XCTAssertEqual(board.testDrawer,.none)
        board.selectForTest(.emoji)
        XCTAssertEqual(board.testDrawer,.emojiAndGif)
        XCTAssertNotEqual(ticket,board.testDrawerTicket)
        board.testInsertDrawerText("😂",document:id,ticket:ticket)
        XCTAssertEqual(doc.text,"")
        board.testInsertDrawerText("😀",document:id)
        XCTAssertEqual(doc.text,"😀")
        XCTAssertTrue(LocalProfile(defaults).value.words.isEmpty)
    }

    @MainActor func testProtectedSelectionAndWritingSnapshotsNeverReadContext() throws {
        let doc=Document()
        doc.text="private"; doc.selectedText="private"
        for type in [UITextContentType.oneTimeCode,.password,.creditCardSecurityCode,.emailAddress] {
            doc.textContentType=type
            doc.contextReads=0
            XCTAssertNil(SelectionSnapshot(doc,revision:0))
            XCTAssertNil(WritingOrigin(doc,revision:0))
            XCTAssertEqual(doc.contextReads,0)
        }
        doc.textContentType=nil
        XCTAssertNotNil(SelectionSnapshot(doc,revision:0))
        doc.selectedText=nil
        XCTAssertNotNil(WritingOrigin(doc,revision:0))
    }

    @MainActor func testTraitChangesDuringOldKeyContextReadDoNotCommitOldBoundary() throws {
        let (board,doc,defaults,suite)=try rig(learn:true,correct:true)
        defer{defaults.removePersistentDomain(forName:suite)}
        doc.text="it "
        for c in "hasnt" {board.canvasDidTapKey(try key("char_"+String(c)))}
        doc.onContextRead={ [weak doc] in doc?.textContentType = .oneTimeCode }
        board.canvasDidTapKey(try key("space"))
        XCTAssertEqual(doc.text,"it hasnt")
        doc.onContextRead=nil
        board.canvasDidTapKey(try key("space"))
        XCTAssertEqual(doc.text,"it hasnt ")
        XCTAssertTrue(board.testSuggestions.isEmpty)
        XCTAssertNil(LocalProfile(defaults).value.words["hasnt"])
    }
}

extension ContactScopeTests {
    @MainActor func testCandidateTouchLatchRejectsReusedButtonWithNewMeaning() throws {
        let (board,doc,defaults,suite)=try rig(correct:true)
        defer{defaults.removePersistentDomain(forName:suite)}
        doc.text="it "
        for c in "hasnt" {board.canvasDidTapKey(try key("char_"+String(c)))}
        let old=try XCTUnwrap(board.testStrip.first{$0.currentTitle=="hasn't"})
        old.sendActions(for:.touchDown)
        board.testInstallCandidateSuggestions([
            SuggestionItem(word:"wasn't",score:9,autoApply:false),
            SuggestionItem(word:"hasnt",score:0,autoApply:false)
        ])
        XCTAssertTrue(board.testStrip.contains(where:{$0 === old}))
        XCTAssertEqual(old.currentTitle,"wasn't","The same UIKit button was repurposed by ranking")
        old.sendActions(for:.touchUpInside)
        XCTAssertEqual(doc.text,"it hasnt","Held old target cannot insert the replacement label")
        old.sendActions(for:.touchUpInside)
        XCTAssertEqual(doc.text,"it hasnt","A late duplicate release is inert")
        old.sendActions(for:.touchDown)
        old.sendActions(for:.touchUpInside)
        XCTAssertEqual(doc.text,"it wasn't ","A new deliberate tap selects the current item")
    }

    @MainActor func testCandidateTouchLatchAcceptsSameMeaningAfterScoreOnlyRefresh() throws {
        let (board,doc,defaults,suite)=try rig(correct:true)
        defer{defaults.removePersistentDomain(forName:suite)}
        doc.text="it "
        for c in "hasnt" {board.canvasDidTapKey(try key("char_"+String(c)))}
        let button=try XCTUnwrap(board.testStrip.first{$0.currentTitle=="hasn't"})
        button.sendActions(for:.touchDown)
        board.testInstallCandidateSuggestions([
            SuggestionItem(word:"hasn't",score:1,autoApply:false),
            SuggestionItem(word:"hasnt",score:0,autoApply:false)
        ])
        XCTAssertEqual(button.currentTitle,"hasn't")
        button.sendActions(for:.touchUpInside)
        XCTAssertEqual(doc.text,"it hasn't ","Different score/UUID is not a different explicit target")
    }

    @MainActor func testCandidateTouchLatchRejectsSameTitleChangedReplacementScope() throws {
        let (board,doc,defaults,suite)=try rig(correct:true)
        defer{defaults.removePersistentDomain(forName:suite)}
        doc.text="it "
        for c in "hasnt" {board.canvasDidTapKey(try key("char_"+String(c)))}
        let button=try XCTUnwrap(board.testStrip.first{$0.currentTitle=="hasn't"})
        button.sendActions(for:.touchDown)
        board.testInstallCandidateSuggestions([
            SuggestionItem(word:"hasn't",score:1,autoApply:false,replacesSuffix:"it hasnt"),
            SuggestionItem(word:"hasnt",score:0,autoApply:false)
        ])
        XCTAssertEqual(button.currentTitle,"hasn't")
        button.sendActions(for:.touchUpInside)
        XCTAssertEqual(doc.text,"it hasnt","An identical title must not broaden the replacement span")
    }

    @MainActor func testCandidateTouchLatchCancelledOrProtectedReleaseIsInert() throws {
        let (board,doc,defaults,suite)=try rig(correct:true)
        defer{defaults.removePersistentDomain(forName:suite)}
        doc.text="it "
        for c in "hasnt" {board.canvasDidTapKey(try key("char_"+String(c)))}
        let button=try XCTUnwrap(board.testStrip.first{$0.currentTitle=="hasn't"})
        button.sendActions(for:.touchDown)
        button.sendActions(for:.touchCancel)
        button.sendActions(for:.touchUpInside)
        XCTAssertEqual(doc.text,"it hasnt")
        button.sendActions(for:.touchDown)
        doc.textContentType = .oneTimeCode
        button.sendActions(for:.touchUpInside)
        XCTAssertEqual(doc.text,"it hasnt")
        XCTAssertTrue(board.testSuggestions.isEmpty)
    }

    @MainActor func testRestingCandidateTouchDoesNotFollowSilentCursorChange() throws {
        let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer{defaults.removePersistentDomain(forName:suite)}
        let local=LocalProfile(defaults)
        local.value.options.showBar=false
        local.value.options.quiet=false
        let board=KeyboardViewController(),doc=Document()
        board.useTestDefaults(defaults);board.testProxy=doc;board.loadViewIfNeeded()
        let button=try XCTUnwrap(board.testAllCandidateControls.first{$0.currentTitle=="I"})
        XCTAssertTrue(board.testSuggestions.isEmpty)
        button.sendActions(for:.touchDown)
        doc.text="unrelated " // same UUID, no delegate notification
        button.sendActions(for:.touchUpInside)
        XCTAssertEqual(doc.text,"unrelated ")
        button.sendActions(for:.touchDown)
        button.sendActions(for:.touchUpInside)
        XCTAssertEqual(doc.text,"unrelated I ")
    }
}

// Reproducible, synthetic two-thumb event stress, calibrated to the
// published development corpus' coarse dwell envelope but deliberately
// oversampling long holds. This is an ordered-delivery test, not physical
// UIKit event synthesis or a human WPM benchmark.
extension ContactScopeTests {
    @MainActor func testSeededTwoThumbEventStress() throws {
        let (board,doc,defaults,suite)=try rig()
        defer {defaults.removePersistentDomain(forName:suite)}
        let canvas=board.testCanvas
        let fingers=[NSObject(),NSObject()]
        let ids=fingers.map { ObjectIdentifier($0) }
        let letters=Array("qwertyuiopasdfghjklzxcvbnm")
        let letterKeys=try letters.map { c in try key("char_"+String(c)) }
        let gaps=[90,100,110,120,130,145,150]
        let holds=[25,38,48,60,104,140,180,220,300,423]
        var rng:UInt64=0x79a4ca5d
        func next(_ count:Int)->Int {
            rng=rng &* 6364136223846793005 &+ 1442695040888963407
            return Int((rng >> 32) % UInt64(count))
        }
        struct Contact {
            let start:Int, end:Int, finger:Int, letter:Int
            let cancelled:Bool
        }
        struct Event {
            let time:Int, order:Int, index:Int
        }
        var total=0, overlaps=0, reverse=0, cancelled=0, events=0
        for trial in 0..<40 {
            doc.documentIdentifier=UUID()
            doc.text=""
            // Literal field and ordinary prose both exercise the real
            // ordered callback; rig disables autocorrect/learning/capitalisation.
            doc.keyboardType=(trial % 2 == 0) ? .URL : .default
            board.textDidChange(nil)
            var busy=[0,0], time=0, contacts=[Contact]()
            for _ in 0..<64 {
                time += gaps[next(gaps.count)]
                let finger=busy[0]<=busy[1] ? 0 : 1
                time=max(time,busy[finger]+1)
                let hold=holds[next(holds.count)],letter=next(letters.count),cancellation=next(13)==0
                for old in contacts where old.end>time {
                    overlaps+=1
                    if old.end>time+hold {reverse+=1}
                }
                contacts.append(Contact(start:time,end:time+hold,finger:finger,letter:letter,cancelled:cancellation))
                busy[finger]=time+hold
                if cancellation {cancelled+=1}
            }
            total+=contacts.count
            var schedule=[Event]()
            for (i,c) in contacts.enumerated() {
                schedule.append(Event(time:c.start,order:1,index:i))
                schedule.append(Event(time:c.end,order:0,index:i))
            }
            schedule.sort { a,b in
                if a.time != b.time {return a.time<b.time}
                if a.order != b.order {return a.order<b.order}
                return a.index<b.index
            }
            var finished=Set<Int>(),active=Set<Int>(),prefix=0,expected=""
            for e in schedule {
                let c=contacts[e.index],id=ids[c.finger]
                if e.order==1 {
                    XCTAssertTrue(active.insert(c.finger).inserted)
                    down(canvas,id,letterKeys[c.letter],Double(trial)*30+1+Double(c.start)/1000)
                } else {
                    XCTAssertNotNil(active.remove(c.finger))
                    if c.cancelled {canvas.simulateContactCancellation(id)}
                    else {canvas.simulateContactUp(id,durationMs:Double(c.end-c.start))}
                    // Immediately duplicated late up/cancel events are inert;
                    // never fabricate an old callback after a touch ID is reused.
                    canvas.simulateContactUp(id,durationMs:Double(c.end-c.start))
                    canvas.simulateContactCancellation(id)
                    finished.insert(e.index)
                    while finished.contains(prefix) {
                        let closed=contacts[prefix]
                        if !closed.cancelled {expected.append(letters[closed.letter])}
                        prefix+=1
                    }
                }
                events+=1
                XCTAssertLessThanOrEqual(active.count,2)
                XCTAssertEqual(doc.text,expected,"Trial \(trial) | contact \(e.index) | phase \(e.order)")
            }
            XCTAssertEqual(prefix,contacts.count)
            XCTAssertTrue(active.isEmpty)
        }
        // The independent schedule generator locks stress cardinalities.
        XCTAssertEqual(total,2560)
        XCTAssertEqual(events,5120)
        XCTAssertEqual(overlaps,1486)
        XCTAssertEqual(reverse,646)
        XCTAssertEqual(cancelled,176)
    }
}

// The final character may remain a known UIKit echo when an explicit
// comma, exclamation, question mark or semicolon is entered. B69 only
// attempted this guarded acknowledgement on Space. Do not generalize Dot.
extension Integration {
    @MainActor private func exercisePunctuationEcho(raw:String,fixed:String,separator:String,accent:Bool=false) async throws {
        let spec=LayoutSpec.loadBundled(),letters=spec.keys(for:.letters)
        let punctuation=try XCTUnwrap(KeyboardPage.allCases.flatMap{spec.keys(for:$0)}.first{$0.label==separator})
        for scenario in 0..<7 {
            let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
            defer {defaults.removePersistentDomain(forName:suite)}
            let local=LocalProfile(defaults)
            local.value.correct=true;local.value.learn=false;local.value.options.capitalize=false
            local.value.options.undo=true
            let board=KeyboardViewController(),doc=Document()
            board.useTestDefaults(defaults);board.testProxy=doc;board.loadViewIfNeeded()
            doc.limit=24;doc.text="a deliberately long chat message it "
            let prefix=doc.text
            func tap(_ id:String)throws {
                board.canvasDidTapKey(try XCTUnwrap(letters.first{$0.id==id}))
            }
            for c in raw.dropLast() {try tap("char_"+String(c))}
            doc.reportsLater=true
            try tap("char_"+String(try XCTUnwrap(raw.last)))
            if scenario==0 || scenario==6 {
                // Punctuation acknowledges the final letter within this
                // insertion, before any subsequent rapid key can arrive.
                doc.onInsert={ [weak doc] value in
                    if value==separator {doc?.acknowledge();doc?.reportsLater=false}
                }
            }
            if accent {board.canvasDidLongPressKey(try XCTUnwrap(letters.first{$0.id=="char_a"}),accent:separator)}
            else {board.canvasDidTapKey(punctuation)}
            if scenario==0 || scenario==6 {
                XCTAssertEqual(doc.text,prefix+fixed+separator,"Immediate acknowledgement on \(separator)")
                if scenario==6 {
                    try tap("backspace")
                    XCTAssertEqual(doc.text,prefix+raw+separator,"Undo must keep the explicit punctuation")
                } else {
                    try tap("char_x")
                    XCTAssertEqual(doc.text,prefix+fixed+separator+"x","Fast following key stays ordered")
                }
            } else {
                XCTAssertEqual(doc.text,prefix+raw+separator,"Literal separator first, no unacknowledged deletion")
                doc.acknowledge();doc.reportsLater=false
                switch scenario {
                case 2: doc.text="unrelated visible prefix "+raw+separator
                case 3: doc.documentIdentifier=UUID()
                case 4: try tap("char_x")
                case 5: doc.isSecureTextEntry=true
                default: break
                }
                await Task.yield()
                try await Task.sleep(nanoseconds:40_000_000)
                let expected:String
                switch scenario {
                case 1: expected=prefix+fixed+separator
                case 2: expected="unrelated visible prefix "+raw+separator
                case 4: expected=prefix+raw+separator+"x"
                default: expected=prefix+raw+separator
                }
                XCTAssertEqual(doc.text,expected,"Punctuation \(separator) scenario \(scenario) must not edit a changed host")
            }
        }
    }
    @MainActor func testCommaBeforeFinalLetterEcho() async throws {
        try await exercisePunctuationEcho(raw:"hasnt",fixed:"hasn't",separator:",")
    }
    @MainActor func testExclamationBeforeFinalLetterEcho() async throws {
        try await exercisePunctuationEcho(raw:"wasnt",fixed:"wasn't",separator:"!")
    }
    @MainActor func testQuestionBeforeFinalLetterEcho() async throws {
        try await exercisePunctuationEcho(raw:"isnt",fixed:"isn't",separator:"?")
    }
    @MainActor func testSemicolonBeforeFinalLetterEcho() async throws {
        try await exercisePunctuationEcho(raw:"dont",fixed:"don't",separator:";")
    }
    @MainActor func testAccentPunctuationBeforeFinalLetterEcho() async throws {
        try await exercisePunctuationEcho(raw:"couldnt",fixed:"couldn't",separator:"!",accent:true)
    }
    @MainActor func testDelayedDotStillPreservesFilenameLiteral() async throws {
        let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer {defaults.removePersistentDomain(forName:suite)}
        let local=LocalProfile(defaults)
        local.value.correct=true;local.value.options.capitalize=false
        let doc=Document(),board=KeyboardViewController()
        board.useTestDefaults(defaults);board.testProxy=doc;board.loadViewIfNeeded()
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        func tap(_ id:String)throws {board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id==id}))}
        for c in "hasn" {try tap("char_"+String(c))}
        doc.reportsLater=true;try tap("char_t");try tap("punct_period")
        XCTAssertEqual(doc.text,"hasnt.")
        doc.acknowledge();doc.reportsLater=false
        for c in "com" {try tap("char_"+String(c))}
        try tap("space")
        try await Task.sleep(nanoseconds:40_000_000)
        XCTAssertEqual(doc.text,"hasnt.com ","Dot can start a literal domain; never run the punctuation echo path on it")
    }
}

extension Integration {
    @MainActor func testPunctuationEchoPreservesLiteralAndExplicitKeep() async throws {
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        for scenario in 0..<5 {
            let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
            defer {defaults.removePersistentDomain(forName:suite)}
            let local=LocalProfile(defaults)
            local.value.correct=scenario != 4;local.value.learn=false;local.value.options.capitalize=false
            if scenario==1 {local.value.pins.insert("hasnt")}
            if scenario==2 {local.value.rejected["hasnt"]="hasn't"}
            let board=KeyboardViewController(),doc=Document()
            if scenario==3 {doc.keyboardType = .URL}
            board.useTestDefaults(defaults);board.testProxy=doc;board.loadViewIfNeeded()
            let prefix=scenario==0 ? "sudo " : "it "
            doc.text=prefix
            func tap(_ id:String)throws {board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id==id}))}
            for c in "hasn" {try tap("char_"+String(c))}
            doc.reportsLater=true;try tap("char_t")
            doc.onInsert={ [weak doc] value in
                if value=="," {doc?.acknowledge();doc?.reportsLater=false}
            }
            try tap("punct_comma")
            await Task.yield()
            try await Task.sleep(nanoseconds:40_000_000)
            XCTAssertEqual(doc.text,prefix+"hasnt,","Protection scenario \(scenario) must remain literal")
        }
    }
}

// A manual seam offer is deliberately outside the automatic decision and
// learning paths. These are original synthetic UI contracts, not the
// source-replayed TSI cases used to establish the research opportunity.
extension Integration {
    @MainActor private func seamRig(learn:Bool=false) throws -> (KeyboardViewController,Document,UserDefaults,String) {
        let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        let p=LocalProfile(defaults)
        p.value.correct=true;p.value.learn=learn
        p.value.options.capitalize=false;p.value.options.adapt=false;p.value.options.undo=true
        p.value.options.mixed=false;p.value.options.suggestions=true
        let board=KeyboardViewController(),doc=Document()
        board.useTestDefaults(defaults);board.testProxy=doc
        board.loadViewIfNeeded();board.testCanvas.frame=CGRect(x:0,y:0,width:428,height:248)
        board.waitForTestEngine()
        return (board,doc,defaults,suite)
    }
    @MainActor private func seamKey(_ id:String)throws->KeySpec {
        try XCTUnwrap(LayoutSpec.loadBundled().keys(for:.letters).first{$0.id==id})
    }
    @MainActor private func seamPoint(_ canvas:KeyboardCanvasView,_ k:KeySpec,marked:Bool)throws->CGPoint {
        let r=k.rect(in:canvas.bounds)
        if !marked {return CGPoint(x:r.midX,y:r.midY)}
        let space=try seamKey("space").rect(in:canvas.bounds)
        return CGPoint(x:r.midX,y:r.maxY+(space.minY-r.maxY)*0.15)
    }
    @MainActor private func seamTap(_ board:KeyboardViewController,_ id:String,marked:Bool=false)throws {
        let canvas=board.testCanvas,k=try seamKey(id),point=try seamPoint(canvas,k,marked:marked)
        XCTAssertEqual(canvas.keyAt(point:point)?.id,id)
        XCTAssertEqual(canvas.isGapSeamContact(k,at:point),marked)
        canvas.deliver(k,at:point)
        board.textDidChange(nil)
    }
    @MainActor private func seamType(_ board:KeyboardViewController,_ raw:String,mark:Int?)throws {
        for (i,ch) in raw.enumerated() {
            try seamTap(board,"char_"+String(ch),marked:mark==i)
        }
    }
    @MainActor private func seamWait(_ board:KeyboardViewController,_ target:String) async throws {
        for _ in 0..<200 {
            if board.testSuggestions.contains(where:{$0.isGapSeam && $0.word==target}) {return}
            try await Task.sleep(nanoseconds:10_000_000)
        }
        XCTFail("Expected explicit gap-seam suggestion "+target)
    }
    @MainActor private func seamSettle(_ board:KeyboardViewController) async throws {
        board.waitForTestEngine()
        try await Task.sleep(nanoseconds:35_000_000)
    }
    @MainActor func testGapSeamOnlyMarksUnadjustedBottomRowVisualGap() throws {
        let (board,_,defaults,suite)=try seamRig()
        defer{defaults.removePersistentDomain(forName:suite)}
        let c=board.testCanvas,b=try seamKey("char_b"),space=try seamKey("space"),dot=try seamKey("punct_period")
        let gap=try seamPoint(c,b,marked:true)
        XCTAssertTrue(c.isGapSeamContact(b,at:gap))
        XCTAssertFalse(c.isGapSeamContact(b,at:try seamPoint(c,b,marked:false)))
        XCTAssertFalse(c.isGapSeamContact(space,at:try seamPoint(c,space,marked:false)))
        XCTAssertFalse(c.isGapSeamContact(dot,at:try seamPoint(c,dot,marked:false)))
        XCTAssertFalse(c.isGapSeamContact(try seamKey("char_g"),at:gap))
        // A gap near m lies outside Space's horizontal bounds.
        let m=try seamKey("char_m")
        XCTAssertFalse(c.isGapSeamContact(m,at:try seamPoint(c,m,marked:true)))
        c.page = .symbols
        XCTAssertFalse(c.isGapSeamContact(b,at:gap))
    }
    @MainActor func testGapSeamSuggestionManualOnlyExactKeySpaceAndUndo() async throws {
        let (board,doc,defaults,suite)=try seamRig()
        defer{defaults.removePersistentDomain(forName:suite)}
        // Fresh authored synthetic positive from the native contract;
        // the literal and canonical choice must remain untouched.
        let raw="howbare",target="how are"
        try seamType(board,raw,mark:3)
        try await seamWait(board,target)
        XCTAssertEqual(doc.text,raw)
        XCTAssertTrue(board.testSuggestions.contains{$0.word==raw})
        XCTAssertFalse(try XCTUnwrap(board.testSuggestions.first{$0.isGapSeam}).autoApply)
        try seamTap(board,"space")
        XCTAssertEqual(doc.text,raw+" ","A Space must not commit a manual seam")
        doc.documentIdentifier=UUID();doc.text="";board.textDidChange(nil)
        try seamType(board,raw,mark:nil);try await seamSettle(board)
        XCTAssertFalse(board.testSuggestions.contains{$0.isGapSeam},"Exact b is never gap intent")
        // Independent fresh profile with learning enabled; the earlier
        // literal Space must not contaminate this explicit-selection control.
        let (review,reviewDoc,reviewDefaults,reviewSuite)=try seamRig(learn:true)
        defer{reviewDefaults.removePersistentDomain(forName:reviewSuite)}
        try seamType(review,raw,mark:3);try await seamWait(review,target)
        let before=LocalProfile(reviewDefaults).value
        let button=try XCTUnwrap(review.testStrip.first{$0.currentTitle==target})
        button.sendActions(for:.touchUpInside)
        XCTAssertEqual(reviewDoc.text,target+" ")
        XCTAssertEqual(LocalProfile(reviewDefaults).value.words,before.words)
        XCTAssertEqual(LocalProfile(reviewDefaults).value.approvedFixes,before.approvedFixes)
        try seamTap(review,"backspace")
        XCTAssertEqual(reviewDoc.text,raw+" ")
        XCTAssertEqual(LocalProfile(reviewDefaults).value.rejected,before.rejected,"Manual seam undo does not teach phrase rejection")
    }
    @MainActor func testGapSeamReverseLiftPreservesRawAndMaskOrder() async throws {
        let (board,doc,defaults,suite)=try seamRig()
        defer{defaults.removePersistentDomain(forName:suite)}
        try seamType(board,"how",mark:nil)
        let c=board.testCanvas,b=try seamKey("char_b"),a=try seamKey("char_a")
        let first=NSObject(),second=NSObject()
        let i=ObjectIdentifier(first),j=ObjectIdentifier(second)
        c.simulateContactDown(i,key:b,at:try seamPoint(c,b,marked:true),timestamp:1)
        c.simulateContactDown(j,key:a,at:try seamPoint(c,a,marked:false),timestamp:1.025)
        c.simulateContactUp(j,durationMs:40)
        XCTAssertEqual(doc.text,"how")
        c.simulateContactUp(i,durationMs:75)
        XCTAssertEqual(doc.text,"howba")
        try seamType(board,"re",mark:nil)
        try await seamWait(board,"how are")
        XCTAssertEqual(doc.text,"howbare")
        try seamTap(board,"space")
        XCTAssertEqual(doc.text,"howbare ")
    }
    @MainActor func testGapSeamBackspaceCursorAndSensitiveFieldDiscardEvidence() async throws {
        let (board,doc,defaults,suite)=try seamRig()
        defer{defaults.removePersistentDomain(forName:suite)}
        try seamType(board,"howb",mark:3);try seamTap(board,"backspace")
        try seamType(board,"bare",mark:nil);try await seamSettle(board)
        XCTAssertEqual(doc.text,"howbare")
        XCTAssertFalse(board.testSuggestions.contains{$0.isGapSeam})
        doc.documentIdentifier=UUID();doc.text="";board.textDidChange(nil)
        try seamType(board,"howbare",mark:3);try await seamWait(board,"how are")
        let held=try XCTUnwrap(board.testStrip.first{$0.currentTitle=="how are"})
        held.sendActions(for:.touchDown)
        doc.keyboardType = .URL
        board.textDidChange(nil)
        held.sendActions(for:.touchUpInside)
        XCTAssertEqual(doc.text,"howbare")
        XCTAssertFalse(board.testSuggestions.contains{$0.isGapSeam})
        doc.keyboardType = .default;doc.documentIdentifier=UUID();doc.text="";board.textDidChange(nil)
        try seamType(board,"howbare",mark:3);try await seamWait(board,"how are")
        let held2=try XCTUnwrap(board.testStrip.first{$0.currentTitle=="how are"})
        held2.sendActions(for:.touchDown)
        doc.text="unrelated"
        held2.sendActions(for:.touchUpInside)
        XCTAssertEqual(doc.text,"unrelated")
    }
    @MainActor func testGapSeamSameTitleSemanticChangeRejectsHeldCandidate() async throws {
        let (board,doc,defaults,suite)=try seamRig()
        defer{defaults.removePersistentDomain(forName:suite)}
        try seamType(board,"howbare",mark:3);try await seamWait(board,"how are")
        let held=try XCTUnwrap(board.testStrip.first{$0.currentTitle=="how are"})
        held.sendActions(for:.touchDown)
        var replacement=board.testSuggestions
        let index=try XCTUnwrap(replacement.firstIndex{$0.word=="how are"})
        replacement[index].isGapSeam=false
        board.testInstallCandidateSuggestions(replacement)
        held.sendActions(for:.touchUpInside)
        XCTAssertEqual(doc.text,"howbare","Same title with different semantic edit cannot inherit an old press")
    }
}

extension Integration {
    @MainActor func testGapSeamMarkerSurvivesPendingSwipeQueue() async throws {
        let (board,doc,defaults,suite)=try seamRig()
        defer{defaults.removePersistentDomain(forName:suite)}
        let c=board.testCanvas
        // Use this test rig's own key lookup; swipeScreen is private to
        // ContactScopeTests, so reproduce its normalised path in this scope.
        let points=try "screen".map{ ch -> CGPoint in
            let k=try seamKey("char_"+String(ch))
            return CGPoint(x:k.cx,y:k.cy)
        }
        board.canvasDidCommitSwipe(points:points,durationMs:500)
        // All letters are queued behind the still-pending swipe; the raw
        // gap evidence must remain attached to the original b contact.
        for (i,ch) in "howbare".enumerated() {
            let k=try seamKey("char_"+String(ch)),p=try seamPoint(c,k,marked:i==3)
            XCTAssertEqual(c.keyAt(point:p)?.id,k.id)
            c.deliver(k,at:p,contactMs:55,startedAt:10+Double(i)*0.1)
        }
        XCTAssertTrue(doc.text.isEmpty)
        for _ in 0..<150 {
            if doc.text.hasSuffix(" howbare") {break}
            try await Task.sleep(nanoseconds:20_000_000)
        }
        XCTAssertTrue(doc.text.hasSuffix(" howbare"),"Queue must preserve the exact tap sequence")
        XCTAssertEqual(board.testGapSeamMask,UInt32(1)<<3)
        try seamTap(board,"space")
        XCTAssertEqual(board.testGapSeamMask,0)
    }

    @MainActor func testGapSeamDelayedAcknowledgementUndoIsSameDocumentOnly() async throws {
        let (board,doc,defaults,suite)=try seamRig(learn:true)
        defer{defaults.removePersistentDomain(forName:suite)}
        try seamType(board,"howbare",mark:3);try await seamWait(board,"how are")
        let before=LocalProfile(defaults).value
        doc.reportsLater=true
        try XCTUnwrap(board.testStrip.first{$0.currentTitle=="how are"}).sendActions(for:.touchUpInside)
        XCTAssertEqual(doc.text,"how are ")
        doc.acknowledge();board.textDidChange(nil)
        doc.reportsLater=false
        try seamTap(board,"backspace")
        XCTAssertEqual(doc.text,"howbare ")
        XCTAssertEqual(LocalProfile(defaults).value.words,before.words)
        XCTAssertEqual(LocalProfile(defaults).value.rejected,before.rejected)
    }
}

extension ContactScopeTests {
    @MainActor private func accessible(_ board:KeyboardViewController,_ label:String)throws->UIAccessibilityElement {
        let canvas=board.testCanvas
        canvas.layoutSubviews()
        return try XCTUnwrap((canvas.accessibilityElements ?? []).compactMap{$0 as? UIAccessibilityElement}.first{$0.accessibilityLabel==label})
    }

    @MainActor func testAccessibilityRetainedKeyCannotCrossSilentDocumentOrTraitChange() throws {
        let (board,first,defaults,suite)=try rig()
        defer{defaults.removePersistentDomain(forName:suite)}
        let old=try accessible(board,"a")
        let second=Document()
        second.text="new"
        board.testProxy=second // UIKit has not announced the handoff yet.
        XCTAssertFalse(old.accessibilityActivate())
        XCTAssertTrue(first.text.isEmpty)
        XCTAssertEqual(second.text,"new")
        let current=try accessible(board,"b")
        XCTAssertTrue(current.accessibilityActivate())
        XCTAssertEqual(second.text,"newb")
        // A same-UUID password trait change invalidates an old spoken key.
        let prose=try accessible(board,"c")
        second.isSecureTextEntry=true
        XCTAssertFalse(prose.accessibilityActivate())
        XCTAssertEqual(second.text,"newb")
        let literal=try accessible(board,"c")
        XCTAssertTrue(literal.accessibilityActivate())
        XCTAssertEqual(second.text,"newbc","Fresh accessible literal keyboard input must still work")
    }

    @MainActor func testAccessibilityRetainedCustomActionCannotCrossDocumentOrPage() throws {
        let (board,first,defaults,suite)=try rig()
        defer{defaults.removePersistentDomain(forName:suite)}
        let canvas=board.testCanvas
        canvas.page = .symbols
        let slash=try accessible(board,"/")
        let previous=try XCTUnwrap(slash.accessibilityCustomActions?.first{$0.name=="Type \\"})
        let next=Document();next.text="other"
        board.testProxy=next
        XCTAssertFalse(try XCTUnwrap(previous.actionHandler)(previous))
        XCTAssertEqual(next.text,"other")
        XCTAssertTrue(first.text.isEmpty)
        let fresh=try accessible(board,"/")
        let action=try XCTUnwrap(fresh.accessibilityCustomActions?.first{$0.name=="Type \\"})
        XCTAssertTrue(try XCTUnwrap(action.actionHandler)(action))
        XCTAssertEqual(next.text,"other\\")
        canvas.page = .letters // No layout yet: old symbol actions must not survive.
        XCTAssertFalse(try XCTUnwrap(action.actionHandler)(action))
        XCTAssertFalse(fresh.accessibilityActivate())
        XCTAssertEqual(next.text,"other\\")
    }

    @MainActor func testAccessibilityStaleShiftAndSameMeaningRelayout() throws {
        let (board,doc,defaults,suite)=try rig()
        defer{defaults.removePersistentDomain(forName:suite)}
        let canvas=board.testCanvas
        let lower=try accessible(board,"q")
        canvas.shiftState=1
        XCTAssertFalse(lower.accessibilityActivate())
        XCTAssertEqual(doc.text,"")
        let upper=try accessible(board,"Q")
        XCTAssertTrue(upper.accessibilityActivate())
        XCTAssertEqual(doc.text,"Q")
        XCTAssertEqual(canvas.shiftState,0)
        XCTAssertFalse(upper.accessibilityActivate())
        let held=try accessible(board,"q")
        let current=try accessible(board,"q")
        // A geometry-only layout has not changed the spoken meaning.
        XCTAssertTrue(held.accessibilityActivate())
        XCTAssertTrue(current.accessibilityActivate())
        XCTAssertEqual(doc.text,"Qqq")
        canvas.page = .symbols
        canvas.page = .letters
        // Returning to the same page is still a new semantic presentation.
        XCTAssertFalse(current.accessibilityActivate())
        XCTAssertEqual(doc.text,"Qqq")
    }
}

extension ContactScopeTests {
    @MainActor func testAccessibilityPresentationInvalidationAndNoTextReadOnLayout() throws {
        let (board,doc,defaults,suite)=try rig()
        defer{defaults.removePersistentDomain(forName:suite)}
        let canvas=board.testCanvas
        let reads=doc.contextReads
        let held=try accessible(board,"a")
        XCTAssertEqual(doc.contextReads,reads,"Accessibility labels need host identity, not text")
        canvas.suspendFeedback()
        XCTAssertFalse(held.accessibilityActivate())
        canvas.resumeFeedback()
        XCTAssertFalse(held.accessibilityActivate(),"A retired presentation cannot become active again")
        XCTAssertTrue(doc.text.isEmpty)
        let current=try accessible(board,"a")
        XCTAssertTrue(current.accessibilityActivate())
        XCTAssertEqual(doc.text,"a")
    }
}

// UIKit's host autocorrection opt-out is independent of literal/sensitive
// input types and independent of explicit word selection or swipe input.
extension ContactScopeTests {
    @MainActor func testHostAutocorrectionOptOutKeepsLiteralAndManualChoice() throws {
        let (board,doc,defaults,suite)=try rig(learn:true,correct:true)
        defer{defaults.removePersistentDomain(forName:suite)}
        let local=LocalProfile(defaults)
        local.value.shortcuts=["omw":"on my way"]
        local.value.rememberFix("receivable","receivables")
        board.useTestDefaults(defaults)
        func type(_ word:String)throws {
            for c in word {board.canvasDidTapKey(try key("char_"+String(c)))}
        }
        func tap(_ id:String)throws {board.canvasDidTapKey(try key(id))}
        for trait in [UITextAutocorrectionType.no,.default,.yes] {
            doc.text="it ";doc.autocorrectionType=trait;board.textDidChange(nil)
            XCTAssertEqual(KeyboardViewController.fieldMode(doc),trait == .no ? .manualProse:.prose)
            try type("hasnt")
            if trait == .no {
                XCTAssertTrue(board.testSuggestions.contains{$0.word=="hasn't" && !$0.autoApply})
                XCTAssertFalse(board.testSuggestions.contains{$0.autoApply})
            }
            try tap("space")
            XCTAssertEqual(doc.text,trait == .no ? "it hasnt ":"it hasn't ")
            XCTAssertTrue(board.testCanvas.swipeEnabled,"The opt-out does not disable explicit swipe input")
        }
        doc.text="";doc.autocorrectionType = .no;board.textDidChange(nil)
        try type("omw");try tap("space")
        XCTAssertEqual(doc.text,"omw ","Automatic shortcuts must not rewrite host opt-out text")
        XCTAssertNil(LocalProfile(defaults).value.words["omw"])
        try type("receivable");try tap("space")
        XCTAssertEqual(doc.text,"omw receivable ","Reviewed fixes are also manual under host opt-out")
        doc.text="it ";board.textDidChange(nil)
        try type("hasnt")
        let choice=try XCTUnwrap(board.testStrip.first{$0.currentTitle=="hasn't"})
        choice.sendActions(for:.touchUpInside)
        XCTAssertEqual(doc.text,"it hasn't ","A deliberate manual correction remains available")
        doc.selectedText="it"
        let snap=try XCTUnwrap(SelectionSnapshot(doc,revision:1))
        doc.autocorrectionType = .yes
        XCTAssertNotEqual(snap,try XCTUnwrap(SelectionSnapshot(doc,revision:1)))
        doc.selectedText=nil
        XCTAssertNotNil(WritingOrigin(doc,revision:1))
    }

    @MainActor func testHostAutocorrectionTraitChangeRetiresOldContactAndRanking() throws {
        let (board,doc,defaults,suite)=try rig(learn:true,correct:true)
        defer{defaults.removePersistentDomain(forName:suite)}
        let canvas=board.testCanvas
        doc.text="it ";board.textDidChange(nil)
        for c in "hasnt" {board.canvasDidTapKey(try key("char_"+String(c)))}
        let old=try XCTUnwrap(board.testStrip.first{$0.currentTitle=="hasn't"})
        old.sendActions(for:.touchDown)
        let a=NSObject(),b=NSObject()
        down(canvas,ObjectIdentifier(a),try key("space"),1)
        let id=doc.documentIdentifier
        doc.autocorrectionType = .no
        canvas.simulateContactUp(ObjectIdentifier(a))
        old.sendActions(for:.touchUpInside)
        XCTAssertEqual(doc.text,"it hasnt")
        XCTAssertEqual(doc.documentIdentifier,id)
        down(canvas,ObjectIdentifier(b),try key("space"),2)
        canvas.simulateContactUp(ObjectIdentifier(b))
        XCTAssertEqual(doc.text,"it hasnt ")
        // Enabling correction cannot retrospectively rewrite a token that
        // was entered under the manual-only host policy.
        for c in "hasnt" {board.canvasDidTapKey(try key("char_"+String(c)))}
        doc.autocorrectionType = .yes
        board.canvasDidTapKey(try key("space"))
        XCTAssertEqual(doc.text,"it hasnt hasnt ")
        for c in "hasnt" {board.canvasDidTapKey(try key("char_"+String(c)))}
        board.canvasDidTapKey(try key("space"))
        XCTAssertEqual(doc.text,"it hasnt hasnt hasn't ")
    }

    @MainActor func testHostAutocorrectionOptOutBlocksDelayedDotAndEchoRepair() async throws {
        let (board,doc,defaults,suite)=try rig(learn:true,correct:true)
        defer{defaults.removePersistentDomain(forName:suite)}
        func type(_ word:String)throws {for c in word {board.canvasDidTapKey(try key("char_"+String(c)))}}
        func tap(_ id:String)throws{board.canvasDidTapKey(try key(id))}
        doc.text="it ";board.textDidChange(nil)
        try type("hasnt");try tap("punct_period")
        XCTAssertEqual(doc.text,"it hasnt.")
        doc.autocorrectionType = .no
        try tap("space")
        XCTAssertEqual(doc.text,"it hasnt. ")
        doc.text="it ";doc.autocorrectionType = .yes;board.textDidChange(nil)
        try type("wasn")
        doc.reportsLater=true
        try tap("char_t")
        doc.onInsert={ [weak doc] value in
            if value==" " {doc?.autocorrectionType = .no;doc?.acknowledge();doc?.reportsLater=false}
        }
        try tap("space")
        doc.onInsert=nil
        doc.acknowledge();doc.reportsLater=false
        try await Task.sleep(nanoseconds:60_000_000)
        XCTAssertEqual(doc.text,"it wasnt ","No late correction can cross a same-UUID opt-out")
        XCTAssertNil(LocalProfile(defaults).value.words["wasnt"])
    }

    @MainActor func testHostAutocorrectionOptOutKeepsFreshSwipeButRetiresOldQueue() async throws {
        let (board,doc,defaults,suite)=try rig(learn:true,correct:true)
        defer{defaults.removePersistentDomain(forName:suite)}
        board.waitForTestEngine()
        let gate=DispatchSemaphore(value:0)
        board.holdTestEngine(gate)
        defer{gate.signal()}
        try swipeScreen(board)
        board.canvasDidTapKey(try key("char_a"))
        XCTAssertEqual(doc.text,"")
        doc.autocorrectionType = .no
        board.canvasDidTapKey(try key("char_b"))
        XCTAssertEqual(doc.text,"b")
        gate.signal()
        try await Task.sleep(nanoseconds:300_000_000)
        XCTAssertEqual(doc.text,"b","Neither old swipe nor queued old literal crosses a host opt-out")
        doc.text="";board.textDidChange(nil)
        try swipeScreen(board)
        for _ in 0..<100 {
            if !doc.text.isEmpty {break}
            try await Task.sleep(nanoseconds:20_000_000)
        }
        XCTAssertFalse(doc.text.isEmpty,"Fresh explicit swipe still decodes when correction is off")
        XCTAssertTrue(board.testCanvas.swipeEnabled)
    }
}

extension ContactScopeTests {
    @MainActor func testHostAutocorrectionOptOutWarmRankingAndProtectedModes() async throws {
        let (board,doc,defaults,suite)=try rig(learn:true,correct:true)
        defer{defaults.removePersistentDomain(forName:suite)}
        for trait in [UITextAutocorrectionType.default,.yes,.no] {
            doc.autocorrectionType=trait
            doc.keyboardType = .URL
            XCTAssertEqual(KeyboardViewController.fieldMode(doc),.literal)
            doc.isSecureTextEntry=true
            XCTAssertEqual(KeyboardViewController.fieldMode(doc),.sensitive)
            doc.isSecureTextEntry=false
            doc.keyboardType = .default
            doc.textContentType = .oneTimeCode
            XCTAssertEqual(KeyboardViewController.fieldMode(doc),.sensitive)
            doc.textContentType=nil
        }
        doc.autocorrectionType = .no
        doc.text="it "
        board.textDidChange(nil)
        board.waitForTestEngine()
        for c in "environmnt" {board.canvasDidTapKey(try key("char_"+String(c)))}
        for _ in 0..<100 {
            if board.testSuggestions.contains(where:{$0.word=="environment"}) {break}
            try await Task.sleep(nanoseconds:20_000_000)
        }
        XCTAssertTrue(board.testSuggestions.contains{$0.word=="environment"},"Warm native correction stays a manual choice")
        XCTAssertFalse(board.testSuggestions.contains{$0.autoApply})
        board.canvasDidTapKey(try key("space"))
        XCTAssertEqual(doc.text,"it environmnt ")
        XCTAssertNil(LocalProfile(defaults).value.words["environmnt"])
    }
}

// Private latency candidate: these are authored queue/geometry probes, not
// device timing, real UITouch samples, Gboard scores or physical WPM.
extension Integration {
    @MainActor func testQueueDrainCompactionRetainsReentrantAndRecycledOrder() {
        let a=NSObject(),b=NSObject(),c=NSObject()
        let first=ObjectIdentifier(a),second=ObjectIdentifier(b),third=ObjectIdentifier(c)
        let sequence=TapSequence()
        var output=[Int]()
        sequence.begin(first)
        for i in 1...1024 {
            sequence.begin(second)
            sequence.finish(second) {output.append(i)}
        }
        sequence.begin(third) // pending suffix must survive compaction
        XCTAssertTrue(output.isEmpty)
        sequence.finish(first) {
            output.append(0)
            sequence.begin(second)
            sequence.finish(second) {output.append(1026)}
        }
        XCTAssertEqual(output,Array(0...1024))
        sequence.finish(third) {output.append(1025)}
        XCTAssertEqual(output,Array(0...1026))
        sequence.finish(first) {output.append(-1)} // unknown late release
        XCTAssertEqual(output,Array(0...1026))

        // Clear inside a callback: old released slots cannot run, new
        // contacts may finish reentrantly but must drain under the new queue.
        sequence.begin(first)
        sequence.begin(second)
        sequence.finish(second) {output.append(-2)}
        sequence.finish(first) {
            output.append(1027)
            sequence.clear()
            sequence.begin(second)
            sequence.finish(second) {output.append(1028)}
        }
        XCTAssertEqual(output,Array(0...1028))
        sequence.clear()
        sequence.begin(third)
        sequence.finish(third) {output.append(1029)}
        XCTAssertEqual(output,Array(0...1029))
    }

    @MainActor func testOffCentreSlowAndExtremelyFastSwipeIntentControl() throws {
        let spec=LayoutSpec.loadBundled(),canvas=KeyboardCanvasView(spec:spec)
        canvas.frame=CGRect(x:0,y:0,width:428,height:248)
        let keys=spec.keys(for:.letters)
        let route=try ["q","e","t","u"].map { id in try XCTUnwrap(keys.first{$0.id=="char_"+id}) }
        let path=route.enumerated().map { i,k in
            CGPoint(x:k.cx+CGFloat(i%2==0 ? 0.009 : -0.009),y:k.cy+CGFloat(i%2==0 ? -0.012 : 0.012))
        }
        for ms in [88.0,540.0] {
            for burst in [false,true] {
                XCTAssertTrue(canvas.isSwipe(path,durationMs:ms,multi:false,key:route[0],burst:burst))
                XCTAssertFalse(canvas.isSwipe(path,durationMs:ms,multi:true,key:route[0],burst:burst))
            }
        }
        XCTAssertFalse(canvas.isSwipe(path,durationMs:45,multi:false,key:route[0],burst:true))
        let origin=path[0]
        let drift=(0...7).map { i in CGPoint(x:origin.x+CGFloat(i)*0.002,y:origin.y+CGFloat(i)*0.001) }
        XCTAssertFalse(canvas.isSwipe(drift,durationMs:88,multi:false,key:route[0],burst:true))
        XCTAssertFalse(canvas.isSwipe(drift,durationMs:540,multi:false,key:route[0],burst:false))
    }
}

extension ContactScopeTests {
    @MainActor func testAdaptiveOffCentreNormalAndRapidReverseRelease() throws {
        let (board,doc,defaults,suite)=try rig()
        defer {defaults.removePersistentDomain(forName:suite)}
        let original=Metrics.shared.value
        defer {Metrics.shared.value=original}
        var learned=LocalCounts()
        learned.accept(Array(repeating:TapPoint(id:"char_w",x:0.3,y:0),count:35))
        Metrics.shared.value=try XCTUnwrap(LocalCounts.read(learned.export))
        let canvas=board.testCanvas
        let e=try key("char_e"),y=try key("char_y")
        let a=NSObject(),b=NSObject()
        let first=ObjectIdentifier(a),second=ObjectIdentifier(b)
        for (index,dwell) in [120.0,45.0].enumerated() {
            doc.documentIdentifier=UUID()
            doc.text=""
            board.textDidChange(nil)
            canvas.options.adapt=true
            let er=e.rect(in:canvas.bounds),yr=y.rect(in:canvas.bounds)
            // Source fixture matches the known safe learned w→e edge bias;
            // the center control must remain the chosen key.
            let edge=CGPoint(x:er.minX+1,y:er.midY)
            let center=CGPoint(x:yr.midX,y:yr.midY)
            let firstKey=try XCTUnwrap(canvas.calibrated(edge))
            let secondKey=try XCTUnwrap(canvas.calibrated(center))
            XCTAssertEqual(firstKey.id,"char_w")
            XCTAssertEqual(secondKey.id,"char_y")
            var expected=""
            for n in 0..<64 {
                let t=Double(index)*30+1+Double(n)*0.2
                canvas.simulateContactDown(first,key:firstKey,at:edge,timestamp:t)
                canvas.simulateContactDown(second,key:secondKey,at:center,timestamp:t+0.01)
                canvas.simulateContactUp(second,durationMs:dwell/2)
                XCTAssertEqual(doc.text,expected)
                canvas.simulateContactUp(first,durationMs:dwell)
                expected+="wy"
                XCTAssertEqual(doc.text,expected)
                canvas.simulateContactUp(first,durationMs:dwell)
                canvas.simulateContactUp(second,durationMs:dwell/2)
                XCTAssertEqual(doc.text,expected)
            }
        }
    }
}
