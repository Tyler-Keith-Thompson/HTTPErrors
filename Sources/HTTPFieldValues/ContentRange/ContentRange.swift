import HTTPTypes
internal import Parsing

/// The value of a `Content-Range` header field (RFC 9110 §14.4): the range unit, and either the
/// part of the representation a response encloses or, for a 416, that no range could be
/// satisfied.
///
/// A 206 Partial Content sends the part it holds, `bytes 21010-47021/47022`. A 416 Range Not
/// Satisfiable sends the representation's length, `bytes */47022` (RFC 9110 §15.5.17), so a
/// client can ask again for a range inside it:
///
/// ```swift
/// if response.status == .rangeNotSatisfiable,
///    case .unsatisfied(let completeLength) = try response.headerFields.value(ContentRange.self)?.range {
///     print("The representation is \(completeLength) bytes")
/// }
/// ```
///
/// Equality compares the unit case-insensitively, as RFC 9110 §14.1 makes range units, and the
/// range exactly.
public struct ContentRange: HTTPFieldValue {
    /// The range unit, a token, as it was written, such as `bytes` (RFC 9110 §14.1).
    public let unit: String
    /// The part of the representation enclosed, or that no range was satisfied.
    public let range: Range

    /// A `Content-Range` value of `range`, counted in `unit`.
    ///
    /// - Parameters:
    ///   - unit: The range unit, a token (RFC 9110 §5.6.2), such as `bytes`.
    ///   - range: The part enclosed, or that no range was satisfied.
    /// - Throws: ``MalformedContentRange`` when `unit` is not a token, or `range` is satisfied with
    ///   a complete length no greater than its last position, which RFC 9110 §14.4 makes invalid.
    /// - Complexity: O(*n*), where *n* is the length of `unit` in UTF-8.
    public init(unit: String, range: Range) throws(MalformedContentRange) {
        guard unit.utf8.isToken, range.isValid else { throw MalformedContentRange() }
        self.unit = unit
        self.range = range
    }
}

extension ContentRange {
    /// Parses a `Content-Range` field value (RFC 9110 §14.4): a range unit, a space, then
    /// `first-last/length`, `first-last/*` or `*/length`, each number one or more ASCII digits.
    ///
    /// Spaces and tabs around the value are ignored; inside it, the grammar is followed exactly,
    /// with a single space after the unit and none around `-` and `/`. Leading zeros are allowed.
    ///
    /// - Parameters:
    ///   - fieldValue: The field's value.
    ///   - context: Nothing; the field's text is all parsing needs.
    /// - Throws: ``MalformedContentRange`` when `fieldValue` breaks the grammar, a number is
    ///   greater than `UInt64.max`, the last position is less than the first, or the complete
    ///   length is no greater than the last position, which RFC 9110 §14.4 makes invalid.
    /// - Complexity: O(*n*), where *n* is the length of `fieldValue` in UTF-8.
    public init(_ fieldValue: String, context: Void = ()) throws(MalformedContentRange) {
        let unit: String
        let range: Range
        do {
            (unit, range) = try Parse {
                OptionalWhitespace()
                // Content-Range = range-unit SP ( range-resp / unsatisfied-range ). An
                // unsatisfied-range starts with `*` and a range-resp with a digit, so at most one
                // alternative reads past the first byte.
                Token()
                " ".utf8
                OneOf {
                    // unsatisfied-range = "*/" complete-length
                    Parse {
                        "*/".utf8
                        DecimalNumber()
                    }
                    .map { Range.unsatisfied(completeLength: $0) }
                    // range-resp = incl-range "/" ( complete-length / "*" ),
                    // incl-range = first-pos "-" last-pos
                    Parse { (first: UInt64, last: UInt64, completeLength: UInt64?) -> Range? in
                        // Checked before the ClosedRange is formed, which traps on a lower bound
                        // above its upper.
                        guard first <= last else { return nil }
                        return .satisfied(first ... last, completeLength: completeLength)
                    } with: {
                        DecimalNumber()
                        "-".utf8
                        DecimalNumber()
                        "/".utf8
                        OneOf {
                            DecimalNumber().map { UInt64?.some($0) }
                            "*".utf8.map { UInt64?.none }
                        }
                    }
                    .compactMap { $0 }
                }
                OptionalWhitespace()
            }
            .parse(fieldValue)
        } catch {
            throw MalformedContentRange()
        }
        try self.init(unit: unit, range: range)
    }

    /// The value as it is sent: the unit, a space, then `first-last/length`, `first-last/*` or
    /// `*/length`, the numbers in decimal without leading zeros.
    ///
    /// - Complexity: O(*n*), where *n* is the length of the result.
    public var fieldValue: String {
        switch range {
        case .satisfied(let positions, let completeLength):
            "\(unit) \(positions.lowerBound)-\(positions.upperBound)/\(completeLength.map { String($0) } ?? "*")"
        case .unsatisfied(let completeLength):
            "\(unit) */\(completeLength)"
        }
    }

    /// `Content-Range`.
    public static var fieldName: HTTPField.Name { .contentRange }
}

extension ContentRange {
    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.unit.asciiLowercased == rhs.unit.asciiLowercased && lhs.range == rhs.range
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(unit.asciiLowercased)
        hasher.combine(range)
    }
}

extension ContentRange.Range {
    /// Whether RFC 9110 §14.4 allows the range: a complete length, when known, greater than the
    /// last position.
    fileprivate var isValid: Bool {
        guard case .satisfied(let positions, let completeLength?) = self else { return true }
        return completeLength > positions.upperBound
    }
}

/// Reads one or more ASCII digits as a number, failing on one greater than `UInt64.max`.
private struct DecimalNumber: Parser {
    var body: some Parser<Substring.UTF8View, UInt64> {
        // 1*DIGIT, folded here rather than with swift-parsing's integer parser so exactly the
        // grammar's digits are read. A number past UInt64.max fails rather than clamping, as
        // DeltaSeconds does: a position or length that large names no byte, so the value is
        // malformed rather than a long wait.
        Prefix(1...) { (byte: UInt8) in (0x30 ... 0x39).contains(byte) }
            .compactMap { (digits: Substring.UTF8View) -> UInt64? in
                var value: UInt64 = 0
                for digit in digits {
                    let (shifted, shiftOverflow) = value.multipliedReportingOverflow(by: 10)
                    let (sum, sumOverflow) = shifted.addingReportingOverflow(UInt64(digit - 0x30))
                    guard !shiftOverflow, !sumOverflow else { return nil }
                    value = sum
                }
                return value
            }
    }
}
