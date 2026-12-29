import XCTest
import Foundation
import UIKit
import UniformTypeIdentifiers
@testable import GlassBoard

private final class GIFMediaStub: URLProtocol {
    static let goodGIF=Data(base64Encoded:"R0lGODlhAgACAIEAAP8AAAAAAAAAAAAAACH/C05FVFNDQVBFMi4wAwEAAAAh+QQACgAAACwAAAAAAgACAAAIBgABCAQQEAAh+QQBCgABACwAAAAAAgACAIEAAP8AAAAAAAAAAAAIBgABCAQQEAA7")!
    override class func canInit(with request:URLRequest)->Bool {true}
    override class func canonicalRequest(for request:URLRequest)->URLRequest {request}
    override func startLoading() {
        guard let url=request.url else {return}
        var status=200
        var data=Self.goodGIF
        var headers=["Content-Type":"image/gif","Content-Length":String(data.count)]
        switch url.lastPathComponent {
        case "large": data=Data(repeating:0,count:4_000_001);headers["Content-Length"]="4000001"
        case "large-preview": data=Data(repeating:0,count:220_001);headers["Content-Length"]="220001"
        case "chunked-preview": data=Data((0..<220_000).map{UInt8($0%251)});headers.removeValue(forKey:"Content-Length")
        case "chunked-over-limit": data=Data(repeating:0,count:220_001);headers.removeValue(forKey:"Content-Length")
        case "wrong-version": data=Data("GIF8xx".utf8);headers["Content-Length"]=String(data.count)
        case "truncated": data=Data(Self.goodGIF.dropLast());headers["Content-Length"]=String(data.count)
        case "header-only": data=Data("GIF89a".utf8);headers["Content-Length"]=String(data.count)
        case "wrong-magic": data=Data("not a gif".utf8);headers["Content-Length"]=String(data.count)
        case "not-image": headers["Content-Type"]="text/plain"
        case "missing-type": headers.removeValue(forKey:"Content-Type")
        case "typed-image": headers["Content-Type"]="Image/GIF; charset=binary"
        case "not-success":status=404
        case "search":
            switch URLComponents(url:url,resolvingAgainstBaseURL:false)?.queryItems?.first?.value {
            case "large":data=Data(repeating:0,count:1_000_001);headers["Content-Length"]="1000001"
            case "quota":status=429
            default:data=Data("{\"data\":[]}".utf8);headers=["Content-Type":"application/json","Content-Length":String(data.count)]
            }
        default:break
        }
        let response=HTTPURLResponse(url:url,statusCode:status,httpVersion:"HTTP/1.1",headerFields:headers)!
        client?.urlProtocol(self,didReceive:response,cacheStoragePolicy:.notAllowed)
        client?.urlProtocol(self,didLoad:data)
        client?.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading() {}
}

final class GIFMediaGuards:XCTestCase {
    func testOverlappingMediaReservationsUseOneBudget() throws {
        let mib=1024*1024
        XCTAssertEqual(gb_gif_reserve(8*mib,0,false),0)
        let preview=gb_gif_reserve(8*mib,20*mib,false)
        XCTAssertNotEqual(preview,0)
        defer {gb_gif_release(preview)}
        let copy=gb_gif_reserve(12*mib,20*mib,false)
        XCTAssertNotEqual(copy,0)
        defer {gb_gif_release(copy)}
        XCTAssertEqual(gb_gif_reserve(8*mib,20*mib,false),0)
        XCTAssertTrue(gb_gif_can_continue(copy,8*mib,16*mib,false))
        XCTAssertFalse(gb_gif_can_continue(copy,8*mib,16*mib-1,false))
    }

