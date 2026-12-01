import HTTPFieldValues
import HTTPTypes
import Testing

@Suite("Upgrade")
struct UpgradeTests {
    // MARK: Parsing

    @Test("RFC 9110 §7.8's example is four protocols, each with a version, in order")
    func rfcExample() throws {
        let expected = try [
            Upgrade.Product(name: "HTTP", version: "2.0"),
            Upgrade.Product(name: "SHTTP", version: "1.3"),
            Upgrade.Product(name: "IRC", version: "6.9"),
            Upgrade.Product(name: "RTA", version: "x11"),
        ]

        let actual = try Upgrade("HTTP/2.0, SHTTP/1.3, IRC/6.9, RTA/x11")

        #expect(actual.products == expected)
    }

    @Test("A protocol without a version parses with no version")
    func noVersion() throws {
        let expectedName: String = "websocket"
        let expectedVersion: String? = nil

        let actual = try Upgrade("websocket")

        #expect(actual.products.map(\.name) == [expectedName])
        #expect(actual.products.map(\.version) == [expectedVersion])
    }

    @Test("A value with no protocols is the empty list", arguments: ["", " ", ",", " ,\t, "])
    func noProtocols(fieldValue: String) throws {
        let expected: [Upgrade.Product] = []

        let actual = try Upgrade(fieldValue)

        #expect(actual.products == expected)
    }

    @Test("Whitespace around elements and empty elements anywhere are skipped")
    func whitespaceAndEmptyElements() throws {
        let expected = try [Upgrade.Product(name: "h2c"), Upgrade.Product(name: "TLS", version: "1.3")]

        let actual = try Upgrade(" ,h2c ,,\t TLS/1.3\t, ")

        #expect(actual.products == expected)
    }

    @Test("An Upgrade field on two lines reads as one list")
    func twoLines() throws {
        let expected = try [Upgrade.Product(name: "h2c"), Upgrade.Product(name: "websocket")]
        var fields = HTTPFields()
        fields.append(HTTPField(name: .upgrade, value: "h2c"))
        fields.append(HTTPField(name: .upgrade, value: "websocket"))

        let actual = try #require(try fields.value(Upgrade.self))

        #expect(actual.products == expected)
    }

    @Test("A name compares case-insensitively and is kept as written; a version compares exactly", .tags(.conformance))
    func equality() throws {
        let expectedName: String = "WebSocket"
        let lowercase = try Upgrade.Product(name: "websocket")
        let version = try Upgrade.Product(name: "HTTP", version: "2.0")
        let otherVersion = try Upgrade.Product(name: "HTTP", version: "2.00")

        let actual = try #require(try Upgrade("WebSocket").products.first)

        #expect(actual.name == expectedName)
        #expect(actual == lowercase)
        #expect(actual.hashValue == lowercase.hashValue)
        #expect(version != otherVersion)
    }

    @Test("A value that breaks the grammar throws MalformedUpgrade", arguments: [
        "HTTP/", "HTTP/2.0/1", "HTTP /2.0", "HTTP/ 2.0", "/2.0", "HTTP 2.0", "\"websocket\"", "web@socket", "h2c; q=1", "HTTP/(2)",
    ])
    func malformed(fieldValue: String) {
        #expect(throws: MalformedUpgrade()) { try Upgrade(fieldValue) }
    }

    // MARK: Building

    @Test("A name or version that is not a token throws MalformedUpgrade", arguments: [
        ("", String?.none), ("web socket", nil), ("HTTP/2.0", nil), ("HTTP", ""), ("HTTP", "2 0"), ("HTTP", "2/0"),
    ])
    func notToken(name: String, version: String?) {
        #expect(throws: MalformedUpgrade()) { try Upgrade.Product(name: name, version: version) }
    }

    // MARK: Serializing

    @Test("Protocols serialize in order, separated by a comma and a space, and parse back")
    func serializes() throws {
        let expectedFieldValue: String = "HTTP/2.0, websocket"
        let expected = try Upgrade([Upgrade.Product(name: "HTTP", version: "2.0"), Upgrade.Product(name: "websocket")])

        let actual = try Upgrade(expected.fieldValue)

        #expect(expected.fieldValue == expectedFieldValue)
        #expect(actual == expected)
    }

    @Test("No protocols serialize as an empty value, which parses back to none")
    func emptySerializes() throws {
        let expectedFieldValue: String = ""
        let expected = Upgrade([])

        let actual = try Upgrade(expected.fieldValue)

        #expect(expected.fieldValue == expectedFieldValue)
        #expect(actual == expected)
    }

    @Test("The field name is Upgrade")
    func fieldName() {
        let expected: HTTPField.Name = .upgrade

        let actual = Upgrade.fieldName

        #expect(actual == expected)
    }
}
