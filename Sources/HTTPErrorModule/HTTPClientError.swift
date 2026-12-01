import Foundation
import HTTPTypes

// The payload departs from the payload-free rule on purpose: a 4xx's header fields
// (`Retry-After`, `WWW-Authenticate`), its body (a problem description) and the request it
// answers (whose method says whether it may be repeated) are what the caller acts on, and a
// payload-free error would lose them. Equality compares the status alone, so the constants below
// match a thrown error whatever it carries.
/// A response whose status is a client error, 400 through 499 (RFC 9110 §15.5): the request
/// can't be fulfilled as sent.
///
/// An HTTP client throws one for any 4xx answer, including a code HTTPTypes doesn't name. It
/// carries the request, the response, the body and the URL the response came from. Match a
/// status with its constant:
///
/// ```swift
/// do {
///     return try send()
/// } catch HTTPClientError.notFound {
///     return nil
/// }
/// ```
public struct HTTPClientError: HTTPError {
    /// The error's status, 400 through 499.
    public let status: HTTPResponse.Status
    /// The request that was answered, as it was sent; `nil` for a constant or when the client
    /// didn't keep it.
    public let request: HTTPRequest?
    /// The response that carried the status; `nil` for a constant.
    public let response: HTTPResponse?
    /// The response's body; `nil` for a constant or when the client didn't read it.
    public let data: Data?
    /// The URL the response came from, after any redirects; `nil` for a constant or when the client
    /// didn't keep it.
    ///
    /// RFC 3986 §5.1.3 makes it the response's base URI, the context for the relative references
    /// its header fields and body hold.
    public let url: URL?

    /// Makes the error for a 4xx `response` to `request`, with its body and the URL it came from.
    ///
    /// An HTTP client makes one for each 4xx it receives. A test can make one to throw from a test
    /// double, so the caller sees what a real answer carries:
    ///
    /// ```swift
    /// let error = try HTTPClientError(
    ///     request: HTTPRequest(method: .get, url: url),
    ///     response: HTTPResponse(status: .tooManyRequests, headerFields: [.retryAfter: "1"]),
    ///     data: Data(),
    ///     url: url
    /// )
    /// ```
    ///
    /// A client that must not keep the request or body, because the request carries a credential
    /// or the body is streamed, passes the response alone:
    /// `try HTTPClientError(response: response)`.
    ///
    /// - Parameters:
    ///   - request: The request that was answered, as it was sent, or `nil` to leave it out.
    ///   - response: The response, whose status is 400 through 499.
    ///   - data: The response's body, or `nil` to leave it out.
    ///   - url: The URL the response came from: the one a redirect ended at, or the request's
    ///     URL when it wasn't redirected (RFC 3986 §5.1.3); `nil` to leave it out.
    /// - Throws: ``NotClientErrorStatus`` when `response`'s status is not 400 through 499.
    public init(
        request: HTTPRequest? = nil,
        response: HTTPResponse,
        data: Data? = nil,
        url: URL? = nil
    ) throws(NotClientErrorStatus) {
        guard response.status.kind == .clientError else { throw NotClientErrorStatus() }
        status = response.status
        self.request = request
        self.response = response
        self.data = data
        self.url = url
    }

    /// The constant for `status`, carrying nothing.
    private init(status: HTTPResponse.Status) {
        self.status = status
        request = nil
        response = nil
        data = nil
        url = nil
    }

    /// Whether the two have the same status, whatever they carry.
    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.status == rhs.status
    }

    /// Hashes the status alone, as equality compares it.
    public func hash(into hasher: inout Hasher) {
        hasher.combine(status)
    }

    /// Whether `error` is an ``HTTPClientError`` with `pattern`'s status, so a `catch` or `case`
    /// can name a constant: `catch HTTPClientError.tooManyRequests`.
    public static func ~= (pattern: Self, error: any Error) -> Bool {
        (error as? Self) == pattern
    }
}