    func testPreviewAdmissionRetriesOnlyWhileHeadroomAvailable() async {
        var attempts=0,pauses=0
        let token=await GIFMediaValidation.reservePreview(
            acquire:{attempts+=1;return attempts==3 ? UInt64(42):nil},
            room:{true},pause:{pauses+=1})
        XCTAssertEqual(token,42)
        XCTAssertEqual(attempts,3);XCTAssertEqual(pauses,2)
        attempts=0;pauses=0
        let low=await GIFMediaValidation.reservePreview(
            acquire:{attempts+=1;return nil},
            room:{false},pause:{pauses+=1})
        XCTAssertNil(low);XCTAssertEqual(attempts,1);XCTAssertEqual(pauses,0)
        attempts=0;pauses=0
        let exhausted=await GIFMediaValidation.reservePreview(
            acquire:{attempts+=1;return nil},
            room:{true},pause:{pauses+=1})
        XCTAssertNil(exhausted);XCTAssertEqual(attempts,13);XCTAssertEqual(pauses,12)
        attempts=0
        let cancelled=await GIFMediaValidation.reservePreview(
            acquire:{attempts+=1;return nil},
            room:{true},pause:{throw CancellationError()})
        XCTAssertNil(cancelled);XCTAssertEqual(attempts,1)
    }
    func testMediaAccessAndBoundsWithoutNetwork() async throws {
        let config=URLSessionConfiguration.ephemeral
        config.protocolClasses=[GIFMediaStub.self]
        let service=GeminiFixService(session:URLSession(configuration:config),account:UUID().uuidString)
        let url=URL(string:"https://media.giphy.com/mock/gif")!
        do {_ = try await service.gifBytes(url,access:false);XCTFail("Full Access must be mandatory")}
        catch{XCTAssertEqual(error as? GeminiFixError,.disclosureNotAccepted)}
        do {_ = try await service.gifThumbnailBytes(url,access:false);XCTFail("Full Access must be mandatory")}
        catch{XCTAssertEqual(error as? GeminiFixError,.disclosureNotAccepted)}
        let good=try await service.gifBytes(url,access:true)
        XCTAssertEqual(good,GIFMediaStub.goodGIF)
        let thumbnail=try await service.gifThumbnailBytes(url,access:true)
        XCTAssertEqual(thumbnail,GIFMediaStub.goodGIF)
        let typed=try await service.gifThumbnailBytes(URL(string:"https://media.giphy.com/typed-image")!,access:true)
        XCTAssertEqual(typed,GIFMediaStub.goodGIF)
        let chunked=try await service.gifThumbnailBytes(URL(string:"https://media.giphy.com/chunked-preview")!,access:true)
        XCTAssertEqual(chunked,Data((0..<220_000).map{UInt8($0%251)}))
        for invalid in ["https://media.giphy.com.example.org/gif","https://media.giphy.com/large","https://media.giphy.com/wrong-magic","https://media.giphy.com/wrong-version","https://media.giphy.com/truncated","https://media.giphy.com/header-only","https://media.giphy.com/not-success"] {
            do {_=try await service.gifBytes(URL(string:invalid)!,access:true);XCTFail(invalid)}
            catch{XCTAssertEqual(error as? GeminiFixError,.invalidResponse,invalid)}
        }
        for invalid in ["https://media.giphy.com.example.org/gif","https://media.giphy.com/large-preview","https://media.giphy.com/not-image","https://media.giphy.com/missing-type","https://media.giphy.com/chunked-over-limit"] {
            do {_=try await service.gifThumbnailBytes(URL(string:invalid)!,access:true);XCTFail(invalid)}
            catch{XCTAssertEqual(error as? GeminiFixError,.invalidResponse,invalid)}
        }
    }
    func testSearchResponseAccessBoundAndQuota() async throws {
        let config=URLSessionConfiguration.ephemeral
        config.protocolClasses=[GIFMediaStub.self]
        let service=GeminiFixService(session:URLSession(configuration:config),account:UUID().uuidString)
        let good=URL(string:"https://api.giphy.com/v1/gifs/search?mock=good")!
        do {_ = try await service.gifSearchResponse(good,access:false);XCTFail("Full Access must be mandatory")}
        catch{XCTAssertEqual(error as? GeminiFixError,.disclosureNotAccepted)}
        let response=try await service.gifSearchResponse(good,access:true)
        XCTAssertEqual(response,Data("{\"data\":[]}".utf8))
        for invalid in ["https://api.giphy.com.example.org/v1/gifs/search","https://api.giphy.com/v1/gifs/search?mock=large"] {
            do {_=try await service.gifSearchResponse(URL(string:invalid)!,access:true);XCTFail(invalid)}
            catch{XCTAssertEqual(error as? GeminiFixError,.invalidResponse,invalid)}
        }
        do {_=try await service.gifSearchResponse(URL(string:"https://api.giphy.com/v1/gifs/search?mock=quota")!,access:true);XCTFail("Quota error must be distinct")}
        catch{XCTAssertEqual(error as? GeminiFixError,.quotaExceeded429)}
    }

