import CoreData

class PersistenceController {
    static let shared = PersistenceController()
    static let appGroupIdentifier = "group.com.annonimous.CopyBoard" // Kendi identifier'ınız ile değiştirmelisiniz

    let container: NSPersistentCloudKitContainer

    init(inMemory: Bool = false) {
        let model = PersistenceController.createModel()
        container = NSPersistentCloudKitContainer(name: "CopyBoardModel", managedObjectModel: model)
        
        if let storeDescription = container.persistentStoreDescriptions.first {
            if inMemory {
                storeDescription.url = URL(fileURLWithPath: "/dev/null")
            } else {
                if let appGroupURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: PersistenceController.appGroupIdentifier) {
                    let storeURL = appGroupURL.appendingPathComponent("CopyBoardModel.sqlite")
                    storeDescription.url = storeURL
                }
            }
        }
        
        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        
        container.loadPersistentStores { (storeDescription, error) in
            if let error = error as NSError? {
                // Hata yönetimi. Gerçek uygulamada kullanıcıya gösterilmelidir.
                print("Unresolved error \(error), \(error.userInfo)")
            }
        }
    }
    
    // Core Data modelini dosya (xcdatamodeld) kullanmadan kod ile oluşturuyoruz
    static func createModel() -> NSManagedObjectModel {
        let model = NSManagedObjectModel()
        
        let itemEntity = NSEntityDescription()
        itemEntity.name = "ClipboardItemEntity"
        itemEntity.managedObjectClassName = NSStringFromClass(ClipboardItemEntity.self)
        
        let idAttribute = NSAttributeDescription()
        idAttribute.name = "id"
        idAttribute.attributeType = .UUIDAttributeType
        idAttribute.isOptional = false
        
        let contentAttribute = NSAttributeDescription()
        contentAttribute.name = "content"
        contentAttribute.attributeType = .stringAttributeType
        contentAttribute.isOptional = false
        
        let timestampAttribute = NSAttributeDescription()
        timestampAttribute.name = "timestamp"
        timestampAttribute.attributeType = .dateAttributeType
        timestampAttribute.isOptional = false
        
        itemEntity.properties = [idAttribute, contentAttribute, timestampAttribute]
        model.entities = [itemEntity]
        
        return model
    }
}
