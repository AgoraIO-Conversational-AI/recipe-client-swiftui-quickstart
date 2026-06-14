import XCTest
@testable import App

final class BackendApiTests: XCTestCase {
    func testGetConfigDecodesEnvelope() async throws {
        StubURLProtocol.handler = { req in
            XCTAssertTrue(req.url!.path.hasSuffix("/get_config"))
            let body = #"{"code":0,"data":{"app_id":"a","token":"t","uid":"123","channel_name":"c","agent_uid":"999"},"msg":"ok"}"#
            return (200, Data(body.utf8))
        }
        let api = BackendApi(baseURL: URL(string: "http://localhost:8000")!, session: StubURLProtocol.session())
        let cfg = try await api.getConfig()
        XCTAssertEqual(cfg.appId, "a"); XCTAssertEqual(cfg.uid, "123"); XCTAssertEqual(cfg.agentUid, "999")
    }
    func testStartAgentReturnsAgentId() async throws {
        StubURLProtocol.handler = { req in
            XCTAssertEqual(req.httpMethod, "POST")
            return (200, Data(#"{"code":0,"data":{"agent_id":"ag-1"},"msg":"ok"}"#.utf8))
        }
        let api = BackendApi(baseURL: URL(string: "http://localhost:8000")!, session: StubURLProtocol.session())
        let id = try await api.startAgent(channelName: "c", rtcUid: 999, userUid: 123)
        XCTAssertEqual(id, "ag-1")
    }
}

final class StubURLProtocol: URLProtocol {
    nonisolated(unsafe) static var handler: ((URLRequest) -> (Int, Data))?
    static func session() -> URLSession {
        let c = URLSessionConfiguration.ephemeral; c.protocolClasses = [StubURLProtocol.self]
        return URLSession(configuration: c)
    }
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for r: URLRequest) -> URLRequest { r }
    override func startLoading() {
        let (code, data) = Self.handler!(request)
        let resp = HTTPURLResponse(url: request.url!, statusCode: code, httpVersion: nil, headerFields: ["Content-Type":"application/json"])!
        client?.urlProtocol(self, didReceive: resp, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data)
        client?.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading() {}
}
