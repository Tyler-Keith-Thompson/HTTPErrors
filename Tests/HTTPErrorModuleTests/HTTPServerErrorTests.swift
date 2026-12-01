// Each test is self-contained: it builds its own request, response and URL and states its own
// expectations, so it can be copied into another file and still run.

import Foundation
import HTTPErrorModule
import HTTPErrorsTestSupport
import HTTPTypes
import Testing

@Suite("HTTPServerError: initializer, equality and matching")
struct HTTPServerErrorTests {
    @Test("An HTTPServerError is made from any 5xx, carrying the request, response, body and URL", arguments: [500, 503, 599])
    func madeFromServerStatus(code: Int) throws {
        let requestURL = try #require(URL(string: "https://example.com/users"))
        let expectedRequest = HTTPRequest(method: .put, url: requestURL)
        let expectedResponse = HTTPResponse(status: HTTPResponse.Status(code: code), headerFields: [.retryAfter: "1"])
        let expectedData = Data("down".utf8)
        let expectedURL = try #require(URL(string: "https://example.com/v2/users"))

        let actual = try HTTPServerError(request: expectedRequest, response: expectedResponse, data: expectedData, url: expectedURL)

        #expect(actual.status == expectedResponse.status)
        #expect(actual.request == expectedRequest)
        #expect(actual.response == expectedResponse)
        #expect(actual.data == expectedData)
        #expect(actual.url == expectedURL)
    }

