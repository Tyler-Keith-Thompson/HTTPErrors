import HTTPTypes

/// The value of a `Proxy-Authenticate` response header field (RFC 9110 §11.7.1): the challenges a
/// proxy accepts credentials for, in the order it sent them.
///
/// It has the grammar of ``WWWAuthenticate`` and is read the same way (§11.7.1 points to
/// §11.6.1's parsing). A 407 Proxy Authentication Required carries one.
///
/// Equality compares the challenges in order, and whether the value was read as ISO-8859-1.
///
/// Read from a field whose bytes aren't all UTF-8, a value holds its text as ISO-8859-1, compares
/// unequal to the same text read from UTF-8, and is sent in ISO-8859-1, as
/// ``ISOLatin1FieldValue`` describes.
public struct ProxyAuthenticate: ISOLatin1FieldValue {
    /// Whether the value was read as ISO-8859-1 text from a field whose bytes aren't all UTF-8;
    /// only `init(isoLatin1FieldValue:context:)` sets it.
    var isISOLatin1 = false

    /// The challenges, in the order they were written.
    public let challenges: [Challenge]

    /// A `Proxy-Authenticate` value of `challenges`, sent in order.
    ///
    /// - Parameter challenges: The challenges. An empty list sends an empty field value, which
    ///   the list grammar allows.
    public init(_ challenges: [Challenge]) {
        self.challenges = challenges
    }
}

extension ProxyAuthenticate {
    /// Parses a `Proxy-Authenticate` field value, `#challenge` (RFC 9110 §11.7.1), as
    /// ``WWWAuthenticate/init(_:context:)`` does.
    ///
    /// - Parameters:
    ///   - fieldValue: The field's value.
    ///   - context: Nothing; the field's text is all parsing needs.
    /// - Throws: ``MalformedAuthentication`` when `fieldValue` breaks the grammar.
    /// - Complexity: O(*n* + *k*), where *n* is the length of `fieldValue` in UTF-8 and *k* the
    ///   number of parameters.
    public init(_ fieldValue: String, context: Void = ()) throws(MalformedAuthentication) {
        self.init(try [Challenge](parsing: fieldValue))
    }

    /// The value as it is sent, as ``WWWAuthenticate/fieldValue`` is.
    ///
    /// - Complexity: O(*n*), where *n* is the length of the result.
    public var fieldValue: String {
        challenges.listFieldValue
    }

    /// `Proxy-Authenticate`.
    public static var fieldName: HTTPField.Name { .proxyAuthenticate }

    /// Parses a `Proxy-Authenticate` field value given as ISO-8859-1 text, read from bytes that
    /// aren't all UTF-8, as ``init(_:context:)`` does, and records that it was.
    ///
    /// - Parameters:
    ///   - fieldValue: The field's value, each byte as the character of the same number.
    ///   - context: Nothing; the field's text is all parsing needs.
    /// - Throws: ``MalformedAuthentication`` when `fieldValue` breaks the grammar.
    /// - Complexity: O(*n* + *k*), where *n* is the length of `fieldValue` in UTF-8 and *k* the
    ///   number of parameters.
    public init(isoLatin1FieldValue fieldValue: String, context: Void = ()) throws(MalformedAuthentication) {
        try self.init(flaggingISOLatin1FieldValue: fieldValue, context: context)
    }

    /// The value's serialized text as ISO-8859-1 bytes, for a value read as ISO-8859-1, or `nil`
    /// for any other.
    ///
    /// - Complexity: O(*n*), where *n* is the length of ``fieldValue``.
    public var isoLatin1FieldValueBytes: [UInt8]? {
        flaggedISOLatin1FieldValueBytes
    }
}

extension ProxyAuthenticate: ISOLatin1FlaggedFieldValue {}
