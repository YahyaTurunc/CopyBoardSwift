import SwiftUI
import CoreData

struct ContentView: View {
    @Environment(\.managedObjectContext) private var viewContext
    
    @FetchRequest(
        sortDescriptors: [SortDescriptor(\.timestamp, order: .reverse)],
        animation: .default)
    private var items: FetchedResults<ClipboardItemEntity>
    
    @State private var searchText = ""
    @State private var selectedItem: ClipboardItemEntity?
    @State private var showSettings = false
    @Environment(\.openURL) private var openURL
    
    var filteredItems: [ClipboardItemEntity] {
        let validItems = items.filter { !$0.isDeleted && $0.managedObjectContext != nil }
        if searchText.isEmpty {
            return validItems
        } else {
            return validItems.filter { $0.content.localizedCaseInsensitiveContains(searchText) }
        }
    }
    
    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                mainListLayer
                
                pasteButtonLayer
            }
            .navigationTitle("Geçmiş")
            .searchable(text: $searchText, prompt: "İçerik ara...")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showSettings = true }) {
                        Image(systemName: "gearshape.fill")
                            .foregroundColor(.orange)
                    }
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
            }
            .sheet(isPresented: Binding(
                get: { selectedItem != nil },
                set: { if !$0 { selectedItem = nil } }
            )) {
                if let item = selectedItem {
                    ItemDetailView(item: item)
                }
            }
        }
        .accentColor(.orange)
    }
    
    private var mainListLayer: some View {
        Group {
            if items.isEmpty {
                emptyStateView
            } else {
                List {
                    ForEach(filteredItems, id: \.objectID) { item in
                        ClipboardRow(item: item)
                            .onTapGesture {
                                let content = item.safeContent.trimmingCharacters(in: .whitespacesAndNewlines)
                                if (content.lowercased().hasPrefix("http://") || content.lowercased().hasPrefix("https://")), let url = URL(string: content) {
                                    openURL(url)
                                } else {
                                    selectedItem = item
                                }
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    ClipboardManager.shared.delete(item: item, context: viewContext)
                                } label: {
                                    Label("Sil", systemImage: "trash")
                                }
                            }
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "doc.on.clipboard")
                .font(.system(size: 60))
                .foregroundColor(.orange.opacity(0.8))
            Text("Geçmiş Boş")
                .font(.title2)
                .fontWeight(.semibold)
                .foregroundColor(.primary)
            Text("Pano içeriğini eklemek için butona basın.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            Spacer()
            Spacer() // Alt tarafa iki kat boşluk vererek içeriği biraz yukarı taşıyoruz
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private var pasteButtonLayer: some View {
        Button(action: {
            ClipboardManager.shared.pasteFromClipboard(context: viewContext)
        }) {
            Image(systemName: "plus")
                .font(.title.bold())
                .foregroundColor(.white)
                .padding()
                .background(Circle().fill(Color.orange))
                .shadow(radius: 4)
        }
        .padding(24)
    }
}

struct ClipboardRow: View {
    @ObservedObject var item: ClipboardItemEntity
    @Environment(\.managedObjectContext) private var viewContext
    @State private var isCopied = false
    
    private var itemURL: URL? {
        guard !item.isDeleted, item.managedObjectContext != nil else { return nil }
        let content = item.safeContent.trimmingCharacters(in: .whitespacesAndNewlines)
        if content.lowercased().hasPrefix("http://") || content.lowercased().hasPrefix("https://") {
            return URL(string: content)
        }
        return nil
    }
    
    var body: some View {
        Group {
            if item.isDeleted || item.managedObjectContext == nil {
                EmptyView()
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    if let url = itemURL {
                        LinkPreview(url: url)
                    } else {
                        Text(item.safeContent)
                            .lineLimit(3)
                            .font(.body)
                            .foregroundColor(.primary)
                    }
                    
                    HStack {
                        Text(item.safeTimestamp, style: .time)
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        Spacer()
                        
                        Button(action: {
                            ClipboardManager.shared.copyToClipboard(item: item)
                            withAnimation {
                                isCopied = true
                            }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                                withAnimation {
                                    isCopied = false
                                }
                            }
                        }) {
                            Image(systemName: isCopied ? "checkmark.circle.fill" : "doc.on.doc")
                                .foregroundColor(isCopied ? .green : .orange)
                        }
                        .buttonStyle(BorderlessButtonStyle())
                        
                        ShareLink(item: item.safeContent) {
                            Image(systemName: "square.and.arrow.up")
                                .foregroundColor(.orange)
                        }
                        .buttonStyle(BorderlessButtonStyle())
                    }
                }
                .padding(.vertical, 4)
                .contextMenu {
                    Button {
                        ClipboardManager.shared.copyToClipboard(item: item)
                    } label: {
                        Label("Kopyala", systemImage: "doc.on.doc")
                    }
                    
                    ShareLink(item: item.safeContent) {
                        Label("Paylaş", systemImage: "square.and.arrow.up")
                    }
                    
                    Button(role: .destructive) {
                        ClipboardManager.shared.delete(item: item, context: viewContext)
                    } label: {
                        Label("Sil", systemImage: "trash")
                    }
                }
            }
        }
    }
}

struct ItemDetailView: View {
    @ObservedObject var item: ClipboardItemEntity
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) var dismiss
    @State private var isCopied = false
    
    var body: some View {
        Group {
            if item.isDeleted || item.managedObjectContext == nil {
                EmptyView()
            } else {
                NavigationStack {
                    VStack {
                        TextEditor(text: Binding(
                            get: { (item.isDeleted || item.managedObjectContext == nil) ? "" : item.safeContent },
                            set: { newValue in
                                guard !item.isDeleted, item.managedObjectContext != nil else { return }
                                item.content = newValue
                                try? viewContext.save()
                            }
                        ))
                            .font(.body)
                            .padding(.horizontal, 8)
                            .padding(.top, 8)
                    }
                    .navigationTitle("İçerik Detayı")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Kapat") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .bottomBar) {
                    HStack {
                        Button {
                            ClipboardManager.shared.copyToClipboard(item: item)
                            withAnimation { isCopied = true }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                                dismiss()
                            }
                        } label: {
                            VStack {
                                Image(systemName: isCopied ? "checkmark.circle.fill" : "doc.on.doc")
                                    .foregroundColor(isCopied ? .green : .blue)
                                Text(isCopied ? "Kopyalandı" : "Kopyala").font(.caption)
                            }
                        }
                        
                        Spacer()
                        
                        ShareLink(item: item.safeContent) {
                            VStack {
                                Image(systemName: "square.and.arrow.up")
                                Text("Paylaş").font(.caption)
                            }
                        }
                        
                        Spacer()
                        
                        Button(role: .destructive) {
                            ClipboardManager.shared.delete(item: item, context: viewContext)
                            dismiss()
                        } label: {
                            VStack {
                                Image(systemName: "trash")
                                Text("Sil").font(.caption)
                            }
                            .foregroundColor(.red)
                        }
                    }
                    .padding(.horizontal)
                }
            }
        }
    }
}
}
}
