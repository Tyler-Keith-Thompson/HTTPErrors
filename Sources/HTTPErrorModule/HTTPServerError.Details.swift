import Foundation
import HTTPFieldValues
import HTTPTypes

extension HTTPServerError {
    /// What RFC 9110 defines a response with the error's status to carry, as typed values, so a
    /// caller can act on a status without reading header fields itself.
    ///
    /// Switch over ``HTTPServerError/details(receivedAt:)``:
    ///
    /// ```swift
    /// if case .serviceUnavailable(let retryAfter?) = error.details(receivedAt: receivedAt) {
    ///     try await clock.sleep(for: retryAfter.delay(after: receivedAt))
    /// }
    /// ```
    ///
    /// The associated value is `nil` when the response has no such field, when the field is
    /// malformed, or when the error is a constant, which carries no response.
    public enum Details: Hashable, Sendable {
        /// 503 Service Unavailable: how long the server expects the overload or maintenance to
        /// last (RFC 9110 §15.6.4), from `Retry-After`.
        case serviceUnavailable(RetryAfter?)
        /// Any other status, registered or not, such as 500 or 599: RFC 9110 defines no header
        /// field for it to carry. Read ``HTTPServerError/response`` for its fields.
        case other
    }

    /// What the response defines for the error's status, read from its header fields.
    ///
    /// Never throws: a field that is absent or malformed gives `nil`, as does a constant such as
    /// ``HTTPServerError/serviceUnavailable``, which has no response.
    ///
    /// - Parameter receivedAt: When the response arrived, which an RFC 850 date in `Retry-After`
    ///   reads for its century.
    /// - Returns: The status's case, carrying its parsed field.
    /// - Complexity: O(*n*) in the number of header fields, plus the length of the field's value.
    public func details(receivedAt: Date) -> Details {
        switch status {
        case .serviceUnavailable: .serviceUnavailable(field(RetryAfter.self, context: receivedAt))
        default: .other
        }
    }
}

extension HTTPServerError {
    // As HTTPClientError's: a malformed field reads as absent rather than throwing, so a server's
    // bad field doesn't hide the status behind a second error. Duplicated rather than shared
    // through HTTPError, where it would become API every conformer inherits.
    /// The response's field of `type`, or `nil` when there is no response, or the field is absent
    /// or malformed.
    fileprivate func field<Value: HTTPFieldValue>(_ type: Value.Type, context: Value.Context) -> Value? {
        try? response?.headerFields.value(type, context: context)
    }
}
