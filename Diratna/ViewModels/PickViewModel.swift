// Diratna – F4 · Pick for me logic

import Foundation
import Observation

/// "Pick for me": chooses something for a day and explains why (F4).
@MainActor
@Observable
final class PickViewModel {
    var dayOffset = 0 { didSet { reset() } }
    var category: ItemCategory? { didSet { reset() } }
    var shown: Item?        // changes quickly while spinning
    var picked: Item?
    var reason = ""
    var isSpinning = false

    /// The chosen day.
    var date: Date {
        let today = Calendar.current.startOfDay(for: Date())
        return Calendar.current.date(byAdding: .day, value: dayOffset, to: today) ?? today
    }

    /// Clears the last result when the user changes a choice.
    private func reset() {
        shown = nil
        picked = nil
        reason = ""
    }

    /// Cycles through the options, lands on one, then explains the choice.
    func spin(catalog: CatalogViewModel, animated: Bool) async {
        let day = date
        guard !isSpinning,
              let result = catalog.pick(on: day, category: category, excluding: picked?.id) else { return }
        let options = catalog.available(on: day, category: category)
        isSpinning = true
        picked = nil
        if animated {
            for step in 0..<16 {
                shown = options.randomElement()
                try? await Task.sleep(for: .milliseconds(50 + step * step * 2))
            }
        }
        shown = nil
        picked = result
        isSpinning = false
        let facts = catalog.reason(for: result, on: day)
        reason = facts
        let explanation = await AISummaryService.explainPick(itemTitle: result.title, facts: facts)
        if picked == result { reason = explanation } // the user may have picked again meanwhile
    }
}
