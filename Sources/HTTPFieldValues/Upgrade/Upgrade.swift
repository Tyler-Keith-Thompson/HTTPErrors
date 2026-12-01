import HTTPTypes
internal import Parsing

/// The value of an `Upgrade` header field (RFC 9110 §7.8): the protocols a sender offers to
/// switch to, in its order of preference.
///
/// A 426 Upgrade Required sends one naming the protocols the server requires (RFC 9110
/// §15.5.22):
///
/// ```swift
/// if response.status == .upgradeRequired {
///     let products = try response.headerFields.value(Upgrade.self)?.products ?? []
///     let offersTLS = products.contains { $0.name.lowercased() == "tls" }
/// }
/// ```
///
/// Equality compares the products in order.
public struct Upgrade: HTTPFieldValue {
    /// The protocols, in the order they were written, the most preferred first.
    public let products: [Product]

    /// An `Upgrade` value of `products`, sent in order.
    ///
    /// - Parameter products: The protocols, the most preferred first. An empty list sends an
    ///   empty field value, which the list grammar allows.
    public init(_ products: [Product]) {
        self.products = products
    }
}

extension Upgrade {
    /// Parses an `Upgrade` field value, `#protocol` (RFC 9110 §7.8), where each protocol is
    /// `protocol-name ["/" protocol-version]`, both tokens, such as `HTTP/2.0` or `websocket`.
    ///
    /// The list is read as RFC 9110 §5.6.1.2 has a recipient read one: elements separated by
    /// commas, with optional spaces and tabs around each, and empty elements skipped. A field on
    /// more than one line, joined with a comma, reads as one list, and a value with no protocols,
    /// such as an empty one, is the empty list. No whitespace may stand around the `/`.
    ///
    /// - Parameters:
    ///   - fieldValue: The field's value.
    ///   - context: Nothing; the field's text is all parsing needs.
    /// - Throws: ``MalformedUpgrade`` when a name or version is not a token, a `/` has no version
    ///   after it, or two protocols have no comma between them.
    /// - Complexity: O(*n*), where *n* is the length of `fieldValue` in UTF-8.
    public init(_ fieldValue: String, context: Void = ()) throws(MalformedUpgrade) {
        do {
            self.init(try CommaSeparatedList { Product.parser() }.parse(fieldValue))
        } catch {
            throw MalformedUpgrade()
        }
    }

    /// The value as it is sent: the protocols in order, each its name and any `/` and version,
    /// separated by a comma and a space, the form RFC 9110 §5.6.1.1 has a sender generate; empty
    /// for none.
    ///
    /// - Complexity: O(*n*), where *n* is the length of the result.
    public var fieldValue: String {
        products.map(\.fieldValue).joined(separator: ", ")
    }

    /// `Upgrade`.
    public static var fieldName: HTTPField.Name { .upgrade }
}
