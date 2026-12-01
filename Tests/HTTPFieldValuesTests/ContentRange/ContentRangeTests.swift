import HTTPFieldValues
import HTTPTypes
import Testing

@Suite("ContentRange")
struct ContentRangeTests {
    // MARK: Parsing

    @Test("RFC 9110 §14.4's bytes 21010-47021/47022 parses as those positions of 47022 bytes")
    func satisfied() throws {
        let expectedUnit: String = "bytes"
        let expectedRange = ContentRange.Range.satisfied(21_010 ... 47_021, completeLength: 47_022)

        let actual = try ContentRange("bytes 21010-47021/47022")

        #expect(actual.unit == expectedUnit)
        #expect(actual.range == expectedRange)
    }

    @Test("RFC 9110 §14.4's bytes 42-1233/* parses with an unknown complete length")
    func unknownLength() throws {
        let expected = ContentRange.Range.satisfied(42 ... 1_233, completeLength: nil)

        let actual = try ContentRange("bytes 42-1233/*")

        #expect(actual.range == expected)
    }

    @Test("RFC 9110 §14.4's bytes */1234 parses as unsatisfied, with the representation's length")
    func unsatisfied() throws {
        let expected = ContentRange.Range.unsatisfied(completeLength: 1_234)

        let actual = try ContentRange("bytes */1234")

        #expect(actual.range == expected)
    }

    @Test("One byte, the first of one, parses: bytes 0-0/1")
    func oneByte() throws {
        let expected = ContentRange.Range.satisfied(0 ... 0, completeLength: 1)

        let actual = try ContentRange("bytes 0-0/1")

        #expect(actual.range == expected)
    }

    @Test("An unsatisfied range of an empty representation parses: bytes */0")
    func emptyRepresentation() throws {
        let expected = ContentRange.Range.unsatisfied(completeLength: 0)

        let actual = try ContentRange("bytes */0")

        #expect(actual.range == expected)
    }

    @Test("Numbers up to UInt64.max parse", arguments: [
        ("bytes 0-18446744073709551614/18446744073709551615", ContentRange.Range.satisfied(0 ... 18_446_744_073_709_551_614, completeLength: .max)),
        ("bytes 18446744073709551615-18446744073709551615/*", .satisfied(.max ... .max, completeLength: nil)),
        ("bytes */18446744073709551615", .unsatisfied(completeLength: .max)),
    ])
    func largestNumbers(fieldValue: String, expected: ContentRange.Range) throws {
        let actual = try ContentRange(fieldValue)

        #expect(actual.range == expected)
    }

    @Test("Leading zeros are allowed, and serialize away")
    func leadingZeros() throws {
        let expectedRange = ContentRange.Range.satisfied(7 ... 9, completeLength: 10)
        let expectedFieldValue: String = "bytes 7-9/10"

        let actual = try ContentRange("bytes 007-0009/010")

        #expect(actual.range == expectedRange)
        #expect(actual.fieldValue == expectedFieldValue)
    }

    @Test("Spaces and tabs around the value are ignored", arguments: [" bytes 0-1/2", "bytes 0-1/2 ", "\tbytes 0-1/2\t", " \t bytes 0-1/2 \t "])
    func surroundingWhitespace(fieldValue: String) throws {
        let expected = try ContentRange(unit: "bytes", range: .satisfied(0 ... 1, completeLength: 2))

        let actual = try ContentRange(fieldValue)

        #expect(actual == expected)
    }

    @Test("Any token is a unit, kept as written and compared case-insensitively", .tags(.conformance))
    func unitCase() throws {
        let expectedUnit: String = "BYTES"
        let lowercase = try ContentRange("bytes 0-1/2")

        let actual = try ContentRange("BYTES 0-1/2")

        #expect(actual.unit == expectedUnit)
        #expect(actual == lowercase)
        #expect(actual.hashValue == lowercase.hashValue)
    }

    @Test("Values with different units or ranges are not equal", .tags(.conformance))
    func notEqual() throws {
        let sut = try ContentRange("bytes 0-1/2")
        let otherUnit = try ContentRange("items 0-1/2")
        let otherRange = try ContentRange("bytes 0-1/3")

        #expect(sut != otherUnit)
        #expect(sut != otherRange)
    }

