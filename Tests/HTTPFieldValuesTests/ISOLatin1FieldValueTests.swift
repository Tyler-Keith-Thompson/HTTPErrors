// RFC 9110 §5.5 has a recipient "treat other allowed octets in field content (i.e., obs-text) as
// opaque data". A type adopting ISOLatin1FieldValue reads a field whose bytes aren't all UTF-8 as
// ISO-8859-1 text, each byte the character of the same number, and setValue sends it back as those
// bytes; any other type gets HTTPField.value's reading. Each field is made from raw bytes, as a
// transport that keeps them makes it.

import HTTPFieldValues
import HTTPTypes
import Testing

@Suite("ISOLatin1FieldValue")
struct ISOLatin1FieldValueTests {
    /// A field's text as it is, recording which initializer read it and the context passed.
    struct LatinText: ISOLatin1FieldValue {
        struct Malformed: Error, Equatable {}

        // "X-Latin" is a valid field name, so the force unwrap can't fire.
        static var fieldName: HTTPField.Name { HTTPField.Name("X-Latin")! }

        var text: String
        var context: Int
        var isISOLatin1: Bool

        // ÿ, U+00FF, comes only from the byte 0xFF, which UTF-8 never holds, so the malformed
        // value reaches the ISO-8859-1 initializer alone.
        init(_ fieldValue: String, context: Int) throws(Malformed) {
            guard !fieldValue.unicodeScalars.contains("\u{FF}") else { throw Malformed() }
            text = fieldValue
            self.context = context
            isISOLatin1 = false
        }

        init(isoLatin1FieldValue fieldValue: String, context: Int) throws(Malformed) {
            guard !fieldValue.unicodeScalars.contains("\u{FF}") else { throw Malformed() }
            text = fieldValue
            self.context = context
            isISOLatin1 = true
        }

        var fieldValue: String { text }

        var isoLatin1FieldValueBytes: [UInt8]? {
            isISOLatin1 ? text.unicodeScalars.compactMap { UInt8(exactly: $0.value) } : nil
        }
    }

    /// A field's text as it is, from a type that doesn't adopt ISOLatin1FieldValue.
    struct PlainText: HTTPFieldValue {
        // "X-Latin" is a valid field name, so the force unwrap can't fire.
        static var fieldName: HTTPField.Name { HTTPField.Name("X-Latin")! }

        var fieldValue: String

        init(_ fieldValue: String, context: Void) {
            self.fieldValue = fieldValue
        }
    }

    @Test("A field holding a byte that isn't UTF-8 reaches an adopting type as ISO-8859-1 text, with the context passed")
    func isoLatin1Read() throws {
        let line: [UInt8] = Array("caf".utf8) + [0xE9, 0x80]
        let sut = HTTPFields([HTTPField(name: LatinText.fieldName, value: line)])
        let expectedText: String = "caf\u{E9}\u{80}"
        let expectedContext: Int = 7

        let actual = try #require(try sut.value(LatinText.self, context: 7))

        #expect(actual.text == expectedText)
        #expect(actual.context == expectedContext)
        #expect(actual.isISOLatin1)
    }

    @Test("A field on two lines, one UTF-8 and one not, reaches an adopting type as ISO-8859-1 text throughout, joined with a comma and a space")
    func isoLatin1TwoLines() throws {
        let utf8Line: [UInt8] = Array("caf".utf8) + [0xC3, 0xA9]
        let isoLatin1Line: [UInt8] = Array("caf".utf8) + [0xE9]
        let sut = HTTPFields([HTTPField(name: LatinText.fieldName, value: utf8Line), HTTPField(name: LatinText.fieldName, value: isoLatin1Line)])
        let expectedText: String = "caf\u{C3}\u{A9}, caf\u{E9}"

        let actual = try #require(try sut.value(LatinText.self, context: 0))

        #expect(actual.text == expectedText)
        #expect(actual.isISOLatin1)
    }

    @Test("Cookie lines that aren't all UTF-8 reach an adopting type joined with a semicolon and a space")
    func isoLatin1CookieLines() throws {
        struct LatinCookie: ISOLatin1FieldValue {
            static var fieldName: HTTPField.Name { .cookie }

            var fieldValue: String
            var isISOLatin1: Bool

            init(_ fieldValue: String, context: Void) {
                self.fieldValue = fieldValue
                isISOLatin1 = false
            }

            init(isoLatin1FieldValue fieldValue: String, context: Void) {
                self.fieldValue = fieldValue
                isISOLatin1 = true
            }

            var isoLatin1FieldValueBytes: [UInt8]? { nil }
        }
        let sut = HTTPFields([
            HTTPField(name: .cookie, value: Array("a=caf".utf8) + [0xE9]),
            HTTPField(name: .cookie, value: Array("b=2".utf8)),
        ])
        let expected: String = "a=caf\u{E9}; b=2"

        let actual = try #require(sut.value(LatinCookie.self))

        #expect(actual.fieldValue == expected)
        #expect(actual.isISOLatin1)
    }

