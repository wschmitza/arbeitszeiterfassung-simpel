import UserNotifications

enum Mitteilung {
    static func erlaubnisHolen() { UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in } }
    static func senden(_ titel: String, _ text: String) {
        let z = UNUserNotificationCenter.current()
        z.requestAuthorization(options: [.alert, .sound]) { ok, _ in
            guard ok else { return }
            let i = UNMutableNotificationContent(); i.title = titel; i.body = text
            z.add(UNNotificationRequest(identifier: UUID().uuidString, content: i, trigger: nil))
        }
    }
}
