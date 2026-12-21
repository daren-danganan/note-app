import SwiftUI

public struct DictationButton: View {
    @Bindable private var controller: DictationController
    @Environment(\.openURL) private var openURL

    public init(controller: DictationController) {
        self.controller = controller
    }

    public var body: some View {
        Button {
            Task { await controller.toggle() }
        } label: {
            Image(systemName: controller.state == .listening ? "mic.fill" : "mic")
                .symbolEffect(.pulse, isActive: controller.state == .listening)
                .foregroundStyle(controller.state == .listening ? Color.red : Color.accentColor)
                .frame(maxWidth: .infinity, minHeight: 40)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(controller.state == .listening ? "Stop dictation" : "Dictate")
        .accessibilityIdentifier("dictationButton")
        .alert("Dictation is off", isPresented: Binding(
            get: { controller.state == .denied },
            set: { if !$0 { controller.dismissProblem() } }
        )) {
            Button("Open Settings") {
                #if os(iOS)
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                #endif
                controller.dismissProblem()
            }
            Button("Not now", role: .cancel) { controller.dismissProblem() }
        } message: {
            Text(DictationController.permissionExplanation)
        }
    }
}