// One constant per 4xx code in the IANA HTTP Status Code Registry, named after its reason
// phrase. 418 is left out because the registry marks it unused; an unregistered code gets no
// constant, though an error built from one still matches by status.
extension HTTPClientError {
    /// 400 Bad Request (RFC 9110 §15.5.1).
    public static let badRequest = Self(status: .badRequest)
    /// 401 Unauthorized (RFC 9110 §15.5.2).
    public static let unauthorized = Self(status: .unauthorized)
    /// 402 Payment Required (RFC 9110 §15.5.3).
    public static let paymentRequired = Self(status: HTTPResponse.Status(code: 402, reasonPhrase: "Payment Required"))
    /// 403 Forbidden (RFC 9110 §15.5.4).
    public static let forbidden = Self(status: .forbidden)
    /// 404 Not Found (RFC 9110 §15.5.5).
    public static let notFound = Self(status: .notFound)
    /// 405 Method Not Allowed (RFC 9110 §15.5.6).
    public static let methodNotAllowed = Self(status: .methodNotAllowed)
    /// 406 Not Acceptable (RFC 9110 §15.5.7).
    public static let notAcceptable = Self(status: .notAcceptable)
    /// 407 Proxy Authentication Required (RFC 9110 §15.5.8).
    public static let proxyAuthenticationRequired = Self(status: .proxyAuthenticationRequired)
    /// 408 Request Timeout (RFC 9110 §15.5.9).
    public static let requestTimeout = Self(status: .requestTimeout)
    /// 409 Conflict (RFC 9110 §15.5.10).
    public static let conflict = Self(status: .conflict)
    /// 410 Gone (RFC 9110 §15.5.11).
    public static let gone = Self(status: .gone)
    /// 411 Length Required (RFC 9110 §15.5.12).
    public static let lengthRequired = Self(status: .lengthRequired)
    /// 412 Precondition Failed (RFC 9110 §15.5.13).
    public static let preconditionFailed = Self(status: .preconditionFailed)
    /// 413 Content Too Large (RFC 9110 §15.5.14).
    public static let contentTooLarge = Self(status: .contentTooLarge)
    /// 414 URI Too Long (RFC 9110 §15.5.15).
    public static let uriTooLong = Self(status: .uriTooLong)
    /// 415 Unsupported Media Type (RFC 9110 §15.5.16).
    public static let unsupportedMediaType = Self(status: .unsupportedMediaType)
    /// 416 Range Not Satisfiable (RFC 9110 §15.5.17).
    public static let rangeNotSatisfiable = Self(status: .rangeNotSatisfiable)
    /// 417 Expectation Failed (RFC 9110 §15.5.18).
    public static let expectationFailed = Self(status: .expectationFailed)
    /// 421 Misdirected Request (RFC 9110 §15.5.20).
    public static let misdirectedRequest = Self(status: .misdirectedRequest)
    /// 422 Unprocessable Content (RFC 9110 §15.5.21).
    public static let unprocessableContent = Self(status: .unprocessableContent)
    /// 423 Locked (RFC 4918 §11.3).
    public static let locked = Self(status: HTTPResponse.Status(code: 423, reasonPhrase: "Locked"))
    /// 424 Failed Dependency (RFC 4918 §11.4).
    public static let failedDependency = Self(status: HTTPResponse.Status(code: 424, reasonPhrase: "Failed Dependency"))
    /// 425 Too Early (RFC 8470 §5.2).
    public static let tooEarly = Self(status: .tooEarly)
    /// 426 Upgrade Required (RFC 9110 §15.5.22).
    public static let upgradeRequired = Self(status: .upgradeRequired)
    /// 428 Precondition Required (RFC 6585 §3).
    public static let preconditionRequired = Self(status: .preconditionRequired)
    /// 429 Too Many Requests: the server is limiting the client's rate (RFC 6585 §4). Its
    /// response's `Retry-After` header field says how long to wait before sending again.
    public static let tooManyRequests = Self(status: .tooManyRequests)
    /// 431 Request Header Fields Too Large (RFC 6585 §5).
    public static let requestHeaderFieldsTooLarge = Self(status: .requestHeaderFieldsTooLarge)
    /// 451 Unavailable For Legal Reasons (RFC 7725 §3).
    public static let unavailableForLegalReasons = Self(status: .unavailableForLegalReasons)
}
