import Foundation
import HTTPTypes

extension HTTPResponse {
    /// Whether the server is limiting the client's rate: a 429 Too Many Requests (RFC 6585 §4).
    ///
    /// A 503 Service Unavailable is not rate limiting: RFC 9110 §15.6.4 makes it a temporary
    /// overload, whether or not it has a `Retry-After` field.
    ///
    /// - Complexity: O(1).
    public var isRateLimited: Bool {
        status == .tooManyRequests
    }

    /// The response's `Retry-After` field, parsed, or `nil` when it has none.
    ///
    /// - Parameter receivedAt: When the response arrived, which an RFC 850 date reads for its
    ///   century.
    /// - Returns: How long the server asks the client to wait, or `nil` without the field.
    /// - Throws: ``MalformedRetryAfter`` when the field is present but is not a `Retry-After`
    ///   value, including when it is on more than one line.
    /// - Complexity: O(*n*) in the number of header fields, plus the length of the field's value.
    public func retryAfter(receivedAt: Date) throws(MalformedRetryAfter) -> RetryAfter? {
        try headerFields.value(RetryAfter.self, context: receivedAt)
    }
}