    @Test("A field whose bytes are all UTF-8 reaches an adopting type through init(_:context:), unflagged")
    func utf8ReachesPlainInitializer() throws {
        let line: [UInt8] = Array("caf".utf8) + [0xC3, 0xA9]
        let sut = HTTPFields([HTTPField(name: LatinText.fieldName, value: line)])
        let expectedText: String = "caf\u{E9}"
        let expectedContext: Int = 3

        let actual = try #require(try sut.value(LatinText.self, context: 3))

        #expect(actual.text == expectedText)
        #expect(actual.context == expectedContext)
        #expect(!actual.isISOLatin1)
    }

    @Test("An ASCII field reaches an adopting type through init(_:context:), unflagged")
    func asciiReachesPlainInitializer() throws {
        let sut: HTTPFields = [LatinText.fieldName: "plain"]
        let expectedText: String = "plain"

        let actual = try #require(try sut.value(LatinText.self, context: 0))

        #expect(actual.text == expectedText)
        #expect(!actual.isISOLatin1)
    }

    @Test("A field holding bytes that aren't UTF-8 throws the adopting type's error when the ISO-8859-1 text is malformed")
    func isoLatin1Malformed() {
        let sut = HTTPFields([HTTPField(name: LatinText.fieldName, value: Array("caf".utf8) + [0xFF])])

        #expect(throws: LatinText.Malformed()) { try sut.value(LatinText.self, context: 0) }
    }

    @Test("A truncated UTF-8 sequence is not UTF-8, so the field reaches an adopting type as ISO-8859-1")
    func truncatedSequence() throws {
        let line: [UInt8] = Array("caf".utf8) + [0xC3]
        let sut = HTTPFields([HTTPField(name: LatinText.fieldName, value: line)])
        let expectedText: String = "caf\u{C3}"

        let actual = try #require(try sut.value(LatinText.self, context: 0))

        #expect(actual.text == expectedText)
        #expect(actual.isISOLatin1)
    }

    @Test("setValue sends a value read as ISO-8859-1 as the bytes it was read from, on one line")
    func setValueSendsBytes() throws {
        let line: [UInt8] = Array("caf".utf8) + [0xE9, 0x80]
        let read = try #require(try HTTPFields([HTTPField(name: LatinText.fieldName, value: line)]).value(LatinText.self, context: 0))
        let expected: [[UInt8]] = [line]
        var sut = HTTPFields()
        sut.append(HTTPField(name: LatinText.fieldName, value: "old"))
        sut.append(HTTPField(name: LatinText.fieldName, value: "older"))

        sut.setValue(read)

        let actual = sut[fields: LatinText.fieldName].map { $0.withUnsafeBytesOfValue { Array($0) } }
        #expect(actual == expected)
    }

    @Test("setValue sends an adopting type's unflagged value as its text's UTF-8")
    func setValueSendsUTF8() throws {
        let line: [UInt8] = Array("caf".utf8) + [0xC3, 0xA9]
        let read = try #require(try HTTPFields([HTTPField(name: LatinText.fieldName, value: line)]).value(LatinText.self, context: 0))
        let expected: [[UInt8]] = [line]
        var sut = HTTPFields()

        sut.setValue(read)

        let actual = sut[fields: LatinText.fieldName].map { $0.withUnsafeBytesOfValue { Array($0) } }
        #expect(actual == expected)
    }

    @Test("A value read as ISO-8859-1 is unequal to the same text read from UTF-8")
    func unequalToUTF8() throws {
        let isoLatin1Fields = HTTPFields([HTTPField(name: LatinText.fieldName, value: Array("caf".utf8) + [0xE9])])
        let utf8Fields = HTTPFields([HTTPField(name: LatinText.fieldName, value: Array("caf".utf8) + [0xC3, 0xA9])])

        let fromISOLatin1 = try #require(try isoLatin1Fields.value(LatinText.self, context: 0))
        let fromUTF8 = try #require(try utf8Fields.value(LatinText.self, context: 0))

        #expect(fromISOLatin1.text == fromUTF8.text)
        #expect(fromISOLatin1 != fromUTF8)
    }

    // HTTPField.value decodes the bytes as UTF-8, repairing each byte that isn't part of it as
    // U+FFFD, so a type that doesn't adopt the protocol reads the field as it always has.
    @Test("A type that doesn't adopt ISOLatin1FieldValue gets each byte that isn't UTF-8 as U+FFFD, and its lines joined")
    func otherTypesGetReplacementCharacters() throws {
        let sut = HTTPFields([
            HTTPField(name: PlainText.fieldName, value: Array("caf".utf8) + [0xE9]),
            HTTPField(name: PlainText.fieldName, value: Array("caf".utf8) + [0xC3, 0xA9]),
        ])
        let expected: String = "caf\u{FFFD}, caf\u{E9}"

        let actual = try #require(sut.value(PlainText.self))

        #expect(actual.fieldValue == expected)
    }

    @Test("A type that doesn't adopt ISOLatin1FieldValue is sent as its text's UTF-8")
    func otherTypesSentAsUTF8() {
        let value = PlainText("caf\u{E9}", context: ())
        let expected: [[UInt8]] = [Array("caf".utf8) + [0xC3, 0xA9]]
        var sut = HTTPFields()

        sut.setValue(value)

        let actual = sut[fields: PlainText.fieldName].map { $0.withUnsafeBytesOfValue { Array($0) } }
        #expect(actual == expected)
    }
}
