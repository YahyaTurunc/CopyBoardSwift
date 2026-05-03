import SwiftUI
import Combine

class ClipboardManager: ObservableObject {
    @Published var items: [ClipboardItem] = []
    
    private var timer: Timer?
    private var lastCopiedText: String = ""
    private var lastChangeCount: Int = UIPasteboard.general.changeCount
    
    init() {
        loadItems()
    }
    
    func pasteFromClipboard() {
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
        
        // Zaten en üstte varsa tekrar ekleme
        if let first = items.first, first.content == text {
            return
        }
        
        addItem(content: text)
    }
    
    func addItem(content: String) {
        // En üstteki içerik ile aynıysa ekleme
        if let first = items.first, first.content == content {
            return
        }
        
        let newItem = ClipboardItem(content: content)
        DispatchQueue.main.async {
            // Animasyonlu bir şekilde ekle
            withAnimation {
                self.items.insert(newItem, at: 0)
            }
            self.saveItems()
        }
    }
    
    func addItems(_ contents: [String]) {
        for content in contents {
            addItem(content: content)
        }
    }
    
    func delete(at offsets: IndexSet) {
        withAnimation {
            items.remove(atOffsets: offsets)
        }
        saveItems()
    }
    
    func delete(item: ClipboardItem) {
        if let index = items.firstIndex(where: { $0.id == item.id }) {
            withAnimation {
                items.remove(at: index)
            }
            saveItems()
        }
    }
    
    func copyToClipboard(item: ClipboardItem) {
        lastCopiedText = item.content // Tekrar eklenmesini önle
        
        #if os(iOS)
        UIPasteboard.general.string = item.content
        lastChangeCount = UIPasteboard.general.changeCount // Kendi yaptığımız değişikliği işaretle
        #elseif os(macOS)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(item.content, forType: .string)
        #endif
    }
    
    private func saveItems() {
        if let encoded = try? JSONEncoder().encode(items) {
            UserDefaults.standard.set(encoded, forKey: "clipboardItems")
        }
    }
    
    private func loadItems() {
        if let data = UserDefaults.standard.data(forKey: "clipboardItems"),
           let decoded = try? JSONDecoder().decode([ClipboardItem].self, from: data) {
            self.items = decoded
            if let first = decoded.first {
                self.lastCopiedText = first.content
                self.lastChangeCount = UIPasteboard.general.changeCount
            }
        }
    }
}
