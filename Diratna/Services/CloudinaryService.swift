// Diratna – F9 · Image uploads

import Foundation

/// Uploads images (shop logos, event photos) to Cloudinary and returns the secure URL.
///
/// Setup (once):
/// 1. Create a free account at cloudinary.com
/// 2. Settings → Upload → Upload presets → Add upload preset → Signing mode: **Unsigned**
/// 3. Put your cloud name and the preset name below.
enum CloudinaryService {
    static let cloudName = "YOUR_CLOUD_NAME"
    static let uploadPreset = "YOUR_UNSIGNED_PRESET"

    /// False until the two values above are filled in.
    static var isConfigured: Bool { cloudName != "YOUR_CLOUD_NAME" }

    /// What can go wrong with an upload.
    enum UploadError: LocalizedError {
        case notConfigured, badResponse
        var errorDescription: String? { L.t("ما قدرنا نرفع الصورة", "The photo couldn't be uploaded") }
    }

    /// Uploads one JPEG image and returns its https address.
    static func upload(imageData: Data, folder: String = "diratna") async throws -> String {
        guard isConfigured else { throw UploadError.notConfigured }
        let url = URL(string: "https://api.cloudinary.com/v1_1/\(cloudName)/image/upload")!
        let boundary = "Boundary-\(UUID().uuidString)"
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        var body = Data()
        // Adds one text field to the form body.
        func field(_ name: String, _ value: String) {
            body.append(Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"\(name)\"\r\n\r\n\(value)\r\n".utf8))
        }
        field("upload_preset", uploadPreset)
        field("folder", folder)
        body.append(Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"file\"; filename=\"image.jpg\"\r\nContent-Type: image/jpeg\r\n\r\n".utf8))
        body.append(imageData)
        body.append(Data("\r\n--\(boundary)--\r\n".utf8))
        request.httpBody = body

        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200,
              let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let secureURL = json["secure_url"] as? String else { throw UploadError.badResponse }
        return secureURL
    }
}
