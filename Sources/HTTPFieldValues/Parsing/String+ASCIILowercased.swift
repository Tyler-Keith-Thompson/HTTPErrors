extension String {
    /// The string with ASCII letters lowercased and every other character left as it is, as
    /// HTTP's case-insensitive comparisons read text.
    var asciiLowercased: String {
        String(decoding: utf8.map { (0x41 ... 0x5A).contains($0) ? $0 + 0x20 : $0 }, as: UTF8.self)
    }
}
