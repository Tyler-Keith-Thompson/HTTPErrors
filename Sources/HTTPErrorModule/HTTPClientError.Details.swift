import Foundation
import HTTPFieldValues
import HTTPTypes

extension HTTPClientError {
    /// What RFC 9110 and its companions define a response with the error's status to carry, as
    /// typed values, so a caller can act on a status without reading header fields itself.
    ///
    /// Switch over ``HTTPClientError/details(receivedAt:)``:
    ///
    /// ```swift
    /// switch error.details(receivedAt: receivedAt) {
    /// case .tooManyRequests(let retryAfter?):
    ///     try await clock.sleep(for: retryAfter.delay(after: receivedAt))
    /// case .unauthorized(let challenges?):
    ///     try await signIn(answering: challenges)
    /// default:
    ///     throw error
    /// }
    /// ```
    ///
    /// Each associated value is `nil` when the response has no such field, when the field is
    /// malformed, or when the error is a constant, which carries no response.
    public enum Details: Hashable, Sendable {
        /// 401 Unauthorized: the challenges the origin server accepts credentials for (RFC 9110
        /// §15.5.2), from `WWW-Authenticate`.
        case unauthorized(WWWAuthenticate?)
        /// 405 Method Not Allowed: the methods the target resource supports (RFC 9110 §15.5.6),
        /// from `Allow`.
        case methodNotAllowed(Allow?)
        /// 407 Proxy Authentication Required: the challenges the proxy accepts credentials for
        /// (RFC 9110 §15.5.8), from `Proxy-Authenticate`.
        case proxyAuthenticationRequired(ProxyAuthenticate?)
        /// 413 Content Too Large: when a temporary condition is expected to end (RFC 9110
        /// §15.5.14), from `Retry-After`.
        case contentTooLarge(RetryAfter?)
        /// 416 Range Not Satisfiable: the representation's current length (RFC 9110 §15.5.17),
        /// from `Content-Range`.
        case rangeNotSatisfiable(ContentRange?)
        /// 426 Upgrade Required: the protocols the server requires the client to switch to
        /// (RFC 9110 §15.5.22), from `Upgrade`.
        case upgradeRequired(Upgrade?)
        /// 429 Too Many Requests: how long to wait before sending again (RFC 6585 §4), from
        /// `Retry-After`.
        case tooManyRequests(RetryAfter?)
        /// Any other status, registered or not, such as 404 or 420: the RFCs define no header
        /// field for it to carry. Read ``HTTPClientError/response`` for its fields.
        case other
    }

    /// What the response defines for the error's status, read from its header fields.
    ///
    /// Never throws: a field that is absent or malformed gives `nil`, as does a constant such as
    /// ``HTTPClientError/tooManyRequests``, which has no response.
    ///
    /// - Parameter receivedAt: When the response arrived, which an RFC 850 date in `Retry-After`
    ///   reads for its century.
    /// - Returns: The status's case, carrying its parsed field.
    /// - Complexity: O(*n*) in the number of header fields, plus the length of the field's value.
    public func details(receivedAt: Date) -> Details {
        switch status {
        case .unauthorized: .unauthorized(field(WWWAuthenticate.self, context: ()))
        case .methodNotAllowed: .methodNotAllowed(field(Allow.self, context: ()))
        case .proxyAuthenticationRequired: .proxyAuthenticationRequired(field(ProxyAuthenticate.self, context: ()))
        case .contentTooLarge: .contentTooLarge(field(RetryAfter.self, context: receivedAt))
        case .rangeNotSatisfiable: .rangeNotSatisfiable(field(ContentRange.self, context: ()))
        case .upgradeRequired: .upgradeRequired(field(Upgrade.self, context: ()))
        case .tooManyRequests: .tooManyRequests(field(RetryAfter.self, context: receivedAt))
        default: .other
        }
    }
}

extension HTTPClientError {
    // A malformed field reads as absent rather than throwing: the error is already being
    // handled, and a server's bad field shouldn't hide the status behind a second error. The
    // field's own parser throws for a caller that wants to know.
    /// The response's field of `type`, or `nil` when there is no response, or the field is absent
    /// or malformed.
    fileprivate func field<Value: HTTPFieldValue>(_ type: Value.Type, context: Value.Context) -> Value? {
        try? response?.headerFields.value(type, context: context)
    }
}
