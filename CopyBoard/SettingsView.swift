import SwiftUI
import LocalAuthentication

struct SettingsView: View {
    @AppStorage("isBiometricEnabled") private var isBiometricEnabled = false
    @Environment(\.dismiss) private var dismiss
    
    // Cihazın desteklediği biyometrik doğrulama tipini öğrenelim
    private var biometricType: String {
        let context = LAContext()
        _ = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
        switch context.biometryType {
        case .faceID: return "Face ID"
        case .touchID: return "Touch ID"
        default: return "Biyometrik Doğrulama"
        }
    }
    
    private var biometricIcon: String {
        let context = LAContext()
        _ = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
        switch context.biometryType {
        case .faceID: return "faceid"
        case .touchID: return "touchid"
        default: return "lock.fill"
        }
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Güvenlik")) {
                    Toggle(isOn: $isBiometricEnabled) {
                        Label("\(biometricType) ile Kilitle", systemImage: biometricIcon)
                    }
                    .tint(.orange)
                }
                
                Section(footer: Text("Biyometrik doğrulama açıkken, uygulama her açılışında veya arka plandan öne geldiğinde kilitlenir ve içeriği gizler.")) {
                    EmptyView()
                }
            }
            .navigationTitle("Ayarlar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Bitti") {
                        dismiss()
                    }
                    .foregroundColor(.orange)
                    .fontWeight(.semibold)
                }
            }
        }
    }
}
