import Foundation
import CoreData

@objc(ClipboardItemEntity)
public class ClipboardItemEntity: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var content: String
    @NSManaged public var timestamp: Date
    
    public var safeContent: String {
        guard !self.isDeleted, self.managedObjectContext != nil else { return "" }
        return self.content
    }
    
    public var safeTimestamp: Date {
        guard !self.isDeleted, self.managedObjectContext != nil else { return Date() }
        return self.timestamp
    }
}
