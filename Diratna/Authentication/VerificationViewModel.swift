// Stores the verification input and calculates the resend cooldown.
import SwiftUI

@Observable
final class VerificationViewModel {
    var code = ""
    private var expiresAt = Date().addingTimeInterval(59)

    var digits: String { String(code.filter { "0123456789".contains($0) }.prefix(4)) }
    var canVerify: Bool { digits.count == 4 }

    func secondsRemaining(at date: Date) -> Int {
        max(0, Int(ceil(expiresAt.timeIntervalSince(date))))
    }

    func resend() {
        code = ""
        expiresAt = Date().addingTimeInterval(59)
    }
}
