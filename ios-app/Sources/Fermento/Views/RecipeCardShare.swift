import SwiftUI
import UIKit
import Photos

struct RecipeCardView: View {
    let batch: DoughBatch
    var ddt: DDTResult?

    private var recipe: DoughRecipe { batch.recipe }
    private var scaled: ScaledDough { DoughMath.scale(batch.recipe) }

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            header
            hero
            summary
            flourPanel
            ingredientStages
            fermentationPanel
            processPanel
            footer
        }
        .padding(24)
        .frame(width: 420, alignment: .leading)
        .background(Palette.ovenBlack)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(Palette.terracotta)
                .frame(height: 7)
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 3) {
                Text("FERMENTO")
                    .font(.system(size: 12, weight: .black, design: .rounded))
                    .tracking(2.4)
                    .foregroundStyle(Palette.ember)
                Text("KARTA TECHNOLOGICZNA")
                    .font(.system(size: 9, weight: .bold))
                    .tracking(1.7)
                    .foregroundStyle(Palette.stoneText)
            }
            Spacer()
            Text(TimeFormat.dayClock.string(from: batch.startedAt))
                .font(.system(size: 10, weight: .semibold, design: .rounded).monospacedDigit())
                .foregroundStyle(Palette.stoneText)
        }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(batch.name.isEmpty ? "Receptura ciasta" : batch.name)
                .font(.system(size: 29, weight: .bold, design: .serif))
                .foregroundStyle(Palette.flourCream)
                .fixedSize(horizontal: false, vertical: true)
            Text("\(recipe.crustGoal.polishDetail)  ·  \(recipe.style.polishName)")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Palette.stoneText)
            HStack(spacing: 7) {
                Text(recipe.ovenKind.polishName.uppercased())
                Text("·")
                Text("\(Int(recipe.ovenTopC.rounded())) / \(Int(recipe.ovenBottomC.rounded()))°C")
                Text("·")
                Text(recipe.workflow.polishName)
            }
            .font(.system(size: 9, weight: .bold))
            .tracking(0.35)
            .foregroundStyle(Palette.ember)
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 7)
    }

    private var summary: some View {
        HStack(spacing: 8) {
            metric("CAŁE CIASTO", TimeFormat.grams(scaled.totalDoughGrams))
            metric("PORCJE", "\(recipe.ballCount) × \(TimeFormat.grams(recipe.ballWeightGrams))")
            metric("FERMENTACJA", "\(Int(recipe.targetFermentationHours.rounded())) h")
        }
    }

    private var flourPanel: some View {
        panel {
            sectionTitle("MIESZANKA MĄK", detail: "Łącznie \(TimeFormat.grams(scaled.totalFlourGrams))")
            ForEach(FlourBlend.normalized(recipe.flourBlend)) { item in
                VStack(spacing: 5) {
                    HStack {
                        Text(item.name)
                            .foregroundStyle(Palette.flourCream)
                        Spacer()
                        Text("\(TimeFormat.percent(item.percent))  ·  \(TimeFormat.grams(scaled.totalFlourGrams * item.percent / 100))")
                            .foregroundStyle(Palette.wheat)
                            .monospacedDigit()
                    }
                    GeometryReader { proxy in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Palette.warmBorder)
                            Capsule()
                                .fill(Palette.terracotta)
                                .frame(width: proxy.size.width * min(max(item.percent / 100, 0), 1))
                        }
                    }
                    .frame(height: 5)
                }
                .font(.caption.weight(.semibold))
            }
            HStack(spacing: 8) {
                infoPill("W \(Int(recipe.flourW.rounded()))")
                infoPill("Hydracja \(TimeFormat.percent(recipe.hydrationPercent))")
                infoPill("Sól \(TimeFormat.percent(recipe.saltPercent))")
                if recipe.oilPercent > 0 {
                    infoPill("Oliwa \(TimeFormat.percent(recipe.oilPercent))")
                }
            }
        }
    }

    private var ingredientStages: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("ODWAŻANIE", detail: "Gramatury dla całej partii")
            ForEach(scaled.stages) { stage in
                panel {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(stage.title)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Palette.ember)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 4)
                        Text(TimeFormat.grams(stage.ingredients.reduce(0) { $0 + $1.grams }))
                            .font(.caption.weight(.bold).monospacedDigit())
                            .foregroundStyle(Palette.flourCream)
                    }
                    ForEach(stage.ingredients) { item in
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(item.name)
                                .font(.caption)
                                .foregroundStyle(Palette.flourCream)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 5)
                            Text(TimeFormat.percent(item.bakerPercent))
                                .font(.system(size: 10, weight: .medium).monospacedDigit())
                                .foregroundStyle(Palette.stoneText)
                                .frame(width: 48, alignment: .trailing)
                            Text(TimeFormat.grams(item.grams))
                                .font(.caption.weight(.bold).monospacedDigit())
                                .foregroundStyle(Palette.flourCream)
                                .frame(width: 88, alignment: .trailing)
                        }
                    }
                }
            }
        }
    }

    private var fermentationPanel: some View {
        panel {
            sectionTitle("PARAMETRY FERMENTACJI")
            HStack(spacing: 8) {
                metric("ZACZYN", recipe.leaveningKind.polishName)
                metric("DAWKA", TimeFormat.percent(recipe.leaveningPercent))
                metric("CZAS", "\(Int(recipe.targetFermentationHours.rounded())) h")
            }
            HStack(spacing: 8) {
                metric("BAZA KUCHNI", "22°C")
                metric("BAZA LODÓWKI", "4°C")
                metric("DDT", ddt.map { "\(DDTMath.format($0.requiredWaterC))°C" } ?? "—")
            }
            if let ddt {
                Text("Woda \(TimeFormat.grams(ddt.coldWaterGrams))" + (ddt.needsIce ? "  ·  lód \(TimeFormat.grams(ddt.iceGrams))" : ""))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Palette.stoneText)
            }
            Text("22°C i 4°C to wartości bazowe eksportu. W podglądzie Kreatora prognoza korzysta z ustawionych tam temperatur.")
                .font(.system(size: 9))
                .foregroundStyle(Palette.stoneText)
        }
    }

    private var processPanel: some View {
        panel {
            sectionTitle("PLAN PRACY", detail: "\(batch.steps.count) etapów · od startu do wypieku")
            ForEach(batch.steps) { step in
                HStack(alignment: .top, spacing: 9) {
                    Circle()
                        .fill(step.kind == .bake ? Palette.ember : Palette.terracotta)
                        .frame(width: 7, height: 7)
                        .padding(.top, 4)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(step.title)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Palette.flourCream)
                        Text(TimeFormat.dayClock.string(from: step.scheduledAt))
                            .font(.system(size: 9, weight: .medium).monospacedDigit())
                            .foregroundStyle(Palette.stoneText)
                    }
                    Spacer()
                    if step.isComplete {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(Palette.olive)
                    }
                }
            }
        }
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 6) {
            Divider().overlay(Palette.warmBorder)
            HStack {
                Text("FERMENTO")
                    .font(.system(size: 9, weight: .black))
                    .tracking(1.4)
                    .foregroundStyle(Palette.ember)
                Spacer()
                Text("Receptura · \(recipe.ballCount) porcji")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(Palette.stoneText)
            }
            if !recipe.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text(recipe.notes)
                    .font(.system(size: 10))
                    .foregroundStyle(Palette.stoneText)
            }
        }
        .padding(.top, 3)
    }

    private func panel<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 9, content: content)
            .padding(14)
            .background(Palette.charcoal, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Palette.warmBorder, lineWidth: 1)
            }
    }

    private func sectionTitle(_ title: String, detail: String? = nil) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.system(size: 10, weight: .black))
                .tracking(1.1)
                .foregroundStyle(Palette.ember)
            Spacer()
            if let detail {
                Text(detail)
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(Palette.stoneText)
            }
        }
    }

    private func metric(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 8, weight: .bold))
                .tracking(0.6)
                .foregroundStyle(Palette.stoneText)
            Text(value)
                .font(.system(size: 11, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(Palette.flourCream)
                .lineLimit(2)
                .minimumScaleFactor(0.78)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Palette.charcoal, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func infoPill(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 8, weight: .bold))
            .foregroundStyle(Palette.stoneText)
            .padding(.horizontal, 7)
            .padding(.vertical, 5)
            .background(Palette.stone, in: Capsule())
            .lineLimit(1)
            .minimumScaleFactor(0.75)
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
