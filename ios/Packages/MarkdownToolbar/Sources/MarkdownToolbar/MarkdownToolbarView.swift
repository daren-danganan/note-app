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
            ForEach(MarkdownElement.allCases, id: \.self) { element in
                Button {
                    onTap(element)
                } label: {
                    Image(systemName: element.systemImage)
                        .frame(minWidth: 28, maxWidth: .infinity, minHeight: 40)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel(element.title)
            }
            trailing
                .frame(minWidth: 28, maxWidth: .infinity, minHeight: 40)
        }
        .padding(.horizontal, 4)
        .frame(height: 48)
        .background(.bar)
    }
}

extension MarkdownToolbarView where Trailing == EmptyView {
    public init(onTap: @escaping (MarkdownElement) -> Void) {
        self.init(onTap: onTap) { EmptyView() }
    }
}
