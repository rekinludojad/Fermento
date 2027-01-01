import SwiftUI
import PhotosUI

struct BakeReviewSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.pizzTheme) private var theme
    let batchID: UUID
    var archiveAfterSave: Bool = false

    @State private var review = BakeReview()
    @State private var pickerItem: PhotosPickerItem?
    @State private var preview: UIImage?

    var body: some View {
        NavigationStack {
            Form {
                Section("Zdjęcie") {
                    PhotosPicker(selection: $pickerItem, matching: .images) {
                        Label(preview == nil ? "Dodaj zdjęcie pizzy lub miękiszu" : "Zmień zdjęcie", systemImage: "camera")
                    }
                    if let preview {
                        Image(uiImage: preview)
                            .resizable()
                            .scaledToFill()
                            .frame(maxWidth: .infinity)
                            .frame(height: 180)
                            .clipped()
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                }
                Section("Ocena rzemiosła") {
                    rating("Rant / cornicione", value: $review.cornicione)
                    rating("Rozciągliwość", value: $review.extensibility)
                    rating("Chrupkość", value: $review.crispness)
                    rating("Trafność fermentacji", value: $review.fermentationAccuracy)
                }
                Section("Notatki") {
                    TextField("Piec, smak, co poprawić następnym razem", text: $review.notes, axis: .vertical)
                }
            }
            .navigationTitle("Karta wypieku")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Anuluj") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Zapisz") { save() }
                }
            }
            .dismissesKeyboardInteractively()
            .kitchenKeyboard()
            .onAppear {
                if let existing = store.batch(id: batchID)?.bakeReview {
                    review = existing
                    preview = PhotoStore.image(named: existing.photoFileName)
                }
            }
            .onChange(of: pickerItem) { _, item in
                Task { await loadPhoto(item) }
            }
        }
    }

    private func rating(_ title: String, value: Binding<Int>) -> some View {
        VStack(alignment: .leading) {
            Text(title)
            HStack {
                ForEach(1...5, id: \.self) { score in
                    Button {
                        value.wrappedValue = score
                    } label: {
                        Image(systemName: score <= value.wrappedValue ? "star.fill" : "star")
                            .foregroundStyle(theme.accent)
                            .font(.title3)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(title): \(score) z 5")
                }
            }
        }
    }

    private func loadPhoto(_ item: PhotosPickerItem?) async {
        guard let item, let data = try? await item.loadTransferable(type: Data.self) else { return }
        preview = UIImage(data: data)
        if let jpeg = UIImage(data: data)?.jpegData(compressionQuality: 0.82) {
            review.photoFileName = PhotoStore.saveJPEG(jpeg, batchID: batchID)
        }
    }

    private func save() {
        review.reviewedAt = Date()
        store.saveBakeReview(batchID: batchID, review: review)
        if archiveAfterSave, let batch = store.batch(id: batchID) {
            store.archiveBatch(batch)
        }
        dismiss()
    }
}
