public import Amazon

extension Amazon.EventStream {

    public struct Header: Sendable, Hashable {

        public var name: String

        public var value: Value

        public init(_ name: String, _ value: Value) {
            self.name = name
            self.value = value
        }
    }
}
