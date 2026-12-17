import SwiftUI
import SwiftData

@main
struct NutriApp: App {
    @StateObject private var profile = ProfileStore()
    @StateObject private var health = HealthManager()

    @State private var tab = 0

    init() { NotificationManager.shared.setup() }
    @State private var showCapture = false

    var body: some Scene {
        WindowGroup {
            TabView(selection: $tab) {
                TodayView()
                    .tabItem { Label("Hoy", systemImage: "fork.knife") }
                    .tag(0)
                // El botón de cámara no es una pantalla: abre la cámara y vuelve a la pestaña anterior.
                Color.clear
                    .tabItem { Label("Cámara", systemImage: "camera.fill") }
                    .tag(1)
                ExerciseView()
                    .tabItem { Label("Ejercicios", systemImage: "figure.strengthtraining.traditional") }
                    .tag(2)
                ProfileView()
                    .tabItem { Label("Perfil", systemImage: "person.crop.circle") }
                    .tag(3)
            }
            .onChange(of: tab) { old, new in
                if new == 1 { showCapture = true; tab = old }
            }
            .onOpenURL { url in
                // El widget abre nutriapp://camara → cámara encendida para registrar comida
                if url.scheme == "nutriapp", url.host == "camara" { showCapture = true }
            }
            .fullScreenCover(isPresented: $showCapture) {
                CaptureFlowView()
                    .environmentObject(profile)
                    .environmentObject(health)
            }
            .environmentObject(profile)
            .environmentObject(health)
        }
        .modelContainer(for: [FoodEntry.self, CustomProduct.self, Routine.self, ExerciseItem.self, Medication.self])
    }
}
