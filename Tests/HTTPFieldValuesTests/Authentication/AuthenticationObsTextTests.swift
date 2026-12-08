// An auth-param's value can be a quoted-string, which holds obs-text (RFC 9110 §5.6.4, §11.2),
// and RFC 9110 §5.5 has a recipient "treat ... as opaque data". A field whose bytes aren't all
// UTF-8 reads as ISO-8859-1 text, each byte the character of the same number, and setValue sends
// it as those bytes. Each field is made from raw bytes, as a transport that keeps them makes it.

import HTTPFieldValues
import HTTPTypes
import Testing

@Suite("Authentication fields: obs-text read and sent as opaque bytes")
struct AuthenticationObsTextTests {
    @Test("A WWW-Authenticate holding the byte 0xE9 in a realm reads it as é, and setValue sends the same bytes back (RFC 9110 §5.5)")
    func wwwAuthenticateRoundTrip() throws {
        let line: [UInt8] = Array("Basic realm=\"caf".utf8) + [0xE9] + Array("\", Bearer".utf8)
        let fields = HTTPFields([HTTPField(name: .wwwAuthenticate, value: line)])
        let expectedRealms: [String?] = ["caf\u{E9}", nil]
        let expectedFieldValue: String = "Basic realm=\"caf\u{E9}\", Bearer"
        let expectedBytes: [[UInt8]] = [line]

        let actual = try #require(try fields.value(WWWAuthenticate.self))
        var sent = HTTPFields()
        sent.setValue(actual)

        #expect(actual.challenges.map(\.realm) == expectedRealms)
        #expect(actual.fieldValue == expectedFieldValue)
        #expect(actual.isoLatin1FieldValueBytes == line)
        #expect(sent[fields: .wwwAuthenticate].map { $0.withUnsafeBytesOfValue { Array($0) } } == expectedBytes)
    }

    @Test("A Proxy-Authenticate holding the bytes 0x80 and 0xFF in a realm reads them as U+0080 and ÿ, and setValue sends the same bytes back")
    func proxyAuthenticateRoundTrip() throws {
        let line: [UInt8] = Array("Basic realm=\"".utf8) + [0x80, 0xFF] + Array("\"".utf8)
        let fields = HTTPFields([HTTPField(name: .proxyAuthenticate, value: line)])
        let expectedRealms: [String?] = ["\u{80}\u{FF}"]
        let expectedBytes: [[UInt8]] = [line]

        let actual = try #require(try fields.value(ProxyAuthenticate.self))
        var sent = HTTPFields()
        sent.setValue(actual)

        #expect(actual.challenges.map(\.realm) == expectedRealms)
        #expect(actual.isoLatin1FieldValueBytes == line)
        #expect(sent[fields: .proxyAuthenticate].map { $0.withUnsafeBytesOfValue { Array($0) } } == expectedBytes)
    }

    @Test("A parameter value other than the realm carries obs-text too, and an escaped obs-text byte reads as itself")
    func otherParameterValue() throws {
        let line: [UInt8] = Array("Bearer error=\"a".utf8) + [0xE9] + Array("\\".utf8) + [0xF1] + Array("\"".utf8)
        let fields = HTTPFields([HTTPField(name: .wwwAuthenticate, value: line)])
        let expected: String? = "a\u{E9}\u{F1}"

        let actual = try #require(try fields.value(WWWAuthenticate.self))

        #expect(actual.challenges.first?[parameter: "error"] == expected)
    }

    @Test("A WWW-Authenticate read from ISO-8859-1 bytes in a non-canonical form is sent in its canonical form, in ISO-8859-1")
    func nonCanonicalSentCanonical() throws {
        let line: [UInt8] = Array("Bearer error = \"a\\".utf8) + [0xF1] + Array("\" ,, realm=x".utf8)
        let fields = HTTPFields([HTTPField(name: .wwwAuthenticate, value: line)])
        let expectedBytes: [[UInt8]] = [Array("Bearer error=\"a".utf8) + [0xF1] + Array("\", realm=\"x\"".utf8)]

        let actual = try #require(try fields.value(WWWAuthenticate.self))
        var sent = HTTPFields()
        sent.setValue(actual)

        #expect(sent[fields: .wwwAuthenticate].map { $0.withUnsafeBytesOfValue { Array($0) } } == expectedBytes)
    }

