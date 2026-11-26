#if DEBUG
import CoreData
import SwiftData

/// DEBUG-only: pushes the complete SwiftData model to the CloudKit **Development**
/// environment, so every record type and field exists before you deploy the schema
/// to Production (SwiftData otherwise only creates types lazily, as records are saved).
///
/// Run once with the `-initCloudKitSchema` launch argument on a device or simulator
/// signed into iCloud, then use CloudKit Console ▸ Deploy Schema Changes. See ICLOUD_SETUP.md.
/// Uses a throwaway store file, so the app's real data is never touched.
enum CloudKitSchema {
    static let containerID = "iCloud.com.zebbykhairah.BreakAndBuild"

    static var requested: Bool { CommandLine.arguments.contains("-initCloudKitSchema") }

    static func initialize() {
        guard let model = NSManagedObjectModel.makeManagedObjectModel(for: [Tracker.self, Slip.self, CheckIn.self]) else {
            print("☁️ CloudKit schema: couldn't build the managed object model")
            return
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("cloudkit-schema-init.store")
        let description = NSPersistentStoreDescription(url: url)
        description.cloudKitContainerOptions = NSPersistentCloudKitContainerOptions(containerIdentifier: containerID)
        description.shouldAddStoreAsynchronously = false

        let container = NSPersistentCloudKitContainer(name: "SchemaInit", managedObjectModel: model)
        container.persistentStoreDescriptions = [description]
        var loadError: Error?
        container.loadPersistentStores { _, error in loadError = error }
        if let loadError {
            print("☁️ CloudKit schema: store failed to load — \(loadError.localizedDescription)\n\((loadError as NSError).userInfo)")
            return
        }
        do {
            try container.initializeCloudKitSchema()
            print("☁️ CloudKit schema: pushed to Development ✅")
        } catch {
            print("☁️ CloudKit schema: failed — \(error.localizedDescription) (signed into iCloud? capability on?)\n\((error as NSError).userInfo)")
        }
        for store in container.persistentStoreCoordinator.persistentStores {
            try? container.persistentStoreCoordinator.remove(store)
        }
        try? FileManager.default.removeItem(at: url)
    }
}
#endif
