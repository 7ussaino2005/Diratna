// Diratna – F7 · Profile photo: the avatar, and the section in "Edit profile" that changes it

import SwiftUI
import PhotosUI

/// The profile photo in a circle, or the user's initials when there is no photo.
struct ProfileAvatar: View {
    let user: AppUser
    var size: CGFloat = 96

    var body: some View {
        ZStack {
            Circle().fill(.white)
            if let urlString = user.photoURL, let url = URL(string: urlString) {
                AsyncImage(url: url) { phase in
                    if let image = phase.image { image.resizable().scaledToFill() } else { initials }
                }
            } else {
                initials
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .contentShape(Circle())
        .accessibilityLabel(user.photoURL == nil ? L.t("الأحرف الأولى \(user.initials)", "Initials \(user.initials)")
                                                 : L.t("صورة الملف الشخصي", "Profile photo"))
    }

    private var initials: some View {
        Text(user.initials).font(.app(size * 0.31, .bold)).foregroundStyle(Theme.tealDark)
    }
}

/// Section at the top of "Edit profile": the current photo and rows to change or remove it.
/// The photo is uploaded to Cloudinary; only its address is saved on the profile (F7, Sprint 4).
struct ProfilePhotoSection: View {
    @Environment(SessionViewModel.self) private var session
    @State private var picked: PhotosPickerItem?
    @State private var showCamera = false
    @State private var uploading = false
    /// What went wrong with the photo, shown under the rows. It is kept here, so an error from
    /// another part of "Edit profile" (the name or the phone) is never shown as a photo error.
    @State private var problem: String?

    private var canUpload: Bool { CloudinaryService.isConfigured }
    /// The camera row is switched off on a device that has no camera (the Simulator, for example).
    private var hasCamera: Bool { UIImagePickerController.isSourceTypeAvailable(.camera) }

    var body: some View {
        Section {
            if let user = session.user {
                HStack(spacing: 16) {
                    ProfileAvatar(user: user, size: 84)
                        .overlay(Circle().stroke(Theme.goldGradient, lineWidth: 3))
                        .overlay {
                            if uploading {
                                ProgressView().tint(.white).frame(width: 84, height: 84).background(.black.opacity(0.4), in: Circle())
                            }
                        }
                    VStack(alignment: .leading, spacing: 4) {
                        Text(user.fullName).font(.app(16, .semibold))
                        Text(user.photoURL == nil ? L.t("لا توجد صورة بعد، وتظهر الأحرف الأولى من اسمك", "No photo yet, your initials are shown")
                                                  : L.t("تظهر صورتك في ملفك الشخصي", "Your photo is shown on your profile"))
                            .font(.app(12)).foregroundStyle(Theme.muted)
                    }
                }
                .padding(.vertical, 6)
            }
            PhotosPicker(selection: $picked, matching: .images) {
                Label(L.t("اختر من الصور", "Choose from Photos"), systemImage: "photo")
            }
            .disabled(!canUpload || uploading)
            .opacity(canUpload ? 1 : 0.45)   // looks switched off while upload is not set up yet
            // Always shown, so both ways are clear. Without a camera it says why it is off.
            Button { showCamera = true } label: {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L.t("صوّر بالكاميرا", "Take a photo"))
                        if !hasCamera {
                            Text(L.t("هذا الجهاز لا يحتوي على كاميرا", "This device has no camera"))
                                .font(.app(12)).foregroundStyle(Theme.muted)
                        }
                    }
                } icon: {
                    Image(systemName: "camera")
                }
            }
            .disabled(!canUpload || uploading || !hasCamera)
            .opacity(canUpload ? 1 : 0.45)
            if session.user?.photoURL != nil {
                Button(role: .destructive) {
                    Task { problem = await session.removePhoto() ? nil : session.errorMessage }
                } label: { Label(L.t("احذف الصورة", "Remove photo"), systemImage: "trash") }
                    .disabled(uploading)
            }
        } header: {
            Text(L.t("صورة الملف الشخصي", "Profile photo"))
        } footer: {
            if !canUpload {
                // The team adds the Cloudinary cloud name and preset in CloudinaryService.swift.
                Text(L.t("سيتوفر رفع الصور قريباً", "Photo upload is coming soon"))
            } else if let problem {
                Text(problem).foregroundStyle(Theme.dangerText)
            } else {
                Text(L.t("تظهر صورتك في ملفك الشخصي", "Your photo is shown on your profile"))
            }
        }
        .onChange(of: picked) { _, item in
            guard let item else { return }
            Task { await upload { await PhotoLoader.jpeg(item, maxSide: 600) } }
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraPicker { image in Task { await upload { await PhotoLoader.jpeg(image, maxSide: 600) } } }
                .ignoresSafeArea()
        }
    }

    /// Makes the photo small, uploads it and saves it on the profile. The rows are switched off
    /// from the first step, and the footer says what went wrong.
    private func upload(_ makeJPEG: () async -> Data?) async {
        uploading = true
        problem = nil
        defer {
            uploading = false
            picked = nil // so the same photo can be picked again
        }
        guard let jpeg = await makeJPEG() else {
            problem = L.t("تعذّر فتح هذه الصورة. جرّب صورة أخرى.", "This photo couldn't be opened. Try another one.")
            return
        }
        if !(await session.updatePhoto(jpeg)) { problem = session.errorMessage }
    }
}

/// Opens the camera (UIKit) and hands back the photo. Not available in the Simulator.
/// The front camera is for a profile photo; listing photos use the back camera.
struct CameraPicker: UIViewControllerRepresentable {
    let front: Bool
    let onImage: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss

    init(front: Bool = true, onImage: @escaping (UIImage) -> Void) {
        self.front = front
        self.onImage = onImage
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        if front, UIImagePickerController.isCameraDeviceAvailable(.front) { picker.cameraDevice = .front }
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ controller: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPicker
        init(_ parent: CameraPicker) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage { parent.onImage(image) }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { parent.dismiss() }
    }
}
