import Foundation
import HTTPTypes

// The payload departs from the payload-free rule on purpose: a 5xx's header fields
// (`Retry-After` on a 503), its body and the request it answers (whose method says whether it may
// be repeated) are what the caller acts on, and a payload-free error would lose them. Equality
// compares the status alone, so the constants below match a thrown error whatever it carries.
/// A response whose status is a server error, 500 through 599 (RFC 9110 §15.6): the server
/// failed to fulfill a request that may be valid.
///
/// An HTTP client throws one for any 5xx answer, including a code HTTPTypes doesn't name. It
/// carries the request, the response, the body and the URL the response came from. Match a
/// status with its constant:
///
/// ```swift
/// do {
///     return try send()
/// } catch HTTPServerError.serviceUnavailable {
///     return nil
/// }
/// ```
public struct HTTPServerError: HTTPError {
    /// The error's status, 500 through 599: 500 for a response whose status code is invalid.
    public let status: HTTPResponse.Status
    /// The request that was answered, as it was sent; `nil` for a constant or when the client
    /// didn't keep it.
    public let request: HTTPRequest?
    /// The response that carried the status, as it was received; `nil` for a constant.
    ///
    /// For an error made with ``init(request:invalidStatusResponse:data:url:)``, its status is the
    /// invalid code that arrived, not the error's ``status``.
    public let response: HTTPResponse?
    /// The response's body; `nil` for a constant or when the client didn't read it.
    public let data: Data?
    /// The URL the response came from, after any redirects; `nil` for a constant or when the client
    /// didn't keep it.
    ///
    /// RFC 3986 §5.1.3 makes it the response's base URI, the context for the relative references
    /// its header fields and body hold.
    public let url: URL?

    /// Makes the error for a 5xx `response` to `request`, with its body and the URL it came from.
    ///
    /// An HTTP client makes one for each 5xx it receives. A test can make one to throw from a test
    /// double, so the caller sees what a real answer carries:
    ///
    /// ```swift
    /// let error = try HTTPServerError(
    ///     request: HTTPRequest(method: .get, url: url),
    ///     response: HTTPResponse(status: .serviceUnavailable),
    ///     data: Data(),
    ///     url: url
    /// )
    /// ```
    ///
    /// A client that must not keep the request or body, because the request carries a credential
    /// or the body is streamed, passes the response alone:
    /// `try HTTPServerError(response: response)`.
    ///
    /// - Parameters:
    ///   - request: The request that was answered, as it was sent, or `nil` to leave it out.
    ///   - response: The response, whose status is 500 through 599.
    ///   - data: The response's body, or `nil` to leave it out.
    ///   - url: The URL the response came from: the one a redirect ended at, or the request's
    ///     URL when it wasn't redirected (RFC 3986 §5.1.3); `nil` to leave it out.
    /// - Throws: ``NotServerErrorStatus`` when `response`'s status is not 500 through 599.
    public init(
        request: HTTPRequest? = nil,
        response: HTTPResponse,
        data: Data? = nil,
        url: URL? = nil
    ) throws(NotServerErrorStatus) {
        guard response.status.kind == .serverError else { throw NotServerErrorStatus() }
        self.init(status: response.status, request: request, response: response, data: data, url: url)
    }

