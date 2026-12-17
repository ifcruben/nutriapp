import UserNotifications

final class NotificationManager: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationManager()
    private let center = UNUserNotificationCenter.current()

    func setup() { center.delegate = self }

    func requestAuthorization() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    /// Programa una notificación que se repite todos los días a cada hora.
    func schedule(uid: String, name: String, dose: String, times: [Int]) async {
        await cancel(uid: uid)
        guard await requestAuthorization() else { return }
        for m in times {
            let content = UNMutableNotificationContent()
            content.title = "Hora de tu medicamento"
            content.body = dose.isEmpty ? name : "\(name) · \(dose)"
            content.sound = .default
            var comps = DateComponents()
            comps.hour = m / 60
            comps.minute = m % 60
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
            let req = UNNotificationRequest(identifier: "med-\(uid)-\(m)", content: content, trigger: trigger)
            try? await center.add(req)
        }
    }

    func cancel(uid: String) async {
        let pending = await center.pendingNotificationRequests()
        let ids = pending.map(\.identifier).filter { $0.hasPrefix("med-\(uid)-") }
        center.removePendingNotificationRequests(withIdentifiers: ids)
    }

    // Muestra el aviso aunque la app esté abierta.
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
