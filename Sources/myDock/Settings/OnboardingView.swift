import SwiftUI

/// Bienvenida del primer arranque.
struct OnboardingView: View {
    @State private var hideSystemDock = false
    let finish: (Bool) -> Void

    var body: some View {
        VStack(spacing: 22) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 96, height: 96)
                .shadow(color: .black.opacity(0.2), radius: 12, y: 6)

            VStack(spacing: 6) {
                Text("Te damos la bienvenida a myDock")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                Text("Hemos traído las apps de tu Dock. Ahora es tuyo.")
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 16) {
                row("square.grid.2x2.fill", .orange, "Widgets en el propio Dock",
                    "22 widgets: reloj, música, Bitcoin, agenda, uso de Claude… Haz clic derecho en el Dock para añadirlos.")
                row("hand.draw.fill", .blue, "Todo se arrastra",
                    "Reordena arrastrando. Arrastra hacia arriba para quitar. Suelta apps y carpetas para fijarlas.")
                row("slider.horizontal.3", .green, "A tu gusto",
                    "Tamaño, magnificación, cristal y tinte desde el icono de myDock en la barra de menús.")
            }
            .padding(.horizontal, 6)

            Toggle(isOn: $hideSystemDock) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Ocultar el Dock de macOS")
                    Text("Se restaura al salir de myDock. Puedes cambiarlo luego en Ajustes.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .toggleStyle(.switch)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            Button {
                finish(hideSystemDock)
            } label: {
                Text("Empezar").frame(maxWidth: .infinity)
            }
            .buttonStyle(.glassProminent)
            .controlSize(.large)
            .keyboardShortcut(.defaultAction)
        }
        .padding(30)
        .frame(width: 460)
    }

    private func row(_ symbol: String, _ color: Color, _ title: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 32, height: 32)
                .background(color.gradient, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).fontWeight(.semibold)
                Text(text)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
