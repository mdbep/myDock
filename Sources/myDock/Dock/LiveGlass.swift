import AppKit
import SwiftUI

/// El cristal del fondo del Dock, hecho con `NSGlassEffectView` para poder corregir dos defectos
/// de fábrica que el cristal de SwiftUI no deja tocar:
///
/// 1. **Apariencia adaptativa.** Por defecto el cristal decide si es claro u oscuro según lo que
///    tiene detrás, pero solo lo revisa al cambiar de tamaño. Se fija a la apariencia elegida.
/// 2. **Fondo en caché (macOS 26.2 y posteriores).** En una ventana transparente a nivel de Dock
///    el cristal se queda con la imagen de lo que había detrás la última vez que la ventana cambió;
///    solo se nota en pantalla, las capturas lo recomponen bien. `LiveGlassView` lo mantiene vivo.
///
/// AppKit solo expone «regular» y «clear»; la variante del Dock es interna y se usa solo si existe.
struct NativeDockGlass: NSViewRepresentable {
    enum Material { case dock, clear, frosted }

    var radius: CGFloat
    var dark: Bool
    var material: Material = .dock
    var live = true

    private static let dockVariant = 2

    @MainActor static let isAvailable: Bool = {
        let probe = NSGlassEffectView()
        return probe.responds(to: Selector(("set_variant:"))) && probe.responds(to: Selector(("set_scrimState:")))
    }()

    @MainActor static let canPinAppearance = NSGlassEffectView().responds(to: Selector(("set_adaptiveAppearance:")))

    func makeNSView(context: Context) -> LiveGlassView { LiveGlassView() }

    func updateNSView(_ view: LiveGlassView, context: Context) {
        let glass = view.glass
        if view.material != material {
            view.material = material
            switch material {
            case .dock where Self.isAvailable:
                glass.setValue(Self.dockVariant, forKey: "_variant")
                glass.setValue(1, forKey: "_scrimState")
            case .frosted:
                if Self.isAvailable { glass.setValue(0, forKey: "_variant"); glass.setValue(0, forKey: "_scrimState") }
                glass.style = .regular
            default:
                if Self.isAvailable { glass.setValue(0, forKey: "_variant"); glass.setValue(0, forKey: "_scrimState") }
                glass.style = .clear
            }
        }
        if glass.cornerRadius != radius { glass.cornerRadius = radius }
        let appearance: NSAppearance.Name = dark ? .darkAqua : .aqua
        if glass.appearance?.name != appearance { glass.appearance = NSAppearance(named: appearance) }
        // 1 = no adaptarse al fondo: sigue la apariencia fijada arriba, como el Dock de macOS.
        if Self.canPinAppearance, view.adaptiveAppearance != (Debug.adaptiveOverride ?? 1) {
            view.adaptiveAppearance = Debug.adaptiveOverride ?? 1
            glass.setValue(view.adaptiveAppearance, forKey: "_adaptiveAppearance")
        }
        view.live = live
    }
}

/// Aloja el cristal y lo mantiene actualizado en pantalla.
final class LiveGlassView: NSView {
    let glass = NSGlassEffectView()
    var adaptiveAppearance: Int?
    var material: NativeDockGlass.Material?
    var live = true { didSet { if live != oldValue { GlassRefresher.shared.reschedule() } } }
    private var phase = false
    private static var corrections = 0

    override init(frame: NSRect) {
        super.init(frame: frame)
        glass.contentView = NSView()
        addSubview(glass)
        GlassRefresher.shared.register(self)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) no se usa") }

    override func layout() {
        super.layout()
        glass.frame = bounds
        makeServerAware()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        makeServerAware()
    }

    /// La capa que captura el fondo nace con `windowServerAware` apagado (el efecto visual clásico,
    /// que sí va en vivo, lo lleva encendido). SwiftUI puede recrear las capas, así que se repasa.
    private func makeServerAware() {
        guard Debug.glassServerAware, let root = glass.layer else { return }
        var pending = [root]
        while let layer = pending.popLast() {
            if NSStringFromClass(type(of: layer)) == "CABackdropLayer",
               layer.responds(to: Selector(("setWindowServerAware:"))),
               (layer.value(forKey: "windowServerAware") as? Bool) != true {
                layer.setValue(true, forKey: "windowServerAware")
                Self.corrections += 1
                if Self.corrections % 50 == 1 { Debug.log("glass-server-aware total=\(Self.corrections)") }
            }
            pending.append(contentsOf: layer.sublayers ?? [])
        }
    }

    /// Lo mismo que provoca pasar el ratón: el cristal cambia de tamaño (aquí, una centésima de
    /// punto, invisible) y el sistema vuelve a capturar lo que tiene detrás.
    func refresh() {
        guard live, let window, window.isVisible, bounds.width > 1 else { return }
        phase.toggle()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        glass.frame = phase ? bounds.insetBy(dx: 0, dy: -0.01) : bounds
        CATransaction.commit()
        makeServerAware()
    }
}

/// Marca el ritmo del refresco: 30 veces por segundo mientras usas el Mac y una por segundo si no.
@MainActor
final class GlassRefresher {
    static let shared = GlassRefresher()

    private let views = NSHashTable<LiveGlassView>.weakObjects()
    private var timer: Timer?
    private var interval: TimeInterval = 0
    private static let fast = 1.0 / (Debug.glassRate ?? 30.0)
    private static let slow = 1.0
    /// Segundos sin tocar teclado ni ratón a partir de los cuales baja el ritmo.
    private static let idleAfter = 4.0

    func register(_ view: LiveGlassView) {
        views.add(view)
        reschedule()
    }

    func reschedule() {
        let active = Debug.glassRefresh && views.allObjects.contains { $0.live }
        guard active else {
            timer?.invalidate()
            timer = nil
            interval = 0
            return
        }
        if timer == nil { start(Self.fast) }
    }

    private func start(_ newInterval: TimeInterval) {
        timer?.invalidate()
        interval = newInterval
        let timer = Timer(timeInterval: newInterval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        timer.tolerance = newInterval * 0.2
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func tick() {
        let live = views.allObjects.filter { $0.live }
        if live.isEmpty { reschedule(); return }
        let visible = live.filter { $0.window?.occlusionState.contains(.visible) == true && !$0.isHiddenOrHasHiddenAncestor }
        visible.forEach { $0.refresh() }
        let anyInput = CGEventType(rawValue: ~0)!
        let idle = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: anyInput)
        let wanted = !visible.isEmpty && (idle < Self.idleAfter || Debug.glassRate != nil) ? Self.fast : Self.slow
        if wanted != interval { start(wanted) }
    }
}