    @Test("A WWW-Authenticate holding é as UTF-8 in a realm reads as é, is sent as the same UTF-8, and gives no ISO-8859-1 bytes")
    func utf8Unchanged() throws {
        let line: [UInt8] = Array("Basic realm=\"caf".utf8) + [0xC3, 0xA9] + Array("\"".utf8)
        let fields = HTTPFields([HTTPField(name: .wwwAuthenticate, value: line)])
        let expectedRealms: [String?] = ["caf\u{E9}"]
        let expectedBytes: [[UInt8]] = [line]

        let actual = try #require(try fields.value(WWWAuthenticate.self))
        var sent = HTTPFields()
        sent.setValue(actual)

        #expect(actual.challenges.map(\.realm) == expectedRealms)
        #expect(actual.isoLatin1FieldValueBytes == nil)
        #expect(sent[fields: .wwwAuthenticate].map { $0.withUnsafeBytesOfValue { Array($0) } } == expectedBytes)
    }

    @Test("A Proxy-Authenticate holding é as UTF-8 is sent as the same UTF-8 and gives no ISO-8859-1 bytes")
    func proxyUTF8Unchanged() throws {
        let line: [UInt8] = Array("Basic realm=\"caf".utf8) + [0xC3, 0xA9] + Array("\"".utf8)
        let fields = HTTPFields([HTTPField(name: .proxyAuthenticate, value: line)])
        let expectedBytes: [[UInt8]] = [line]

        let actual = try #require(try fields.value(ProxyAuthenticate.self))
        var sent = HTTPFields()
        sent.setValue(actual)

        #expect(actual.isoLatin1FieldValueBytes == nil)
        #expect(sent[fields: .proxyAuthenticate].map { $0.withUnsafeBytesOfValue { Array($0) } } == expectedBytes)
    }

    @Test("A WWW-Authenticate on two lines, one UTF-8 and one not, reads as ISO-8859-1 throughout and is sent as its lines' bytes joined")
    func multipleLines() throws {
        let utf8Line: [UInt8] = Array("Basic realm=\"".utf8) + [0xC3, 0xA9] + Array("\"".utf8)
        let isoLatin1Line: [UInt8] = Array("Digest realm=\"".utf8) + [0xE9] + Array("\"".utf8)
        let fields = HTTPFields([HTTPField(name: .wwwAuthenticate, value: utf8Line), HTTPField(name: .wwwAuthenticate, value: isoLatin1Line)])
        let expectedRealms: [String?] = ["\u{C3}\u{A9}", "\u{E9}"]
        let expectedBytes: [[UInt8]] = [utf8Line + Array(", ".utf8) + isoLatin1Line]

        let actual = try #require(try fields.value(WWWAuthenticate.self))
        var sent = HTTPFields()
        sent.setValue(actual)

        #expect(actual.challenges.map(\.realm) == expectedRealms)
        #expect(sent[fields: .wwwAuthenticate].map { $0.withUnsafeBytesOfValue { Array($0) } } == expectedBytes)
    }

    @Test("A WWW-Authenticate read from the byte 0xE9 is unequal to, and hashes apart from, the same text read from UTF-8 or made by a caller")
    func wwwAuthenticateUnequalToUTF8() throws {
        let isoLatin1Fields = HTTPFields([HTTPField(name: .wwwAuthenticate, value: Array("Basic realm=\"caf".utf8) + [0xE9] + Array("\"".utf8))])
        let utf8Fields = HTTPFields([HTTPField(name: .wwwAuthenticate, value: Array("Basic realm=\"caf".utf8) + [0xC3, 0xA9] + Array("\"".utf8))])
        let made = WWWAuthenticate([try Challenge(scheme: "Basic", parameters: [AuthenticationParameter(name: "realm", value: "caf\u{E9}")])])
        let expectedDistinct: Int = 2

        let fromISOLatin1 = try #require(try isoLatin1Fields.value(WWWAuthenticate.self))
        let fromUTF8 = try #require(try utf8Fields.value(WWWAuthenticate.self))

        #expect(fromISOLatin1.fieldValue == fromUTF8.fieldValue)
        #expect(fromISOLatin1.challenges == fromUTF8.challenges)
        #expect(fromISOLatin1 != fromUTF8)
        #expect(fromUTF8 == made)
        #expect(Set([fromISOLatin1, fromUTF8, made]).count == expectedDistinct)
    }

