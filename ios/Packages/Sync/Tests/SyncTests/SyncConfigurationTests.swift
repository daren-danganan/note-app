import Foundation
import SwiftData
import Testing
import NoteCore
@testable import Sync

@MainActor
@Suite struct SyncConfigurationTests {
    let storeURL = URL.temporaryDirectory.appending(path: "SyncTests-\(UUID().uuidString).store")

    @Test func liveConfigurationUsesThePrivateCloudKitDatabase() {
        let configuration = ModelContainerFactory.liveConfiguration(storeURL: storeURL)

        #expect(ModelContainerFactory.isCloudKitBacked(configuration))
        #expect(String(describing: configuration.cloudKitDatabase).contains(ModelContainerFactory.cloudKitContainerIdentifier))
    }

    @Test func testsUseAnInMemoryStoreWithNoCloudKit() {
        let configuration = NoteStore.inMemoryConfiguration()

        #expect(configuration.isStoredInMemoryOnly)
        #expect(!ModelContainerFactory.isCloudKitBacked(configuration))
    }

    @Test func liveStoreIsOnDiskSoTheAppWorksOffline() {
        let configuration = ModelContainerFactory.liveConfiguration(storeURL: storeURL)

        #expect(!configuration.isStoredInMemoryOnly)
        #expect(configuration.url == storeURL)
    }

    @Test func whenCloudKitIsUnavailableTheAppFallsBackToALocalStore() throws {
        let result = ModelContainerFactory.makeLive(storeURL: storeURL) { configuration in
            if ModelContainerFactory.isCloudKitBacked(configuration) {
                throw CocoaError(.featureUnsupported)
            }
            return try ModelContainer(for: Schema(NoteStore.models), configurations: configuration)
        }

        #expect(result.mode == .localOnly)
        let context = result.container.mainContext
        context.insert(Note(body: "still works"))
        try context.save()
        #expect(try context.fetch(FetchDescriptor<Note>()).map(\.body) == ["still works"])
    }

    @Test func laterSaveWinsWhenTheSameNoteIsEditedTwice() throws {
        let container = try NoteStore.makeInMemoryContainer()
        let note = Note(body: "original")
        container.mainContext.insert(note)
        try container.mainContext.save()
        let deviceA = ModelContext(container)
        let deviceB = ModelContext(container)
        let id = note.persistentModelID

        (deviceA.model(for: id) as? Note)?.updateBody("from A", at: Date(timeIntervalSince1970: 1))
        (deviceB.model(for: id) as? Note)?.updateBody("from B", at: Date(timeIntervalSince1970: 2))
        try deviceA.save()
        try deviceB.save()

        let stored = try ModelContext(container).fetch(FetchDescriptor<Note>()).first
        #expect(stored?.body == "from B")
    }

    @Test func signedOutUserSeesANonBlockingNotice() {
        let notice = SyncNotice.message(mode: .iCloud, isSignedInToICloud: false)

        #expect(notice?.contains("Sign in to iCloud") == true)
    }

    @Test func signedInUserWithSyncSeesNoNotice() {
        #expect(SyncNotice.message(mode: .iCloud, isSignedInToICloud: true) == nil)
        #expect(SyncNotice.message(mode: .localOnly, isSignedInToICloud: true) != nil)
    }

    @Test func withoutTheICloudCapabilityTheAppUsesALocalStore() {
        var attempted: [Bool] = []

        let result = ModelContainerFactory.makeLive(storeURL: storeURL, cloudKitCapable: false) { configuration in
            attempted.append(ModelContainerFactory.isCloudKitBacked(configuration))
            return try ModelContainerFactory.defaultBuilder(configuration)
        }

        #expect(result.mode == .localOnly)
        #expect(attempted == [false])
    }
}
