import XCTest
import Foundation
@testable import GlassBoard

private final class GIFMediaStub: URLProtocol {
    override class func canInit(with request:URLRequest)->Bool {true}
    override class func canonicalRequest(for request:URLRequest)->URLRequest {request}
    override func startLoading() {
        guard let url=request.url else {return}
        var status=200
        var data=Data("GIF89a".utf8)
        var headers=["Content-Type":"image/gif","Content-Length":String(data.count)]
        switch url.lastPathComponent {
        case "large": data=Data(repeating:0,count:4_000_001);headers["Content-Length"]="4000001"
        case "large-preview": data=Data(repeating:0,count:220_001);headers["Content-Length"]="220001"
        case "wrong-version": data=Data("GIF8xx".utf8);headers["Content-Length"]=String(data.count)
        case "wrong-magic": data=Data("not a gif".utf8);headers["Content-Length"]=String(data.count)
        case "not-image": headers["Content-Type"]="text/plain"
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
        XCTAssertEqual(good,Data("GIF89a".utf8))
        let thumbnail=try await service.gifThumbnailBytes(url,access:true)
        XCTAssertEqual(thumbnail,Data("GIF89a".utf8))
        for invalid in ["https://media.giphy.com.example.org/gif","https://media.giphy.com/large","https://media.giphy.com/wrong-magic","https://media.giphy.com/wrong-version","https://media.giphy.com/not-success"] {
            do {_=try await service.gifBytes(URL(string:invalid)!,access:true);XCTFail(invalid)}
            catch{XCTAssertEqual(error as? GeminiFixError,.invalidResponse,invalid)}
        }
        for invalid in ["https://media.giphy.com.example.org/gif","https://media.giphy.com/large-preview","https://media.giphy.com/not-image"] {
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

}