    @Test("A Proxy-Authenticate read from the byte 0xE9 is unequal to, and hashes apart from, the same text read from UTF-8 or made by a caller")
    func proxyAuthenticateUnequalToUTF8() throws {
        let isoLatin1Fields = HTTPFields([HTTPField(name: .proxyAuthenticate, value: Array("Basic realm=\"caf".utf8) + [0xE9] + Array("\"".utf8))])
        let utf8Fields = HTTPFields([HTTPField(name: .proxyAuthenticate, value: Array("Basic realm=\"caf".utf8) + [0xC3, 0xA9] + Array("\"".utf8))])
        let made = ProxyAuthenticate([try Challenge(scheme: "Basic", parameters: [AuthenticationParameter(name: "realm", value: "caf\u{E9}")])])
        let expectedDistinct: Int = 2

        let fromISOLatin1 = try #require(try isoLatin1Fields.value(ProxyAuthenticate.self))
        let fromUTF8 = try #require(try utf8Fields.value(ProxyAuthenticate.self))

        #expect(fromISOLatin1.challenges == fromUTF8.challenges)
        #expect(fromISOLatin1 != fromUTF8)
        #expect(fromUTF8 == made)
        #expect(Set([fromISOLatin1, fromUTF8, made]).count == expectedDistinct)
    }

    @Test("init(isoLatin1FieldValue:) parses as init(_:) does, and only it flags the value")
    func isoLatin1InitializerFlags() throws {
        let text: String = "Basic realm=\"caf\u{E9}\""
        let expectedBytes: [UInt8] = Array("Basic realm=\"caf".utf8) + [0xE9] + Array("\"".utf8)

        let actualWWW = try WWWAuthenticate(isoLatin1FieldValue: text)
        let actualProxy = try ProxyAuthenticate(isoLatin1FieldValue: text)
        let plainWWW = try WWWAuthenticate(text)
        let plainProxy = try ProxyAuthenticate(text)

        #expect(actualWWW.challenges == plainWWW.challenges)
        #expect(actualWWW.isoLatin1FieldValueBytes == expectedBytes)
        #expect(actualProxy.isoLatin1FieldValueBytes == expectedBytes)
        #expect(plainWWW.isoLatin1FieldValueBytes == nil)
        #expect(plainProxy.isoLatin1FieldValueBytes == nil)
    }

    @Test("A WWW-Authenticate whose bytes aren't UTF-8 still throws MalformedAuthentication when it breaks the grammar")
    func isoLatin1Malformed() {
        // obs-text is allowed in a quoted-string, never in a scheme (a token).
        let sut = HTTPFields([HTTPField(name: .wwwAuthenticate, value: Array("Basic".utf8) + [0xE9] + Array(" realm=\"a\"".utf8))])

        #expect(throws: MalformedAuthentication()) { try sut.value(WWWAuthenticate.self) }
    }

    @Test("An AuthenticationParameter holding U+0080 through U+00FF is sent quoted with those characters unchanged")
    func parameterSerialization() throws {
        let parameter = try AuthenticationParameter(name: "nonce", value: "\u{80}\u{E9}\u{FF}")
        let sut = WWWAuthenticate([try Challenge(scheme: "Custom", parameters: [parameter])])
        let expected: String = "Custom nonce=\"\u{80}\u{E9}\u{FF}\""

        let actual = sut.fieldValue

        #expect(actual == expected)
    }
}
