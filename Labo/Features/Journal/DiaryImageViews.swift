import PhotosUI
import SwiftUI
import UIKit

struct DiaryImagePicker: View {
    @Binding var images: [String]
    @Binding var selectedItems: [PhotosPickerItem]

    @State private var isLoadingImages = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: 6) {
                    if let first = images.first {
                        DiaryEditableImageTile(
                            image: first,
                            label: "主图",
                            size: CGSize(width: 142, height: 126),
                            onDelete: { deleteImage(first) }
                        )
                    }

                    ForEach(images.dropFirst(), id: \.self) { image in
                        DiaryEditableImageTile(
                            image: image,
                            label: nil,
                            size: CGSize(width: 78, height: 78),
                            onDelete: { deleteImage(image) }
                        )
                    }

                    if images.count < 9 {
                        PhotosPicker(
                            selection: $selectedItems,
                            maxSelectionCount: 9 - images.count,
                            matching: .images
                        ) {
                            VStack(spacing: 8) {
                                Image(systemName: "plus")
                                    .font(.system(size: 22, weight: .regular))

                                Text(isLoadingImages ? "加载中" : (images.isEmpty ? "添加主图" : "补充图片"))
                                    .font(.system(size: 12, weight: .semibold))
                            }
                            .foregroundStyle(Color(hex: 0xA6A6A6))
                            .frame(width: images.isEmpty ? 142 : 78, height: images.isEmpty ? 126 : 78)
                            .background(Color(hex: 0xF1F1F1), in: RoundedRectangle(cornerRadius: 4, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .disabled(isLoadingImages)
                    }
                }
            }
            .scrollIndicators(.hidden)
        }
        .onChange(of: selectedItems) {
            loadSelectedImages()
        }
    }

    private func deleteImage(_ image: String) {
        images.removeAll { $0 == image }
        DiaryStore.deleteImages([image])
    }

    private func loadSelectedImages() {
        guard !selectedItems.isEmpty else { return }
        let items = selectedItems
        selectedItems = []
        isLoadingImages = true

        Task {
            var savedImages: [String] = []

            for item in items {
                guard images.count + savedImages.count < 9,
                      let data = try? await item.loadTransferable(type: Data.self),
                      let prepared = DiaryStore.prepareImageData(data),
                      let filename = try? DiaryStore.saveImageData(prepared.fullSizeData) else {
                    continue
                }

                savedImages.append(filename)
            }

            await MainActor.run {
                images.append(contentsOf: savedImages)
                isLoadingImages = false
            }
        }
    }
}

struct DiaryEditableImageTile: View {
    let image: String
    let label: String?
    let size: CGSize
    let onDelete: () -> Void

    var body: some View {
        ZStack(alignment: .topTrailing) {
            DiaryImage(filename: image)
                .frame(width: size.width, height: size.height)
                .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                .overlay(alignment: .bottomLeading) {
                    if let label {
                        Text(label)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(Color.black.opacity(0.38), in: Capsule())
                            .padding(8)
                    }
                }

            Button(action: onDelete) {
                Image(systemName: "minus")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 22, height: 22)
                    .background(Color.black.opacity(0.58), in: Circle())
            }
            .buttonStyle(.plain)
            .padding(5)
            .accessibilityLabel("删除图片")
        }
    }
}

struct DiaryImage: View {
    let filename: String

    var body: some View {
        Group {
            if let image = UIImage(contentsOfFile: DiaryStore.thumbnailURL(for: filename).path) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(hex: 0xEFEFEF))
                    .overlay {
                        Image(systemName: "photo")
                            .font(.system(size: 20))
                            .foregroundStyle(Color(hex: 0xA0A0A0))
                    }
            }
        }
        .clipped()
    }
}
