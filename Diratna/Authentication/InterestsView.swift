// Presents the three interest cards and saves the selected categories.
import SwiftUI

struct InterestsView: View {
    @State private var vm = InterestsViewModel()
    @AppStorage("diratna.interests") private var interests = ""
    var onContinue: () -> Void = {}

    var body: some View {
        AuthPage {
            HStack {
                AuthBackButton()
                Spacer()
                Image("Logo").resizable().scaledToFit().frame(width: 30)
                    .accessibilityHidden(true)
            }
            AuthHeading(title: "What do you enjoy?", subtitle: "Choose one or more so we can suggest activities for you.", leading: true)
            ForEach(ActivityCategory.allCases) { category in
                let selected = vm.selected.contains(category)
                Button {
                    vm.toggle(category)
                } label: {
                    HStack(spacing: 12) {
                        Image(category.interestIcon).resizable().scaledToFit().frame(width: 40, height: 40)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(category == .entertainment ? "Entertainment & Events" : category.rawValue)
                                .font(.headline).foregroundStyle(.primary)
                            Text(category.interestDescription).font(.subheadline).foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 4)
                        Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(selected ? Color.dTeal : Color.secondary)
                            .accessibilityHidden(true)
                    }
                    .padding(14)
                    .frame(minHeight: 82)
                    .background(selected ? Color.dLightTeal : Color(.secondarySystemGroupedBackground),
                                in: RoundedRectangle(cornerRadius: 16))
                    .overlay { RoundedRectangle(cornerRadius: 16)
                        .strokeBorder(selected ? Color.dTeal : Color(.separator)) }
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
            Button("Continue") {
                interests = vm.savedValue
                onContinue()
            }
            .buttonStyle(DiratnaButtonStyle())
            .disabled(vm.selected.isEmpty)
            .padding(.top, 22)
        }
        .toolbar(.hidden, for: .navigationBar)
        .tint(.dTeal)
    }
}

#Preview { NavigationStack { InterestsView() } }
