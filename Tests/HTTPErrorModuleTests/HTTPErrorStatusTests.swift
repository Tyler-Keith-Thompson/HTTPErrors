// Each test is self-contained: it builds its own request, response and URL and states its own
// expectations, so it can be copied into another file and still run.

import Foundation
import HTTPErrorModule
import HTTPErrorsTestSupport
import HTTPTypes
import Testing

@Suite("Named status constants: their codes, and matching by status alone")
struct HTTPErrorStatusTests {
    @Test("Every HTTPClientError constant has its registered status code", arguments: [
        (HTTPClientError.badRequest, 400),
        (.unauthorized, 401),
        (.paymentRequired, 402),
        (.forbidden, 403),
        (.notFound, 404),
        (.methodNotAllowed, 405),
        (.notAcceptable, 406),
        (.proxyAuthenticationRequired, 407),
        (.requestTimeout, 408),
        (.conflict, 409),
        (.gone, 410),
        (.lengthRequired, 411),
        (.preconditionFailed, 412),
        (.contentTooLarge, 413),
        (.uriTooLong, 414),
        (.unsupportedMediaType, 415),
        (.rangeNotSatisfiable, 416),
        (.expectationFailed, 417),
        (.misdirectedRequest, 421),
        (.unprocessableContent, 422),
        (.locked, 423),
        (.failedDependency, 424),
        (.tooEarly, 425),
        (.upgradeRequired, 426),
        (.preconditionRequired, 428),
        (.tooManyRequests, 429),
        (.requestHeaderFieldsTooLarge, 431),
        (.unavailableForLegalReasons, 451),
    ])
    func clientConstantCode(sut: HTTPClientError, expectedCode: Int) {
        let actual = sut.status.code

        #expect(actual == expectedCode)
    }

    @Test("Every HTTPServerError constant has its registered status code", arguments: [
        (HTTPServerError.internalServerError, 500),
        (.notImplemented, 501),
        (.badGateway, 502),
        (.serviceUnavailable, 503),
        (.gatewayTimeout, 504),
        (.httpVersionNotSupported, 505),
        (.variantAlsoNegotiates, 506),
        (.insufficientStorage, 507),
        (.loopDetected, 508),
        (.networkAuthenticationRequired, 511),
    ])
    func serverConstantCode(sut: HTTPServerError, expectedCode: Int) {
        let actual = sut.status.code

        #expect(actual == expectedCode)
    }

    @Test("Two HTTPClientErrors with one status and different bodies are equal and hash alike", .tags(.conformance))
    func clientSameStatusDifferentBodies() throws {
        let url = try #require(URL(string: "https://example.com/users/1"))
        let request = HTTPRequest(method: .get, url: url)
        let expected = try HTTPClientError(
            request: request,
            response: HTTPResponse(status: .conflict, headerFields: [.contentType: "text/plain"]),
            data: Data("version 3 is stale".utf8),
            url: url
        )

        let actual = try HTTPClientError(
            request: request,
            response: HTTPResponse(status: .conflict, headerFields: [.contentType: "application/json"]),
            data: Data(#"{"error":"conflict"}"#.utf8),
            url: url
        )

        #expect(actual == expected)
        #expect(actual.hashValue == expected.hashValue)
    }

    @Test("Two HTTPServerErrors with one status and different bodies are equal and hash alike", .tags(.conformance))
    func serverSameStatusDifferentBodies() throws {
        let url = try #require(URL(string: "https://example.com/users/1"))
        let request = HTTPRequest(method: .get, url: url)
        let expected = try HTTPServerError(
            request: request,
            response: HTTPResponse(status: .badGateway, headerFields: [.contentType: "text/plain"]),
            data: Data("upstream refused".utf8),
            url: url
        )

        let actual = try HTTPServerError(
            request: request,
            response: HTTPResponse(status: .badGateway, headerFields: [.retryAfter: "30"]),
            data: Data("upstream timed out".utf8),
            url: url
        )

        #expect(actual == expected)
        #expect(actual.hashValue == expected.hashValue)
    }

    @Test("A thrown error equals its status's constant, whatever its response, and no other constant")
    func thrownErrorEqualsOnlyItsConstant() throws {
        let url = try #require(URL(string: "https://example.com/users/1"))
        let request = HTTPRequest(method: .delete, url: url)
        let response = HTTPResponse(status: .tooManyRequests, headerFields: [.retryAfter: "60"])
        let expectedMatches: [Bool] = [true, false, false]

        let sut = try HTTPClientError(request: request, response: response, data: Data("slow down".utf8), url: url)
        let actual = [sut == .tooManyRequests, sut == .conflict, sut == .notFound]

        #expect(actual == expectedMatches)
    }

    @Test("catch HTTPClientError.notFound doesn't catch a thrown HTTPServerError")
    func clientCatchSkipsServerError() throws {
        let url = try #require(URL(string: "https://example.com/users/1"))
        let request = HTTPRequest(method: .get, url: url)
        let thrown = try HTTPServerError(request: request, response: HTTPResponse(status: .internalServerError), data: Data(), url: url)
        let expected = false
        func send() throws {
            throw thrown
        }
        func caughtAsNotFound() -> Bool {
            do {
                try send()
                return false
            } catch HTTPClientError.notFound {
                return true
            } catch {
                return false
            }
        }

        let actual = caughtAsNotFound()

        #expect(actual == expected)
    }
}