    /// Makes a 500 error for a `response` to `request` whose status code is outside 100 through
    /// 599, with its body and the URL it came from.
    ///
    /// RFC 9110 §15 has a client treat a response with an invalid status code as a 500 (Internal
    /// Server Error). The error's ``status`` is 500, so it matches
    /// ``internalServerError``, and its ``response`` is the one received, so the caller can still
    /// see the code that arrived:
    ///
    /// ```swift
    /// let error = try HTTPServerError(invalidStatusResponse: HTTPResponse(status: 600))
    /// ```
    ///
    /// - Parameters:
    ///   - request: The request that was answered, as it was sent, or `nil` to leave it out.
    ///   - invalidStatusResponse: The response, whose status code is below 100 or above 599.
    ///   - data: The response's body, or `nil` to leave it out.
    ///   - url: The URL the response came from: the one a redirect ended at, or the request's
    ///     URL when it wasn't redirected (RFC 3986 §5.1.3); `nil` to leave it out.
    /// - Throws: ``NotServerErrorStatus`` when `invalidStatusResponse`'s status is 100 through 599,
    ///   a valid code, which ``init(request:response:data:url:)`` or
    ///   ``HTTPClientError/init(request:response:data:url:)`` takes when it is an error status.
    public init(
        request: HTTPRequest? = nil,
        invalidStatusResponse response: HTTPResponse,
        data: Data? = nil,
        url: URL? = nil
    ) throws(NotServerErrorStatus) {
        guard response.status.kind == .invalid else { throw NotServerErrorStatus() }
        self.init(status: .internalServerError, request: request, response: response, data: data, url: url)
    }

    /// The error with `status`, carrying what is given; a constant carries nothing.
    private init(
        status: HTTPResponse.Status,
        request: HTTPRequest? = nil,
        response: HTTPResponse? = nil,
        data: Data? = nil,
        url: URL? = nil
    ) {
        self.status = status
        self.request = request
        self.response = response
        self.data = data
        self.url = url
    }

    /// Whether the two have the same status, whatever they carry.
    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.status == rhs.status
    }

    /// Hashes the status alone, as equality compares it.
    public func hash(into hasher: inout Hasher) {
        hasher.combine(status)
    }

    /// Whether `error` is an ``HTTPServerError`` with `pattern`'s status, so a `catch` or `case`
    /// can name a constant: `catch HTTPServerError.serviceUnavailable`.
    public static func ~= (pattern: Self, error: any Error) -> Bool {
        (error as? Self) == pattern
    }
}

// One constant per 5xx code in the IANA HTTP Status Code Registry, named after its reason
// phrase. 510 is left out because the registry marks it obsoleted; an unregistered code gets no
// constant, though an error built from one still matches by status.
extension HTTPServerError {
    /// 500 Internal Server Error (RFC 9110 §15.6.1).
    public static let internalServerError = Self(status: .internalServerError)
    /// 501 Not Implemented (RFC 9110 §15.6.2).
    public static let notImplemented = Self(status: .notImplemented)
    /// 502 Bad Gateway (RFC 9110 §15.6.3).
    public static let badGateway = Self(status: .badGateway)
    /// 503 Service Unavailable: the server is overloaded or down for maintenance, for now
    /// (RFC 9110 §15.6.4). Its response's `Retry-After` header field says how long to wait before
    /// sending again.
    public static let serviceUnavailable = Self(status: .serviceUnavailable)
    /// 504 Gateway Timeout (RFC 9110 §15.6.5).
    public static let gatewayTimeout = Self(status: .gatewayTimeout)
    /// 505 HTTP Version Not Supported (RFC 9110 §15.6.6).
    public static let httpVersionNotSupported = Self(status: .httpVersionNotSupported)
    /// 506 Variant Also Negotiates (RFC 2295 §8.1).
    public static let variantAlsoNegotiates = Self(status: HTTPResponse.Status(code: 506, reasonPhrase: "Variant Also Negotiates"))
    /// 507 Insufficient Storage (RFC 4918 §11.5).
    public static let insufficientStorage = Self(status: HTTPResponse.Status(code: 507, reasonPhrase: "Insufficient Storage"))
    /// 508 Loop Detected (RFC 5842 §7.2).
    public static let loopDetected = Self(status: HTTPResponse.Status(code: 508, reasonPhrase: "Loop Detected"))
    /// 511 Network Authentication Required (RFC 6585 §6).
    public static let networkAuthenticationRequired = Self(status: .networkAuthenticationRequired)
}
