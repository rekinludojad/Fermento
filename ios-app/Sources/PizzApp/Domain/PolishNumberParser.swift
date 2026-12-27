import Foundation

enum PolishNumberParser {
    static func parse(_ text: String) -> Double? {
        let cleaned = text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: ",", with: ".")
        guard !cleaned.isEmpty, cleaned != ".", cleaned != "-", cleaned != "-." else { return nil }
        return Double(cleaned)
    }

    static func clamp(_ value: Double, to range: ClosedRange<Double>) -> Double {
        min(max(value, range.lowerBound), range.upperBound)
    }

    static func format(_ value: Double, digits: Int, unit: String) -> String {
        let number = digits == 0
            ? String(Int(value.rounded()))
            : PolishFormat.decimal(value, digits: digits)
        return unit.isEmpty ? number : "\(number) \(unit)"
    }
}
