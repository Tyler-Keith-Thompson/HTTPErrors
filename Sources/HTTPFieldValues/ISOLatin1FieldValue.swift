import HTTPTypes

// RFC 9110 §5.5: "A recipient SHOULD treat other allowed octets in field content (i.e.,
// obs-text) as opaque data." A `String` holds only UTF-8, so a field value holding a byte that
// isn't part of UTF-8 can't reach `init(_:context:)` as it came: `HTTPField.value` reads each such
// byte as U+FFFD. A field type whose grammar carries obs-text (a quoted-string, a comment, an
// entity tag) conforms to `ISOLatin1FieldValue` as well, and `HTTPFields.value(_:context:)` hands
// it such a value read as ISO-8859-1, each byte the scalar of the same number, the charset §5.5
// says HTTP once allowed. Every grammar here treats all bytes from 0x80 up alike, so the parsers
// read that text unchanged, and the scalars U+0080 through U+00FF in the parsed text are the bytes
// that came. `setValue(_:)` sends them back as those bytes.
//
// A protocol of its own rather than a defaulted requirement on `HTTPFieldValue`, so that every
// other conformer's protocol surface stays as it is; `HTTPFields` finds it with a dynamic cast.

/// A header field's value whose text can hold obs-text, read as ISO-8859-1 when the field's bytes
/// aren't UTF-8.
///
/// RFC 9110 §5.5 allows a field value bytes from 0x80 through 0xFF, obs-text, and says "A
/// recipient SHOULD treat other allowed octets in field content (i.e., obs-text) as opaque data."
/// A `String` can't hold bytes that aren't UTF-8, so ``HTTPTypes/HTTPFields/value(_:context:)``
/// gives a type that conforms to this protocol such a field as ISO-8859-1 text, each byte the
/// character of the same number, through ``init(isoLatin1FieldValue:context:)``. A field whose
/// bytes are all UTF-8 still reaches ``HTTPFieldValue/init(_:context:)``.
///
/// ``HTTPTypes/HTTPFields/setValue(_:)`` sends ``isoLatin1FieldValueBytes`` when it isn't `nil`, so
/// a value read from such a field goes back out in ISO-8859-1: its serialized text, each character
/// as the byte of the same number. The serialized text is the value's canonical form, so a field
/// written another way, such as with an escaped obs-text byte or extra whitespace, is sent in that
/// form, which means the same. A conforming type
/// records which initializer made a value, and gives the bytes only for a value read as
/// ISO-8859-1. ``WWWAuthenticate`` and ``ProxyAuthenticate`` conform.
///
/// Conform when the field's grammar carries obs-text opaquely, as a quoted-string or a comment
/// does, so the parser reads the characters U+0080 through U+00FF as it reads the bytes from 0x80
/// up.
public protocol ISOLatin1FieldValue: HTTPFieldValue {
    /// Parses a value of the field from bytes that aren't UTF-8, given as ISO-8859-1 text: each
    /// byte as the character of the same number.
    ///
    /// - Parameters:
    ///   - fieldValue: The field's value as ISO-8859-1 text, its lines joined as
    ///     ``HTTPFieldValue/init(_:context:)``'s are.
    ///   - context: What parsing needs besides `fieldValue`.
    /// - Throws: ``HTTPFieldValue/Failure`` when `fieldValue` is not a value of the field.
    init(isoLatin1FieldValue fieldValue: String, context: Context) throws(Failure)

    /// The bytes the value is sent as, or `nil` to send ``HTTPFieldValue/fieldValue``'s UTF-8.
    ///
    /// A value read through ``init(isoLatin1FieldValue:context:)`` gives its text's characters as
    /// the bytes of the same numbers; any other value gives `nil`.
    var isoLatin1FieldValueBytes: [UInt8]? { get }
}
