import Foundation

// The date arithmetic a field holding an HTTP-date (Retry-After) needs to write the date and to
// read it back as the same instant.
extension Date {
    /// The date an HTTP-date can carry: its fraction of a second dropped, and moved into
    /// 1900-01-01 00:00:00 UTC through 9999-12-31 23:59:59 UTC when it falls outside them, the
    /// years RFC 5322 §3.3 lets a sender write (through RFC 9110 §5.6.7).
    ///
    /// - Complexity: O(1).
    var httpDatePrecision: Date {
        Date(timeIntervalSince1970: TimeInterval(secondsSince1970Within(
            GregorianDateTime.earliestGeneratedSecondsSince1970 ... GregorianDateTime.latestSecondsSince1970
        )))
    }

    /// The date as an IMF-fixdate, the form RFC 9110 §5.6.7 has a sender generate, as
    /// `httpDatePrecision` has it: its fraction of a second dropped, a date before 1900 written
    /// as `Mon, 01 Jan 1900 00:00:00 GMT` and one after 9999 as `Fri, 31 Dec 9999 23:59:59 GMT`.
    ///
    /// - Complexity: O(1).
    var imfFixdate: String {
        GregorianDateTime(secondsSince1970: httpDatePrecision.wholeSecondsSince1970).imfFixdate
    }

    /// Whole seconds since 1970, rounded down, within 10^15 of the epoch either way (about 30
    /// million years), so calendar arithmetic on them cannot overflow; NaN reads as the lower bound.
    var wholeSecondsSince1970: Int64 {
        secondsSince1970Within(-1_000_000_000_000_000 ... 1_000_000_000_000_000)
    }

    /// Whole seconds since 1970, rounded down and clamped to `range`; NaN reads as the range's
    /// lower bound.
    func secondsSince1970Within(_ range: ClosedRange<Int64>) -> Int64 {
        let seconds = timeIntervalSince1970.rounded(.down)
        guard seconds > Double(range.lowerBound) else { return range.lowerBound }
        guard seconds < Double(range.upperBound) else { return range.upperBound }
        return Int64(seconds)
    }
}
