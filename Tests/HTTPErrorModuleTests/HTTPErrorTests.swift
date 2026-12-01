// Each test is self-contained: it declares its own conforming error type and states its own
// expectations, so it can be copied into another file and still run.

import Foundation
import HTTPErrorModule
import HTTPTypes
import Testing

@Suite("HTTPError: catching and description")
struct HTTPErrorTests {
    @Test("A thrown conforming error is caught as any HTTPError and keeps its status")
    func caughtAsAnyHTTPError() {
        struct Throttled: HTTPError {
            let status: HTTPResponse.Status
            let request: HTTPRequest?
            let response: HTTPResponse?
            let data: Data?
            let url: URL?
        }
        let expected: HTTPResponse.Status = .tooManyRequests
        func send() throws {
            throw Throttled(status: expected, request: nil, response: HTTPResponse(status: expected), data: nil, url: nil)
        }
        var actual: HTTPResponse.Status?

        do {
            try send()
        } catch let error as any HTTPError {
            actual = error.status
        } catch {
            Issue.record("caught \(error) as something other than an HTTPError")
        }

        #expect(actual == expected)
    }

    @Test("A thrown HTTPClientError and a thrown HTTPServerError are both caught as any HTTPError, keeping their status")
    func caughtBothClassesAsAnyHTTPError() throws {
        let url = try #require(URL(string: "https://example.com/users/1"))
        let request = HTTPRequest(method: .get, url: url)
        let data = Data("failed".utf8)
        let expected: [HTTPResponse.Status] = [.notFound, .serviceUnavailable]
        let clientError = try HTTPClientError(request: request, response: HTTPResponse(status: .notFound), data: data, url: url)
        let serverError = try HTTPServerError(request: request, response: HTTPResponse(status: .serviceUnavailable), data: data, url: url)
        func caughtStatus(of thrown: any Error) -> HTTPResponse.Status? {
            do {
                throw thrown
            } catch let error as any HTTPError {
                return error.status
            } catch {
                return nil
            }
        }

        let actual = [caughtStatus(of: clientError), caughtStatus(of: serverError)]

        #expect(actual == expected)
    }

    @Test("A value with a request describes itself as its type, status code and method")
    func descriptionWithRequest() {
        struct Throttled: HTTPError {
            let status: HTTPResponse.Status
            let request: HTTPRequest?
            let response: HTTPResponse?
            let data: Data?
            let url: URL?
        }
        let request = HTTPRequest(method: .get, scheme: "https", authority: "example.com", path: "/users")
        let sut = Throttled(status: .tooManyRequests, request: request, response: HTTPResponse(status: .tooManyRequests), data: nil, url: nil)
        let expected: String = "Throttled(429, GET)"

        let actual = sut.description

        #expect(actual == expected)
    }

    @Test("A value without a request describes itself as its type and status code alone")
    func descriptionWithoutRequest() {
        struct Missing: HTTPError {
            let status: HTTPResponse.Status
            let request: HTTPRequest?
            let response: HTTPResponse?
            let data: Data?
            let url: URL?
        }
        let sut = Missing(status: .notFound, request: nil, response: nil, data: nil, url: nil)
        let expected: String = "Missing(404)"

        let actual = sut.description

        #expect(actual == expected)
    }

    @Test("The lowest client error and the highest server error status describe themselves by code", arguments: [
        (400, HTTPRequest.Method.post, "Failed(400, POST)"),
        (599, HTTPRequest.Method.delete, "Failed(599, DELETE)"),
    ])
    func descriptionAtBoundaries(code: Int, method: HTTPRequest.Method, expected: String) {
        struct Failed: HTTPError {
            let status: HTTPResponse.Status
            let request: HTTPRequest?
            let response: HTTPResponse?
            let data: Data?
            let url: URL?
        }
        let request = HTTPRequest(method: method, scheme: "https", authority: "example.com", path: "/")
        let sut = Failed(status: HTTPResponse.Status(code: code), request: request, response: nil, data: nil, url: nil)

        let actual = sut.description

        #expect(actual == expected)
    }

    @Test("A method outside the standard ones is described by its name")
    func descriptionWithCustomMethod() throws {
        struct Refused: HTTPError {
            let status: HTTPResponse.Status
            let request: HTTPRequest?
            let response: HTTPResponse?
            let data: Data?
            let url: URL?
        }
        let method = try #require(HTTPRequest.Method("PURGE"))
        let request = HTTPRequest(method: method, scheme: "https", authority: "example.com", path: "/cache")
        let sut = Refused(status: .methodNotAllowed, request: request, response: nil, data: nil, url: nil)
        let expected: String = "Refused(405, PURGE)"

        let actual = sut.description

        #expect(actual == expected)
    }

    @Test("The description leaves out the path, query, header fields, body and URL")
    func descriptionLeavesOutUserData() throws {
        struct Unauthorized: HTTPError {
            let status: HTTPResponse.Status
            let request: HTTPRequest?
            let response: HTTPResponse?
            let data: Data?
            let url: URL?
        }
        let pathMarker: String = "path-marker-4417"
        let queryMarker: String = "query-marker-9023"
        let headerMarker: String = "header-marker-3301"
        let bodyMarker: String = "body-marker-7810"
        let urlMarker: String = "url-marker-5562"
        let request = HTTPRequest(method: .get, scheme: "https", authority: "example.com", path: "/accounts/\(pathMarker)?email=\(queryMarker)", headerFields: [.authorization: headerMarker])
        let response = HTTPResponse(status: .unauthorized, headerFields: [.wwwAuthenticate: headerMarker])
        let url = try #require(URL(string: "https://example.com/\(urlMarker)"))
        let sut = Unauthorized(status: .unauthorized, request: request, response: response, data: Data(bodyMarker.utf8), url: url)
        let expected: String = "Unauthorized(401, GET)"

        let actual = sut.description

        #expect(actual == expected)
        #expect(!actual.contains(pathMarker))
        #expect(!actual.contains(queryMarker))
        #expect(!actual.contains(headerMarker))
        #expect(!actual.contains(bodyMarker))
        #expect(!actual.contains(urlMarker))
    }

    @Test("String interpolation uses the description")
    func interpolationUsesDescription() {
        struct Unavailable: HTTPError {
            let status: HTTPResponse.Status
            let request: HTTPRequest?
            let response: HTTPResponse?
            let data: Data?
            let url: URL?
        }
        let request = HTTPRequest(method: .put, scheme: "https", authority: "example.com", path: "/")
        let sut: any HTTPError = Unavailable(status: .serviceUnavailable, request: request, response: nil, data: nil, url: nil)
        let expected: String = "Unavailable(503, PUT)"

        let actual = "\(sut)"

        #expect(actual == expected)
    }
}
