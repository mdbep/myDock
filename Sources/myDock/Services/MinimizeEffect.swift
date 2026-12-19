import AppKit
@preconcurrency import ApplicationServices

/// Minimizar hacia el icono. macOS anima la ventana hacia su propio Dock, que está escondido, y no
/// deja cambiar ese destino. Lo que sí se puede es tapar la animación: se fotografía la pantalla
/// sin la ventana, esa foto se pone encima durante el medio segundo que dura, y sobre ella viaja
/// una copia de la ventana hasta el icono de su app en myDock.
///
/// Se entera de que vas a minimizar por el clic en el botón amarillo o por ⌘M. Al soltar el botón
/// tapa la pantalla con su propia foto (no se nota) y la copia solo echa a volar cuando la ventana
/// de verdad empieza a encogerse. Si algo no llega a tiempo (una captura, un permiso), se ve la
/// animación de macOS tal cual.
///
/// A la vuelta pasa lo mismo al revés: macOS saca la ventana de su Dock escondido. Una ventana
/// minimizada no se puede fotografiar, así que se guarda la foto con la que se fue; al hacer clic
/// en su app (o en su vista previa) se tapa la pantalla, la copia vuela del icono a su sitio y,
/// cuando macOS termina debajo, se deja ver la ventana de verdad.
///
/// La copia no vuela de cualquier manera: hace el efecto «genio» de macOS (los bordes se curvan
/// hacia el icono y la ventana se cuela por ese embudo), con las curvas y los tiempos medidos de
/// la animación del sistema. Para deformar la capa se usa `CAMeshTransform`, que es privado; si
/// falta, o si en macOS tienes elegido el efecto «escala», la copia encoge en línea recta.
///
/// Las fotos se hacen con las funciones clásicas de captura de ventanas y no con ScreenCaptureKit:
/// tardan una quinta parte y, sobre todo, conservan las sombras de las ventanas. Con
/// ScreenCaptureKit la pantalla tapada salía sin sombras y el cambio se notaba. El SDK ya no las
/// declara, así que se cargan en tiempo de ejecución; si un macOS futuro las retira, el efecto se
/// apaga solo.
///
/// Necesita «Grabación de pantalla» (las dos fotos) y «Accesibilidad» (saber qué se ha pulsado).
@MainActor
final class MinimizeEffect {
    static let shared = MinimizeEffect()

    /// La foto de la pantalla va justo debajo del Dock y la ventana que vuela, justo encima: así el
    /// Dock sigue vivo mientras tanto y la ventana cae sobre el icono, no detrás del cristal.
    private nonisolated static let backdropLevel = Int(CGWindowLevelForKey(.dockWindow)) - 1
    private nonisolated static let flightLevel = Int(CGWindowLevelForKey(.dockWindow)) + 1
    /// Lo que dura el genio de macOS.
    private nonisolated static let flightDuration: CFTimeInterval = 0.5
    /// Margen alrededor de la ventana en su foto, para que quepa la sombra.
    private nonisolated static let shadowMargin: CGFloat = 96

    private let state = DockState.shared
    private var monitors: [Any] = []
    private(set) var isRunning = false
    private var attempt: Attempt?
    private var comeback: Comeback?
    /// Fotos de las ventanas que se minimizaron con el efecto, para el vuelo de vuelta.
    private var snapshots: [CGWindowID: Snapshot] = [:]
    /// Tope de memoria para esas fotos; al pasarlo se olvidan las más antiguas.
    private static let snapshotBudget = 120 * 1024 * 1024

    /// Un par de paneles por pantalla: la animación de macOS puede cruzar de una a otra camino de
    /// su Dock, y la ventana puede estar en una pantalla y myDock en otra.
    private var backdropPanels: [NSPanel] = []
    private var flightPanels: [NSPanel] = []

    private let queue = DispatchQueue(label: "app.mydock.minimize", qos: .userInteractive)

    /// Un intento: desde que pulsas hasta que la ventana ha desaparecido.
    private final class Attempt {
        let windowID: CGWindowID
        let pid: pid_t
        let tileID: String
        /// Marco de la ventana en coordenadas de Cocoa.
        let frame: CGRect
        /// El mismo marco como lo da el gestor de ventanas (origen arriba a la izquierda).
        let bounds: CGRect
        /// Marcos de todas las pantallas, en coordenadas de Cocoa.
        let screens: [CGRect]
        let byMouse: Bool
        let startedAt = Date()
        var releasedAt: Date?
        var warpAt: Date?
        var image: CGImage?
        /// Una foto por pantalla, en el mismo orden que `screens`.
        var backdrops: [CGImage] = []
        var capturedAt: Date?
        var capturing = false
        /// Cuándo se tapó la pantalla y cuándo echó a volar la copia.
        var coveredAt: Date?
        var flyingAt: Date?
        /// La copia de la ventana, una capa por pantalla.
        var flyers: [CALayer] = []
        var systemDone = false
        var flightDone = false
        var timer: Timer?

        init(windowID: CGWindowID, pid: pid_t, tileID: String, frame: CGRect, bounds: CGRect, screens: [CGRect], byMouse: Bool) {
            self.windowID = windowID
            self.pid = pid
            self.tileID = tileID
            self.frame = frame
            self.bounds = bounds
            self.screens = screens
            self.byMouse = byMouse
        }
    }

    /// La ventana tal como estaba al minimizarla.
    private struct Snapshot {
        let image: CGImage
        let pid: pid_t
        let frame: CGRect
        let bounds: CGRect
        let date: Date
        var bytes: Int { image.bytesPerRow * image.height }
    }

    /// Una vuelta: desde el clic en el icono hasta que la ventana de verdad está en su sitio.
    private final class Comeback {
        let windowID: CGWindowID
        let tileID: String
        let snapshot: Snapshot
        let screens: [CGRect]
        let startedAt = Date()
        var flyers: [CALayer] = []
        var lastBounds: CGRect?
        var stableTicks = 0
        var systemDone = false
        var flightDone = false
        var fading = false
        var timer: Timer?

