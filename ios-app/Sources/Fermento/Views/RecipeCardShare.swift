import SwiftUI
import UIKit
import Photos

struct RecipeCardView: View {
    let batch: DoughBatch
    var ddt: DDTResult?

    var body: some View {
        let scaled = DoughMath.scale(batch.recipe)
        VStack(alignment: .leading, spacing: 14) {
            Text("Fermento · Karta receptury")
                .font(.caption.weight(.bold))
                .tracking(1.4)
                .foregroundStyle(Palette.ember)
            Text(batch.name)
                .font(.largeTitle.weight(.semibold))
                .fontDesign(.serif)
                .foregroundStyle(Palette.flourCream)
            Text("\(batch.recipe.ballCount) × \(Int(batch.recipe.ballWeightGrams)) g · \(batch.recipe.style.polishName)")
                .foregroundStyle(Palette.stoneText)
            Text(ovenProfile(batch.recipe.style))
                .foregroundStyle(Palette.ember)
            ForEach(scaled.stages) { stage in
                Text(stage.title)
                    .font(.headline)
                    .foregroundStyle(Palette.terracotta)
                ForEach(stage.ingredients) { item in
                    HStack {
                        Text(item.name)
                        Spacer()
                        Text(TimeFormat.grams(item.grams)).monospacedDigit()
                    }
                    .foregroundStyle(Palette.flourCream)
                }
            }
            if let ddt {
                Text("DDT woda \(DDTMath.format(ddt.requiredWaterC))" + (ddt.needsIce ? " · lód \(TimeFormat.grams(ddt.iceGrams))" : ""))
                    .foregroundStyle(Palette.stoneText)
            }
            Divider().overlay(Palette.stoneText.opacity(0.3))
            scheduleRow("Start", batch.startedAt)
            scheduleRow("Lodówka", GuidedSchedule.fridgeStep(in: batch.steps)?.scheduledAt)
            scheduleRow("Kulkowanie", GuidedSchedule.ballingStep(in: batch.steps)?.scheduledAt)
            scheduleRow("Wypiek", batch.steps.last?.scheduledAt)
        }
        .padding(28)
        .frame(width: 390, alignment: .leading)
        .background(Palette.ovenBlack)
    }

    private func scheduleRow(_ label: String, _ date: Date?) -> some View {
        HStack {
            Text(label).foregroundStyle(Palette.stoneText)
            Spacer()
            Text(date.map { TimeFormat.dayClock.string(from: $0) } ?? "—")
                .foregroundStyle(Palette.flourCream)
                .monospacedDigit()
        }
    }

    private func ovenProfile(_ style: PizzaStyle) -> String {
        switch style {
        case .neapolitan: return "Piec 450°C"
        case .roman, .allaPala: return "Piec 320–350°C"
        case .teglia, .sfincione, .sicilian: return "Piec 280–320°C"
        }
    }
}

enum RecipeCardRenderer {
    @MainActor
    static func png(for batch: DoughBatch) -> Data? {
        let scaled = DoughMath.scale(batch.recipe)
        let hasPreferment = scaled.preferment != nil
        let water = hasPreferment ? scaled.waterToAddGrams : scaled.totalWaterGrams
        let ddt = DDTMath.calculate(DDTInput(
            mixer: .spiral,
            prefermentC: hasPreferment ? DDTMath.defaultPrefermentC : nil,
            waterGrams: water
        ))
        let renderer = ImageRenderer(content: RecipeCardView(batch: batch, ddt: ddt))
        renderer.scale = 3
        return renderer.uiImage?.pngData()
    }

    @MainActor
    static func writeTempPNG(for batch: DoughBatch) -> URL? {
        guard let data = png(for: batch) else { return nil }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Fermento-\(batch.name).png")
        try? data.write(to: url, options: .atomic)
        return url
    }

    static func saveToPhotos(_ data: Data) {
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            guard status == .authorized || status == .limited else { return }
            PHPhotoLibrary.shared().performChanges {
                let request = PHAssetCreationRequest.forAsset()
                request.addResource(with: .photo, data: data, options: nil)
            }
        }
    }
}
