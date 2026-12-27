import SwiftUI

struct ProductThumbnailView: View {
    @Environment(\.productImageRepository) private var repository
    @Environment(\.productDetailImageLookup) private var catalogLookup
    @StateObject private var viewModel = ProductThumbnailViewModel()
    let url: URL?
    var localData: Data? = nil
    var foodGroup: FoodGroup = .other
    var size: CGFloat = 52
    var imagePadding: CGFloat = 4
    var catalogRequest: CatalogProductImageRequest? = nil

    var body: some View {
        Group {
            if let image = viewModel.image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .padding(imagePadding)
            } else {
                placeholder
            }
        }
        .frame(width: size, height: size)
        .background(AppColors.mutedSurface)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(AppColors.separator.opacity(0.8), lineWidth: 1)
        }
        .accessibilityHidden(true)
        .task(id: ImageIdentity(url: url, data: localData, catalogRequest: catalogRequest)) {
            await viewModel.load(url: url, localData: localData, repository: repository,
                                 catalogRequest: catalogRequest, catalogLookup: catalogLookup)
        }
    }

    private struct ImageIdentity: Equatable {
        let url: URL?
        let data: Data?
        let catalogRequest: CatalogProductImageRequest?
    }

    private var placeholder: some View {
        Image(foodGroup.assetName)
            .resizable()
            .scaledToFit()
            .padding(size * 0.13)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct ProductPhotoView: View {
    @Environment(\.productImageRepository) private var repository
    @StateObject private var viewModel = ProductThumbnailViewModel()
    let localData: Data?
    var url: URL? = nil

    var body: some View {
        Group {
            if let image = viewModel.image {
                Image(uiImage: image).resizable().scaledToFit()
            } else {
                Image(systemName: "photo").foregroundStyle(AppColors.textSecondary)
            }
        }
        .task(id: ImageIdentity(url: url, data: localData)) {
            await viewModel.load(url: url, localData: localData, repository: repository, maximumPixelSize: 1600)
        }
    }

    private struct ImageIdentity: Equatable { let url: URL?; let data: Data? }
}