    @Test("A value that breaks the grammar throws MalformedContentRange", arguments: [
        "", "bytes", "bytes ", "0-1/2", "bytes  0-1/2", "bytes\t0-1/2", "bytes 0 -1/2", "bytes 0- 1/2", "bytes 0-1 /2", "bytes 0-1/ 2",
        "bytes -1/2", "bytes 1-/2", "bytes 0-1", "bytes 0-1/", "bytes */*", "bytes *", "bytes */", "bytes * /2",
        "bytes +1-2/3", "bytes 0x1-2/3", "bytes 1.5-2/3", "by tes 0-1/2", "\"bytes\" 0-1/2", "bytes 0-1/2x", "bytes 0-1/2, bytes 3-4/5",
    ])
    func malformed(fieldValue: String) {
        #expect(throws: MalformedContentRange()) { try ContentRange(fieldValue) }
    }

    @Test("A last position below the first throws MalformedContentRange", arguments: ["bytes 5-4/10", "bytes 1-0/*"])
    func lastBelowFirst(fieldValue: String) {
        #expect(throws: MalformedContentRange()) { try ContentRange(fieldValue) }
    }

    @Test("A complete length no greater than the last position throws MalformedContentRange", arguments: ["bytes 0-9/9", "bytes 0-9/5", "bytes 0-0/0"])
    func lengthNotPastLast(fieldValue: String) {
        #expect(throws: MalformedContentRange()) { try ContentRange(fieldValue) }
    }

    @Test("A number past UInt64.max throws MalformedContentRange", arguments: [
        "bytes 18446744073709551616-18446744073709551617/*", "bytes 0-18446744073709551616/*", "bytes 0-1/18446744073709551616", "bytes */99999999999999999999",
    ])
    func numberTooLarge(fieldValue: String) {
        #expect(throws: MalformedContentRange()) { try ContentRange(fieldValue) }
    }

    @Test("A field on two lines throws, as the field is one range")
    func twoLines() {
        var fields = HTTPFields()
        fields.append(HTTPField(name: .contentRange, value: "bytes 0-1/10"))
        fields.append(HTTPField(name: .contentRange, value: "bytes 2-3/10"))

        #expect(throws: MalformedContentRange()) { try fields.value(ContentRange.self) }
    }

    // MARK: Building

    @Test("A unit that is not a token throws MalformedContentRange", arguments: ["", "by tes", "bytes/", "\"bytes\""])
    func unitNotToken(unit: String) {
        #expect(throws: MalformedContentRange()) { try ContentRange(unit: unit, range: .unsatisfied(completeLength: 1)) }
    }

    @Test("A satisfied range whose complete length is no greater than its last position throws MalformedContentRange", arguments: [UInt64(0), 9])
    func builtLengthNotPastLast(completeLength: UInt64) {
        #expect(throws: MalformedContentRange()) { try ContentRange(unit: "bytes", range: .satisfied(0 ... 9, completeLength: completeLength)) }
    }

    @Test("A satisfied range of unknown length, or of a length past its last position, builds", arguments: [UInt64?.none, 10, .max])
    func builtValid(completeLength: UInt64?) throws {
        let expected = ContentRange.Range.satisfied(0 ... 9, completeLength: completeLength)

        let actual = try ContentRange(unit: "bytes", range: expected)

        #expect(actual.range == expected)
    }

    // MARK: Serializing

    @Test("Each form serializes as RFC 9110 §14.4 writes it, and parses back", arguments: [
        (ContentRange.Range.satisfied(21_010 ... 47_021, completeLength: 47_022), "bytes 21010-47021/47022"),
        (.satisfied(42 ... 1_233, completeLength: nil), "bytes 42-1233/*"),
        (.unsatisfied(completeLength: 1_234), "bytes */1234"),
    ])
    func serializes(range: ContentRange.Range, expectedFieldValue: String) throws {
        let expected = try ContentRange(unit: "bytes", range: range)

        let actual = try ContentRange(expected.fieldValue)

        #expect(expected.fieldValue == expectedFieldValue)
        #expect(actual == expected)
    }

    @Test("The field name is Content-Range")
    func fieldName() {
        let expected: HTTPField.Name = .contentRange

        let actual = ContentRange.fieldName

        #expect(actual == expected)
    }
}
