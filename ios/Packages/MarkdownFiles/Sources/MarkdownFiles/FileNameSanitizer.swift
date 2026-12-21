import Foundation

public enum FileNameSanitizer {
    static let maximumStemLength = 100
    private static let forbidden = CharacterSet(charactersIn: "/\\:*?\"<>|").union(.controlCharacters).union(.newlines)
    private static let reserved: Set<String> = Set(["CON", "PRN", "AUX", "NUL"])
        .union((1...9).map { "COM\($0)" })
        .union((1...9).map { "LPT\($0)" })

    public static func fileName(for title: String) -> String {
        stem(for: title) + ".md"
    }

    static func stem(for title: String) -> String {
        let replaced = String(title.unicodeScalars.map { forbidden.contains($0) ? "-" : Character($0) })
        var cleaned = replaced.trimmingCharacters(in: CharacterSet(charactersIn: " .-"))
        cleaned = String(cleaned.prefix(maximumStemLength)).trimmingCharacters(in: CharacterSet(charactersIn: " ."))
        if cleaned.isEmpty {
            return "Untitled"
        }
        if reserved.contains(cleaned.uppercased()) {
            return cleaned + "_"
        }
        return cleaned
    }
}

public struct UniqueFileNames {
    private var used: [String: Int] = [:]

    public init() {}

    public mutating func claim(_ fileName: String) -> String {
        let key = fileName.lowercased()
        let count = (used[key] ?? 0) + 1
        used[key] = count
        guard count > 1 else { return fileName }
        let stem = (fileName as NSString).deletingPathExtension
        let ext = (fileName as NSString).pathExtension
        let candidate = "\(stem) \(count).\(ext)"
        used[candidate.lowercased()] = (used[candidate.lowercased()] ?? 0) + 1
        return candidate
    }
}
