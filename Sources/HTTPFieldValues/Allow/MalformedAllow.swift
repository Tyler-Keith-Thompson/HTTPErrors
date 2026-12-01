/// An `Allow` field value that is not a list of methods (RFC 9110 §10.2.1): an element that is not
/// a token, or two methods with no comma between them.
///
/// ``Allow/init(_:context:)`` throws it.
public struct MalformedAllow: Error, Hashable, Sendable {
    /// Creates the error.
    public init() {}
}
