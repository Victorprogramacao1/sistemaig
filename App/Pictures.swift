import SwiftUI
import ImageIO
import PhotosUI

enum Media {
    static let directory = URL.documentsDirectory
    static let cache:NSCache<NSString,UIImage> = {
        let c = NSCache<NSString,UIImage>()
        c.totalCostLimit = 36*1024*1024
        return c
    }()
    // Only photographic regions of the supplied sheet. All text and counters are drawn separately.
    static let samples:[UIImage?] = {
        guard let url = Bundle.main.url(forResource:"ProfileSheet",withExtension:"webp"),
              let src = CGImageSourceCreateWithURL(url as CFURL,nil),
              let image = CGImageSourceCreateImageAtIndex(src,0,nil),
              image.width == 709, image.height == 1536 else { return [] }
        let rects = [CGRect(x:27,y:230,width:142,height:142),
                     CGRect(x:0,y:854,width:235,height:175),
                     CGRect(x:237,y:898,width:235,height:198),
                     CGRect(x:474,y:870,width:224,height:227),
                     CGRect(x:0,y:1193,width:235,height:208),
                     CGRect(x:237,y:1196,width:235,height:205),
                     CGRect(x:474,y:1099,width:235,height:302)]
        return rects.enumerated().map { slot,rect -> UIImage? in
            guard let photo = image.cropping(to:rect) else { return nil }
            if slot < 2 { return UIImage(cgImage:photo) }
            // Keep the photograph at its original scale. Extend only a small strip
            // of clean pixels underneath the live counter and the editable badge.
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            let canvas = UIGraphicsImageRenderer(size:rect.size,format:format)
            return canvas.image { _ in
                UIImage(cgImage:photo).draw(at:.zero)
                let y:CGFloat = (slot < 4 ? 1058 : 1374) - rect.minY
                let w:CGFloat = slot == 2 ? 88 : 128
                if let part = photo.cropping(to:CGRect(x:0,y:y-13,width:w,height:13)) {
                    UIImage(cgImage:part).draw(in:CGRect(x:0,y:y-13,width:w,height:rect.height-y+13))
                }
                if slot == 6,let part = photo.cropping(to:CGRect(x:171,y:7,width:17,height:39)) {
                    UIImage(cgImage:part).draw(in:CGRect(x:188,y:7,width:37,height:39))
                }
            }
        }
    }()
    static func cut(_ name:String,_ ext:String,_ rects:[CGRect]) -> [UIImage?] {
        guard let url = Bundle.main.url(forResource:name,withExtension:ext),
              let source = CGImageSourceCreateWithURL(url as CFURL,nil),
              let image = CGImageSourceCreateImageAtIndex(source,0,nil) else { return [] }
        return rects.map { rect in image.cropping(to:rect).map { UIImage(cgImage:$0) } }
    }
    static let stories = cut("StorySheet","png", [
        CGRect(x:179,y:333,width:164,height:238),
        CGRect(x:359,y:333,width:164,height:238),
        CGRect(x:539,y:294,width:212,height:325)])
    static let faces = cut("Audience","webp",(0..<9).map { i in
        CGRect(x:27,y:681+i*99,width:71,height:i == 8 ? 63 : 71)
    })
    static let contacts = cut("InboxSheet","webp",[291,410,528,647,766,884,1003,1122,1240,1359].map { y in
        CGRect(x:28,y:y-45,width:90,height:90)
    })
    static func load(_ key:String,small:Bool = false) -> UIImage? {
        guard !key.isEmpty else { return nil }
        if key.hasPrefix("feed:") { return FeedImages.load(key) }
        if key.hasPrefix("inbox:"),let i = Int(key.dropFirst(6)),contacts.indices.contains(i) { return contacts[i] }
        if key.hasPrefix("portrait:"),let i = Int(key.dropFirst(9)),ActivityAssets.portraits.indices.contains(i) { return ActivityAssets.portraits[i] }
        if key.hasPrefix("cover:"),let i = Int(key.dropFirst(6)),ActivityAssets.covers.indices.contains(i) { return ActivityAssets.covers[i] }
        if key.hasPrefix("sample:"),let i = Int(key.dropFirst(7)),samples.indices.contains(i) { return samples[i] }
        if key.hasPrefix("story:"),let i = Int(key.dropFirst(6)),stories.indices.contains(i) { return stories[i] }
        if key.hasPrefix("viewer:"),let i = Int(key.dropFirst(7)),faces.indices.contains(i) { return faces[i] }
        let token = (key+(small ? ".thumb" : ".full")) as NSString
        if let cached = cache.object(forKey:token) { return cached }
        let file = key.hasPrefix("local-") ? Bundle.main.bundleURL.appendingPathComponent(key) : directory.appendingPathComponent(key)
        guard let src = CGImageSourceCreateWithURL(file as CFURL,nil) else { return nil }
        let opts:[CFString:Any] = [kCGImageSourceCreateThumbnailFromImageAlways:true,kCGImageSourceCreateThumbnailWithTransform:true,kCGImageSourceThumbnailMaxPixelSize:small ? 480 : 1920]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(src,0,opts as CFDictionary) else { return nil }
        let result = UIImage(cgImage:cg)
        cache.setObject(result,forKey:token,cost:cg.bytesPerRow*cg.height)
        return result
    }
}

