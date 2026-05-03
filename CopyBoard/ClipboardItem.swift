import Foundation
import CoreData

@objc(ClipboardItemEntity)
public class ClipboardItemEntity: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var content: String
    @NSManaged public var timestamp: Date
}
