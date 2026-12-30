// Diratna – F4 · Apple Foundation Models

import Foundation
import FoundationModels

/// Uses Apple's on-device Foundation Models (iOS 26) to summarise reviews and to explain a pick.
/// When Apple Intelligence is not available (for example on some simulators),
/// it falls back to simple text built from the real data.
enum AISummaryService {

    /// Is Apple Intelligence ready on this device?
    static var isModelAvailable: Bool {
        if case .available = SystemLanguageModel.default.availability { return true }
        return false
    }

    /// Summarises the reviews of one item in two short sentences.
    static func summarize(reviews: [Review], itemTitle: String) async -> String {
        guard !reviews.isEmpty else {
            return L.t("لا توجد تقييمات كافية بعد لإعداد ملخص.", "Not enough reviews yet to make a summary.")
        }
        if isModelAvailable {
            do {
                let session = LanguageModelSession(instructions: L.t(
                    "لخّص ما قاله الزوار في جملة أو جملتين قصيرتين بالعربية الفصحى المبسطة. استخدم الكلام المكتوب في الآراء فقط، ولا تُضف إليه شيئاً. بدون مقدمات.",
                    "You summarise visitor reviews in one or two short sentences. Use only what the reviews say and add nothing. Mention a criticism only if a visitor wrote one; otherwise leave criticism out. No preamble."))
                let joined = reviews.map { "(\($0.rating)/5) \($0.text)" }.joined(separator: "\n")
                let response = try await session.respond(to: "\(itemTitle)\n\(joined)")
                return response.content
            } catch {
                return fallback(reviews)
            }
        }
        return fallback(reviews)
    }

    /// Explains why an item was picked. Returns `facts` unchanged when the model is not available.
    static func explainPick(itemTitle: String, facts: String) async -> String {
        guard isModelAvailable else { return facts }
        do {
            let session = LanguageModelSession(instructions: L.t(
                "اشرح في جملة أو جملتين بالعربية الفصحى المبسطة لماذا هذا الاختيار جيد. استخدم المعلومات المعطاة فقط ولا تُضف إليها شيئاً.",
                "Explain in one or two friendly sentences why this is a good pick. Use only the facts given and add nothing."))
            return try await session.respond(to: "\(itemTitle)\n\(facts)").content
        } catch {
            return facts
        }
    }

    /// A summary built from the star ratings only.
    private static func fallback(_ reviews: [Review]) -> String {
        let avg = Double(reviews.map(\.rating).reduce(0, +)) / Double(reviews.count)
        let positive = reviews.filter { $0.rating >= 4 }.count
        let percent = Int((Double(positive) / Double(reviews.count) * 100).rounded())
        let tone = avg >= 4.5 ? L.t("ممتازة", "excellent") : avg >= 3.5 ? L.t("إيجابية", "positive") : L.t("متفاوتة", "mixed")
        return L.t("الآراء بشكل عام \(tone): \(percent)٪ من الزوار أعطوا 4 نجوم أو أكثر، ومتوسط التقييم \(String(format: "%.1f", avg)).",
                   "Reviews are \(tone) overall: \(percent)% of visitors gave 4 stars or more, with an average of \(String(format: "%.1f", avg)).")
    }
}