        init(windowID: CGWindowID, tileID: String, snapshot: Snapshot, screens: [CGRect]) {
            self.windowID = windowID
            self.tileID = tileID
            self.snapshot = snapshot
            self.screens = screens
        }
    }

    // MARK: Arranque

    /// Arranca o para según el ajuste, los permisos y si el Dock de macOS está escondido (si está
    /// a la vista, las ventanas van a él y no hay nada que corregir).
    func update() {
        let wanted = DockStore.shared.settings.minimizeToIcon && !Debug.isSnapshot
            && Self.imageFromRect != nil && Self.imageFromArray != nil
            && AXIsProcessTrusted() && CGPreflightScreenCaptureAccess() && SystemDock.isAutoHidden
        if wanted == isRunning { return }
        if wanted { start() } else { stop() }
    }

    private func start() {
        isRunning = true
        Debug.log("minimize-start")
        if let monitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .keyDown], handler: { [weak self] event in
            MainActor.assumeIsolated { self?.handle(event) }
        }) { monitors.append(monitor) }
        if let title = Debug.minimizeProbe { runProbe(title: title) }
    }

    private func stop() {
        isRunning = false
        monitors.forEach(NSEvent.removeMonitor)
        monitors = []
        if let attempt { end(attempt, "parado") }
        if let comeback { end(comeback, "parado") }
        snapshots = [:]
    }

    // MARK: Detectar la intención

    private func handle(_ event: NSEvent) {
        guard attempt == nil, comeback == nil, !state.inFullScreen else { return }
        let flags = event.modifierFlags.intersection([.command, .option, .shift, .control])
        if event.type == .leftMouseDown {
            // Con ⌥ se minimizan todas las ventanas de la app y con ⇧ va a cámara lenta: eso se deja a macOS.
            guard flags.isEmpty, let primary = NSScreen.screens.first else { return }
            let location = NSEvent.mouseLocation
            mouseDown(at: CGPoint(x: location.x, y: primary.frame.maxY - location.y))
        } else if event.type == .keyDown, flags == .command, !event.isARepeat,
                  event.charactersIgnoringModifiers?.lowercased() == "m",
                  let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier {
            queue.async { [weak self] in
                guard let windowID = Self.focusedMinimizableWindow(pid: pid) else { return }
                DispatchQueue.main.async { self?.begin(windowID: windowID, pid: pid, byMouse: false) }
            }
        }
    }

    /// `point`: posición del clic con el origen arriba a la izquierda, como la mide Accesibilidad.
    private func mouseDown(at point: CGPoint) {
        queue.async { [weak self] in
            guard let hit = Self.minimizeButton(at: point) else { return }
            DispatchQueue.main.async { self?.begin(windowID: hit.windowID, pid: hit.pid, byMouse: true) }
        }
    }

    /// ¿Hay un botón de minimizar bajo el punto? Solo se pregunta a la app si el clic cae en el
    /// rincón de los botones de una ventana: así un clic cualquiera no cuesta una consulta.
    private nonisolated static func minimizeButton(at point: CGPoint) -> (windowID: CGWindowID, pid: pid_t)? {
        guard let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
                as? [[String: Any]] else { return nil }
        // De delante hacia atrás: la primera ventana normal que contiene el punto es la que recibe el clic.
        guard let entry = list.first(where: { entry in
            guard (entry[kCGWindowLayer as String] as? Int) == 0,
                  ((entry[kCGWindowAlpha as String] as? Double) ?? 1) > 0.01,
                  let bounds = bounds(entry) else { return false }
            return bounds.contains(point)
        }), let bounds = bounds(entry),
              let number = entry[kCGWindowNumber as String] as? Int,
              let pid = entry[kCGWindowOwnerPID as String] as? Int,
              point.x - bounds.minX <= 110, point.y - bounds.minY <= 64 else { return nil }

        let app = AXUIElementCreateApplication(pid_t(pid))
        AXUIElementSetMessagingTimeout(app, 0.25)
        var found: AXUIElement?
        guard AXUIElementCopyElementAtPosition(app, Float(point.x), Float(point.y), &found) == .success, let found,
              string(found, kAXSubroleAttribute) == (kAXMinimizeButtonSubrole as String),
              bool(found, kAXEnabledAttribute) != false else { return nil }
        let windowID = element(found, kAXWindowAttribute).flatMap(windowID(of:)) ?? CGWindowID(number)
        return (windowID, pid_t(pid))
    }

    /// La ventana que tiene el foco en esa app, si se puede minimizar.
    private nonisolated static func focusedMinimizableWindow(pid: pid_t) -> CGWindowID? {
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.25)
        guard let window = element(app, kAXFocusedWindowAttribute),
              bool(window, kAXMinimizedAttribute) != true,
              let button = element(window, kAXMinimizeButtonAttribute),
              bool(button, kAXEnabledAttribute) != false else { return nil }
        return windowID(of: window)
    }

    // MARK: Un intento

    private func begin(windowID: CGWindowID, pid: pid_t, byMouse: Bool) {
        guard isRunning, attempt == nil, comeback == nil, !state.inFullScreen,
              let info = Self.info(windowID), info.onScreen, info.layer == 0,
              info.bounds.width >= 120, info.bounds.height >= 80,
              let primary = NSScreen.screens.first,
              let tileID = tileID(for: pid), targetRect(tileID: tileID) != nil else { return }
        let frame = CGRect(
            x: info.bounds.minX, y: primary.frame.maxY - info.bounds.maxY,
            width: info.bounds.width, height: info.bounds.height
        )
        let attempt = Attempt(
            windowID: windowID, pid: pid, tileID: tileID, frame: frame, bounds: info.bounds,
            screens: NSScreen.screens.map(\.frame), byMouse: byMouse
        )
        if !byMouse { attempt.releasedAt = attempt.startedAt }
        self.attempt = attempt
        Debug.log("minimize-begin id=\(windowID) raton=\(byMouse)")

        capture(attempt)

        let timer = Timer(timeInterval: 1.0 / 120, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, let attempt = self.attempt else { return }
                self.tick(attempt)
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        attempt.timer = timer
    }

    /// Hace las fotos fuera del hilo principal: la ventana y cada pantalla sin ella. Mientras el
    /// botón sigue pulsado se repiten cada poco, para que al soltarlo sean de ese instante.
    private func capture(_ attempt: Attempt) {
        guard !attempt.capturing, let primary = NSScreen.screens.first else { return }
        attempt.capturing = true
        let windowID = attempt.windowID
        let top = primary.frame.maxY
        let areas = attempt.screens.map { CGRect(x: $0.minX, y: top - $0.maxY, width: $0.width, height: $0.height) }
        let around = attempt.bounds.insetBy(dx: -Self.shadowMargin, dy: -Self.shadowMargin)
        let startedAt = attempt.startedAt
        queue.async { [weak self] in
            let image = Self.windowImage(windowID, in: around)
            let backdrops = Self.backdropImages(of: areas, without: windowID)
            DispatchQueue.main.async {
                guard let self, let attempt = self.attempt, attempt.startedAt == startedAt else { return }
                attempt.capturing = false
                // Con la ventana ya encogiéndose, una foto nueva saldría deformada: vale la anterior.
                if attempt.warpAt == nil || attempt.capturedAt == nil {
                    attempt.image = image
                    attempt.backdrops = backdrops
                    attempt.capturedAt = Date()
                    Debug.log("minimize-captured ms=\(Int(Date().timeIntervalSince(attempt.startedAt) * 1000)) ok=\(image != nil && backdrops.count == areas.count)")
                }
                self.advance(attempt)
            }
        }
    }

    /// Vigila la ventana 120 veces por segundo: para ver si empieza a encogerse y, con el vuelo en
    /// marcha, para saber cuándo ha terminado macOS.
    private func tick(_ attempt: Attempt) {
        guard attempt === self.attempt else { return }
        let now = Date()
        let info = Self.info(attempt.windowID)
        let onScreen = info?.onScreen ?? false

        if let flyingAt = attempt.flyingAt {
            if !attempt.systemDone, !onScreen {
                attempt.systemDone = true
                Debug.log("minimize-system-done ms=\(Int(now.timeIntervalSince(flyingAt) * 1000))")
                backdropPanels.forEach(hide)
                remember(attempt)
            }
            if (attempt.systemDone && attempt.flightDone) || now.timeIntervalSince(flyingAt) > 1.3 {
                end(attempt, "hecho")
            }
            return
        }

        if let warpAt = attempt.warpAt {
            // Se encoge y las fotos no han llegado: taparla ahora se notaría más que dejarla.
            if now.timeIntervalSince(warpAt) > 0.15 { end(attempt, "capturas tarde") }
            return
        }

        let moved = info.map { abs($0.bounds.width - attempt.bounds.width) > 1.5 || abs($0.bounds.height - attempt.bounds.height) > 1.5
            || abs($0.bounds.minX - attempt.bounds.minX) > 1.5 || abs($0.bounds.minY - attempt.bounds.minY) > 1.5 } ?? true
        if moved || !onScreen {
            attempt.warpAt = now
            Debug.log("minimize-warp ms=\(Int(now.timeIntervalSince(attempt.startedAt) * 1000))")
            advance(attempt)
            return
        }

        if attempt.releasedAt == nil {
            if NSEvent.pressedMouseButtons & 1 == 0 {
                attempt.releasedAt = now
                advance(attempt)
            } else if let capturedAt = attempt.capturedAt, now.timeIntervalSince(capturedAt) > 0.2 {
                capture(attempt)
            }
        }
        if let releasedAt = attempt.releasedAt, now.timeIntervalSince(releasedAt) > 0.45 {
            end(attempt, "no se minimizó")
        } else if now.timeIntervalSince(attempt.startedAt) > 4 {
            end(attempt, "botón sin soltar")
        }
    }

    /// Dos pasos. Tapar: al soltar el botón (o en cuanto hay fotos, con ⌘M) se pone la pantalla
    /// fotografiada con la copia de la ventana en su sitio; se ve igual que antes, pero lo que haga
    /// macOS debajo ya no se ve. Volar: cuando la ventana de verdad empieza a encogerse. Si no llega
    /// a hacerlo, se quita la foto y no ha pasado nada.
    private func advance(_ attempt: Attempt) {
        guard attempt === self.attempt, attempt.flyingAt == nil, let capturedAt = attempt.capturedAt else { return }
        guard let image = attempt.image, attempt.backdrops.count == attempt.screens.count else {
            end(attempt, "sin capturas")
            return
        }
        if attempt.coveredAt == nil {
            if let warpAt = attempt.warpAt {
                // Una copia tomada con la ventana ya deformándose saldría torcida.
                guard capturedAt.timeIntervalSince(warpAt) <= 0.06, Date().timeIntervalSince(warpAt) <= 0.15 else {
                    end(attempt, "capturas tarde")
                    return
                }
            } else if attempt.releasedAt == nil {
                return
            }
            cover(attempt, image: image)
        }
        if attempt.coveredAt != nil, attempt.warpAt != nil { fly(attempt) }
    }

    private func end(_ attempt: Attempt, _ reason: String) {
        guard attempt === self.attempt else { return }
        Debug.log("minimize-end \(reason)")
        attempt.timer?.invalidate()
        attempt.flyers = []
        self.attempt = nil
        backdropPanels.forEach(hide)
        flightPanels.forEach(hide)
    }

    // MARK: El efecto

    private func cover(_ attempt: Attempt, image: CGImage) {
        let count = attempt.screens.count
        grow(&backdropPanels, to: count, level: Self.backdropLevel)
        grow(&flightPanels, to: count, level: Self.flightLevel)

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for (index, screen) in attempt.screens.enumerated() {
            for panel in [backdropPanels[index], flightPanels[index]] where panel.frame != screen {
                panel.setFrame(screen, display: false)
            }
            guard let backdropLayer = backdropPanels[index].contentView?.layer,
                  let stage = flightPanels[index].contentView?.layer else { continue }
            backdropLayer.contents = attempt.backdrops[index]
            backdropLayer.contentsGravity = .resize
            stage.sublayers?.forEach { $0.removeFromSuperlayer() }
            // La foto trae la ventana con su sombra de verdad, centrada y con margen alrededor.
            let start = attempt.frame.offsetBy(dx: -screen.minX, dy: -screen.minY)
            let flyer = CALayer()
            flyer.bounds = CGRect(origin: .zero, size: start.insetBy(dx: -Self.shadowMargin, dy: -Self.shadowMargin).size)
            flyer.position = CGPoint(x: start.midX, y: start.midY)
            flyer.contents = image
            flyer.contentsGravity = .resize
            stage.addSublayer(flyer)
            attempt.flyers.append(flyer)
        }
        CATransaction.commit()

        for index in 0..<count {
            backdropPanels[index].orderFrontRegardless()
            flightPanels[index].orderFrontRegardless()
        }
        attempt.coveredAt = Date()
        Debug.log("minimize-cover ms=\(Int(Date().timeIntervalSince(attempt.startedAt) * 1000)) pantallas=\(count)")
    }

    private func fly(_ attempt: Attempt) {
        guard attempt.flyers.count == attempt.screens.count, let target = targetRect(tileID: attempt.tileID) else {
            end(attempt, "sin destino")
            return
        }
        let meshes = Self.genieMeshes(frame: attempt.frame, target: target)
        attempt.flyingAt = Date()
        Debug.log("minimize-fly ms=\(Int(Date().timeIntervalSince(attempt.startedAt) * 1000)) destino=\(Int(target.minX)),\(Int(target.minY)) \(Int(target.width))x\(Int(target.height)) genio=\(meshes != nil)")

        CATransaction.begin()
        CATransaction.setCompletionBlock { [weak self, weak attempt] in
            MainActor.assumeIsolated {
                guard let self, let attempt, attempt === self.attempt else { return }
                attempt.flightDone = true
                self.flightPanels.forEach(self.hide)
                self.land(on: attempt.tileID)
            }
        }
        CATransaction.setDisableActions(true)
        for (flyer, screen) in zip(attempt.flyers, attempt.screens) {
            // El mismo viaje en cada pantalla, en sus propias coordenadas: cada una enseña su trozo.
            let shift = CGAffineTransform(translationX: -screen.minX, y: -screen.minY)
            Self.travel(flyer, frame: attempt.frame, target: target, meshes: meshes, shift: shift, back: false)
        }
        CATransaction.commit()
    }

    // MARK: El genio

    /// Anima la copia entre el sitio de la ventana y el icono (`back`: del icono a su sitio). Con
    /// `meshes` hace el genio; sin ellas, encoge en línea recta. Al minimizar deja la copia invisible.
    private static func travel(_ flyer: CALayer, frame: CGRect, target: CGRect, meshes: [AnyObject]?, shift: CGAffineTransform, back: Bool) {
        let group = CAAnimationGroup()
        group.duration = flightDuration
        let fade = CAKeyframeAnimation(keyPath: "opacity")
        if let meshes, let last = meshes.last {
            let warp = CAKeyframeAnimation(keyPath: "meshTransform")
            warp.values = back ? meshes.reversed() : meshes
            warp.calculationMode = .linear
            // La cola de la sombra, que es lo último en entrar, se apaga en vez de cortarse.
            fade.values = back ? [0, 1, 1] : [1, 1, 0]
            fade.keyTimes = back ? [0, 0.05, 1] : [0, 0.95, 1]
            group.animations = [warp, fade]
            if !back { flyer.setValue(last, forKey: "meshTransform") }
        } else {
            let shrink = min(target.width / frame.width, target.height / frame.height)
            let window = CGPoint(x: frame.midX, y: frame.midY).applying(shift)
            let icon = CGPoint(x: target.midX, y: target.midY).applying(shift)
            let move = CABasicAnimation(keyPath: "position")
            move.fromValue = back ? icon : window
            move.toValue = back ? window : icon
            let scale = CABasicAnimation(keyPath: "transform.scale")
            scale.fromValue = back ? shrink : 1
            scale.toValue = back ? 1 : shrink
            fade.values = back ? [0, 1, 1] : [1, 1, 0]
            fade.keyTimes = back ? [0, 0.2, 1] : [0, 0.8, 1]
            group.animations = [move, scale, fade]
            group.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            if !back {
                flyer.position = icon
                flyer.transform = CATransform3DMakeScale(shrink, shrink, 1)
            }
        }
        if !back { flyer.opacity = 0 }
        flyer.add(group, forKey: "flight")
    }

    private struct MeshVertex {
        var fromX: CGFloat, fromY: CGFloat
        var toX: CGFloat, toY: CGFloat, toZ: CGFloat
    }

    private struct MeshFace {
        var indices: (UInt32, UInt32, UInt32, UInt32)
        var weights: (Float, Float, Float, Float) = (0, 0, 0, 0)
    }

    private typealias MeshMaker = @convention(c) (AnyClass, Selector, Int, UnsafeRawPointer, Int, UnsafeRawPointer, NSString) -> Unmanaged<AnyObject>?
    /// `+[CAMeshTransform meshTransformWithVertexCount:vertices:faceCount:faces:depthNormalization:]`.
    private nonisolated static let meshMaker: (owner: AnyClass, selector: Selector, make: MeshMaker)? = {
        let selector = NSSelectorFromString("meshTransformWithVertexCount:vertices:faceCount:faces:depthNormalization:")
        guard let owner = NSClassFromString("CAMeshTransform"), let method = class_getClassMethod(owner, selector),
              CALayer.instancesRespond(to: NSSelectorFromString("setMeshTransform:")),
              MemoryLayout<MeshVertex>.stride == 40, MemoryLayout<MeshFace>.stride == 32 else { return nil }
        return (owner, selector, unsafeBitCast(method_getImplementation(method), to: MeshMaker.self))
    }()

    /// Los fotogramas del genio, de la ventana entera a metida en el icono, como mallas para la
    /// capa de la copia (que mide la ventana más `shadowMargin` por cada lado). Todo en coordenadas
    /// de Cocoa. `nil` si no se puede deformar la capa o si en macOS está elegido el efecto «escala».
    ///
    /// Es lo que hace macOS, medido en su animación: primero los bordes se curvan hacia el destino
    /// (una S suave desde lo alto de la ventana) y, casi a la vez, la ventana resbala por ese embudo
    /// hasta colarse entera. Cada fila conserva su altura hasta que llega al fondo, donde se aplasta.
    private nonisolated static func genieMeshes(frame: CGRect, target: CGRect) -> [AnyObject]? {
        guard let maker = meshMaker, SystemDock.minimizeEffect != "scale", frame.width > 8, frame.height > 8 else { return nil }
        let body = frame.insetBy(dx: -shadowMargin, dy: -shadowMargin)
        let top = frame.maxY
        // Donde la ventana desaparece: el pie del icono, o el suyo si llega más abajo.
        let sink = min(target.minY + target.height * 0.2, frame.minY)
        // Donde el embudo ya tiene el ancho del icono: su borde de arriba, si la ventana no lo tapa.
        let neck = frame.minY < target.maxY ? sink : target.maxY
        let length = max(top - neck, 1)
        let mouth = target.insetBy(dx: target.width * 0.08, dy: 0)
        let distance = top - sink + 28

        func smooth(_ value: CGFloat) -> CGFloat {
            let t = min(max(value, 0), 1)
            return t * t * (3 - 2 * t)
        }

        // Columnas: los bordes de la foto, los de la ventana y unas cuantas entre medias.
        let inner = 6
        var columns: [CGFloat] = [body.minX]
        columns += (0...inner).map { frame.minX + frame.width * CGFloat($0) / CGFloat(inner) }
        columns.append(body.maxX)
        let rows = min(96, max(24, Int(body.height / 12)))
        var faces: [MeshFace] = []
        let perRow = UInt32(columns.count)
        for row in 0..<UInt32(rows) {
            for column in 0..<(perRow - 1) {
                let corner = row * perRow + column
                faces.append(MeshFace(indices: (corner, corner + 1, corner + 1 + perRow, corner + perRow)))
            }
        }

        let steps = 48
        var meshes: [AnyObject] = []
        var vertices: [MeshVertex] = []
        vertices.reserveCapacity((rows + 1) * columns.count)
        for step in 0...steps {
            let progress = CGFloat(step) / CGFloat(steps)
            let curve = smooth(progress / 0.62)
            let slide = smooth((progress - 0.21) / 0.75) * distance
            let left = frame.minX + (mouth.minX - frame.minX) * curve
            let right = frame.maxX + (mouth.maxX - frame.maxX) * curve
            vertices.removeAll(keepingCapacity: true)
            for row in 0...rows {
                let rest = body.minY + body.height * CGFloat(row) / CGFloat(rows)
                let y = max(rest - slide, sink)
                let bend = smooth((top - y) / length)
                let rowLeft = frame.minX + (left - frame.minX) * bend
                let rowRight = frame.maxX + (right - frame.maxX) * bend
                for x in columns {
                    let warped = rowLeft + (x - frame.minX) / frame.width * (rowRight - rowLeft)
                    vertices.append(MeshVertex(
                        fromX: (x - body.minX) / body.width, fromY: (rest - body.minY) / body.height,
                        toX: (warped - body.minX) / body.width, toY: (y - body.minY) / body.height, toZ: 0))
                }
            }
            guard let mesh = maker.make(maker.owner, maker.selector, vertices.count, vertices, faces.count, faces, "none")?
                .takeUnretainedValue() else { return nil }
            meshes.append(mesh)
        }
        return meshes
    }

    /// El icono da un pequeño salto al recibir la ventana.
    private func land(on tileID: String) {
        guard !state.isHidden else { return }
        state.landing = tileID
        Task { [state] in
            try? await Task.sleep(for: .milliseconds(150))
            if state.landing == tileID { state.landing = nil }
        }
    }

    private func grow(_ panels: inout [NSPanel], to count: Int, level: Int) {
        while panels.count < count {
            let frame = CGRect(x: 0, y: 0, width: 100, height: 100)
            let panel = NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
            panel.isOpaque = false
            panel.backgroundColor = .clear
            panel.hasShadow = false
            panel.level = NSWindow.Level(rawValue: level)
            panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
            panel.hidesOnDeactivate = false
            panel.isMovable = false
            panel.ignoresMouseEvents = true
            panel.animationBehavior = .none
            panel.isReleasedWhenClosed = false
            let view = NSView(frame: frame)
            view.wantsLayer = true
            view.autoresizingMask = [.width, .height]
            panel.contentView = view
            panels.append(panel)
        }
    }

    private func hide(_ panel: NSPanel) {
        guard panel.isVisible else { return }
        panel.orderOut(nil)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        panel.contentView?.layer?.contents = nil
        panel.contentView?.layer?.sublayers?.forEach { $0.removeFromSuperlayer() }
        CATransaction.commit()
    }

    // MARK: La vuelta

    private func remember(_ attempt: Attempt) {
        guard let image = attempt.image else { return }
        snapshots[attempt.windowID] = Snapshot(image: image, pid: attempt.pid, frame: attempt.frame, bounds: attempt.bounds, date: Date())
        // Las fotos de apps que ya se cerraron no hacen falta.
        for (id, snapshot) in snapshots where NSRunningApplication(processIdentifier: snapshot.pid) == nil {
            snapshots[id] = nil
        }
        var total = snapshots.values.reduce(0) { $0 + $1.bytes }
        while total > Self.snapshotBudget || snapshots.count > 12,
              let oldest = snapshots.min(by: { $0.value.date < $1.value.date }), oldest.key != attempt.windowID {
            total -= oldest.value.bytes
            snapshots[oldest.key] = nil
        }
    }

    /// Clic en el icono de una app abierta. Si todas sus ventanas están minimizadas y hay foto de
    /// alguna, myDock restaura la última que se fue, con su vuelo; si no, se hace `fallback`
    /// (abrir la app como siempre, y que ella decida).
    func reopen(pid: pid_t, fallback: @escaping @MainActor () -> Void) {
        guard isRunning, attempt == nil, comeback == nil, snapshots.values.contains(where: { $0.pid == pid }) else {
            fallback()
            return
        }
        queue.async { [weak self] in
            let found = Self.minimizedWindows(pid: pid)
            DispatchQueue.main.async {
                // Las ventanas que ya volvieron por otro camino no necesitan su foto.
                if let self, found.known {
                    let minimized = Set(found.windows.map(\.id))
                    for (id, snapshot) in self.snapshots where snapshot.pid == pid && !minimized.contains(id) {
                        self.snapshots[id] = nil
                    }
                }
                guard let self, found.all,
                      let pick = found.windows.filter({ self.snapshots[$0.id] != nil })
                        .max(by: { self.snapshots[$0.id]!.date < self.snapshots[$1.id]!.date }),
                      self.restore(windowID: pick.id, pid: pid, element: pick.element) else {
                    fallback()
                    return
                }
            }
        }
    }

    /// Saca del Dock esa ventana con el vuelo de vuelta. Devuelve `false` si no puede hacerse cargo
    /// (no hay foto, hay otro vuelo en marcha…): entonces quien llama la restaura como siempre.
    func restore(windowID: CGWindowID, pid: pid_t, element: AXUIElement) -> Bool {
        guard isRunning, attempt == nil, comeback == nil, let snapshot = snapshots[windowID],
              Self.info(windowID)?.onScreen != true, let primary = NSScreen.screens.first,
              let tileID = tileID(for: pid), targetRect(tileID: tileID) != nil else { return false }
        let comeback = Comeback(windowID: windowID, tileID: tileID, snapshot: snapshot, screens: NSScreen.screens.map(\.frame))
        self.comeback = comeback
        snapshots[windowID] = nil
        Debug.log("restore-begin id=\(windowID)")

        let top = primary.frame.maxY
        let areas = comeback.screens.map { CGRect(x: $0.minX, y: top - $0.maxY, width: $0.width, height: $0.height) }
        let startedAt = comeback.startedAt
        queue.async { [weak self] in
            // Si la ventana ya no está donde se fotografió (se movió y se minimizó por otro camino), la foto no vale.
            let inPlace = Self.frame(of: element).map { abs($0.minX - snapshot.bounds.minX) < 2 && abs($0.minY - snapshot.bounds.minY) < 2
                && abs($0.width - snapshot.bounds.width) < 2 && abs($0.height - snapshot.bounds.height) < 2 } ?? false
            let backdrops = inPlace ? Self.backdropImages(of: areas, without: windowID) : []
            DispatchQueue.main.async {
                guard let self, let comeback = self.comeback, comeback.startedAt == startedAt else { return }
                let ready = backdrops.count == areas.count && self.uncover(comeback, backdrops: backdrops)
                Debug.log("restore-cover ms=\(Int(Date().timeIntervalSince(startedAt) * 1000)) ok=\(ready)")
                // Con la pantalla ya tapada (o sin efecto, si algo falló), se pide la ventana a su app.
                self.queue.async {
                    AXUIElementSetAttributeValue(element, kAXMinimizedAttribute as CFString, kCFBooleanFalse)
                    AXUIElementPerformAction(element, kAXRaiseAction as CFString)
                    AXUIElementSetAttributeValue(element, kAXMainAttribute as CFString, kCFBooleanTrue)
                }
                NSRunningApplication(processIdentifier: pid)?.activate()
                if !ready { self.end(comeback, "sin efecto") }
            }
        }
        return true
    }

    /// Tapa las pantallas y lanza la copia desde el icono hasta el sitio de la ventana.
    private func uncover(_ comeback: Comeback, backdrops: [CGImage]) -> Bool {
        guard let target = targetRect(tileID: comeback.tileID) else { return false }
        let count = comeback.screens.count
        let frame = comeback.snapshot.frame
        grow(&backdropPanels, to: count, level: Self.backdropLevel)
        grow(&flightPanels, to: count, level: Self.flightLevel)
        let meshes = Self.genieMeshes(frame: frame, target: target)

        CATransaction.begin()
        CATransaction.setCompletionBlock { [weak self, weak comeback] in
            MainActor.assumeIsolated {
                guard let self, let comeback, comeback === self.comeback else { return }
                comeback.flightDone = true
            }
        }
        CATransaction.setDisableActions(true)
        for (index, screen) in comeback.screens.enumerated() {
            for panel in [backdropPanels[index], flightPanels[index]] where panel.frame != screen {
                panel.setFrame(screen, display: false)
            }
            guard let backdropLayer = backdropPanels[index].contentView?.layer,
                  let stage = flightPanels[index].contentView?.layer else { continue }
            backdropLayer.contents = backdrops[index]
            backdropLayer.contentsGravity = .resize
            stage.sublayers?.forEach { $0.removeFromSuperlayer() }

            let shift = CGAffineTransform(translationX: -screen.minX, y: -screen.minY)
            let flyer = CALayer()
            flyer.bounds = CGRect(origin: .zero, size: frame.insetBy(dx: -Self.shadowMargin, dy: -Self.shadowMargin).size)
            flyer.contents = comeback.snapshot.image
            flyer.contentsGravity = .resize
            // Se queda en su sitio, a tamaño real, hasta que la ventana de verdad esté debajo.
            flyer.position = CGPoint(x: frame.midX, y: frame.midY).applying(shift)
            stage.addSublayer(flyer)
            comeback.flyers.append(flyer)
            // El mismo viaje que al minimizar, recorrido al revés.
            Self.travel(flyer, frame: frame, target: target, meshes: meshes, shift: shift, back: true)
        }
        CATransaction.commit()
        guard comeback.flyers.count == count else { return false }

        for index in 0..<count {
            backdropPanels[index].orderFrontRegardless()
            flightPanels[index].orderFrontRegardless()
        }
        let timer = Timer(timeInterval: 1.0 / 120, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, let comeback = self.comeback else { return }
                self.tick(comeback)
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        comeback.timer = timer
        return true
    }

    /// Espera a que macOS termine de sacar la ventana (ya está en su marco, o lleva un rato quieta)
    /// y a que la copia haya llegado; entonces quita la foto y funde la copia sobre la ventana real.
    private func tick(_ comeback: Comeback) {
        guard comeback === self.comeback else { return }
        if !comeback.systemDone, let info = Self.info(comeback.windowID), info.onScreen {
            let expected = comeback.snapshot.bounds
            let arrived = abs(info.bounds.width - expected.width) < 1 && abs(info.bounds.height - expected.height) < 1
                && abs(info.bounds.minX - expected.minX) < 1 && abs(info.bounds.minY - expected.minY) < 1
            comeback.stableTicks = info.bounds == comeback.lastBounds ? comeback.stableTicks + 1 : 0
            comeback.lastBounds = info.bounds
            // Los marcos cambian a cada fotograma de la pantalla: verlo igual dos veces no basta.
            if (arrived && comeback.stableTicks >= 3) || comeback.stableTicks >= 14 {
                comeback.systemDone = true
                Debug.log("restore-system-done ms=\(Int(Date().timeIntervalSince(comeback.startedAt) * 1000))")
            }
        }
        let late = Date().timeIntervalSince(comeback.startedAt) > 1.6
        guard (comeback.systemDone && comeback.flightDone) || late, !comeback.fading else { return }
        comeback.fading = true
        backdropPanels.forEach(hide)
        CATransaction.begin()
        CATransaction.setCompletionBlock { [weak self, weak comeback] in
            MainActor.assumeIsolated {
                guard let self, let comeback else { return }
                self.end(comeback, late ? "tarde" : "hecho")
            }
        }
        CATransaction.setDisableActions(true)
        for flyer in comeback.flyers {
            let fade = CABasicAnimation(keyPath: "opacity")
            fade.fromValue = 1
            fade.toValue = 0
            fade.duration = late ? 0.01 : 0.12
            flyer.opacity = 0
            flyer.add(fade, forKey: "handoff")
        }
        CATransaction.commit()
    }

    private func end(_ comeback: Comeback, _ reason: String) {
        guard comeback === self.comeback else { return }
        Debug.log("restore-end \(reason)")
        comeback.timer?.invalidate()
        comeback.flyers = []
        self.comeback = nil
        backdropPanels.forEach(hide)
        flightPanels.forEach(hide)
    }

    /// Las ventanas minimizadas de la app y si lo están todas.
    private nonisolated static func minimizedWindows(pid: pid_t) -> (known: Bool, all: Bool, windows: [(id: CGWindowID, element: AXUIElement)]) {
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.25)
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(app, kAXWindowsAttribute as CFString, &value) == .success,
              let list = value as? [AXUIElement] else { return (false, false, []) }
        var all = !list.isEmpty
        var windows: [(id: CGWindowID, element: AXUIElement)] = []
        for window in list {
            if bool(window, kAXMinimizedAttribute) == true {
                if let id = windowID(of: window) { windows.append((id, window)) }
            } else {
                all = false
            }
        }
        return (true, all, windows)
    }

    /// Marco de la ventana según Accesibilidad (origen arriba a la izquierda); vale también minimizada.
    private nonisolated static func frame(of window: AXUIElement) -> CGRect? {
        var positionValue: CFTypeRef?
        var sizeValue: CFTypeRef?
        guard AXUIElementCopyAttributeValue(window, kAXPositionAttribute as CFString, &positionValue) == .success,
              AXUIElementCopyAttributeValue(window, kAXSizeAttribute as CFString, &sizeValue) == .success,
              let positionValue, let sizeValue,
              CFGetTypeID(positionValue) == AXValueGetTypeID(), CFGetTypeID(sizeValue) == AXValueGetTypeID() else { return nil }
        var position = CGPoint.zero
        var size = CGSize.zero
        // swiftlint:disable force_cast
        guard AXValueGetValue(positionValue as! AXValue, .cgPoint, &position),
              AXValueGetValue(sizeValue as! AXValue, .cgSize, &size) else { return nil }
        // swiftlint:enable force_cast
        return CGRect(origin: position, size: size)
    }

    // MARK: El destino

    private func tileID(for pid: pid_t) -> String? {
        guard let app = NSRunningApplication(processIdentifier: pid), let url = app.bundleURL else { return nil }
        let path = AppCatalog.standardPath(for: url)
        let bundleID = app.bundleIdentifier
        return state.tiles().first { tile in
            guard let tileURL = tile.appURL else { return false }
            if AppCatalog.standardPath(for: tileURL) == path { return true }
            return bundleID != nil && AppCatalog.bundleID(for: tileURL) == bundleID
        }?.id
    }

    /// El icono en reposo, en coordenadas de Cocoa. Con el Dock escondido, bajo el borde de la pantalla.
    private func targetRect(tileID: String) -> CGRect? {
        guard let panel = DockController.shared.panel, let frame = state.layout().frames[tileID] else { return nil }
        var rect = CGRect(x: panel.frame.minX + frame.minX, y: panel.frame.maxY - frame.maxY, width: frame.width, height: frame.height)
        if state.isHidden { rect.origin.y = panel.frame.minY - rect.height - 12 }
        return rect
    }

    // MARK: Capturas

    private typealias ImageFromRect = @convention(c) (CGRect, UInt32, UInt32, UInt32) -> Unmanaged<CGImage>?
    private typealias ImageFromArray = @convention(c) (CGRect, CFArray, UInt32) -> Unmanaged<CGImage>?
    private nonisolated static let imageFromRect: ImageFromRect? = symbol("CGWindowListCreateImage")
    private nonisolated static let imageFromArray: ImageFromArray? = symbol("CGWindowListCreateImageFromArray")
    /// `kCGWindowImageBestResolution`: a la resolución de la pantalla, no a la nominal.
    private nonisolated static let bestResolution: UInt32 = 1 << 3

    private nonisolated static func symbol<T>(_ name: String) -> T? {
        guard let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), name) else { return nil }
        return unsafeBitCast(symbol, to: T.self)
    }

    /// La ventana sola, con su sombra y el resto transparente. `area` va en coordenadas del gestor de ventanas.
    private nonisolated static func windowImage(_ windowID: CGWindowID, in area: CGRect) -> CGImage? {
        imageFromRect?(area, CGWindowListOption.optionIncludingWindow.rawValue, windowID, bestResolution)?.takeRetainedValue()
    }

    /// Cada pantalla tal como se ve, pero sin la ventana y sin lo que queda por encima de la foto
    /// (el Dock, la barra de menús), que sigue vivo sobre ella. Devuelve menos imágenes que áreas si algo falla.
    private nonisolated static func backdropImages(of areas: [CGRect], without windowID: CGWindowID) -> [CGImage] {
        guard let imageFromArray,
              let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] else { return [] }
        var ids: [UnsafeRawPointer?] = list.compactMap { entry in
            guard let number = entry[kCGWindowNumber as String] as? Int, number != Int(windowID),
                  ((entry[kCGWindowLayer as String] as? Int) ?? 0) <= backdropLevel else { return nil }
            return UnsafeRawPointer(bitPattern: number)
        }
        guard !ids.isEmpty, let array = CFArrayCreate(nil, &ids, ids.count, nil) else { return [] }
        return areas.compactMap { imageFromArray($0, array, bestResolution)?.takeRetainedValue() }
    }

    // MARK: Consultas

    private struct WindowInfo {
        var bounds: CGRect
        var layer: Int
        var onScreen: Bool
    }

    private nonisolated static func info(_ windowID: CGWindowID) -> WindowInfo? {
        guard let list = CGWindowListCopyWindowInfo([.optionIncludingWindow], windowID) as? [[String: Any]],
              let entry = list.first, let bounds = bounds(entry) else { return nil }
        return WindowInfo(
            bounds: bounds,
            layer: (entry[kCGWindowLayer as String] as? Int) ?? 0,
            onScreen: (entry[kCGWindowIsOnscreen as String] as? Bool) ?? false
        )
    }

    private nonisolated static func bounds(_ entry: [String: Any]) -> CGRect? {
        guard let raw = entry[kCGWindowBounds as String] as? NSDictionary else { return nil }
        return CGRect(dictionaryRepresentation: raw as CFDictionary)
    }

    private nonisolated static func element(_ element: AXUIElement, _ attribute: String) -> AXUIElement? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success, let value,
              CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
        // swiftlint:disable:next force_cast
        return (value as! AXUIElement)
    }

    private nonisolated static func string(_ element: AXUIElement, _ attribute: String) -> String? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success else { return nil }
        return value as? String
    }

    private nonisolated static func bool(_ element: AXUIElement, _ attribute: String) -> Bool? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success else { return nil }
        return value as? Bool
    }

    private nonisolated static func windowID(of window: AXUIElement) -> CGWindowID? {
        guard let axGetWindow = WindowCatalog.axGetWindow else { return nil }
        var id: CGWindowID = 0
        return axGetWindow(window, &id) == .success && id != 0 ? id : nil
    }

    // MARK: Pruebas

    /// Solo para pruebas (`MYDOCK_MINIMIZE_TEST=título`): espera a que exista una ventana con ese
    /// título y pulsa su botón amarillo por Accesibilidad, siguiendo el mismo camino que un clic.
    private func runProbe(title: String) {
        Task { [weak self] in
            for _ in 0..<60 {
                try? await Task.sleep(for: .milliseconds(500))
                guard let self, self.isRunning else { return }
                guard let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]],
                      let entry = list.first(where: { ($0[kCGWindowName as String] as? String) == title }),
                      let pid = entry[kCGWindowOwnerPID as String] as? Int else { continue }
                try? await Task.sleep(for: .milliseconds(1200))
                let app = AXUIElementCreateApplication(pid_t(pid))
                var value: CFTypeRef?
                guard AXUIElementCopyAttributeValue(app, kAXWindowsAttribute as CFString, &value) == .success,
                      let window = (value as? [AXUIElement])?.first(where: { Self.string($0, kAXTitleAttribute) == title }),
                      let button = Self.element(window, kAXMinimizeButtonAttribute) else {
                    Debug.log("minimize-probe sin botón")
                    return
                }
                var positionValue: CFTypeRef?
                var sizeValue: CFTypeRef?
                AXUIElementCopyAttributeValue(button, kAXPositionAttribute as CFString, &positionValue)
                AXUIElementCopyAttributeValue(button, kAXSizeAttribute as CFString, &sizeValue)
                var position = CGPoint.zero
                var size = CGSize.zero
                // swiftlint:disable force_cast
                if let positionValue { AXValueGetValue(positionValue as! AXValue, .cgPoint, &position) }
                if let sizeValue { AXValueGetValue(sizeValue as! AXValue, .cgSize, &size) }
                // swiftlint:enable force_cast
                let point = CGPoint(x: position.x + size.width / 2, y: position.y + size.height / 2)
                if Debug.minimizeProbeKey {
                    // Como ⌘M: se busca la ventana con el foco de esa app.
                    let found = Self.focusedMinimizableWindow(pid: pid_t(pid))
                    Debug.log("minimize-probe tecla ventana=\(found.map(String.init) ?? "ninguna")")
                    if let found { self.begin(windowID: found, pid: pid_t(pid), byMouse: false) }
                } else {
                    Debug.log("minimize-probe clic en \(Int(point.x)),\(Int(point.y))")
                    self.mouseDown(at: point)
                }
                let hold = Debug.minimizeProbeHold
                try? await Task.sleep(for: .milliseconds(hold))
                // Fuera del hilo principal: la llamada no vuelve hasta que la app termina de minimizar.
                DispatchQueue.global().async { AXUIElementPerformAction(button, kAXPressAction as CFString) }
                // MYDOCK_MINIMIZE_RESTORE=1: después, como un clic en el icono de la app.
                if Debug.minimizeProbeRestore {
                    try? await Task.sleep(for: .milliseconds(1800))
                    Debug.log("restore-probe fotos=\(self.snapshots.count)")
                    self.reopen(pid: pid_t(pid)) { Debug.log("restore-probe sin efecto") }
                }
                return
            }
        }
    }
}
