// Each test is self-contained: it builds its own request, response and URL and states its own
// expectations, so it can be copied into another file and still run.

import Foundation
import HTTPErrorModule
import HTTPErrorsTestSupport
import HTTPFieldValues
import HTTPTypes
import Testing

@Suite("HTTPClientError: details")
struct HTTPClientErrorDetailsTests {
    @Test("A 401 gives its WWW-Authenticate challenges")
    func unauthorized() throws {
        let url = try #require(URL(string: "https://example.com/me"))
        let receivedAt = Date(timeIntervalSince1970: 1_795_910_400)
        let expected = HTTPClientError.Details.unauthorized(WWWAuthenticate([
            try Challenge(scheme: "Bearer", parameters: [AuthenticationParameter(name: "realm", value: "example")]),
        ]))
        let response = HTTPResponse(status: .unauthorized, headerFields: [.wwwAuthenticate: #"Bearer realm="example""#])
        let sut = try HTTPClientError(request: HTTPRequest(method: .get, url: url), response: response, data: Data(), url: url)

        let actual = sut.details(receivedAt: receivedAt)

        #expect(actual == expected)
    }


    @Test("An error made from a response alone gives the same details as one made with a request, body and URL", arguments: [
        HTTPResponse(status: .unauthorized, headerFields: [.wwwAuthenticate: #"Bearer realm="example""#]),
        HTTPResponse(status: .tooManyRequests, headerFields: [.retryAfter: "120"]),
        HTTPResponse(status: .notFound),
    ])
    func detailsFromResponseAlone(response: HTTPResponse) throws {
        let url = try #require(URL(string: "https://example.com/users"))
        let receivedAt = Date(timeIntervalSince1970: 1_795_910_400)
        let full = try HTTPClientError(request: HTTPRequest(method: .get, url: url), response: response, data: Data("body".utf8), url: url)
        let expected = full.details(receivedAt: receivedAt)
        let sut = try HTTPClientError(response: response)

        let actual = sut.details(receivedAt: receivedAt)

        #expect(actual == expected)
    }

    @Test("A 405 gives its Allow methods")
    func methodNotAllowed() throws {
        let url = try #require(URL(string: "https://example.com/users"))
        let receivedAt = Date(timeIntervalSince1970: 1_795_910_400)
        let expected = HTTPClientError.Details.methodNotAllowed(Allow([.get, .head]))
        let response = HTTPResponse(status: .methodNotAllowed, headerFields: [.allow: "GET, HEAD"])
        let sut = try HTTPClientError(request: HTTPRequest(method: .delete, url: url), response: response, data: Data(), url: url)

        let actual = sut.details(receivedAt: receivedAt)

        #expect(actual == expected)
    }

    @Test("A 407 gives its Proxy-Authenticate challenges")
    func proxyAuthenticationRequired() throws {
        let url = try #require(URL(string: "https://example.com/me"))
        let receivedAt = Date(timeIntervalSince1970: 1_795_910_400)
        let expected = HTTPClientError.Details.proxyAuthenticationRequired(ProxyAuthenticate([
            try Challenge(scheme: "Basic", parameters: [AuthenticationParameter(name: "realm", value: "proxy")]),
        ]))
        let response = HTTPResponse(status: .proxyAuthenticationRequired, headerFields: [.proxyAuthenticate: #"Basic realm="proxy""#])
        let sut = try HTTPClientError(request: HTTPRequest(method: .get, url: url), response: response, data: Data(), url: url)

        let actual = sut.details(receivedAt: receivedAt)

        #expect(actual == expected)
    }

    @Test("A 413 gives its Retry-After")
    func contentTooLarge() throws {
        let url = try #require(URL(string: "https://example.com/uploads"))
        let receivedAt = Date(timeIntervalSince1970: 1_795_910_400)
        let expected = HTTPClientError.Details.contentTooLarge(.delaySeconds(3_600))
        let response = HTTPResponse(status: .contentTooLarge, headerFields: [.retryAfter: "3600"])
        let sut = try HTTPClientError(request: HTTPRequest(method: .post, url: url), response: response, data: Data(), url: url)

        let actual = sut.details(receivedAt: receivedAt)

        #expect(actual == expected)
    }

    @Test("A 416 gives its Content-Range, the representation's length")
    func rangeNotSatisfiable() throws {
        let url = try #require(URL(string: "https://example.com/file"))
        let receivedAt = Date(timeIntervalSince1970: 1_795_910_400)
        let expected = HTTPClientError.Details.rangeNotSatisfiable(try ContentRange(unit: "bytes", range: .unsatisfied(completeLength: 47_022)))
        let response = HTTPResponse(status: .rangeNotSatisfiable, headerFields: [.contentRange: "bytes */47022"])
        let sut = try HTTPClientError(request: HTTPRequest(method: .get, url: url), response: response, data: Data(), url: url)

        let actual = sut.details(receivedAt: receivedAt)

        #expect(actual == expected)
    }

    @Test("A 426 gives its Upgrade protocols")
    func upgradeRequired() throws {
        let url = try #require(URL(string: "https://example.com/chat"))
        let receivedAt = Date(timeIntervalSince1970: 1_795_910_400)
        let expected = HTTPClientError.Details.upgradeRequired(Upgrade([try Upgrade.Product(name: "HTTP", version: "2.0")]))
        let response = HTTPResponse(status: .upgradeRequired, headerFields: [.upgrade: "HTTP/2.0"])
        let sut = try HTTPClientError(request: HTTPRequest(method: .get, url: url), response: response, data: Data(), url: url)

        let actual = sut.details(receivedAt: receivedAt)

        #expect(actual == expected)
    }

    @Test("A 429 gives its Retry-After, as delay-seconds or as an HTTP-date", arguments: [
        ("120", RetryAfter.delaySeconds(120)),
        ("Wed, 21 Oct 2015 07:28:00 GMT", .httpDate(Date(timeIntervalSince1970: 1_445_412_480))),
    ])
    func tooManyRequests(fieldValue: String, expectedRetryAfter: RetryAfter) throws {
        let url = try #require(URL(string: "https://example.com/users"))
        let receivedAt = Date(timeIntervalSince1970: 1_795_910_400)
        let expected = HTTPClientError.Details.tooManyRequests(expectedRetryAfter)
        let response = HTTPResponse(status: .tooManyRequests, headerFields: [.retryAfter: fieldValue])
        let sut = try HTTPClientError(request: HTTPRequest(method: .get, url: url), response: response, data: Data(), url: url)

        let actual = sut.details(receivedAt: receivedAt)

        #expect(actual == expected)
    }

    @Test("A 429's RFC 850 Retry-After reads its century from receivedAt")
    func tooManyRequestsReadsReceivedAt() throws {
        // Received in 2026, 75 is 2075; received in 1990, it is 1975. 12 December is a Thursday in
        // 2075 and a Friday in 1975, but the day name needn't match the date.
        let url = try #require(URL(string: "https://example.com/users"))
        let receivedIn2026 = Date(timeIntervalSince1970: 1_795_910_400)
        let receivedIn1990 = Date(timeIntervalSince1970: 631_152_000)
        let expectedIn2026 = HTTPClientError.Details.tooManyRequests(.httpDate(Date(timeIntervalSince1970: 3_343_338_000)))
        let expectedIn1990 = HTTPClientError.Details.tooManyRequests(.httpDate(Date(timeIntervalSince1970: 187_578_000)))
        let response = HTTPResponse(status: .tooManyRequests, headerFields: [.retryAfter: "Thursday, 12-Dec-75 01:00:00 GMT"])
        let sut = try HTTPClientError(request: HTTPRequest(method: .get, url: url), response: response, data: Data(), url: url)

        let actualIn2026 = sut.details(receivedAt: receivedIn2026)
        let actualIn1990 = sut.details(receivedAt: receivedIn1990)

        #expect(actualIn2026 == expectedIn2026)
        #expect(actualIn1990 == expectedIn1990)
    }

    @Test("A malformed field gives nil rather than throwing", arguments: [
        (HTTPResponse.Status.unauthorized, HTTPField.Name.wwwAuthenticate, "Basic realm=\"unterminated", HTTPClientError.Details.unauthorized(nil)),
        (.methodNotAllowed, .allow, "GET HEAD", .methodNotAllowed(nil)),
        (.proxyAuthenticationRequired, .proxyAuthenticate, "Basic realm=\"a\", realm=\"b\"", .proxyAuthenticationRequired(nil)),
        (.contentTooLarge, .retryAfter, "soon", .contentTooLarge(nil)),
        (.rangeNotSatisfiable, .contentRange, "bytes 5-4/10", .rangeNotSatisfiable(nil)),
        (.upgradeRequired, .upgrade, "HTTP/", .upgradeRequired(nil)),
        (.tooManyRequests, .retryAfter, "-1", .tooManyRequests(nil)),
    ])
    func malformedFieldGivesNil(status: HTTPResponse.Status, name: HTTPField.Name, fieldValue: String, expected: HTTPClientError.Details) throws {
        let url = try #require(URL(string: "https://example.com/users"))
        let receivedAt = Date(timeIntervalSince1970: 1_795_910_400)
        let response = HTTPResponse(status: status, headerFields: [name: fieldValue])
        let sut = try HTTPClientError(request: HTTPRequest(method: .get, url: url), response: response, data: Data(), url: url)

        let actual = sut.details(receivedAt: receivedAt)

        #expect(actual == expected)
    }

    @Test("An absent field gives nil", arguments: [
        (HTTPResponse.Status.unauthorized, HTTPClientError.Details.unauthorized(nil)),
        (.methodNotAllowed, .methodNotAllowed(nil)),
        (.proxyAuthenticationRequired, .proxyAuthenticationRequired(nil)),
        (.contentTooLarge, .contentTooLarge(nil)),
        (.rangeNotSatisfiable, .rangeNotSatisfiable(nil)),
        (.upgradeRequired, .upgradeRequired(nil)),
        (.tooManyRequests, .tooManyRequests(nil)),
    ])
    func absentFieldGivesNil(status: HTTPResponse.Status, expected: HTTPClientError.Details) throws {
        let url = try #require(URL(string: "https://example.com/users"))
        let receivedAt = Date(timeIntervalSince1970: 1_795_910_400)
        let response = HTTPResponse(status: status, headerFields: [.contentType: "text/plain"])
        let sut = try HTTPClientError(request: HTTPRequest(method: .get, url: url), response: response, data: Data(), url: url)

        let actual = sut.details(receivedAt: receivedAt)

        #expect(actual == expected)
    }

    @Test("A constant, which has no response, gives nil", arguments: [
        (HTTPClientError.unauthorized, HTTPClientError.Details.unauthorized(nil)),
        (.methodNotAllowed, .methodNotAllowed(nil)),
        (.proxyAuthenticationRequired, .proxyAuthenticationRequired(nil)),
        (.contentTooLarge, .contentTooLarge(nil)),
        (.rangeNotSatisfiable, .rangeNotSatisfiable(nil)),
        (.upgradeRequired, .upgradeRequired(nil)),
        (.tooManyRequests, .tooManyRequests(nil)),
    ])
    func constantGivesNil(sut: HTTPClientError, expected: HTTPClientError.Details) {
        let receivedAt = Date(timeIntervalSince1970: 1_795_910_400)

        let actual = sut.details(receivedAt: receivedAt)

        #expect(actual == expected)
    }

    @Test("A status the RFCs give no field, even with that field present, gives other", arguments: [400, 403, 404, 409, 451])
    func otherStatus(code: Int) throws {
        let url = try #require(URL(string: "https://example.com/users"))
        let receivedAt = Date(timeIntervalSince1970: 1_795_910_400)
        let expected = HTTPClientError.Details.other
        let response = HTTPResponse(status: HTTPResponse.Status(code: code), headerFields: [.retryAfter: "120"])
        let sut = try HTTPClientError(request: HTTPRequest(method: .get, url: url), response: response, data: Data(), url: url)

        let actual = sut.details(receivedAt: receivedAt)

        #expect(actual == expected)
    }

    @Test("An unregistered code, 420 or 499, builds, matches by status, gives other and still carries its response", arguments: [420, 499])
    func unregisteredCode(code: Int) throws {
        let url = try #require(URL(string: "https://example.com/users"))
        let receivedAt = Date(timeIntervalSince1970: 1_795_910_400)
        let expectedDetails = HTTPClientError.Details.other
        let expectedRetryAfter: String = "120"
        let response = HTTPResponse(status: HTTPResponse.Status(code: code), headerFields: [.retryAfter: "120"])
        let sameStatus = try HTTPClientError(request: HTTPRequest(method: .post, url: url), response: HTTPResponse(status: HTTPResponse.Status(code: code)), data: Data(), url: url)

        let actual = try HTTPClientError(request: HTTPRequest(method: .get, url: url), response: response, data: Data(), url: url)

        #expect(actual == sameStatus)
        #expect(actual.details(receivedAt: receivedAt) == expectedDetails)
        #expect(actual.response?.headerFields[.retryAfter] == expectedRetryAfter)
    }

    @Test("Two errors with the same status but different Retry-After are still equal, and their details differ", .tags(.conformance))
    func equalityIgnoresDetails() throws {
        let url = try #require(URL(string: "https://example.com/users"))
        let receivedAt = Date(timeIntervalSince1970: 1_795_910_400)
        let request = HTTPRequest(method: .get, url: url)
        let sut = try HTTPClientError(request: request, response: HTTPResponse(status: .tooManyRequests, headerFields: [.retryAfter: "1"]), data: Data(), url: url)
        let other = try HTTPClientError(request: request, response: HTTPResponse(status: .tooManyRequests, headerFields: [.retryAfter: "60"]), data: Data(), url: url)

        let actual = sut == other

        #expect(actual)
        #expect(sut.hashValue == other.hashValue)
        #expect(sut.details(receivedAt: receivedAt) != other.details(receivedAt: receivedAt))
    }

    @Test("The description leaves out the parsed fields")
    func descriptionLeavesOutFields() throws {
        let url = try #require(URL(string: "https://example.com/me"))
        let expected: String = "HTTPClientError(401, GET)"
        let response = HTTPResponse(status: .unauthorized, headerFields: [.wwwAuthenticate: #"Bearer realm="secret-tenant""#])
        let sut = try HTTPClientError(request: HTTPRequest(method: .get, url: url), response: response, data: Data(), url: url)

        let actual = sut.description

        #expect(actual == expected)
    }
}
