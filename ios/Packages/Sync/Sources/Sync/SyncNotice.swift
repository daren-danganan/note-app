import SwiftUI

public enum SyncNotice {
    public static func message(mode: SyncMode, isSignedInToICloud: Bool) -> String? {
        switch (mode, isSignedInToICloud) {
        case (.iCloud, true):
            nil
        case (.iCloud, false):
            "Sign in to iCloud in Settings to sync notes across your devices. Your notes are saved on this iPhone."
        case (.localOnly, _):
            "iCloud sync isn't available in this build. Your notes are saved on this iPhone."
        }
    }

    public static var isSignedInToICloud: Bool {
        FileManager.default.ubiquityIdentityToken != nil
    }
}

public struct SyncNoticeBanner: View {
    private let message: String
    @State private var isDismissed = false

    public init(message: String) {
        self.message = message
    }

    public var body: some View {
        if !isDismissed {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "icloud.slash")
                Text(message)
                    .font(.footnote)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button {
                    isDismissed = true
                } label: {
                    Image(systemName: "xmark")
                }
                .accessibilityLabel("Dismiss")
            }
            .padding(12)
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
            .padding(.horizontal)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("syncNotice")
        }
    }
}
