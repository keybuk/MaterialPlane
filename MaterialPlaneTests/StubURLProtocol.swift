//
//  StubURLProtocol.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/24/26.
//

import Foundation
import Synchronization

/// URL protocol that answers requests from the responses a test gives it, so that no test reaches the network.
///
/// Tests run at the same time and share the protocol, so each test stubs URLs of its own, such as on a host named with
/// a `UUID`.
final class StubURLProtocol: URLProtocol {
    /// Responses still to give and requests received, by URL.
    private static let stubs = Mutex<[URL: Stub]>([:])

    /// Returns the requests received for a URL.
    /// - Parameter url: URL that was stubbed.
    /// - Returns: Requests in the order they were received.
    static func requests(for url: URL) -> [URLRequest] {
        stubs.withLock { $0[url]?.requests ?? [] }
    }

    /// Answer the requests for a URL.
    /// - Parameters:
    ///   - url: URL to answer.
    ///   - responses: Responses to give in order, the last of which also answers every later request.
    static func stub(_ url: URL, _ responses: Response...) {
        stubs.withLock { $0[url] = Stub(responses: responses) }
    }

    /// Returns a session whose requests are answered by the protocol.
    /// - Returns: Session that keeps nothing between requests.
    static func urlSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return URLSession(configuration: configuration)
    }

    override class func canInit(with _: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        guard let url = request.url else {
            client?.urlProtocol(self, didFailWithError: URLError(.badURL))
            return
        }

        let stubbed: Response? = Self.stubs.withLock { stubs in
            guard var stub = stubs[url] else { return nil }

            stub.requests.append(request)
            let response = stub.responses.count > 1 ? stub.responses.removeFirst() : stub.responses.first
            stubs[url] = stub

            return response
        }

        guard let stubbed else {
            client?.urlProtocol(self, didFailWithError: URLError(.cannotConnectToHost))
            return
        }

        var headers = stubbed.headers
        headers["Content-Length"] = "\(stubbed.body.count)"
        guard let response = HTTPURLResponse(
            url: url,
            statusCode: stubbed.statusCode,
            httpVersion: "HTTP/1.1",
            headerFields: headers,
        ) else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }

        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: stubbed.body)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

extension StubURLProtocol {
    /// Response to give to a request.
    struct Response: Sendable {
        /// Status of the response.
        var statusCode = 200

        /// Headers of the response, to which the length of the body is added.
        var headers: [String: String] = [:]

        /// Body of the response.
        var body = Data()
    }
}

extension StubURLProtocol {
    /// Responses still to give for a URL, and the requests received for it.
    private struct Stub: Sendable {
        /// Responses to give in order, the last of which is never removed.
        var responses: [Response]

        /// Requests received, in order.
        var requests: [URLRequest] = []
    }
}
