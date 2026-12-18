import SwiftUI

/// Comparte un temporizador entre las teselas, la galería y los paneles de detalle.
/// Una vista se identifica por separado aunque varias muestren el mismo dato.
@MainActor
final class WidgetPolling<Key: Hashable> {
    private let interval: TimeInterval
    private let refresh: (Set<Key>) -> Void
    private let isFresh: (Key) -> Bool
    private let onStop: () -> Void
    private var subscribers: [UUID: Key] = [:]
    private var timer: Timer?

    init(interval: TimeInterval, isFresh: @escaping (Key) -> Bool = { _ in false }, onStop: @escaping () -> Void = {}, refresh: @escaping (Set<Key>) -> Void) {
        self.isFresh = isFresh
        self.interval = interval
        self.refresh = refresh
        self.onStop = onStop
    }

    fileprivate func subscribe(_ id: UUID, to key: Key?) {
        guard let key else { unsubscribe(id); return }
        guard subscribers[id] != key else { return }
        let first = !subscribers.values.contains(key)
        subscribers[id] = key
        if first && !isFresh(key) { refresh([key]) }
        if timer == nil {
            let timer = Timer(timeInterval: interval, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let self else { return }
                    self.refresh(Set(self.subscribers.values))
                }
            }
            timer.tolerance = min(interval * 0.15, 5)
            RunLoop.main.add(timer, forMode: .common)
            self.timer = timer
        }
    }

    fileprivate func unsubscribe(_ id: UUID) {
        guard subscribers.removeValue(forKey: id) != nil, subscribers.isEmpty else { return }
        timer?.invalidate()
        timer = nil
        onStop()
    }
}

private struct WidgetPollingModifier<Key: Hashable>: ViewModifier {
    let polling: WidgetPolling<Key>
    let key: Key?
    @State private var id = UUID()

    func body(content: Content) -> some View {
        content
            .onAppear { polling.subscribe(id, to: key) }
            .onChange(of: key) { _, key in polling.subscribe(id, to: key) }
            .onDisappear { polling.unsubscribe(id) }
    }
}

extension View {
    func widgetPolling<Key>(_ polling: WidgetPolling<Key>, key: Key?) -> some View {
        modifier(WidgetPollingModifier(polling: polling, key: key))
    }
}
