/// A `Content-Range` field value or part RFC 9110 §14.4 does not allow: a value that breaks the
/// grammar, a unit that is not a token, a number greater than `UInt64.max`, a last position less
/// than the first, or a complete length no greater than the last position.
///
/// ``ContentRange/init(_:context:)`` and ``ContentRange/init(unit:range:)`` throw it.
public struct MalformedContentRange: Error, Hashable, Sendable {
    /// Creates the error.
    public init() {}
}
