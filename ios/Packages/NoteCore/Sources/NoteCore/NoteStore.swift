import Foundation
import SwiftData

public enum NoteStore {
    public static let models: [any PersistentModel.Type] = [Note.self, Tag.self]

    public static func inMemoryConfiguration() -> ModelConfiguration {
        ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    }

    public static func makeInMemoryContainer() throws -> ModelContainer {
        try ModelContainer(for: Schema(models), configurations: inMemoryConfiguration())
    }
}
