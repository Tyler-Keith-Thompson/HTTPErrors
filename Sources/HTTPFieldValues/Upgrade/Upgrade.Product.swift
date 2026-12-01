internal import Parsing

// "Product" is RFC 2616 §14.42's name for an Upgrade element, which RFC 9110 calls a protocol;
// `Protocol` can't name a nested type in Swift.
extension Upgrade {
    /// A protocol an `Upgrade` field names (RFC 9110 §7.8): a name and an optional version, such
    /// as `HTTP/2.0` or `websocket`.
    ///
    /// Equality compares the name case-insensitively, as RFC 9110 §16.7 makes protocol names, and
    /// the version exactly.
    public struct Product: Hashable, Sendable {
        /// The protocol's name, a token, as it was written, such as `HTTP`.
        public let name: String
        /// The protocol's version, a token, or `nil` when none was given.
        public let version: String?

        /// A protocol named `name`, of `version` when one is given.
        ///
        /// - Parameters:
        ///   - name: The protocol's name, a token (RFC 9110 §5.6.2).
        ///   - version: The protocol's version, a token, or `nil` for none; none by default.
        /// - Throws: ``MalformedUpgrade`` when `name` or `version` is not a token.
        /// - Complexity: O(*n*), where *n* is the length of `name` and `version` in UTF-8.
        public init(name: String, version: String? = nil) throws(MalformedUpgrade) {
            guard name.utf8.isToken, version?.utf8.isToken ?? true else { throw MalformedUpgrade() }
            self.init(uncheckedName: name, version: version)
        }

        /// A protocol whose name and version the caller has already checked.
        init(uncheckedName name: String, version: String?) {
            self.name = name
            self.version = version
        }
    }
}

extension Upgrade.Product {
    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.name.asciiLowercased == rhs.name.asciiLowercased && lhs.version == rhs.version
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(name.asciiLowercased)
        hasher.combine(version)
    }

    /// The protocol as it is sent: its name, then `/` and its version when it has one.
    var fieldValue: String {
        version.map { "\(name)/\($0)" } ?? name
    }

    /// Reads a protocol, `protocol-name ["/" protocol-version]` (RFC 9110 §7.8).
    static func parser() -> some Parser<Substring.UTF8View, Upgrade.Product> {
        Parse { (name: String, version: String?) in Upgrade.Product(uncheckedName: name, version: version) } with: {
            Token()
            Optionally {
                "/".utf8
                Token()
            }
        }
    }
}
