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
    /// Sprint 4: places already picked for this day and choice, so "Pick another" never repeats one.
    private var seenIDs: Set<String> = []
    /// Sprint 4: true when every place for this day and choice was already picked.
    var noneLeft = false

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
        seenIDs = []
        noneLeft = false
    }

    /// Sprint 4: forgets the places already picked, so all of them can come up again.
    func startOver() {
        seenIDs = []
        noneLeft = false
    }

    /// Cycles through the options, lands on one, then explains the choice.
    func spin(catalog: CatalogViewModel, animated: Bool) async {
        let day = date
        guard !isSpinning else { return }
        // Sprint 4: a place that was not picked yet. When none is left, the page says so.
        guard let result = catalog.pick(on: day, category: category, excluding: seenIDs) else {
            noneLeft = !catalog.available(on: day, category: category).isEmpty
            return
        }
        seenIDs.insert(result.id)
        noneLeft = false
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