    func testSearchSkipsIncompleteResultsAndKeepsTitleFallback()throws {
        let valid="https://media1.giphy.com/mock/gif"
        let still="https://media1.giphy.com/mock/still"
        var rows:[Any]=[
            ["id":"first","title":"Reaction","images":["fixed_width":["url":valid],"fixed_width_small_still":["url":still]]],
            ["id":"fallback","images":["fixed_width_small":["url":valid]]],
            ["id":"bad","images":["fixed_width":["url":"https://giphy.com.example.org/no"]]],
            ["id":"duplicate","images":["fixed_width":["url":valid]]],
            ["id":"duplicate","images":["fixed_width":["url":valid]]],
            "malformed row",
            ["id":"missing","images":["fixed_width_small_still":["url":still]]]
        ]
        for i in 0..<12 {rows.append(["id":"item-\(i)","images":["fixed_width":["url":valid]]])}
        let data=try JSONSerialization.data(withJSONObject:["data":rows])
        let result=try GIFResult.decodeSearchResults(data)
        XCTAssertEqual(result.count,8)
        XCTAssertEqual(result.prefix(3).map(\.id),["first","fallback","duplicate"])
        XCTAssertEqual(result.first?.previewURL?.absoluteString,still)
        XCTAssertNil(result[1].previewURL)
        XCTAssertEqual(result[1].title,"GIF")
        XCTAssertEqual(result[1].gifURL.absoluteString,valid)
        XCTAssertThrowsError(try GIFResult.decodeSearchResults(Data("{}".utf8)))
        XCTAssertFalse(GIFResult.allowed(URL(string:"https://media.giphy.com:444/gif")!))
    }

    @MainActor func testRealGIFContainerAndPreviewValidation()throws {
        let valid=GIFMediaStub.goodGIF
        XCTAssertTrue(GIFMediaValidation.validGIF(valid))
        XCTAssertNotNil(GIFMediaValidation.previewSource(valid))
        XCTAssertFalse(GIFMediaValidation.validGIF(Data(valid.dropLast())))
        XCTAssertFalse(GIFMediaValidation.validGIF(Data("GIF89a".utf8)))
        XCTAssertNil(GIFMediaValidation.previewSource(Data("GIF89a".utf8)))
        let suite=UUID().uuidString
        let defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer {defaults.removePersistentDomain(forName:suite)}
        let store=LocalClipboardStore(defaults:defaults)
        defer {store.loadSnippets().forEach {store.deleteItem(id:$0.id)}}
        XCTAssertNil(store.captureGIFOnTap(hasFullAccess:false))
        XCTAssertNil(store.saveEncodedImage(Data(valid.dropLast())))
        let saved=try XCTUnwrap(store.saveEncodedImage(valid))
        XCTAssertTrue(saved.imageFilename?.hasSuffix(".gif")==true)
        XCTAssertNotNil(store.thumbnail(saved))
    }

