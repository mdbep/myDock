import Foundation
import IOKit.ps
import SwiftUI

/// CPU, memoria y batería, muestreadas con poca frecuencia.
@MainActor
final class SystemStats: ObservableObject {
    static let shared = SystemStats()

    @Published private(set) var cpu = 0.0          // 0...1
    @Published private(set) var memory = 0.0       // 0...1
    @Published private(set) var memoryUsedGB = 0.0
    @Published private(set) var battery: Double?   // 0...1, nil si no hay batería
    @Published private(set) var isCharging = false
    @Published private(set) var isPluggedIn = false
    /// Minutos de batería restantes según el sistema (nil si aún lo está calculando o está enchufado).
    @Published private(set) var batteryMinutes: Int?
    @Published private(set) var cpuHistory: [Double] = []
    /// Bytes por segundo.
    @Published private(set) var download = 0.0
    @Published private(set) var upload = 0.0
    @Published private(set) var downloadHistory: [Double] = []
    @Published private(set) var diskFree = 0.0     // GB
    @Published private(set) var diskTotal = 0.0    // GB

    let memoryTotalGB = Double(ProcessInfo.processInfo.physicalMemory) / 1_073_741_824

    private var lastTicks: (busy: Double, total: Double)?
    private var lastNetwork: (received: UInt64, sent: UInt64, time: Date)?
    private var diskSampledAt = Date.distantPast

    lazy var polling = WidgetPolling<WidgetKind>(interval: 2, onStop: { [weak self] in
        self?.lastNetwork = nil
        self?.lastTicks = nil
    }) { [weak self] kinds in
        guard let self else { return }
        if kinds.contains(.system) { self.sampleCPU(); self.sampleMemory() }
        if kinds.contains(.battery) { self.sampleBattery() }
        if kinds.contains(.network) { self.sampleNetwork() }
        if kinds.contains(.disk), Date().timeIntervalSince(self.diskSampledAt) >= 60 {
            self.sampleDisk()
            self.diskSampledAt = Date()
        }
    }

    private func sampleNetwork() {
        var received: UInt64 = 0, sent: UInt64 = 0
        var pointer: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&pointer) == 0 else { return }
        defer { freeifaddrs(pointer) }
        var cursor = pointer
        while let current = cursor {
            let interface = current.pointee
            cursor = interface.ifa_next
            guard let address = interface.ifa_addr, address.pointee.sa_family == UInt8(AF_LINK),
                  let data = interface.ifa_data else { continue }
            let name = String(cString: interface.ifa_name)
            // Solo interfaces físicas (Wi-Fi, Ethernet, móvil): fuera bucle local, VPN y puentes.
            guard name.hasPrefix("en") || name.hasPrefix("pdp_ip") else { continue }
            let stats = data.assumingMemoryBound(to: if_data.self).pointee
            received += UInt64(stats.ifi_ibytes)
            sent += UInt64(stats.ifi_obytes)
        }
        let now = Date()
        if let last = lastNetwork, now.timeIntervalSince(last.time) > 0.2 {
            let seconds = now.timeIntervalSince(last.time)
            let down = received >= last.received ? Double(received - last.received) / seconds : 0
            let up = sent >= last.sent ? Double(sent - last.sent) / seconds : 0
            download = down
            upload = up
            downloadHistory.append(down)
            if downloadHistory.count > 40 { downloadHistory.removeFirst(downloadHistory.count - 40) }
        }
        lastNetwork = (received, sent, now)
    }

    private func sampleDisk() {
        let url = URL(fileURLWithPath: "/")
        guard let values = try? url.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey, .volumeTotalCapacityKey]) else { return }
        let free = Double(values.volumeAvailableCapacityForImportantUsage ?? 0) / 1_000_000_000
        let total = Double(values.volumeTotalCapacity ?? 0) / 1_000_000_000
        if abs(free - diskFree) > 0.05 { diskFree = free }
        if total != diskTotal { diskTotal = total }
    }

    /// "1,2 MB/s", "340 KB/s".
    static func speed(_ bytesPerSecond: Double) -> String {
        let value: Double, unit: String
        switch bytesPerSecond {
        case 1_000_000_000...: (value, unit) = (bytesPerSecond / 1_000_000_000, "GB/s")
        case 1_000_000...: (value, unit) = (bytesPerSecond / 1_000_000, "MB/s")
        case 1_000...: (value, unit) = (bytesPerSecond / 1_000, "KB/s")
        default: (value, unit) = (bytesPerSecond, "B/s")
        }
        let text = value >= 100 || unit == "B/s" ? String(format: "%.0f", value) : String(format: "%.1f", value)
        return text.replacingOccurrences(of: ".", with: ",") + " " + unit
    }

    private func sampleCPU() {
        var info = host_cpu_load_info()
        var count = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info_data_t>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return }
        let user = Double(info.cpu_ticks.0), system = Double(info.cpu_ticks.1)
        let idle = Double(info.cpu_ticks.2), nice = Double(info.cpu_ticks.3)
        let busy = user + system + nice
        let total = busy + idle
        if let last = lastTicks, total > last.total {
            let value = (busy - last.busy) / (total - last.total)
            withAnimation(.easeInOut(duration: 0.6)) { cpu = min(max(value, 0), 1) }
            cpuHistory.append(cpu)
            if cpuHistory.count > 40 { cpuHistory.removeFirst(cpuHistory.count - 40) }
        }
        lastTicks = (busy, total)
    }

    private func sampleMemory() {
        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64_data_t>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &stats) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return }
        let pageSize = Double(sysconf(_SC_PAGESIZE))
        let used = Double(stats.active_count + stats.wire_count + stats.compressor_page_count) * pageSize
        let total = Double(ProcessInfo.processInfo.physicalMemory)
        withAnimation(.easeInOut(duration: 0.6)) {
            memory = min(max(used / total, 0), 1)
            memoryUsedGB = used / 1_073_741_824
        }
    }

    private func sampleBattery() {
        guard let snapshot = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let sources = IOPSCopyPowerSourcesList(snapshot)?.takeRetainedValue() as? [CFTypeRef] else { return }
        for source in sources {
            guard let description = IOPSGetPowerSourceDescription(snapshot, source)?.takeUnretainedValue() as? [String: Any],
                  let current = description[kIOPSCurrentCapacityKey] as? Int,
                  let maximum = description[kIOPSMaxCapacityKey] as? Int, maximum > 0 else { continue }
            let level = Double(current) / Double(maximum)
            let charging = description[kIOPSIsChargingKey] as? Bool ?? false
            let plugged = (description[kIOPSPowerSourceStateKey] as? String) == kIOPSACPowerValue
            if battery != level { battery = level }
            if isCharging != charging { isCharging = charging }
            if isPluggedIn != plugged { isPluggedIn = plugged }
            let estimate = IOPSGetTimeRemainingEstimate()
            let minutes: Int? = estimate > 0 && !plugged ? Int(estimate / 60) : nil
            if batteryMinutes != minutes { batteryMinutes = minutes }
            return
        }
        if battery != nil { battery = nil }
    }
}
