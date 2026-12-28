import SwiftUI
import PhotosUI

struct Pictures {
    var images = [Int: UIImage]()
    static func url(_ slot: Int) -> URL {
        URL.documentsDirectory.appending(path: "\(Template.prefix)image-\(slot).jpg")
    }
    init() {
        for i in 0...6 {
            images[i] = UIImage(contentsOfFile: Self.url(i).path) ?? Template.artwork[i]
        }
    }
    func image(_ slot: Int) -> Image {
        if let photo = images[slot] { return Image(uiImage: photo) }
        return Image(systemName: slot == 0 ? "person.crop.circle.fill" : "photo")
    }
}

struct PickPicture: View {
    @Binding var pictures: Pictures
    let slot: Int
    @State private var item: PhotosPickerItem?
    @State private var failure = false
    var body: some View {
        PhotosPicker(selection: $item, matching: .images) {
            HStack {
                pictures.image(slot).resizable().scaledToFill()
                    .frame(width: 42, height: 42).clipped().cornerRadius(8)
                Text(slot == 0 ? "Foto de perfil" : "Publicação \(slot)")
                Spacer()
                Image(systemName: "photo.badge.plus")
            }
        }
        .task(id: item) {
            guard let item else { return }
            do {
                guard let data = try await item.loadTransferable(type: Data.self),
                      let source = UIImage(data: data),
                      let small = await source.byPreparingThumbnail(ofSize: CGSize(width: 1440, height: 1440)),
                      let jpg = small.jpegData(compressionQuality: 0.9) else {
                    throw CocoaError(.fileReadCorruptFile)
                }
                try Task.checkCancellation()
                try jpg.write(to: Pictures.url(slot), options: .atomic)
                pictures.images[slot] = small
            } catch {
                if !Task.isCancelled { failure = true }
            }
        }
        .alert("Não foi possível salvar a foto", isPresented: $failure) { Button("OK") {} }
    }
}
