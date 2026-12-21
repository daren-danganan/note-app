import SwiftUI
import SwiftData
import NoteCore

public struct SearchView: View {
    @Bindable private var search: SearchViewModel
    @Query(sort: \NoteCore.Tag.name) private var tags: [NoteCore.Tag]
    private let onOpen: (PersistentIdentifier) -> Void

    public init(search: SearchViewModel, onOpen: @escaping (PersistentIdentifier) -> Void) {
        self.search = search
        self.onOpen = onOpen
    }

    public var body: some View {
        List {
            if !tags.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        ForEach(tags) { tag in
                            let selected = search.selectedTags.contains(tag.name)
                            Button("#\(tag.name)") { search.toggle(tag: tag.name) }
                                .buttonStyle(.bordered)
                                .tint(selected ? .accentColor : .secondary)
                                .accessibilityAddTraits(selected ? .isSelected : [])
                                .accessibilityIdentifier("tagFilter-\(tag.name)")
                        }
                    }
                }
                .listRowSeparator(.hidden)
            }
            ForEach(search.results) { result in
                Button {
                    onOpen(result.id)
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(Highlighter.attributed(result.title, ranges: result.titleHighlights))
                            .font(.headline)
                            .lineLimit(1)
                        if !result.snippet.isEmpty {
                            Text(Highlighter.attributed(result.snippet, ranges: result.snippetHighlights))
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                        }
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(result.title)
                .accessibilityIdentifier("searchResult")
            }
        }
        .listStyle(.plain)
        .overlay {
            if search.isActive && search.results.isEmpty {
                ContentUnavailableView.search(text: search.text)
            }
        }
    }
}

enum Highlighter {
    static func attributed(_ text: String, ranges: [Range<String.Index>]) -> AttributedString {
        var attributed = AttributedString(text)
        for range in ranges {
            guard let lower = AttributedString.Index(range.lowerBound, within: attributed),
                  let upper = AttributedString.Index(range.upperBound, within: attributed) else { continue }
            attributed[lower..<upper].backgroundColor = .yellow.opacity(0.35)
            attributed[lower..<upper].inlinePresentationIntent = .stronglyEmphasized
        }
        return attributed
    }
}