final class Store: ObservableObject {
    let key = Template.prefix+"profile.v3"
    @Published var page:Page {
        didSet {
            do {
                let data = try JSONEncoder().encode(page)
                try data.write(to:Media.directory.appendingPathComponent(key),options:.atomic)
                let old = Set(oldValue.keys)
                let new = Set(page.keys)
                for path in old.subtracting(new) where path.hasPrefix("sim-") && (path.hasSuffix(".jpg") || path.hasSuffix(".mov") || path.hasSuffix(".m4a")) {
                    try? FileManager.default.removeItem(at:Media.directory.appendingPathComponent(path))
                }
            } catch { failed = true }
        }
    }
    @Published var failed = false
    init() {
        let file = Media.directory.appendingPathComponent(key)
        if let data = try? Data(contentsOf:file),var p = try? JSONDecoder().decode(Page.self,from:data) {
            p.installCollection(Template.embedded ?? .demo)
            page = p
        }
        else { page = Page.initial(Template.embedded ?? .demo,prefix:Template.prefix,defaults:.standard,directory:Media.directory) }
    }
}

struct Photo: View {
    let key:String
    var person = false
    var body: some View {
        if let image = Media.load(key,small:true) {
            Image(uiImage:image).resizable().scaledToFill()
        } else {
            Color(white:0.94).overlay { Image(systemName:person ? "person.fill" : "photo").foregroundStyle(.gray) }
        }
    }
}

struct ImageField: View {
    @Binding var key:String
    var avatar = false
    @State private var selection:PhotosPickerItem?
    @State private var failed = false
    @State private var busy = false
    var body: some View {
        HStack {
            Photo(key:key,person:avatar).frame(width:56,height:56).clipShape(RoundedRectangle(cornerRadius:avatar ? 28 : 10))
            PhotosPicker(selection:$selection,matching:.images) {
                Text(key.isEmpty ? "Escolher foto" : "Trocar foto")
            }.disabled(busy)
            Spacer()
            if busy { ProgressView() }
            else if !key.isEmpty {
                Button("Remover",role:.destructive) { key = "" }.font(.footnote)
            }
        }.buttonStyle(.borderless)
        .onChange(of:selection) { _, item in
            guard let item else { return }
            busy = true
            Task {
                defer { busy = false; selection = nil }
                do {
                    guard let data = try await item.loadTransferable(type:Data.self),
                          let photo = UIImage(data:data),
                          let resized = await photo.byPreparingThumbnail(ofSize:CGSize(width:1920,height:1920)),
                          let jpg = resized.jpegData(compressionQuality:0.92) else { throw CocoaError(.fileReadCorruptFile) }
                    let path = "sim-"+UUID().uuidString+".jpg"
                    try jpg.write(to:Media.directory.appendingPathComponent(path),options:.atomic)
                    key = path
                } catch { failed = true }
            }
        }.alert("Não foi possível salvar a foto",isPresented:$failed) { Button("OK") {} }
    }
}
