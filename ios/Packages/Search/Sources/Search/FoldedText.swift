import Foundation

struct FoldedText: Sendable {
    private let bytes: [UInt8]

    init(_ text: String) {
        bytes = Array(SearchFolding.fold(text).utf8)
    }

    func contains(_ term: FoldedTerm) -> Bool {
        guard !term.bytes.isEmpty else { return true }
        guard term.bytes.count <= bytes.count else { return false }
        return bytes.withUnsafeBytes { haystack in
            term.bytes.withUnsafeBytes { needle in
                memmem(haystack.baseAddress, haystack.count, needle.baseAddress, needle.count) != nil
            }
        }
    }
}

struct FoldedTerm: Sendable {
    let bytes: [UInt8]

    init(_ folded: String) {
        bytes = Array(folded.utf8)
    }
}
