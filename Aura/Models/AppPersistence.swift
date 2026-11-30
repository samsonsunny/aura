import Foundation
import SwiftData

enum AppPersistence {
    static let sharedContainer: ModelContainer = makeContainer()

    private static func makeContainer() -> ModelContainer {
        let schema = Schema(versionedSchema: AuraSchemaV1.self)
        #if AURA_CLOUDKIT_ENABLED
        let cloudConfiguration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            allowsSave: true,
            cloudKitDatabase: .private("iCloud.com.samson.aura")
        )
        do {
            return try ModelContainer(for: schema, configurations: cloudConfiguration)
        } catch {
            return makeLocalContainer(schema: schema)
        }
        #else
        return makeLocalContainer(schema: schema)
        #endif
    }

    private static func makeLocalContainer(schema: Schema) -> ModelContainer {
        let localConfiguration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            allowsSave: true
        )
        do {
            return try ModelContainer(for: schema, configurations: localConfiguration)
        } catch {
            fatalError("Unable to create the Aura persistence container: \(error)")
        }
    }
}
