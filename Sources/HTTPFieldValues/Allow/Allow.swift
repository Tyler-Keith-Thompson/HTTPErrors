import HTTPTypes
internal import Parsing

/// The value of an `Allow` header field (RFC 9110 §10.2.1): the methods the target resource
/// supports, in the order the server sent them.
///
/// A 405 Method Not Allowed carries one (RFC 9110 §15.5.6), so read the field from that response:
///
/// ```swift
/// if response.status == .methodNotAllowed {
///     let allowed = try response.headerFields.value(Allow.self)?.methods ?? []
///     let canReplace = allowed.contains(.put)
/// }
/// ```
///
/// Equality compares the methods in order, each exactly, as method names are case-sensitive
/// (RFC 9110 §9.1).
public struct Allow: HTTPFieldValue {
    /// The methods, in the order they were written.
    ///
    /// An empty list means the resource allows no methods, which RFC 9110 §10.2.1 lets a server
    /// say: "the resource might be temporarily disabled by resource configuration".
    public let methods: [HTTPRequest.Method]

    /// An `Allow` value of `methods`, sent in order.
    ///
    /// - Parameter methods: The methods. An empty list sends an empty field value, which means no
    ///   methods are allowed.
    public init(_ methods: [HTTPRequest.Method]) {
        self.methods = methods
    }
}

extension Allow {
    /// Parses an `Allow` field value, `#method` (RFC 9110 §10.2.1), where each method is a token
    /// (§9.1).
    ///
    /// The list is read as RFC 9110 §5.6.1.2 has a recipient read one: elements separated by
    /// commas, with optional spaces and tabs around each, and empty elements skipped. A field on
    /// more than one line, joined with a comma, reads as one list, and an empty value, or one of
    /// empty elements only, is the empty list. Methods keep the case they were written in and the
    /// order they came in, a method listed twice included.
    ///
    /// - Parameters:
    ///   - fieldValue: The field's value.
    ///   - context: Nothing; the field's text is all parsing needs.
    /// - Throws: ``MalformedAllow`` when an element is not a token, or two methods have no comma
    ///   between them.
    /// - Complexity: O(*n*), where *n* is the length of `fieldValue` in UTF-8.
    public init(_ fieldValue: String, context: Void = ()) throws(MalformedAllow) {
        do {
            // Allow = #method, method = token (RFC 9110 §10.2.1, §9.1). Every token is a method
            // name HTTPTypes accepts, so the map never gives nil; compactMap rather than a force
            // unwrap keeps that a parse failure should HTTPTypes ever narrow it.
            self.init(try CommaSeparatedList { Token().compactMap { HTTPRequest.Method($0) } }.parse(fieldValue))
        } catch {
            throw MalformedAllow()
        }
    }

    /// The value as it is sent: the methods in order, separated by a comma and a space, the form
    /// RFC 9110 §5.6.1.1 has a sender generate; empty for none.
    ///
    /// - Complexity: O(*n*), where *n* is the length of the result.
    public var fieldValue: String {
        methods.map(\.rawValue).joined(separator: ", ")
    }

    /// `Allow`.
    public static var fieldName: HTTPField.Name { .allow }
}
