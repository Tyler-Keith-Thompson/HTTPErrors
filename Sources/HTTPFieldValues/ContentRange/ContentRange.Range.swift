extension ContentRange {
    /// What a `Content-Range` says of the representation (RFC 9110 §14.4): the part a response
    /// encloses, or that no range the request asked for could be satisfied.
    public enum Range: Hashable, Sendable {
        /// The response encloses `positions`, zero-based and inclusive, of a representation
        /// `completeLength` units long, or of unknown length when `completeLength` is `nil`
        /// (`bytes 0-499/*`).
        ///
        /// RFC 9110 §14.4 makes a complete length no greater than the last position invalid, so
        /// ``ContentRange/init(unit:range:)`` throws for one.
        case satisfied(ClosedRange<UInt64>, completeLength: UInt64?)
        /// No range could be satisfied; the representation is `completeLength` units long
        /// (`bytes */47022`). A 416 Range Not Satisfiable sends this (RFC 9110 §15.5.17).
        case unsatisfied(completeLength: UInt64)
    }
}
