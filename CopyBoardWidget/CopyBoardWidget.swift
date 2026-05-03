import WidgetKit
import SwiftUI
import CoreData

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> SimpleEntry {
        SimpleEntry(date: Date(), items: [
            "İlk kopyalanan metin",
            "Apple M3 işlemci özellikleri",
            "https://developer.apple.com"
        ])
    }

    func getSnapshot(in context: Context, completion: @escaping (SimpleEntry) -> ()) {
        let items = fetchLatestItems()
        let entry = SimpleEntry(date: Date(), items: items)
        completion(entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> ()) {
        let items = fetchLatestItems()
        let entry = SimpleEntry(date: Date(), items: items)
        
        // Zaman çizelgesi uygulamanın içinden manuel güncellenecek
        let timeline = Timeline(entries: [entry], policy: .never)
        completion(timeline)
    }
    
    // Core Data'dan en son kopyalananları çekiyoruz
    private func fetchLatestItems() -> [String] {
        let context = PersistenceController.shared.container.viewContext
        let request = NSFetchRequest<NSManagedObject>(entityName: "ClipboardItemEntity")
        request.sortDescriptors = [NSSortDescriptor(key: "timestamp", ascending: false)]
        request.fetchLimit = 3
        
        do {
            let results = try context.fetch(request)
            return results.compactMap { $0.value(forKey: "content") as? String }
        } catch {
            print("Widget veri çekme hatası: \(error)")
            return []
        }
    }
}

struct SimpleEntry: TimelineEntry {
    let date: Date
    let items: [String]
}

struct CopyBoardWidgetEntryView : View {
    var entry: Provider.Entry

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: "doc.on.clipboard.fill")
                    .foregroundColor(.orange)
                Text("Son Kopyalananlar")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)
            }
            .padding(.bottom, 2)
            
            if entry.items.isEmpty {
                Text("Geçmiş boş.")
                    .font(.footnote)
                    .foregroundColor(.secondary)
                Spacer()
            } else {
                ForEach(0..<entry.items.count, id: \.self) { index in
                    Text(entry.items[index])
                        .font(.footnote)
                        .lineLimit(1)
                        .foregroundColor(.primary)
                    
                    if index < entry.items.count - 1 {
                        Divider()
                            .padding(.vertical, 2)
                    }
                }
                Spacer(minLength: 0)
            }
        }
        .padding()
        // Widget arka planı otomatik olarak sistem tarafından ayarlanır
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

struct CopyBoardWidget: Widget {
    let kind: String = "CopyBoardWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            CopyBoardWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("CopyBoard Geçmişi")
        .description("Panoya kopyaladığınız en son 3 öğeyi ana ekrandan takip edin.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
