// Each test is self-contained: it builds its own request, response and URL and states its own
// expectations, so it can be copied into another file and still run.

import Foundation
import HTTPErrorModule
import HTTPErrorsTestSupport
import HTTPTypes
import Testing

@Suite("HTTPClientError: initializer, equality and matching")
struct HTTPClientErrorTests {
    @Test("An HTTPClientError is made from any 4xx, carrying the request, response, body and URL", arguments: [400, 404, 429, 499])
    func madeFromClientStatus(code: Int) throws {
        let requestURL = try #require(URL(string: "https://example.com/users"))
        let expectedRequest = HTTPRequest(method: .get, url: requestURL)
        let expectedResponse = HTTPResponse(status: HTTPResponse.Status(code: code), headerFields: [.retryAfter: "1"])
        let expectedData = Data("slow down".utf8)
        let expectedURL = try #require(URL(string: "https://example.com/v2/users"))

        let actual = try HTTPClientError(request: expectedRequest, response: expectedResponse, data: expectedData, url: expectedURL)

        #expect(actual.status == expectedResponse.status)
        #expect(actual.request == expectedRequest)
        #expect(actual.response == expectedResponse)
        #expect(actual.data == expectedData)
        #expect(actual.url == expectedURL)
    }

    @Test("An HTTPClientError from a status outside 400 through 499 throws NotClientErrorStatus", arguments: [100, 200, 399, 500, 599, 600, 999])
    func madeFromOtherStatusThrows(code: Int) throws {
        let url = try #require(URL(string: "https://example.com/users"))
        let request = HTTPRequest(method: .get, url: url)
        let response = HTTPResponse(status: HTTPResponse.Status(code: code))
        let data = Data()

        #expect(throws: NotClientErrorStatus.self) {
            try HTTPClientError(request: request, response: response, data: data, url: url)
        }
    }


    @Test("An HTTPClientError made from a response alone carries the response and no request, body or URL", arguments: [400, 404, 429, 499])
    func madeFromResponseAlone(code: Int) throws {
        let expectedResponse = HTTPResponse(status: HTTPResponse.Status(code: code), headerFields: [.retryAfter: "1"])

        let actual = try HTTPClientError(response: expectedResponse)

        #expect(actual.status == expectedResponse.status)
        #expect(actual.response == expectedResponse)
        #expect(actual.request == nil)
        #expect(actual.data == nil)
        #expect(actual.url == nil)
    }

    @Test("An HTTPClientError made from a response alone outside 400 through 499 throws NotClientErrorStatus", arguments: [100, 200, 399, 500, 599, 600, 999])
    func madeFromResponseAloneWithOtherStatusThrows(code: Int) throws {
        let response = HTTPResponse(status: HTTPResponse.Status(code: code))

        #expect(throws: NotClientErrorStatus.self) {
            try HTTPClientError(response: response)
        }
    }

    @Test("A code the registry doesn't list, such as 420, still makes an HTTPClientError")
    func madeFromUnregisteredCode() throws {
        let expectedCode: Int = 420
        let url = try #require(URL(string: "https://example.com/users"))
        let request = HTTPRequest(method: .post, url: url)
        let response = HTTPResponse(status: HTTPResponse.Status(code: expectedCode))

        let actual = try HTTPClientError(request: request, response: response, data: Data(), url: url)

        #expect(actual.status.code == expectedCode)
    }

    @Test("A constant equals an error made from a response with its status, and hashes the same", .tags(.conformance))
    func constantEqualsMadeError() throws {
        let expected: HTTPClientError = .notFound
        let expectedCount: Int = 1
        let url = try #require(URL(string: "https://example.com/users/1"))
        let request = HTTPRequest(method: .get, url: url)
        let response = HTTPResponse(status: .notFound, headerFields: [.contentType: "text/plain"])
        let data = Data("no such user".utf8)

        let actual = try HTTPClientError(request: request, response: response, data: data, url: url)

        #expect(actual == expected)
        #expect(actual.hashValue == expected.hashValue)
        #expect(Set([actual, expected]).count == expectedCount)
    }

    @Test("Constants with different statuses are not equal", .tags(.conformance))
    func differentStatusesNotEqual() {
        let notFound: HTTPClientError = .notFound
        let gone: HTTPClientError = .gone

        let actual = notFound == gone

        #expect(!actual)
    }

    @Test("A constant carries its status and nothing else")
    func constantCarriesNothing() {
        let expectedStatus: HTTPResponse.Status = .tooManyRequests
        let expectedRequest: HTTPRequest? = nil
        let expectedResponse: HTTPResponse? = nil
        let expectedData: Data? = nil
        let expectedURL: URL? = nil

        let actual: HTTPClientError = .tooManyRequests

        #expect(actual.status == expectedStatus)
        #expect(actual.request == expectedRequest)
        #expect(actual.response == expectedResponse)
        #expect(actual.data == expectedData)
        #expect(actual.url == expectedURL)
    }

    @Test("The constants HTTPTypes doesn't name carry their registered code and reason phrase", arguments: [
        (HTTPClientError.paymentRequired, 402, "Payment Required"),
        (HTTPClientError.locked, 423, "Locked"),
        (HTTPClientError.failedDependency, 424, "Failed Dependency"),
    ])
    func unnamedConstantCodes(sut: HTTPClientError, expectedCode: Int, expectedReasonPhrase: String) {
        let actual = sut.status

        #expect(actual.code == expectedCode)
        #expect(actual.reasonPhrase == expectedReasonPhrase)
    }

    @Test("catch HTTPClientError.notFound catches a thrown 404 that carries a body")
    func catchNamesConstant() throws {
        let url = try #require(URL(string: "https://example.com/users/1"))
        let request = HTTPRequest(method: .get, url: url)
        let response = HTTPResponse(status: .notFound)
        let data = Data("{\"title\":\"no such user\"}".utf8)
        func send() throws {
            throw try HTTPClientError(request: request, response: response, data: data, url: url)
        }
        let expected: String = "notFound"
        var actual: String = "nothing caught"

        do {
            try send()
        } catch HTTPClientError.notFound {
            actual = "notFound"
        } catch {
            actual = "other"
        }

        #expect(actual == expected)
    }

    @Test("catch HTTPClientError.notFound doesn't catch a thrown 410")
    func catchSkipsOtherStatus() throws {
        let url = try #require(URL(string: "https://example.com/users/1"))
        let request = HTTPRequest(method: .get, url: url)
        let response = HTTPResponse(status: .gone)
        let data = Data("deleted".utf8)
        func send() throws {
            throw try HTTPClientError(request: request, response: response, data: data, url: url)
        }
        let expected: String = "other"
        var actual: String = "nothing caught"

        do {
            try send()
        } catch HTTPClientError.notFound {
            actual = "notFound"
        } catch {
            actual = "other"
        }

        #expect(actual == expected)
    }

    @Test("catch HTTPClientError.notFound doesn't catch an error of another type")
    func catchSkipsOtherType() {
        func send() throws {
            throw NotClientErrorStatus()
        }
        let expected: String = "other"
        var actual: String = "nothing caught"

        do {
            try send()
        } catch HTTPClientError.notFound {
            actual = "notFound"
        } catch {
            actual = "other"
        }

        #expect(actual == expected)
    }

    @Test("A made error describes itself by its status code and method alone")
    func madeDescription() throws {
        let expected: String = "HTTPClientError(404, GET)"
        let url = try #require(URL(string: "https://example.com/users/alice@example.com?token=secret"))
        let request = HTTPRequest(method: .get, url: url)
        let sut = try HTTPClientError(request: request, response: HTTPResponse(status: .notFound), data: Data("alice".utf8), url: url)

        let actual = sut.description

        #expect(actual == expected)
    }

    @Test("A constant describes itself by its status code alone")
    func constantDescription() {
        let expected: String = "HTTPClientError(429)"
        let sut: HTTPClientError = .tooManyRequests

        let actual = sut.description

        #expect(actual == expected)
    }
}
