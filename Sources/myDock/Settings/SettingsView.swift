import SwiftUI
import ServiceManagement
import UniformTypeIdentifiers

enum SettingsTab: String, CaseIterable, Identifiable {
    case appearance, widgets, behavior, about
    var id: String { rawValue }

    var title: String {
        switch self {
        case .appearance: "Apariencia"
        case .widgets: "Widgets"
        case .behavior: "Comportamiento"
        case .about: "Acerca de"
        }
    }

    var symbol: String {
        switch self {
        case .appearance: "paintbrush.fill"
        case .widgets: "square.grid.2x2.fill"
        case .behavior: "slider.horizontal.3"
        case .about: "info.circle.fill"
        }
    }

    var tint: Color {
        switch self {
        case .appearance: .blue
        case .widgets: .orange
        case .behavior: .green
        case .about: .gray
        }
    }
}

@MainActor
final class SettingsNavigation: ObservableObject {
    static let shared = SettingsNavigation()
    @Published var tab: SettingsTab? = .appearance
}

struct SettingsView: View {
    @ObservedObject private var navigation = SettingsNavigation.shared

    var body: some View {
        NavigationSplitView {
            List(SettingsTab.allCases, selection: $navigation.tab) { tab in
                Label {
                    Text(tab.title)
                } icon: {
                    Image(systemName: tab.symbol)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 22, height: 22)
                        .background(tab.tint.gradient, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                }
                .tag(tab)
            }
            .navigationSplitViewColumnWidth(190)
        } detail: {
            Group {
                switch navigation.tab ?? .appearance {
                case .appearance: AppearancePane()
                case .widgets: WidgetGallery()
                case .behavior: BehaviorPane()
                case .about: AboutPane()
                }
            }
            .navigationTitle((navigation.tab ?? .appearance).title)
        }
        .frame(minWidth: 760, minHeight: 560)
    }
}

// MARK: - Apariencia

private struct AppearancePane: View {
    @ObservedObject private var store = DockStore.shared

