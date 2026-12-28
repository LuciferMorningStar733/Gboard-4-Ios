import XCTest
@testable import GlassBoard

final class PersonalStateParityTests:XCTestCase {
    func testCanonicalFoldedPersonalEntryKeepsExplicitPinAndStableTieOrder() throws {
        var p=Profile()
        p.words=["Zaphyron":4,"zaphyron":250,"ZAPHYRON":8,"receive":9,"Receive":9]
        p.pins=["Zaphyron"]
        let entries=p.nativePersonalEntries()
        let pin=try XCTUnwrap(entries.first{$0.word.lowercased()=="zaphyron"})
        XCTAssertEqual(pin.word,"Zaphyron")
        XCTAssertTrue(pin.pinned)
        XCTAssertEqual(pin.acceptance,2)
        XCTAssertEqual(entries.first{$0.word.lowercased()=="receive"}?.word,"Receive")
        // A high-count unpinned case variant must not unpin the chosen spelling.
        let prior=p.words["zaphyron"]
        p.observe("zaphyron",after:"the")
        XCTAssertNil(p.changedNativePersonalEntry(for:"zaphyron",previousCount:prior))
        // Saturated counters with the same spelling/pin don't require a job.
        let before=p.words["Receive"]
        p.observe("Receive",after:"the")
        XCTAssertNil(p.changedNativePersonalEntry(for:"Receive",previousCount:before))
    }

    @MainActor func testLiveLearningAndRestoredProfileHaveIdenticalNativeRanking() throws {
        var p=Profile()
        p.words=["Zaphyron":3,"zaphyron":4,"receive":3]
        p.pins=["Zaphyron"]
        let live=OfflineEngineWrapper(),restored=OfflineEngineWrapper()
        live.configure(p)
        _=live.suggestSync(token:"ready")
        func assertEqualRanks(_ raw:String,_ ctx:String,file:StaticString=#filePath,line:UInt=#line) {
            let a=live.suggestSync(token:raw,prevWord:ctx),b=restored.suggestSync(token:raw,prevWord:ctx)
            XCTAssertEqual(a.map{$0.word},b.map{$0.word},file:file,line:line)
            XCTAssertEqual(a.map{$0.score},b.map{$0.score},file:file,line:line)
            XCTAssertEqual(a.map{$0.autoApply},b.map{$0.autoApply},file:file,line:line)
        }
        for i in 0..<18 {
            for word in ["receive","Zaphyron","zaphyron","nawab"] {
                let prior=p.words[word]
                p.observe(word,after:"the",explicit:i%3==0)
                if let entry=p.changedNativePersonalEntry(for:word,previousCount:prior){live.updateLearnedWord(entry)}
            }
            // Reconfigure from exactly the persisted profile, never from
            // the live native process-local counters.
            restored.configure(p)
            _=restored.suggestSync(token:"ready")
            for raw in ["rec","recieve","receiv","zaph","zaphyron","zaphyrom","naw","nawa"] {
                for ctx in ["","the","we need"] {assertEqualRanks(raw,ctx)}
            }
        }
        let pinned=try XCTUnwrap(p.nativePersonalEntries().first{$0.word.lowercased()=="zaphyron"})
        XCTAssertEqual(pinned.word,"Zaphyron")
        XCTAssertTrue(pinned.pinned)
        XCTAssertEqual(pinned.acceptance,7)
    }
}
