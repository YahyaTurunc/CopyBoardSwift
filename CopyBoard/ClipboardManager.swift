import SwiftUI
import CoreData
import WidgetKit

class ClipboardManager {
    static let shared = ClipboardManager()
    
    private init() {}
    
    func pasteFromClipboard(context: NSManagedObjectContext) {
        var currentText: String? = nil
        
        #if os(iOS)
        if UIPasteboard.general.hasStrings {
            currentText = UIPasteboard.general.string
        }
        #elseif os(macOS)
        if let text = NSPasteboard.general.string(forType: .string) {
            currentText = text
        }
        #endif
        
        guard let text = currentText, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        
        addItem(content: text, context: context)
    }
    
    func addItem(content: String, context: NSManagedObjectContext) {
        // En üstteki içerik ile aynıysa eklemeyelim
        let request = NSFetchRequest<ClipboardItemEntity>(entityName: "ClipboardItemEntity")
        request.sortDescriptors = [NSSortDescriptor(key: "timestamp", ascending: false)]
        request.fetchLimit = 1
        
        if let first = try? context.fetch(request).first, first.content == content {
            return
        }
        
        let newItem = ClipboardItemEntity(context: context)
        newItem.id = UUID()
        newItem.content = content
        newItem.timestamp = Date()
        
        saveContext(context)
    }
    
    func delete(item: ClipboardItemEntity, context: NSManagedObjectContext) {
        context.delete(item)
        saveContext(context)
    }
    
    func copyToClipboard(item: ClipboardItemEntity) {
        #if os(iOS)
        UIPasteboard.general.string = item.content
        #elseif os(macOS)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(item.content, forType: .string)
        #endif
    }
    
    private func saveContext(_ context: NSManagedObjectContext) {
        if context.hasChanges {
            do {
                try context.save()
                WidgetCenter.shared.reloadAllTimelines()
            } catch {
                print("Error saving context: \(error)")
            }
        }
    }
}
