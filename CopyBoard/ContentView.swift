import SwiftUI

struct ContentView: View {
    @StateObject private var manager = ClipboardManager()
    @State private var searchText = ""
    @State private var selectedItem: ClipboardItem?
    
    var filteredItems: [ClipboardItem] {
        if searchText.isEmpty {
            return manager.items
        } else {
            return manager.items.filter { $0.content.localizedCaseInsensitiveContains(searchText) }
        }
    }
    
    var body: some View {
        NavigationView {
            ZStack(alignment: .bottomTrailing) {
                mainListLayer
                
                pasteButtonLayer
            }
            .navigationTitle("Geçmiş")
            .searchable(text: $searchText, prompt: "İçerik ara...")
            .sheet(item: $selectedItem) { item in
                ItemDetailView(item: item, manager: manager)
            }
        }
        .accentColor(.orange)
    }
    
    private var mainListLayer: some View {
        Group {
            if manager.items.isEmpty {
                emptyStateView
            } else {
                List {
                    ForEach(filteredItems) { item in
                        ClipboardRow(item: item, manager: manager)
                            .onTapGesture {
                                selectedItem = item
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    manager.delete(item: item)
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
        }
    }
    
    private var pasteButtonLayer: some View {
        Button(action: {
            manager.pasteFromClipboard()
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
    let item: ClipboardItem
    @ObservedObject var manager: ClipboardManager
    @State private var isCopied = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(item.content)
                .lineLimit(3)
                .font(.body)
                .foregroundColor(.primary)
            
            HStack {
                Text(item.timestamp, style: .time)
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Spacer()
                
                Button(action: {
                    manager.copyToClipboard(item: item)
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
                
                ShareLink(item: item.content) {
                    Image(systemName: "square.and.arrow.up")
                        .foregroundColor(.orange)
                }
                .buttonStyle(BorderlessButtonStyle())
            }
        }
        .padding(.vertical, 4)
        .contextMenu {
            Button {
                manager.copyToClipboard(item: item)
            } label: {
                Label("Kopyala", systemImage: "doc.on.doc")
            }
            
            ShareLink(item: item.content) {
                Label("Paylaş", systemImage: "square.and.arrow.up")
            }
            
            Button(role: .destructive) {
                manager.delete(item: item)
            } label: {
                Label("Sil", systemImage: "trash")
            }
        }
    }
}

struct ItemDetailView: View {
    let item: ClipboardItem
    @ObservedObject var manager: ClipboardManager
    @Environment(\.dismiss) var dismiss
    @State private var isCopied = false
    
    var body: some View {
        NavigationView {
            VStack {
                TextEditor(text: .constant(item.content))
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
                            manager.copyToClipboard(item: item)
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
                        
                        ShareLink(item: item.content) {
                            VStack {
                                Image(systemName: "square.and.arrow.up")
                                Text("Paylaş").font(.caption)
                            }
                        }
                        
                        Spacer()
                        
                        Button(role: .destructive) {
                            manager.delete(item: item)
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
