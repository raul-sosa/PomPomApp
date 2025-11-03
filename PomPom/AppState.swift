import Foundation
import SwiftUI
import Combine

final class AppState: ObservableObject {
    // Cuando sea true, ocultamos/bloqueamos la TabBar (modo estricto)
    @Published var hideTabs: Bool = false

    // “No molestar” interno de la app (para silenciar sonidos/notificaciones internas)
    @Published var internalDoNotDisturb: Bool = false
}
