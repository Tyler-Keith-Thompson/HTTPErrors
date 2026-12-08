// Each test is self-contained: it builds its own request, response and URL and states its own
// expectations, so it can be copied into another file and still run.

import Foundation
import HTTPErrorModule
import HTTPErrorsTestSupport
import HTTPTypes
import Testing

@Suite("HTTPServerError: a response with an invalid status code (RFC 9110 §15)")
struct HTTPServerErrorInvalidStatusTests {
    @Test("A response whose code is below 100 or above 599 makes a 500 carrying the response as received", arguments: [0, 99, 600, 999])
    func madeFromInvalidStatus(code: Int) throws {
        let expectedStatus: HTTPResponse.Status = .internalServerError
        let requestURL = try #require(URL(string: "https://example.com/users"))
        let expectedRequest = HTTPRequest(method: .put, url: requestURL)
        let expectedResponse = HTTPResponse(status: HTTPResponse.Status(code: code), headerFields: [.retryAfter: "1"])
        let expectedData = Data("garbled".utf8)
        let expectedURL = try #require(URL(string: "https://example.com/v2/users"))

        let actual = try HTTPServerError(request: expectedRequest, invalidStatusResponse: expectedResponse, data: expectedData, url: expectedURL)

        #expect(actual.status == expectedStatus)
        #expect(actual.request == expectedRequest)
        #expect(actual.response == expectedResponse)
        #expect(actual.data == expectedData)
        #expect(actual.url == expectedURL)
    }

    @Test("A 500 made from an invalid-status response alone carries the response and no request, body or URL", arguments: [99, 600])
    func madeFromInvalidStatusResponseAlone(code: Int) throws {
        let expectedStatus: HTTPResponse.Status = .internalServerError
        let expectedResponse = HTTPResponse(status: HTTPResponse.Status(code: code))

        let actual = try HTTPServerError(invalidStatusResponse: expectedResponse)

        #expect(actual.status == expectedStatus)
        #expect(actual.response == expectedResponse)
        #expect(actual.request == nil)
        #expect(actual.data == nil)
        #expect(actual.url == nil)
    }

    @Test("A response whose code is 100 through 599 throws NotServerErrorStatus", arguments: [100, 200, 404, 500, 503, 599])
    func validStatusThrows(code: Int) throws {
        let url = try #require(URL(string: "https://example.com/users"))
        let request = HTTPRequest(method: .get, url: url)
        let response = HTTPResponse(status: HTTPResponse.Status(code: code))
        let data = Data()

        #expect(throws: NotServerErrorStatus.self) {
            try HTTPServerError(request: request, invalidStatusResponse: response, data: data, url: url)
        }
    }

    @Test("catch HTTPServerError.internalServerError catches the 500 made from an invalid status", arguments: [99, 600])
    func caughtAsInternalServerError(code: Int) throws {
        let url = try #require(URL(string: "https://example.com/users/1"))
        let request = HTTPRequest(method: .get, url: url)
        let response = HTTPResponse(status: HTTPResponse.Status(code: code))
        let data = Data("garbled".utf8)
        func send() throws {
            throw try HTTPServerError(request: request, invalidStatusResponse: response, data: data, url: url)
        }
        let expected: String = "internalServerError"
        var actual: String = "nothing caught"

        do {
            try send()
        } catch HTTPServerError.internalServerError {
            actual = "internalServerError"
        } catch {
            actual = "other"
        }

        #expect(actual == expected)
    }
}
