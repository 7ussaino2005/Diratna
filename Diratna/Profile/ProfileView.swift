// Shows the registered user's profile, stats, menu and log out.
import SwiftUI

struct ProfileView: View {
    @State private var vm = ProfileViewModel()
    @Environment(SessionViewModel.self) private var session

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
                        Text(session.user?.fullName ?? "")
                            .font(.title2.bold())
                            .foregroundStyle(Color.dNavy)
                        Text("@\(session.user?.username ?? "")").font(.subheadline).foregroundStyle(.secondary)
                    }

                    // Stats
                    HStack(spacing: 12) {
                        statBox(value: "\(session.user?.points ?? 0)", label: L.t("نقطة", "Points"))
                        statBox(value: "\(session.bookings.count)", label: L.t("حجوزات", "Bookings"))
                        statBox(value: "\(session.user?.saved.count ?? 0)", label: L.t("محفوظة", "Saved"))
                    }

                    // Menu
                    VStack(spacing: 0) {
                        row(icon: "person", title: L.t("تعديل البروفايل", "Edit Profile")) { EditProfileView() }
                        Divider().padding(.leading, 52)
                        row(icon: "calendar", title: L.t("حجوزاتي", "My Bookings")) { MyBookingsView() }
                        Divider().padding(.leading, 52)
                        row(icon: "bookmark", title: L.t("المحفوظات", "Saved Activities")) { SavedView() }
                        Divider().padding(.leading, 52)
                        row(icon: "clock", title: L.t("سجل الهوايات", "Hobby Log")) { HobbyLogView() }
                    }
                    .background(Color(.secondarySystemGroupedBackground),
                                in: RoundedRectangle(cornerRadius: 16))

                    // Provider listings (F9): Explorers cannot send listings
                    if !AddListingViewModel.kinds(for: session.user?.role ?? "user").isEmpty {
                        VStack(spacing: 0) {
                            row(icon: "plus.circle", title: L.t("أضف إعلانك", "Add a Listing")) { AddListingView() }
                            Divider().padding(.leading, 52)
                            row(icon: "doc.text", title: L.t("طلباتي", "My Requests")) { MyRequestsView() }
                        }
                        .background(Color(.secondarySystemGroupedBackground),
                                    in: RoundedRectangle(cornerRadius: 16))
                    }

                    // Log out
                    Button {
                        vm.showLogoutAlert = true
                    } label: {
                        Text(L.t("تسجيل الخروج", "Log Out"))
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
            .navigationTitle(L.t("حسابي", "Profile"))
            .appDestinations()
            .refreshable {
                await session.refreshUser()
                await session.loadBookings()
            }
            .alert(L.t("تسجيل الخروج؟", "Log out?"), isPresented: $vm.showLogoutAlert) {
                Button(L.t("تسجيل الخروج", "Log Out"), role: .destructive) { vm.logOut() }
                Button(L.t("إلغاء", "Cancel"), role: .cancel) { }
            } message: {
                Text(L.t("بتحتاج تسجل دخولك مرة ثانية.", "You will need to log in again."))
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

    /// One menu line that opens a screen.
    private func row<Screen: View>(icon: String, title: String, @ViewBuilder screen: () -> Screen) -> some View {
        NavigationLink(destination: screen()) {
            HStack(spacing: 12) {
                Image(systemName: icon).foregroundStyle(Color.dTeal).frame(width: 28)
                Text(title).foregroundStyle(.primary)
                Spacer()
                Image(systemName: "chevron.forward").foregroundStyle(.secondary)
            }
            .padding()
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    ProfileView()
        .environment(SessionViewModel())
        .environment(CatalogViewModel())
}
