// Each test is self-contained: it builds its own request, response and URL and states its own
// expectations, so it can be copied into another file and still run.

import Foundation
import HTTPErrorModule
import HTTPErrorsTestSupport
import HTTPFieldValues
import HTTPTypes
import Testing

@Suite("HTTPServerError: details")
struct HTTPServerErrorDetailsTests {
    @Test("A 503 gives its Retry-After, as delay-seconds or as an HTTP-date", arguments: [
        ("120", RetryAfter.delaySeconds(120)),
        ("Wed, 21 Oct 2015 07:28:00 GMT", .httpDate(Date(timeIntervalSince1970: 1_445_412_480))),
    ])
    func serviceUnavailable(fieldValue: String, expectedRetryAfter: RetryAfter) throws {
        let url = try #require(URL(string: "https://example.com/users"))
        let receivedAt = Date(timeIntervalSince1970: 1_795_910_400)
        let expected = HTTPServerError.Details.serviceUnavailable(expectedRetryAfter)
        let response = HTTPResponse(status: .serviceUnavailable, headerFields: [.retryAfter: fieldValue])
        let sut = try HTTPServerError(request: HTTPRequest(method: .get, url: url), response: response, data: Data(), url: url)

        let actual = sut.details(receivedAt: receivedAt)

        #expect(actual == expected)
    }


    @Test("An error made from a response alone gives the same details as one made with a request, body and URL", arguments: [
        HTTPResponse(status: .serviceUnavailable, headerFields: [.retryAfter: "120"]),
        HTTPResponse(status: .internalServerError),
    ])
    func detailsFromResponseAlone(response: HTTPResponse) throws {
        let url = try #require(URL(string: "https://example.com/users"))
        let receivedAt = Date(timeIntervalSince1970: 1_795_910_400)
        let full = try HTTPServerError(request: HTTPRequest(method: .get, url: url), response: response, data: Data("body".utf8), url: url)
        let expected = full.details(receivedAt: receivedAt)
        let sut = try HTTPServerError(response: response)

        let actual = sut.details(receivedAt: receivedAt)

        #expect(actual == expected)
    }

    @Test("A 503's RFC 850 Retry-After reads its century from receivedAt")
    func serviceUnavailableReadsReceivedAt() throws {
        // Received in 2026, 75 is 2075; received in 1990, it is 1975.
        let url = try #require(URL(string: "https://example.com/users"))
        let receivedIn2026 = Date(timeIntervalSince1970: 1_795_910_400)
        let receivedIn1990 = Date(timeIntervalSince1970: 631_152_000)
        let expectedIn2026 = HTTPServerError.Details.serviceUnavailable(.httpDate(Date(timeIntervalSince1970: 3_343_338_000)))
        let expectedIn1990 = HTTPServerError.Details.serviceUnavailable(.httpDate(Date(timeIntervalSince1970: 187_578_000)))
        let response = HTTPResponse(status: .serviceUnavailable, headerFields: [.retryAfter: "Thursday, 12-Dec-75 01:00:00 GMT"])
        let sut = try HTTPServerError(request: HTTPRequest(method: .get, url: url), response: response, data: Data(), url: url)

        let actualIn2026 = sut.details(receivedAt: receivedIn2026)
        let actualIn1990 = sut.details(receivedAt: receivedIn1990)

        #expect(actualIn2026 == expectedIn2026)
        #expect(actualIn1990 == expectedIn1990)
    }

    @Test("A 503 with a malformed Retry-After gives nil rather than throwing", arguments: ["soon", "-1", "30, 30"])
    func malformedGivesNil(fieldValue: String) throws {
        let url = try #require(URL(string: "https://example.com/users"))
        let receivedAt = Date(timeIntervalSince1970: 1_795_910_400)
        let expected = HTTPServerError.Details.serviceUnavailable(nil)
        let response = HTTPResponse(status: .serviceUnavailable, headerFields: [.retryAfter: fieldValue])
        let sut = try HTTPServerError(request: HTTPRequest(method: .get, url: url), response: response, data: Data(), url: url)

        let actual = sut.details(receivedAt: receivedAt)

        #expect(actual == expected)
    }

    @Test("A 503 without Retry-After gives nil")
    func absentGivesNil() throws {
        let url = try #require(URL(string: "https://example.com/users"))
        let receivedAt = Date(timeIntervalSince1970: 1_795_910_400)
        let expected = HTTPServerError.Details.serviceUnavailable(nil)
        let response = HTTPResponse(status: .serviceUnavailable)
        let sut = try HTTPServerError(request: HTTPRequest(method: .get, url: url), response: response, data: Data(), url: url)

        let actual = sut.details(receivedAt: receivedAt)

        #expect(actual == expected)
    }

    @Test("The 503 constant, which has no response, gives nil")
    func constantGivesNil() {
        let receivedAt = Date(timeIntervalSince1970: 1_795_910_400)
        let expected = HTTPServerError.Details.serviceUnavailable(nil)
        let sut: HTTPServerError = .serviceUnavailable

        let actual = sut.details(receivedAt: receivedAt)

        #expect(actual == expected)
    }

    @Test("Another status, even with Retry-After present, gives other", arguments: [500, 502, 504])
    func otherStatus(code: Int) throws {
        let url = try #require(URL(string: "https://example.com/users"))
        let receivedAt = Date(timeIntervalSince1970: 1_795_910_400)
        let expected = HTTPServerError.Details.other
        let response = HTTPResponse(status: HTTPResponse.Status(code: code), headerFields: [.retryAfter: "120"])
        let sut = try HTTPServerError(request: HTTPRequest(method: .get, url: url), response: response, data: Data(), url: url)

        let actual = sut.details(receivedAt: receivedAt)

        #expect(actual == expected)
    }

    @Test("An unregistered code, 599, builds, matches by status, gives other and still carries its response")
    func unregisteredCode() throws {
        let code: Int = 599
        let url = try #require(URL(string: "https://example.com/users"))
        let receivedAt = Date(timeIntervalSince1970: 1_795_910_400)
        let expectedDetails = HTTPServerError.Details.other
        let expectedRetryAfter: String = "120"
        let response = HTTPResponse(status: HTTPResponse.Status(code: code), headerFields: [.retryAfter: "120"])
        let sameStatus = try HTTPServerError(request: HTTPRequest(method: .post, url: url), response: HTTPResponse(status: HTTPResponse.Status(code: code)), data: Data(), url: url)

        let actual = try HTTPServerError(request: HTTPRequest(method: .get, url: url), response: response, data: Data(), url: url)

        #expect(actual == sameStatus)
        #expect(actual.details(receivedAt: receivedAt) == expectedDetails)
        #expect(actual.response?.headerFields[.retryAfter] == expectedRetryAfter)
    }

    @Test("Two 503s with different Retry-After are still equal, and their details differ", .tags(.conformance))
    func equalityIgnoresDetails() throws {
        let url = try #require(URL(string: "https://example.com/users"))
        let receivedAt = Date(timeIntervalSince1970: 1_795_910_400)
        let request = HTTPRequest(method: .get, url: url)
        let sut = try HTTPServerError(request: request, response: HTTPResponse(status: .serviceUnavailable, headerFields: [.retryAfter: "1"]), data: Data(), url: url)
        let other = try HTTPServerError(request: request, response: HTTPResponse(status: .serviceUnavailable, headerFields: [.retryAfter: "60"]), data: Data(), url: url)

        let actual = sut == other

        #expect(actual)
        #expect(sut.hashValue == other.hashValue)
        #expect(sut.details(receivedAt: receivedAt) != other.details(receivedAt: receivedAt))
    }
}
