// Shows the registered user's profile, stats, menu and log out.
import SwiftUI

struct ProfileView: View {
    @State private var vm = ProfileViewModel()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Avatar + name
                    Image(systemName: "person.circle.fill")
                        .font(.system(size: 90))
                        .foregroundStyle(Color.dTeal)
                        .accessibilityHidden(true)

                    VStack(spacing: 4) {
                        Text(vm.fullName)
                            .font(.title2.bold())
                            .foregroundStyle(Color.dNavy)
                        if !vm.email.isEmpty {
                            Text(vm.email).font(.subheadline).foregroundStyle(.secondary)
                        }
                        if !vm.phone.isEmpty {
                            Text(vm.phone).font(.subheadline).foregroundStyle(.secondary)
                        }
                    }

                    // Stats
                    HStack(spacing: 12) {
                        statBox(value: "\(vm.xp)", label: "XP")
                        statBox(value: "\(vm.activitiesDone)", label: "Activities")
                        statBox(value: "\(vm.savedCount)", label: "Saved")
                    }

                    // Menu
                    VStack(spacing: 0) {
                        row(icon: "calendar", title: "My Bookings")
                        Divider().padding(.leading, 52)
                        row(icon: "bookmark", title: "Saved Activities")
                        Divider().padding(.leading, 52)
                        row(icon: "clock", title: "Hobby Log")
                    }
                    .background(Color(.secondarySystemGroupedBackground),
                                in: RoundedRectangle(cornerRadius: 16))

                    // Log out
                    Button {
                        vm.showLogoutAlert = true
                    } label: {
                        Text("Log Out")
                            .font(.headline)
                            .foregroundStyle(Color.dRed)
                            .frame(maxWidth: .infinity, minHeight: 50)
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.dRed))
                    }
                    .buttonStyle(.plain)
                }
                .padding(24)
                .padding(.bottom, 120)
                .frame(maxWidth: 600)            // iPad: doesn't stretch
                .frame(maxWidth: .infinity)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Profile")
            .onAppear { vm.load() }
            .alert("Log out?", isPresented: $vm.showLogoutAlert) {
                Button("Log Out", role: .destructive) { vm.logOut() }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text("You will need to log in again.")
            }
        }
        .tint(.dTeal)
    }

    private func statBox(value: String, label: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(.title3.bold()).foregroundStyle(Color.dTeal)
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Color.dLightTeal, in: RoundedRectangle(cornerRadius: 14))
        .accessibilityElement(children: .combine)
    }

    private func row(icon: String, title: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).foregroundStyle(Color.dTeal).frame(width: 28)
            Text(title).foregroundStyle(.primary)
            Spacer()
            Image(systemName: "chevron.right").foregroundStyle(.secondary)
        }
        .padding()
        .frame(minHeight: 44)
    }
}

#Preview { ProfileView() }
