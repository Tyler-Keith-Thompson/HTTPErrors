// Each named constant against the IANA HTTP Status Code Registry (RFC 9110 §16.2.1): its code and
// its registered reason phrase, which its name spells. The tables list every registered 4xx and
// 5xx code but 418 (unused) and 510 (obsoleted), as the charter's D4 says.

import HTTPErrorModule
import HTTPTypes
import Testing

@Suite("Named constants match the IANA status code registry")
struct HTTPStatusRegistryTests {
    @Test("Each HTTPClientError constant carries its registered code and reason phrase", arguments: [
        (HTTPClientError.badRequest, 400, "Bad Request"),
        (.unauthorized, 401, "Unauthorized"),
        (.paymentRequired, 402, "Payment Required"),
        (.forbidden, 403, "Forbidden"),
        (.notFound, 404, "Not Found"),
        (.methodNotAllowed, 405, "Method Not Allowed"),
        (.notAcceptable, 406, "Not Acceptable"),
        (.proxyAuthenticationRequired, 407, "Proxy Authentication Required"),
        (.requestTimeout, 408, "Request Timeout"),
        (.conflict, 409, "Conflict"),
        (.gone, 410, "Gone"),
        (.lengthRequired, 411, "Length Required"),
        (.preconditionFailed, 412, "Precondition Failed"),
        (.contentTooLarge, 413, "Content Too Large"),
        (.uriTooLong, 414, "URI Too Long"),
        (.unsupportedMediaType, 415, "Unsupported Media Type"),
        (.rangeNotSatisfiable, 416, "Range Not Satisfiable"),
        (.expectationFailed, 417, "Expectation Failed"),
        (.misdirectedRequest, 421, "Misdirected Request"),
        (.unprocessableContent, 422, "Unprocessable Content"),
        (.locked, 423, "Locked"),
        (.failedDependency, 424, "Failed Dependency"),
        (.tooEarly, 425, "Too Early"),
        (.upgradeRequired, 426, "Upgrade Required"),
        (.preconditionRequired, 428, "Precondition Required"),
        (.tooManyRequests, 429, "Too Many Requests"),
        (.requestHeaderFieldsTooLarge, 431, "Request Header Fields Too Large"),
        (.unavailableForLegalReasons, 451, "Unavailable For Legal Reasons"),
    ])
    func clientConstantMatchesRegistry(sut: HTTPClientError, expectedCode: Int, expectedReasonPhrase: String) {
        let actualCode = sut.status.code
        let actualReasonPhrase = sut.status.reasonPhrase

        #expect(actualCode == expectedCode)
        #expect(actualReasonPhrase == expectedReasonPhrase)
    }

    @Test("Each HTTPServerError constant carries its registered code and reason phrase", arguments: [
        (HTTPServerError.internalServerError, 500, "Internal Server Error"),
        (.notImplemented, 501, "Not Implemented"),
        (.badGateway, 502, "Bad Gateway"),
        (.serviceUnavailable, 503, "Service Unavailable"),
        (.gatewayTimeout, 504, "Gateway Timeout"),
        (.httpVersionNotSupported, 505, "HTTP Version Not Supported"),
        (.variantAlsoNegotiates, 506, "Variant Also Negotiates"),
        (.insufficientStorage, 507, "Insufficient Storage"),
        (.loopDetected, 508, "Loop Detected"),
        (.networkAuthenticationRequired, 511, "Network Authentication Required"),
    ])
    func serverConstantMatchesRegistry(sut: HTTPServerError, expectedCode: Int, expectedReasonPhrase: String) {
        let actualCode = sut.status.code
        let actualReasonPhrase = sut.status.reasonPhrase

        #expect(actualCode == expectedCode)
        #expect(actualReasonPhrase == expectedReasonPhrase)
    }
}