    @Test("An HTTPServerError from a status outside 500 through 599 throws NotServerErrorStatus", arguments: [100, 200, 399, 400, 404, 499, 600, 999])
    func madeFromOtherStatusThrows(code: Int) throws {
        let url = try #require(URL(string: "https://example.com/users"))
        let request = HTTPRequest(method: .get, url: url)
        let response = HTTPResponse(status: HTTPResponse.Status(code: code))
        let data = Data()

        #expect(throws: NotServerErrorStatus.self) {
            try HTTPServerError(request: request, response: response, data: data, url: url)
        }
    }


    @Test("An HTTPServerError made from a response alone carries the response and no request, body or URL", arguments: [500, 503, 599])
    func madeFromResponseAlone(code: Int) throws {
        let expectedResponse = HTTPResponse(status: HTTPResponse.Status(code: code), headerFields: [.retryAfter: "1"])

        let actual = try HTTPServerError(response: expectedResponse)

        #expect(actual.status == expectedResponse.status)
        #expect(actual.response == expectedResponse)
        #expect(actual.request == nil)
        #expect(actual.data == nil)
        #expect(actual.url == nil)
    }

    @Test("An HTTPServerError made from a response alone outside 500 through 599 throws NotServerErrorStatus", arguments: [100, 200, 399, 400, 404, 499, 600, 999])
    func madeFromResponseAloneWithOtherStatusThrows(code: Int) throws {
        let response = HTTPResponse(status: HTTPResponse.Status(code: code))

        #expect(throws: NotServerErrorStatus.self) {
            try HTTPServerError(response: response)
        }
    }

    @Test("A code the registry doesn't list, such as 520 or 599, still makes an HTTPServerError", arguments: [520, 599])
    func madeFromUnregisteredCode(expectedCode: Int) throws {
        let url = try #require(URL(string: "https://example.com/users"))
        let request = HTTPRequest(method: .post, url: url)
        let response = HTTPResponse(status: HTTPResponse.Status(code: expectedCode))

        let actual = try HTTPServerError(request: request, response: response, data: Data(), url: url)

        #expect(actual.status.code == expectedCode)
    }

    @Test("A constant equals an error made from a response with its status, and hashes the same", .tags(.conformance))
    func constantEqualsMadeError() throws {
        let expected: HTTPServerError = .serviceUnavailable
        let expectedCount: Int = 1
        let url = try #require(URL(string: "https://example.com/users/1"))
        let request = HTTPRequest(method: .get, url: url)
        let response = HTTPResponse(status: .serviceUnavailable, headerFields: [.retryAfter: "120"])
        let data = Data("down for maintenance".utf8)

        let actual = try HTTPServerError(request: request, response: response, data: data, url: url)

        #expect(actual == expected)
        #expect(actual.hashValue == expected.hashValue)
        #expect(Set([actual, expected]).count == expectedCount)
    }

    @Test("Two errors with one status and different bodies hash the same", .tags(.conformance))
    func sameStatusDifferentBodiesHashEqually() throws {
        let url = try #require(URL(string: "https://example.com/users/1"))
        let request = HTTPRequest(method: .get, url: url)
        let response = HTTPResponse(status: .badGateway)
        let first = try HTTPServerError(request: request, response: response, data: Data("upstream refused".utf8), url: url)
        let expected = first.hashValue

        let actual = try HTTPServerError(request: request, response: response, data: Data("upstream timed out".utf8), url: url).hashValue

        #expect(actual == expected)
    }

    @Test("Constants with different statuses are not equal", .tags(.conformance))
    func differentStatusesNotEqual() {
        let serviceUnavailable: HTTPServerError = .serviceUnavailable
        let badGateway: HTTPServerError = .badGateway

        let actual = serviceUnavailable == badGateway

        #expect(!actual)
    }

    @Test("A constant carries its status and nothing else")
    func constantCarriesNothing() {
        let expectedStatus: HTTPResponse.Status = .serviceUnavailable
        let expectedRequest: HTTPRequest? = nil
        let expectedResponse: HTTPResponse? = nil
        let expectedData: Data? = nil
        let expectedURL: URL? = nil

        let actual: HTTPServerError = .serviceUnavailable

        #expect(actual.status == expectedStatus)
        #expect(actual.request == expectedRequest)
        #expect(actual.response == expectedResponse)
        #expect(actual.data == expectedData)
        #expect(actual.url == expectedURL)
    }

    @Test("The constants HTTPTypes doesn't name carry their registered code and reason phrase", arguments: [
        (HTTPServerError.variantAlsoNegotiates, 506, "Variant Also Negotiates"),
        (HTTPServerError.insufficientStorage, 507, "Insufficient Storage"),
        (HTTPServerError.loopDetected, 508, "Loop Detected"),
    ])
    func unnamedConstantCodes(sut: HTTPServerError, expectedCode: Int, expectedReasonPhrase: String) {
        let actual = sut.status

        #expect(actual.code == expectedCode)
        #expect(actual.reasonPhrase == expectedReasonPhrase)
    }

    @Test("catch HTTPServerError.serviceUnavailable catches a thrown 503 that carries a body")
    func catchNamesConstant() throws {
        let url = try #require(URL(string: "https://example.com/users/1"))
        let request = HTTPRequest(method: .get, url: url)
        let response = HTTPResponse(status: .serviceUnavailable, headerFields: [.retryAfter: "120"])
        let data = Data("{\"title\":\"down for maintenance\"}".utf8)
        func send() throws {
            throw try HTTPServerError(request: request, response: response, data: data, url: url)
        }
        let expected: String = "serviceUnavailable"
        var actual: String = "nothing caught"

        do {
            try send()
        } catch HTTPServerError.serviceUnavailable {
            actual = "serviceUnavailable"
        } catch {
            actual = "other"
        }

        #expect(actual == expected)
    }

    @Test("catch HTTPServerError.serviceUnavailable doesn't catch a thrown 502")
    func catchSkipsOtherStatus() throws {
        let url = try #require(URL(string: "https://example.com/users/1"))
        let request = HTTPRequest(method: .get, url: url)
        let response = HTTPResponse(status: .badGateway)
        let data = Data("upstream refused".utf8)
        func send() throws {
            throw try HTTPServerError(request: request, response: response, data: data, url: url)
        }
        let expected: String = "other"
        var actual: String = "nothing caught"

        do {
            try send()
        } catch HTTPServerError.serviceUnavailable {
            actual = "serviceUnavailable"
        } catch {
            actual = "other"
        }

        #expect(actual == expected)
    }

    @Test("catch HTTPServerError.serviceUnavailable doesn't catch a thrown HTTPClientError")
    func catchSkipsClientError() throws {
        let url = try #require(URL(string: "https://example.com/users/1"))
        let request = HTTPRequest(method: .get, url: url)
        let response = HTTPResponse(status: .forbidden)
        let data = Data("forbidden".utf8)
        func send() throws {
            throw try HTTPClientError(request: request, response: response, data: data, url: url)
        }
        let expected: String = "other"
        var actual: String = "nothing caught"

        do {
            try send()
        } catch HTTPServerError.serviceUnavailable {
            actual = "serviceUnavailable"
        } catch {
            actual = "other"
        }

        #expect(actual == expected)
    }

    @Test("catch HTTPServerError.serviceUnavailable doesn't catch an error of another type")
    func catchSkipsOtherType() {
        func send() throws {
            throw NotServerErrorStatus()
        }
        let expected: String = "other"
        var actual: String = "nothing caught"

        do {
            try send()
        } catch HTTPServerError.serviceUnavailable {
            actual = "serviceUnavailable"
        } catch {
            actual = "other"
        }

        #expect(actual == expected)
    }

    @Test("A made error describes itself by its status code and method alone")
    func madeDescription() throws {
        let expected: String = "HTTPServerError(503, DELETE)"
        let url = try #require(URL(string: "https://example.com/users/alice@example.com?token=secret"))
        let request = HTTPRequest(method: .delete, url: url)
        let sut = try HTTPServerError(request: request, response: HTTPResponse(status: .serviceUnavailable), data: Data("alice".utf8), url: url)

        let actual = sut.description

        #expect(actual == expected)
    }

    @Test("A constant describes itself by its status code alone")
    func constantDescription() {
        let expected: String = "HTTPServerError(503)"
        let sut: HTTPServerError = .serviceUnavailable

        let actual = sut.description

        #expect(actual == expected)
    }
}
