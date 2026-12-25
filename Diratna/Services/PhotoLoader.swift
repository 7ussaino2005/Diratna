// Diratna – Photos picked or taken by the user, made small enough to upload

import SwiftUI
import PhotosUI

/// Turns a picked or captured photo into a JPEG that is quick to upload (profile and listing photos).
enum PhotoLoader {
    /// Loads a photo from the Photos picker and scales it down.
    static func jpeg(_ item: PhotosPickerItem?, maxSide: CGFloat = 1200, quality: CGFloat = 0.8) async -> Data? {
        guard let data = try? await item?.loadTransferable(type: Data.self), let image = UIImage(data: data) else { return nil }
        return await jpeg(image, maxSide: maxSide, quality: quality)
    }

    /// Scales the image so its longer side is at most `maxSide` points, then encodes it as JPEG.
    static func jpeg(_ image: UIImage, maxSide: CGFloat = 1200, quality: CGFloat = 0.8) async -> Data? {
        let scale = min(1, maxSide / max(image.size.width, image.size.height))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        return await image.byPreparingThumbnail(ofSize: size)?.jpegData(compressionQuality: quality)
    }

    /// A small, already decoded copy of a picked photo, so a grid does not decode the JPEG on every redraw.
    static func thumbnail(_ data: Data, maxSide: CGFloat = 360) async -> UIImage? {
        guard let image = UIImage(data: data) else { return nil }
        let scale = min(1, maxSide / max(image.size.width, image.size.height))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        return await image.byPreparingThumbnail(ofSize: size)
    }
}
