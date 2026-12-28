import XCTest
import Combine
@testable import GlassBoard

final class ProfileRestoreTests:XCTestCase {
    private func localPersonal()->Profile {
        var p=Profile()
        p.words=["nawab":4,"khan":3];p.pins=["nawab"]
        p.pairs=["hello nawab":2]
        p.rejected=["hasnt":"has"]
        p.approvedFixes=["recieve":"receive"]
        p.pendingChoices=["statio":"station"]
        p.swipeChoices=["make":Profile.Override(replacement:"major",count:2)]
        p.shortcuts=["omw":"on my way"]
        return p
    }
    private func code(_ p:Profile)throws->String {
        "GB3-"+(try JSONEncoder().encode(p)).base64EncodedString()
    }
    private func checkPersonal(_ actual:Profile,_ old:Profile,file:StaticString=#filePath,line:UInt=#line) {
        XCTAssertEqual(actual.words,old.words,file:file,line:line)
        XCTAssertEqual(actual.pins,old.pins,file:file,line:line)
        XCTAssertEqual(actual.pairs,old.pairs,file:file,line:line)
        XCTAssertEqual(actual.rejected,old.rejected,file:file,line:line)
        XCTAssertEqual(actual.approvedFixes,old.approvedFixes,file:file,line:line)
        XCTAssertEqual(actual.pendingChoices,old.pendingChoices,file:file,line:line)
        XCTAssertEqual(actual.swipeChoices,old.swipeChoices,file:file,line:line)
        XCTAssertEqual(actual.shortcuts,old.shortcuts,file:file,line:line)
    }

    @MainActor func testSettingsRestorePublishesOnceAndNeverReplacesPersonalState() throws {
        let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer{defaults.removePersistentDomain(forName:suite)}
        let profile=LocalProfile(defaults),old=localPersonal()
        profile.value=old
        var incoming=Profile()
        incoming.preset = .tall
        incoming.options.period=false
        incoming.words=["foreign":3];incoming.pins=["foreign"]
        incoming.pairs=["hello foreign":2]
        incoming.rejected=["wrogn":"wrong"]
        incoming.approvedFixes=["thier":"their"]
        incoming.pendingChoices=["definately":"definitely"]
        incoming.swipeChoices=["address":Profile.Override(replacement:"result",count:2)]
        incoming.shortcuts=["new":"new message"]
        var publications=[Profile]()
        let observation=profile.$value.dropFirst().sink{publications.append($0)}
        defer{observation.cancel()}
        XCTAssertTrue(profile.restoreSettings(try code(incoming)))
        XCTAssertEqual(profile.value.preset,.tall)
        XCTAssertFalse(profile.value.options.period)
        XCTAssertEqual(publications.count,1,"Do not publish an intermediate imported/empty learning state")
        checkPersonal(profile.value,old)
        for value in publications {checkPersonal(value,old)}
        // A genuine app settings export remains free of all personal fields.
        let exported=StyleFile(profile.value).code
        let serialized=try XCTUnwrap(Data(base64Encoded:String(exported.dropFirst(4))))
        let clean=try JSONDecoder().decode(Profile.self,from:serialized)
        checkPersonal(clean,Profile())
    }

    @MainActor func testAppearanceReloadWithoutSharedLearningFileKeepsReviewedChoices() throws {
        let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer{defaults.removePersistentDomain(forName:suite)}
        let folder=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString,isDirectory:true)
        try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true)
        defer{try? FileManager.default.removeItem(at:folder)}
        let path=folder.appendingPathComponent("Appearance.json"),old=localPersonal()
        defaults.set(try JSONEncoder().encode(old),forKey:"gb.profile.v3")
        var appearance=Profile();appearance.preset = .reference
        try JSONEncoder().encode(appearance).write(to:path,options:.atomic)
        XCTAssertFalse(FileManager.default.fileExists(atPath:path.appendingPathExtension("learning").path))
        let restored=LocalProfile(defaults,snapshot:path)
        XCTAssertEqual(restored.value.preset,.reference)
        checkPersonal(restored.value,old)
    }

    @MainActor func testFullImportStillReplacesProfileButRejectsUnboundedPendingChoices() throws {
        let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer{defaults.removePersistentDomain(forName:suite)}
        let profile=LocalProfile(defaults)
        profile.value=localPersonal()
        var incoming=Profile();incoming.preset = .tall
        var choices=[String:String]()
        for i in 0..<676 {
            let suffix=String(UnicodeScalar(97+i/26)!)+String(UnicodeScalar(97+i%26)!)
            let key="choice"+suffix
            if Profile.validFix(key,"repair"){choices[key]="repair"}
            if choices.count==129{break}
        }
        XCTAssertEqual(choices.count,129)
        incoming.pendingChoices=choices
        let before=profile.value
        XCTAssertFalse(profile.restore(try code(incoming)))
        XCTAssertEqual(profile.value,before)
        incoming.pendingChoices=nil
        XCTAssertTrue(profile.restore(try code(incoming)))
        XCTAssertEqual(profile.value.preset,.tall)
        checkPersonal(profile.value,Profile())
    }
}