    @MainActor func testIdenticalGIFCapturePreservesLocalPinAndFolder()throws {
        let suite=UUID().uuidString
        let defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer {defaults.removePersistentDomain(forName:suite)}
        var clock=Date(timeIntervalSince1970:100_000)
        let store=LocalClipboardStore(defaults:defaults,now:{clock})
        defer {store.loadSnippets().forEach {store.deleteItem(id:$0.id)}}
        let bytes=GIFMediaStub.goodGIF
        let first=try XCTUnwrap(store.saveEncodedImage(bytes))
        XCTAssertEqual(first.imageDigest?.count,64)
        XCTAssertTrue(first.isGIF)
        store.move(first.id,to:"Personal")
        store.togglePin(id:first.id)
        clock=clock.addingTimeInterval(3600)
        let second=try XCTUnwrap(store.saveEncodedImage(bytes))
        XCTAssertEqual(first.id,second.id)
        XCTAssertEqual(first.imageFilename,second.imageFilename)
        XCTAssertEqual(first.imageDigest,second.imageDigest)
        XCTAssertEqual(second.folder,"Personal")
        XCTAssertTrue(second.pinned)
        XCTAssertEqual(second.createdAt,clock)
        XCTAssertEqual(store.loadSnippets().count,1)
        XCTAssertNotNil(store.thumbnail(second))
        // Older clipboard metadata remains readable without a digest key.
        let legacy=ClipboardSnippet(kind:.image,imageFilename:UUID().uuidString+".gif")
        let encoded=try JSONEncoder().encode(legacy)
        var legacyJSON=try XCTUnwrap(JSONSerialization.jsonObject(with:encoded) as? [String:Any])
        legacyJSON.removeValue(forKey:"imageDigest")
        let decoded=try JSONDecoder().decode(ClipboardSnippet.self,from:JSONSerialization.data(withJSONObject:legacyJSON))
        XCTAssertNil(decoded.imageDigest)
        XCTAssertTrue(decoded.isGIF)
        XCTAssertTrue(LocalClipboardStore.matches(second,"Pinned","gif"))
    }
    @MainActor func testSavedMediaSharesOnlineBudgetWithoutChangingLocalItems() throws {
        let suite=UUID().uuidString
        let defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer {defaults.removePersistentDomain(forName:suite)}
        let store=LocalClipboardStore(defaults:defaults)
        defer {store.loadSnippets().forEach{store.deleteItem(id:$0.id)}}
        let bytes=GIFMediaStub.goodGIF
        let saved=try XCTUnwrap(store.saveEncodedImage(bytes))
        store.togglePin(id:saved.id)
        store.move(saved.id,to:"Personal")
        let before=store.loadSnippets()
        let mib=1024*1024
        var tokens=[UInt64]()
        defer {tokens.forEach{gb_gif_release($0)}}
        for _ in 0..<16 {
            let token=gb_gif_reserve(8*mib,0,true)
            XCTAssertNotEqual(token,0)
            if token != 0 {tokens.append(token)}
        }
        XCTAssertEqual(tokens.count,16)
        XCTAssertNil(store.thumbnail(saved))
        XCTAssertNil(store.saveEncodedImage(bytes))
        XCTAssertNil(store.captureGIFOnTap(hasFullAccess:true))
        XCTAssertFalse(store.copyImageToPasteboard(saved,hasFullAccess:true))
        XCTAssertEqual(store.loadSnippets(),before)
        tokens.forEach{gb_gif_release($0)};tokens=[]
        XCTAssertNotNil(store.thumbnail(saved))
        let refreshed=try XCTUnwrap(store.saveEncodedImage(bytes))
        XCTAssertEqual(refreshed.id,saved.id)
        XCTAssertTrue(refreshed.pinned)
        XCTAssertEqual(refreshed.folder,"Personal")
        XCTAssertNil(store.thumbnail(saved,reservation:0))
    }

