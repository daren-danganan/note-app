import SwiftUI

public struct MarkdownToolbarView<Trailing: View>: View {
    private let onTap: (MarkdownElement) -> Void
    private let trailing: Trailing

    public init(onTap: @escaping (MarkdownElement) -> Void, @ViewBuilder trailing: () -> Trailing) {
        self.onTap = onTap
        self.trailing = trailing()
    }

    public var body: some View {
        HStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 2) {
                    ForEach(MarkdownElement.allCases, id: \.self) { element in
                        Button {
                            onTap(element)
                        } label: {
                            Image(systemName: element.systemImage)
                                .frame(width: 40, height: 40)
                                .contentShape(Rectangle())
                        }
                        .accessibilityLabel(element.title)
                    }
                }
                .padding(.horizontal, 6)
            }
            trailing
                .padding(.trailing, 8)
        }
        .frame(height: 48)
        .background(.bar)
    }
}

extension MarkdownToolbarView where Trailing == EmptyView {
    public init(onTap: @escaping (MarkdownElement) -> Void) {
        self.init(onTap: onTap) { EmptyView() }
    }
}
