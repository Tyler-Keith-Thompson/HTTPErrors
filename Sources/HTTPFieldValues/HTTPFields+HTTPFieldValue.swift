import HTTPTypes

extension HTTPFields {
    /// The value of the field `type` reads, parsed, or `nil` when these fields don't include it.
    ///
    /// A field on more than one line is parsed once, its lines joined with a comma and a space (RFC
    /// 9110 §5.3), or with a semicolon and a space for `Cookie`. A single-valued field such as
    /// `Retry-After` then throws, as ``HTTPFieldValue`` describes. `Set-Cookie` "cannot be
    /// combined into a single field value" (§5.3), so parse each of `self[values: .setCookie]` on
    /// its own instead.
    ///
    /// A field whose bytes aren't all UTF-8 reaches a type that conforms to
    /// ``ISOLatin1FieldValue`` as ISO-8859-1 text, each byte the character of the same number,
    /// through ``ISOLatin1FieldValue/init(isoLatin1FieldValue:context:)``; other types get each
    /// such byte as U+FFFD. When any line isn't UTF-8, every line is read as ISO-8859-1, so a
    /// UTF-8 line beside it reads as its bytes' ISO-8859-1 characters.
    ///
    /// - Parameters:
    ///   - type: The type of the field's value.
    ///   - context: What parsing the value needs besides its text.
    /// - Returns: The parsed value, or `nil` when the field is absent.
    /// - Throws: The type's ``HTTPFieldValue/Failure`` when the field is present but malformed.
    /// - Complexity: O(*n*) in the number of fields, plus the parse.
    public func value<Value: HTTPFieldValue>(_ type: Value.Type, context: Value.Context) throws(Value.Failure) -> Value? {
        let fields = self[fields: Value.fieldName]
        guard let first = fields.first else { return nil }
        let separator = Value.fieldName == .cookie ? "; " : ", "
        if let isoLatin1Type = Value.self as? any ISOLatin1FieldValue.Type, !fields.allSatisfy(\.isUTF8) {
            return try Value.parse(isoLatin1FieldValue: fields.isoLatin1Value(separator: separator), context: context, as: isoLatin1Type)
        }
        // How `self[name]` joins the lines, without finding them a second time.
        let fieldValue = fields.count == 1 ? first.value : fields.map(\.value).joined(separator: separator)
        return try Value(fieldValue, context: context)
    }

    /// The value of the field `type` reads, parsed, or `nil` when these fields don't include it,
    /// for a type whose parsing needs nothing but the field's text.
    ///
    /// A field on more than one line is parsed once, its lines joined as
    /// ``value(_:context:)`` joins them; read `Set-Cookie` line by line instead.
    ///
    /// - Parameter type: The type of the field's value.
    /// - Returns: The parsed value, or `nil` when the field is absent.
    /// - Throws: The type's ``HTTPFieldValue/Failure`` when the field is present but malformed.
    /// - Complexity: O(*n*) in the number of fields, plus the parse.
    public func value<Value: HTTPFieldValue>(_ type: Value.Type) throws(Value.Failure) -> Value? where Value.Context == Void {
        try value(type, context: ())
    }

    /// Sets the field `value`'s type names to the value, serialized, replacing every line of that
    /// field these fields had.
    ///
    /// On a response a server sends:
    ///
    /// ```swift
    /// var response = HTTPResponse(status: .tooManyRequests)
    /// response.headerFields.setValue(RetryAfter.delaySeconds(120))
    /// ```
    ///
    /// A value whose ``ISOLatin1FieldValue/isoLatin1FieldValueBytes`` isn't `nil`, one read from a
    /// field whose bytes aren't all UTF-8, is sent as those bytes on one line, its serialized text in ISO-8859-1; any other is sent
    /// as its ``HTTPFieldValue/fieldValue``'s UTF-8.
    ///
    /// - Parameter value: The field's new value.
    /// - Complexity: O(*n*) in the number of fields, plus the serialization.
    public mutating func setValue<Value: HTTPFieldValue>(_ value: Value) {
        if let isoLatin1Value = value as? any ISOLatin1FieldValue, let bytes = isoLatin1Value.isoLatin1FieldValueBytes {
            self[fields: Value.fieldName] = [HTTPField(name: Value.fieldName, value: bytes)]
        } else {
            self[Value.fieldName] = value.fieldValue
        }
    }
}

extension HTTPFieldValue {
    // `value(_:context:)` takes any `HTTPFieldValue`, so it finds `ISOLatin1FieldValue` through a
    // dynamic cast of `Self` rather than an overload, which a caller generic over `HTTPFieldValue`
    // would never reach. `type` is that cast's result, `Self`'s own metatype, so each force cast
    // below converts a value to the type it already has, which the compiler can't see through the
    // cast: none can fire.
    /// Parses `fieldValue`, ISO-8859-1 text, as `type`, which is `Self`.
    fileprivate static func parse<ISOLatin1Value: ISOLatin1FieldValue>(
        isoLatin1FieldValue fieldValue: String,
        context: Context,
        as type: ISOLatin1Value.Type
    ) throws(Failure) -> Self {
        do {
            return try ISOLatin1Value(isoLatin1FieldValue: fieldValue, context: context as! ISOLatin1Value.Context) as! Self
        } catch {
            throw error as! Failure
        }
    }
}

extension HTTPField {
    /// Whether the field's value bytes are UTF-8, so `value` holds them all.
    ///
    /// - Complexity: O(*n*) in the length of the value.
    fileprivate var isUTF8: Bool {
        withUnsafeBytesOfValue { bytes in
            // ASCII first, the common case, which needs no decoding.
            bytes.allSatisfy { $0 < 0x80 }
                || !transcode(bytes.makeIterator(), from: UTF8.self, to: UTF32.self, stoppingOnError: true, into: { _ in })
        }
    }
}

extension [HTTPField] {
    /// The fields' values joined with `separator`, each byte read as the ISO-8859-1 scalar of the
    /// same number.
    ///
    /// - Complexity: O(*n*) in the total length of the values.
    fileprivate func isoLatin1Value(separator: String) -> String {
        var scalars = String.UnicodeScalarView()
        for (index, field) in enumerated() {
            if index > 0 { scalars.append(contentsOf: separator.unicodeScalars) }
            field.withUnsafeBytesOfValue { bytes in
                scalars.append(contentsOf: bytes.lazy.map { Unicode.Scalar($0) })
            }
        }
        return String(scalars)
    }
}