    @MainActor func testLocalMediaOversizeCacheFileAndFailedDecodeReleaseAdmission() throws {
        let suite=UUID().uuidString
        let defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer {defaults.removePersistentDomain(forName:suite)}
        let store=LocalClipboardStore(defaults:defaults)
        defer {store.loadSnippets().forEach{store.deleteItem(id:$0.id)}}
        let bytes=GIFMediaStub.goodGIF
        let saved=try XCTUnwrap(store.saveEncodedImage(bytes))
        let caches=FileManager.default.urls(for:.cachesDirectory,in:.userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let name=try XCTUnwrap(saved.imageFilename)
        let path=caches.appendingPathComponent("GlassBoardClipboardImages",isDirectory:true).appendingPathComponent(name)
        try Data(repeating:0,count:4_000_001).write(to:path,options:.atomic)
        XCTAssertNil(store.thumbnail(saved))
        XCTAssertFalse(store.copyImageToPasteboard(saved,hasFullAccess:true))
        for _ in 0..<40 {
            XCTAssertNil(store.saveEncodedImage(Data("GIF89a".utf8)))
            XCTAssertNil(store.thumbnail(saved))
        }
        // Re-capture repairs the bounded, corrupt cache entry, preserving ID.
        let refreshed=try XCTUnwrap(store.saveEncodedImage(bytes))
        XCTAssertEqual(refreshed.id,saved.id)
        XCTAssertNotNil(store.thumbnail(refreshed))
        let mib=1024*1024
        var tokens=[UInt64]()
        defer {tokens.forEach{gb_gif_release($0)}}
        for _ in 0..<16 {
            let token=gb_gif_reserve(8*mib,0,true)
            XCTAssertNotEqual(token,0)
            if token != 0 {tokens.append(token)}
        }
        XCTAssertEqual(tokens.count,16)
    }

    func testForegroundCaptureCannotSaveGIFOrItsStillRepresentation() {
        let types:Set<String>=[UTType.gif.identifier,UTType.png.identifier,UTType.jpeg.identifier]
        XCTAssertEqual(LocalClipboardStore.preferredCaptureType(types,allowGIF:true),UTType.gif)
        XCTAssertNil(LocalClipboardStore.preferredCaptureType(types,allowGIF:false))
        XCTAssertEqual(LocalClipboardStore.preferredCaptureType([UTType.png.identifier],allowGIF:false),UTType.png)
        XCTAssertNil(LocalClipboardStore.preferredCaptureType([UTType.plainText.identifier],allowGIF:false))
    }

    @MainActor func testExplicitPagingAndAttributionAsset()throws {
        let row:[String:Any]=["id":"one","images":["fixed_width":["url":"https://media.giphy.com/mock/gif"]]]
        let rows:[Any]=[row,"malformed provider row"]
        let first=try JSONSerialization.data(withJSONObject:["data":rows,"pagination":["offset":0,"count":8,"total_count":17]])
        let page=try GIFSearchPage.decode(first,requestedOffset:0)
        XCTAssertEqual(page.items.count,1)
        XCTAssertEqual(page.nextOffset,8)
        let second=try GIFSearchPage.decode(first,requestedOffset:8)
        XCTAssertEqual(second.offset,8)
        XCTAssertEqual(second.nextOffset,16)
        let final=try GIFSearchPage.decode(first,requestedOffset:16)
        XCTAssertNil(final.nextOffset)
        XCTAssertNil(try GIFSearchPage.decode(first,requestedOffset:4999).nextOffset)
        XCTAssertThrowsError(try GIFSearchPage.decode(first,requestedOffset:5000))
        let malformedPagination=try JSONSerialization.data(withJSONObject:["data":rows,"pagination":"unavailable"])
        XCTAssertEqual(try GIFSearchPage.decode(malformedPagination,requestedOffset:0).items.count,1)
        XCTAssertNotNil(UIImage(named:"PoweredByGIPHY"))
    }

}

extension GIFMediaGuards {
    @MainActor func testDrawerHistoryReadsOnlyVisibleScopeAndGIFRetainsOnlyGIFs() {
        let text=ClipboardSnippet(text:String(repeating:"x",count:8192))
        let still=ClipboardSnippet(kind:.image,imageFilename:"still.png")
        let gif=ClipboardSnippet(kind:.image,imageFilename:"saved.GIF",pinned:true)
        let list=[text,still,gif]
        let modes:[KeyboardDrawerMode]=[.tools,.personal,.gif,.fix,.settings,.none,.clipboard,.emojiAndGif,.translate]
        var reads=0
        for mode in modes {
            for showGIF in [false,true] {
                for access in [false,true] {
                    let scope=DrawerHistoryScope.resolve(mode:mode,showGIFTab:showGIF,hasFullAccess:access)
                    let before=reads
                    let result=scope.read {reads+=1;return list}
                    if mode == .clipboard {
                        XCTAssertEqual(result,list)
                        XCTAssertEqual(reads,before+1)
                    } else if access && (mode == .gif || (mode == .emojiAndGif && showGIF)) {
                        XCTAssertEqual(result,[gif])
                        XCTAssertEqual(reads,before+1)
                    } else {
                        XCTAssertTrue(result.isEmpty)
                        XCTAssertEqual(reads,before,"Hidden, tools, translations and plain emoji must not decode history")
                    }
                }
            }
        }
    }
}
