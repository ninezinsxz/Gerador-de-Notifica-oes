import Foundation
import UserNotifications

@MainActor
final class NotificationScheduler: ObservableObject {
    static let pendingLimit = 64

    @Published private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined
    @Published private(set) var pendingCount = 0
    @Published private(set) var queuedCount = 0
    @Published var lastErrorMessage: String?

    private var queue: [ScheduledPayload] = []
    private var replenishTask: Task<Void, Never>?
    private var isFlushing = false
    private var needsFlush = false

    var availableSlots: Int {
        max(0, Self.pendingLimit - pendingCount)
    }

    func start() {
        startReplenishLoop()
        Task { await refreshStatus() }
    }

    func refreshStatus() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        authorizationStatus = settings.authorizationStatus
        await refreshPendingCount()
        queuedCount = queue.count
    }

    func requestAuthorization() async -> Bool {
        do {
            let granted = try await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound, .badge])
            await refreshStatus()
            return granted
        } catch {
            lastErrorMessage = "Não foi possível pedir a permissão de notificações."
            await refreshStatus()
            return false
        }
    }

    func enqueue(_ payloads: [ScheduledPayload]) async {
        queue.append(contentsOf: payloads)
        queue.sort { $0.fireDate < $1.fireDate }
        queuedCount = queue.count
        await flushQueue()
    }

    func cancelAll() async {
        queue.removeAll()
        queuedCount = 0
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        UNUserNotificationCenter.current().removeAllDeliveredNotifications()
        await refreshPendingCount()
    }

    func flushQueue() async {
        if isFlushing {
            needsFlush = true
            return
        }

        isFlushing = true
        defer { isFlushing = false }

        repeat {
            needsFlush = false
            await refreshPendingCount()

            while !queue.isEmpty && pendingCount < Self.pendingLimit {
                let payload = queue.removeFirst()
                queuedCount = queue.count

                do {
                    try await schedule(payload)
                    pendingCount += 1
                } catch {
                    lastErrorMessage = "Falha ao agendar uma notificação: \(error.localizedDescription)"
                    break
                }
            }

            await refreshPendingCount()
            queuedCount = queue.count
        } while needsFlush
    }

    private func schedule(_ payload: ScheduledPayload) async throws {
        let content = try await NotificationContentFactory.makeContent(
            title: payload.title,
            subtitle: payload.subtitle,
            body: payload.body,
            image: payload.image,
            displayMode: payload.displayMode,
            attachImageOnRight: payload.attachImageOnRight
        )

        let delay = max(1, payload.fireDate.timeIntervalSinceNow)
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: delay, repeats: false)
        let request = UNNotificationRequest(
            identifier: payload.id,
            content: content,
            trigger: trigger
        )
        try await UNUserNotificationCenter.current().add(request)
    }

    private func refreshPendingCount() async {
        let requests = await UNUserNotificationCenter.current().pendingNotificationRequests()
        pendingCount = requests.count
    }

    private func startReplenishLoop() {
        replenishTask?.cancel()
        replenishTask = Task { [weak self] in
            while !Task.isCancelled {
                await self?.refreshStatus()
                await self?.flushQueue()
                try? await Task.sleep(nanoseconds: 1_000_000_000)
            }
        }
    }
}
