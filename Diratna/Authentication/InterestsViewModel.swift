// Tracks onboarding interests and encodes the selection for local storage.
import SwiftUI

@Observable
final class InterestsViewModel {
    var selected: Set<ActivityCategory> = []
    var savedValue: String { ActivityCategory.allCases.filter { selected.contains($0) }.map(\.rawValue).joined(separator: "|") }

    func toggle(_ category: ActivityCategory) {
        if selected.contains(category) { selected.remove(category) }
        else { selected.insert(category) }
    }
}