    var body: some View {
        Form {
            Section {
                DockPreview()
                    .listRowInsets(EdgeInsets())
            }

            Section {
                HStack(spacing: 10) {
                    ForEach(DockTheme.allCases) { theme in
                        ThemeSwatch(theme: theme, selected: theme.matches(store.settings)) {
                            withAnimation(.dockSettle) { theme.apply(to: &store.settings) }
                        }
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 2)
            } header: {
                Text("Temas")
            } footer: {
                Text("Un tema cambia el fondo y el estilo de los widgets de una vez. Después puedes retocar cada ajuste.")
            }

            Section("Tamaño y disposición") {
                LabeledContent("Iconos") {
                    Slider(value: animated(\.iconSize), in: 40...84) {
                    } minimumValueLabel: {
                        Image(systemName: "app").font(.system(size: 9))
                    } maximumValueLabel: {
                        Image(systemName: "app").font(.system(size: 15))
                    }
                }
                Toggle("Magnificación al pasar el cursor", isOn: animated(\.magnify))
                if store.settings.magnify {
                    LabeledContent("Intensidad") {
                        Slider(value: $store.settings.magnification, in: 1.1...2.0)
                    }
                }
                LabeledContent("Separación entre iconos") {
                    Slider(value: animated(\.spacing), in: 0.4...2.6) {
                    } minimumValueLabel: {
                        Image(systemName: "arrow.right.and.line.vertical.and.arrow.left").font(.system(size: 10)).foregroundStyle(.secondary)
                    } maximumValueLabel: {
                        Image(systemName: "arrow.left.and.line.vertical.and.arrow.right").font(.system(size: 10)).foregroundStyle(.secondary)
                    }
                }
                Picker("Posición", selection: animated(\.alignment)) {
                    ForEach(DockAlignment.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
            }

            Section {
                Picker("Material", selection: animated(\.glass)) {
                    ForEach(GlassStyle.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)

                Picker("Apariencia", selection: animated(\.glassAppearance)) {
                    ForEach(GlassAppearance.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)

                LabeledContent("Oscurecer") {
                    Slider(value: $store.settings.dim, in: 0...0.6)
                }

                LabeledContent("Tinte") {
                    HStack(spacing: 8) {
                        ForEach(TintChoice.allCases) { choice in
                            TintSwatch(choice: choice, selected: store.settings.tint == choice) {
                                withAnimation(.dockSettle) { store.settings.tint = choice }
                            }
                        }
                    }
                }
                if store.settings.tint != .none {
                    LabeledContent("Intensidad del tinte") {
                        Slider(value: $store.settings.tintStrength, in: 0.1...0.8)
                    }
                }

                LabeledContent("Esquinas") {
                    Slider(value: $store.settings.cornerRoundness, in: 0...1) {
                    } minimumValueLabel: {
                        Image(systemName: "square").foregroundStyle(.secondary)
                    } maximumValueLabel: {
                        Image(systemName: "capsule").foregroundStyle(.secondary)
                    }
                }

                LabeledContent("Separación del borde") {
                    Slider(value: $store.settings.edgeGap, in: 0...24, step: 1)
                }

                Toggle("Actualizar el fondo en tiempo real", isOn: $store.settings.liveBackground)
            } header: {
                HStack {
                    Text("Fondo")
                    Spacer()
                    Button("Restablecer") {
                        withAnimation(.dockSettle) { store.settings.resetBackground() }
                    }
                    .buttonStyle(.link)
                    .font(.callout)
                    .disabled(store.settings.hasDefaultBackground)
                }
            } footer: {
                Text("«Nativo» usa el mismo cristal que el Dock de macOS. La separación del borde se aplica cuando el Dock de macOS está oculto. Desde macOS 26.2 el cristal de una ventana quieta se queda con una imagen antigua de lo que tiene detrás; «tiempo real» lo refresca mientras usas el Mac.")
            }

            Section {
                Picker("Estilo de los widgets", selection: animated(\.widgetStyle)) {
                    ForEach(WidgetStyle.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                Toggle("Mostrar el nombre al pasar el cursor", isOn: $store.settings.showLabels)
                Toggle("Indicador en las apps abiertas", isOn: animated(\.showIndicators))
                if store.settings.showIndicators {
                    Picker("Forma del indicador", selection: animated(\.indicatorStyle)) {
                        ForEach(IndicatorStyle.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }
                Toggle("Globos de avisos en las apps", isOn: animated(\.showBadges))
            } header: {
                Text("Detalles")
            } footer: {
                Text("«Vívido» da a cada widget su propio color, como un icono más. «Cristal» los funde con el Dock. Los globos muestran los mensajes sin leer, igual que el Dock de macOS.")
            }
        }
        .formStyle(.grouped)
    }

    private func animated<T>(_ keyPath: WritableKeyPath<DockSettings, T>) -> Binding<T> {
        Binding(
            get: { store.settings[keyPath: keyPath] },
            set: { value in withAnimation(.dockSettle) { store.settings[keyPath: keyPath] = value } }
        )
    }
}

private struct ThemeSwatch: View {
    let theme: DockTheme
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 5) {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(LinearGradient(colors: theme.swatch, startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 64, height: 40)
                    .overlay(alignment: .bottom) {
                        HStack(spacing: 3) {
                            ForEach(0..<4, id: \.self) { _ in
                                RoundedRectangle(cornerRadius: 2.5, style: .continuous).fill(.white.opacity(0.75)).frame(width: 8, height: 8)
                            }
                        }
                        .padding(3)
                        .background(.white.opacity(0.22), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                        .padding(.bottom, 5)
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(.primary.opacity(0.12), lineWidth: 0.5)
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(Color.accentColor, lineWidth: 2)
                            .padding(-4)
                            .opacity(selected ? 1 : 0)
                    }
                Text(theme.title)
                    .font(.caption)
                    .foregroundStyle(selected ? .primary : .secondary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

private struct TintSwatch: View {
    let choice: TintChoice
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                if let color = choice.color {
                    Circle().fill(color.gradient)
                } else {
                    Circle().fill(.quaternary)
                    Image(systemName: "circle.slash").font(.system(size: 10, weight: .semibold)).foregroundStyle(.secondary)
                }
            }
            .frame(width: 20, height: 20)
            .overlay {
                Circle()
                    .strokeBorder(Color.accentColor, lineWidth: 2)
                    .padding(-4)
                    .opacity(selected ? 1 : 0)
            }
        }
        .buttonStyle(.plain)
        .help(choice.title)
    }
}

/// Miniatura en vivo del Dock con los ajustes actuales.
private struct DockPreview: View {
    @ObservedObject private var store = DockStore.shared

    var body: some View {
        let settings = store.settings
        let size = CGFloat(settings.iconSize) * 0.78
        let m = DockMetrics(S: size, roundness: CGFloat(settings.cornerRoundness), spacing: CGFloat(settings.spacing))
        let apps = store.items.compactMap { item -> URL? in
            if case .app(let url) = item.kind { return url }
            return nil
        }.prefix(4)

        ZStack(alignment: .bottom) {
            LinearGradient(
                colors: [Color(red: 0.36, green: 0.30, blue: 0.84), Color(red: 0.93, green: 0.42, blue: 0.56), Color(red: 1.0, green: 0.72, blue: 0.42)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
            Circle().fill(.white.opacity(0.25)).frame(width: 190).blur(radius: 50).offset(x: -150, y: -40)
            Circle().fill(.cyan.opacity(0.3)).frame(width: 220).blur(radius: 60).offset(x: 170, y: 30)

            HStack(spacing: m.gap) {
                Image(nsImage: AppCatalog.icon(for: AppCatalog.finderURL)).resizable().frame(width: size, height: size)
                ForEach(Array(apps), id: \.self) { url in
                    if AppCatalog.bundleID(for: url) == "com.apple.iCal" {
                        LiveCalendarIcon().frame(width: size, height: size)
                    } else {
                        Image(nsImage: AppCatalog.icon(for: url)).resizable().frame(width: size, height: size)
                    }
                }
                WidgetTileView(config: WidgetConfig(kind: .clock), size: CGSize(width: m.width(span: 2), height: size))
                WidgetTileView(config: WidgetConfig(kind: .crypto, span: 1), size: CGSize(width: size, height: size))
            }
            .padding(.horizontal, m.padH)
            .padding(.top, m.padTop)
            .padding(.bottom, m.padBottom)
            .background {
                DockBackground(settings: settings, radius: m.cornerRadius).allowsHitTesting(false)
            }
            .padding(.bottom, 14)
        }
        .frame(height: 150)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

// MARK: - Comportamiento

private struct BehaviorPane: View {
    @ObservedObject private var store = DockStore.shared
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var loginError: String?
    @State private var backupMessage: String?

    private var screens: [String] { NSScreen.screens.map(\.localizedName) }

    private func exportConfig() {
        guard let data = store.exportData() else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "myDock.json"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try data.write(to: url, options: .atomic)
            backupMessage = "Copia guardada en \(url.lastPathComponent)."
        } catch {
            backupMessage = "No se pudo guardar la copia."
        }
    }

    private func importConfig() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url, let data = try? Data(contentsOf: url) else { return }
        var imported = false
        withAnimation(.dockSettle) { imported = store.importData(data) }
        backupMessage = imported ? "Configuración importada." : "Ese archivo no es una copia de myDock."
    }

    var body: some View {
        Form {
            Section {
                Toggle("Ocultar el Dock de macOS", isOn: Binding(
                    get: { store.settings.hideSystemDock },
                    set: { AppDelegate.shared.setSystemDockHidden($0) }
                ))
                Toggle("Ocultar myDock automáticamente", isOn: $store.settings.autoHide)
                if store.settings.autoHide {
                    LabeledContent("Espera antes de ocultarse") {
                        HStack {
                            Slider(value: $store.settings.autoHideDelay, in: 0.1...3)
                            Text(String(format: "%.1f s", store.settings.autoHideDelay).replacingOccurrences(of: ".", with: ","))
                                .monospacedDigit().foregroundStyle(.secondary).frame(width: 40, alignment: .trailing)
                        }
                    }
                }
                if screens.count > 1 {
                    Picker("Pantalla", selection: $store.settings.screenName) {
                        Text("Automática (sigue al cursor)").tag("")
                        ForEach(screens, id: \.self) { Text($0).tag($0) }
                    }
                }
                Toggle("Abrir myDock al iniciar sesión", isOn: Binding(
                    get: { launchAtLogin },
                    set: { setLaunchAtLogin($0) }
                ))
                if let loginError {
                    Text(loginError).font(.caption).foregroundStyle(.red)
                }
            } header: {
                Text("General")
            } footer: {
                Text("Al ocultar el Dock de macOS, myDock ocupa su sitio. Se restaura solo al salir de myDock. Con varias pantallas, en «Automática» el Dock se va a la pantalla en cuyo borde inferior dejes el cursor un momento, como el de macOS.")
            }

            Section {
                Toggle("Vistas previas de ventanas", isOn: Binding(
                    get: { store.settings.windowPreviews },
                    set: { on in
                        store.settings.windowPreviews = on
                        if on { WindowPreviews.resetHint() } else { WindowPreviews.shared.hide() }
                    }
                ))
                Toggle("Reservar el sitio del Dock", isOn: $store.settings.reserveSpace)
                    .disabled(store.settings.autoHide)
                Toggle("Minimizar hacia el icono de la app", isOn: $store.settings.minimizeToIcon)
                    .disabled(!store.settings.hideSystemDock && !SystemDock.isAutoHidden)
                TimelineView(.periodic(from: .now, by: 2)) { _ in
                    if store.settings.windowPreviews || store.settings.minimizeToIcon {
                        PermissionRow(
                            title: "Grabación de pantalla",
                            detail: "Para ver el título y la miniatura de cada ventana, y para la animación de minimizar.",
                            granted: WindowCatalog.canCapture,
                            stale: WindowCatalog.captureLooksStale,
                            request: WindowCatalog.requestCapture
                        )
                    }
                    if store.settings.windowPreviews || store.settings.reserveSpace || store.settings.minimizeToIcon {
                        PermissionRow(
                            title: "Accesibilidad",
                            detail: "Para reservar el sitio del Dock, cerrar ventanas desde la vista previa y saber cuándo minimizas una.",
                            granted: WindowCatalog.canControl,
                            stale: WindowCatalog.controlLooksStale,
                            request: WindowCatalog.requestControl
                        )
                    }
                }
            } header: {
                Text("Ventanas")
            } footer: {
                Text("Vistas previas: deja el cursor sobre una app con dos o más ventanas para verlas en vivo y haz clic en una para ir a ella. Reservar el sitio: al maximizar o ajustar una ventana, se queda justo encima de myDock en vez de meterse detrás, como hace macOS con su propio Dock. Minimizar hacia el icono: con el Dock de macOS oculto, al pulsar el botón amarillo o ⌘M la ventana se cuela en el icono de su app en myDock con el mismo efecto que en macOS, y vuelve desde él al hacer clic en el icono; necesita los dos permisos. A pantalla completa, myDock se esconde y vuelve al llevar el cursor al borde inferior. Tras conceder un permiso, macOS puede pedirte que vuelvas a abrir myDock.")
            }

            Section("Contenido") {
                Toggle("Mostrar Finder", isOn: animated(\.showFinder))
                Toggle("Mostrar Papelera", isOn: animated(\.showTrash))
                Toggle("Mostrar apps abiertas que no están fijadas", isOn: animated(\.showRunning))
                Toggle("Rebote al abrir una app", isOn: $store.settings.bounce)
            }

            Section {
                LabeledContent("Apps del Dock de macOS") {
                    Button("Volver a importar") {
                        withAnimation(.dockSettle) { store.reimportFromSystemDock() }
                    }
                }
                LabeledContent("Copia de seguridad") {
                    HStack {
                        Button("Exportar…") { exportConfig() }
                        Button("Importar…") { importConfig() }
                    }
                }
                if let backupMessage {
                    Text(backupMessage).font(.caption).foregroundStyle(.secondary)
                }
                LabeledContent("myDock") {
                    Button("Salir") { NSApp.terminate(nil) }
                }
            } header: {
                Text("Datos")
            } footer: {
                Text("Importar del Dock de macOS sustituye las apps y carpetas fijadas; tus widgets se conservan. La copia de seguridad guarda todo tu Dock (apps, widgets y ajustes) en un archivo que puedes llevar a otro Mac.")
            }
        }
        .formStyle(.grouped)
    }

    private func animated(_ keyPath: WritableKeyPath<DockSettings, Bool>) -> Binding<Bool> {
        Binding(
            get: { store.settings[keyPath: keyPath] },
            set: { value in withAnimation(.dockSettle) { store.settings[keyPath: keyPath] = value } }
        )
    }

    private func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            launchAtLogin = enabled
            loginError = nil
        } catch {
            launchAtLogin = SMAppService.mainApp.status == .enabled
            loginError = "No se pudo cambiar. Mueve myDock a la carpeta Aplicaciones e inténtalo de nuevo."
        }
    }
}

// MARK: - Acerca de

private struct PermissionRow: View {
    let title: String
    let detail: String
    let granted: Bool
    var stale = false
    let request: () -> Void

    var body: some View {
        LabeledContent {
            if granted {
                Label("Concedido", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                    .font(.callout)
            } else {
                Button("Permitir…", action: request)
            }
        } label: {
            Text(title)
            Text(detail).font(.caption).foregroundStyle(.secondary)
            if stale {
                Text("macOS aún no lo aplica. Si myDock ya aparece activado en Ajustes del Sistema, el permiso es de una versión anterior: selecciónalo en la lista, quítalo con «−» y permítelo otra vez. Con Grabación de pantalla, además, reabre myDock.")
                    .font(.caption).foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .onChange(of: granted) { _, _ in WindowCatalog.forgetGrantedRequests() }
    }
}

private struct AboutPane: View {
    var body: some View {
        VStack(spacing: 14) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 112, height: 112)
            VStack(spacing: 4) {
                Text("myDock").font(.system(size: 28, weight: .bold, design: .rounded))
                Text("Versión \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")")
                    .foregroundStyle(.secondary)
            }
            Text("Tu Dock de siempre, con el mismo cristal de macOS,\ny con widgets donde tú quieras.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 8) {
                tip("hand.draw.fill", "Arrastra para reordenar; arrastra hacia arriba para quitar.")
                tip("plus.square.fill.on.square.fill", "Suelta apps, carpetas o archivos sobre el Dock para fijarlos.")
                tip("cursorarrow.click.2", "Clic derecho en cualquier elemento para ver sus opciones.")
                tip("folder.fill", "Pulsa una carpeta y escribe: busca también dentro de sus subcarpetas.")
                tip("arrow.left.and.right.square.fill", "Cada widget tiene varios tamaños: clic derecho → Tamaño.")
            }
            .padding(.top, 8)
        }
        .padding(40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func tip(_ symbol: String, _ text: String) -> some View {
        Label {
            Text(text)
        } icon: {
            Image(systemName: symbol).foregroundStyle(.tint).frame(width: 24)
        }
    }
}
