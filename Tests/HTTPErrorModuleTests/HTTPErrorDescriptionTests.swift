// Each test is self-contained: it builds its own request, response and URL and states its own
// expectations, so it can be copied into another file and still run.

import Foundation
import HTTPErrorModule
import HTTPTypes
import Testing

@Suite("Descriptions leave out user data")
struct HTTPErrorDescriptionTests {
    @Test("An HTTPClientError's description holds none of the tokens in its path, query, header fields, body or URL")
    func clientDescriptionLeavesOutTokens() throws {
        let pathToken = "path-token-6c1f"
        let queryToken = "query-token-9a2e"
        let requestHeaderToken = "request-header-token-3b7d"
        let responseHeaderToken = "response-header-token-5e0a"
        let bodyToken = "body-token-8d4c"
        let url = try #require(URL(string: "https://example.com/users/\(pathToken)?access_token=\(queryToken)"))
        let request = HTTPRequest(method: .get, url: url, headerFields: [.authorization: "Bearer \(requestHeaderToken)"])
        let response = HTTPResponse(status: .notFound, headerFields: [.setCookie: "session=\(responseHeaderToken)"])
        let data = Data(#"{"detail":"no user \#(bodyToken)"}"#.utf8)
        let expectedLeaks: [String] = []

        let sut = try HTTPClientError(request: request, response: response, data: data, url: url)
        let actual = [pathToken, queryToken, requestHeaderToken, responseHeaderToken, bodyToken].filter { sut.description.contains($0) }

        #expect(actual == expectedLeaks)
    }

    @Test("An HTTPServerError's description holds none of the tokens in its path, query, header fields, body or URL")
    func serverDescriptionLeavesOutTokens() throws {
        let pathToken = "path-token-2f8b"
        let queryToken = "query-token-7c1d"
        let requestHeaderToken = "request-header-token-4a9e"
        let responseHeaderToken = "response-header-token-0b3f"
        let bodyToken = "body-token-6e2a"
        let url = try #require(URL(string: "https://example.com/accounts/\(pathToken)?api_key=\(queryToken)"))
        let request = HTTPRequest(method: .post, url: url, headerFields: [.cookie: "session=\(requestHeaderToken)"])
        let response = HTTPResponse(status: .serviceUnavailable, headerFields: [.wwwAuthenticate: "Bearer realm=\"\(responseHeaderToken)\""])
        let data = Data("account \(bodyToken) is locked for maintenance".utf8)
        let expectedLeaks: [String] = []

        let sut = try HTTPServerError(request: request, response: response, data: data, url: url)
        let actual = [pathToken, queryToken, requestHeaderToken, responseHeaderToken, bodyToken].filter { sut.description.contains($0) }

        #expect(actual == expectedLeaks)
    }

    @Test("A GET answered with 404 describes itself exactly as HTTPClientError(404, GET)")
    func getNotFoundDescription() throws {
        let url = try #require(URL(string: "https://example.com/users/42?email=ada@example.com"))
        let request = HTTPRequest(method: .get, url: url)
        let response = HTTPResponse(status: .notFound)
        let expected: String = "HTTPClientError(404, GET)"

        let actual = try HTTPClientError(request: request, response: response, data: Data("no such user".utf8), url: url).description

        #expect(actual == expected)
    }

    @Test("Interpolating a thrown error gives its description and nothing from the request")
    func interpolationOfThrownError() throws {
        let url = try #require(URL(string: "https://example.com/orders/secret-order-77"))
        let request = HTTPRequest(method: .delete, url: url)
        let response = HTTPResponse(status: .badGateway)
        let expected: String = "HTTPServerError(502, DELETE)"

        let sut = try HTTPServerError(request: request, response: response, data: Data(), url: url)
        let actual = "\(sut)"

        #expect(actual == expected)
    }

    @Test("A named constant, which has no request, describes itself by type and code", arguments: [
        (HTTPClientError.notFound.description, "HTTPClientError(404)"),
        (HTTPServerError.serviceUnavailable.description, "HTTPServerError(503)"),
    ])
    func constantDescription(actual: String, expected: String) {
        #expect(actual == expected)
    }
}
