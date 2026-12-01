/// An `Upgrade` field value or protocol RFC 9110 §7.8 does not allow: a name or version that is
/// not a token, a `/` with no version after it, or two protocols with no comma between them.
///
/// ``Upgrade/init(_:context:)`` and ``Upgrade/Product/init(name:version:)`` throw it.
public struct MalformedUpgrade: Error, Hashable, Sendable {
    /// Creates the error.
    public init() {}
}
