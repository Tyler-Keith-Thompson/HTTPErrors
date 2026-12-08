/// A field value that is read as ISO-8859-1 or not as a whole, and records which.
///
/// Its conformers' public witnesses of ``ISOLatin1FieldValue`` call the helpers below, which can't
/// be public themselves on an internal protocol.
protocol ISOLatin1FlaggedFieldValue: ISOLatin1FieldValue {
    /// Whether the value was read from a field whose bytes aren't UTF-8, so its text is
    /// ISO-8859-1: part of equality, since those bytes differ from the same text's UTF-8.
    var isISOLatin1: Bool { get set }
}

extension ISOLatin1FlaggedFieldValue {
    /// Parses `fieldValue` as `init(_:context:)` does, and flags the value as read from
    /// ISO-8859-1 text.
    ///
    /// - Throws: ``HTTPFieldValue/Failure`` when `fieldValue` is not a value of the field.
    init(flaggingISOLatin1FieldValue fieldValue: String, context: Context) throws(Failure) {
        self = try Self(fieldValue, context: context)
        isISOLatin1 = true
    }

    /// The serialized text's ISO-8859-1 bytes for a flagged value, and `nil` for any other.
    var flaggedISOLatin1FieldValueBytes: [UInt8]? {
        isISOLatin1 ? fieldValue.isoLatin1Bytes : nil
    }
}

extension String {
    /// The text's bytes as ISO-8859-1: each scalar up to U+00FF as the byte of the same number.
    ///
    /// Text parsed from ISO-8859-1 holds no other scalar, as each piece of it is either a byte
    /// of the field or ASCII the serializer adds; any other scalar is sent as its UTF-8, rather
    /// than trapping on a value that can't arise.
    ///
    /// - Complexity: O(*n*) in the length of the text.
    fileprivate var isoLatin1Bytes: [UInt8] {
        var bytes: [UInt8] = []
        bytes.reserveCapacity(unicodeScalars.count)
        for scalar in unicodeScalars {
            if scalar.value <= 0xFF {
                bytes.append(UInt8(scalar.value))
            } else {
                bytes.append(contentsOf: String(scalar).utf8)
            }
        }
        return bytes
    }
}
