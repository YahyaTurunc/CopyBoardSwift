import SwiftUI
import LinkPresentation

#if os(iOS)
import UIKit
typealias PlatformImage = UIImage
#elseif os(macOS)
import AppKit
typealias PlatformImage = NSImage
#endif

class LinkPreviewCache {
    static let shared = LinkPreviewCache()
    private var cache: [URL: LPLinkMetadata] = [:]
    private var iconCache: [URL: PlatformImage] = [:]
    
    func getMetadata(for url: URL) -> LPLinkMetadata? { cache[url] }
    func setMetadata(_ metadata: LPLinkMetadata, for url: URL) { cache[url] = metadata }
    
    func getIcon(for url: URL) -> PlatformImage? { iconCache[url] }
    func setIcon(_ image: PlatformImage, for url: URL) { iconCache[url] = image }
}

struct LinkPreview: View {
    let url: URL
    @State private var metadata: LPLinkMetadata?
    @State private var icon: Image?
    @State private var isFetching = false
    
    var body: some View {
        HStack(spacing: 12) {
            // İkon veya Yükleme Göstergesi
            if let icon = icon {
                icon
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 48, height: 48)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            } else if isFetching {
                ProgressView()
                    .frame(width: 48, height: 48)
                    .background(Color.secondary.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            } else {
                Image(systemName: "link")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .padding(12)
                    .frame(width: 48, height: 48)
                    .foregroundColor(.secondary)
                    .background(Color.secondary.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            
            // Başlık ve Domain
            VStack(alignment: .leading, spacing: 4) {
                Text(metadata?.title ?? url.absoluteString)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .lineLimit(2)
                    .foregroundColor(.primary)
                
                if metadata?.title != nil {
                    Text(url.host ?? "")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }
            
            Spacer(minLength: 0)
        }
        .padding(8)
        .background(Color.secondary.opacity(0.05))
        .cornerRadius(12)
        .onAppear {
            fetchMetadata()
        }
    }
    
    private func fetchMetadata() {
        // Önce cache'den kontrol edelim
        if let cachedMeta = LinkPreviewCache.shared.getMetadata(for: url) {
            self.metadata = cachedMeta
            if let cachedIcon = LinkPreviewCache.shared.getIcon(for: url) {
                #if os(iOS)
                self.icon = Image(uiImage: cachedIcon)
                #else
                self.icon = Image(nsImage: cachedIcon)
                #endif
            } else {
                loadIcon(from: cachedMeta)
            }
            return
        }
        
        guard !isFetching else { return }
        isFetching = true
        
        let provider = LPMetadataProvider()
        provider.startFetchingMetadata(for: url) { result, error in
            DispatchQueue.main.async {
                self.isFetching = false
                if let result = result {
                    self.metadata = result
                    LinkPreviewCache.shared.setMetadata(result, for: url)
                    self.loadIcon(from: result)
                }
            }
        }
    }
    
    private func loadIcon(from metadata: LPLinkMetadata) {
        // Öncelikle imageProvider (ör: YouTube thumbnail'i veya makale resmi) deneyelim
        if let imageProvider = metadata.imageProvider {
            imageProvider.loadObject(ofClass: PlatformImage.self) { image, error in
                if let platformImage = image as? PlatformImage {
                    self.setImage(platformImage)
                } else {
                    // Başarısız olursa iconProvider'ı (favicon) dene
                    self.loadFavicon(from: metadata)
                }
            }
        } else {
            loadFavicon(from: metadata)
        }
    }
    
    private func loadFavicon(from metadata: LPLinkMetadata) {
        guard let iconProvider = metadata.iconProvider else { return }
        iconProvider.loadObject(ofClass: PlatformImage.self) { image, error in
            if let platformImage = image as? PlatformImage {
                self.setImage(platformImage)
            }
        }
    }
    
    private func setImage(_ platformImage: PlatformImage) {
        DispatchQueue.main.async {
            #if os(iOS)
            self.icon = Image(uiImage: platformImage)
            #else
            self.icon = Image(nsImage: platformImage)
            #endif
            LinkPreviewCache.shared.setIcon(platformImage, for: self.url)
        }
    }
}
