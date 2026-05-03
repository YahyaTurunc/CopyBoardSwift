import SwiftUI
import LocalAuthentication

struct AppLockView<Content: View>: View {
    @AppStorage("isBiometricEnabled") private var isBiometricEnabled = false
    @Environment(\.scenePhase) private var scenePhase
    @State private var isUnlocked = false
    
    let content: Content
    
    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }
    
    var body: some View {
        ZStack {
            content
                .allowsHitTesting(!isBiometricEnabled || isUnlocked)
                .blur(radius: (isBiometricEnabled && !isUnlocked) ? 12 : 0)
                .zIndex(0)
            
            Color.clear
                .ignoresSafeArea()
                .overlay(
                    Group {
                        if isBiometricEnabled {
                            VStack(spacing: 24) {
                                Image(systemName: "lock.shield.fill")
                                    .font(.system(size: 60))
                                    .foregroundColor(.orange)
                                
                                Text("Uygulama Kilitli")
                                    .font(.title2)
                                    .fontWeight(.bold)
                                
                                Text("Geçmişinize erişmek için doğrulama yapın.")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal)
                                
                                Button(action: authenticate) {
                                    Text("Kilidi Aç")
                                        .fontWeight(.semibold)
                                        .padding(.horizontal, 24)
                                        .padding(.vertical, 12)
                                        .background(Color.orange)
                                        .foregroundColor(.white)
                                        .cornerRadius(12)
                                }
                                .padding(.top, 8)
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(.regularMaterial)
                            .opacity(isUnlocked ? 0 : 1)
                            .allowsHitTesting(!isUnlocked)
                        }
                    }
                )
                .animation(.easeInOut(duration: 0.3), value: isUnlocked)
                .zIndex(1)
        }
        .onChange(of: scenePhase) { newPhase in
            if isBiometricEnabled {
                if newPhase == .background || newPhase == .inactive {
                    // Arka plana veya inaktif duruma geçerse kilitle
                    withAnimation {
                        isUnlocked = false
                    }
                } else if newPhase == .active {
                    // Öne geldiğinde otomatik doğrulama tetikle
                    if !isUnlocked {
                        authenticate()
                    }
                }
            }
        }
        .onAppear {
            if isBiometricEnabled && !isUnlocked {
                authenticate()
            }
        }
    }
    
    private func authenticate() {
        let context = LAContext()
        var error: NSError?
        
        // Önce Biyometrik (FaceID / TouchID) deneyelim
        if context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) {
            context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: "Geçmişinize erişmek için kimliğinizi doğrulayın.") { success, _ in
                DispatchQueue.main.async {
                    if success {
                        withAnimation { self.isUnlocked = true }
                    }
                }
            }
        } else if context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) {
            // Biyometrik yoksa şifre (Cihaz şifresi)
            context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "Geçmişinize erişmek için cihaz şifrenizi girin.") { success, _ in
                DispatchQueue.main.async {
                    if success {
                        withAnimation { self.isUnlocked = true }
                    }
                }
            }
        }
    }
}
