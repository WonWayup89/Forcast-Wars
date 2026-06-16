import SwiftUI

struct SettingsView: View {
    @State private var hermesURL = "wss://arkheforecast-wars-production.up.railway.app"
    @State private var supabaseURL = "https://kowzjzizubqsdnajsubd.supabase.co"
    @State private var ollamaURL = "http://127.0.0.1:11434"
    @State private var openAIKey = ""
    @State private var autoApprove = true
    @State private var useLocalModels = true
    @State private var useCloudFallback = false
    
    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 24) {
                // Header
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Settings")
                            .font(.system(size: 28, weight: .bold))
                            .foregroundColor(FWColors.textPrimary)
                        
                        Text("Configure connections and AI model routing")
                            .font(.system(size: 14))
                            .foregroundColor(FWColors.textMuted)
                    }
                    
                    Spacer()
                }
                
                // Connection Settings
                SettingsSection(title: "Connections") {
                    VStack(spacing: 16) {
                        SettingsTextField(
                            title: "Hermes WebSocket URL",
                            placeholder: "wss://...",
                            text: $hermesURL,
                            icon: "antenna.radiowaves.left.and.right"
                        )
                        
                        SettingsTextField(
                            title: "Supabase URL",
                            placeholder: "https://...",
                            text: $supabaseURL,
                            icon: "database.fill"
                        )
                    }
                }
                
                // AI Model Routing
                SettingsSection(title: "AI Model Routing") {
                    VStack(spacing: 16) {
                        Toggle(isOn: $useLocalModels) {
                            HStack {
                                Image(systemName: "cpu.fill")
                                    .foregroundColor(FWColors.cyan)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Use Local Models (Ollama)")
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundColor(FWColors.textPrimary)
                                    Text("Run AI inference locally")
                                        .font(.system(size: 12))
                                        .foregroundColor(FWColors.textMuted)
                                }
                            }
                        }
                        .toggleStyle(SwitchToggleStyle(tint: FWColors.cyan))
                        
                        if useLocalModels {
                            SettingsTextField(
                                title: "Ollama Base URL",
                                placeholder: "http://127.0.0.1:11434",
                                text: $ollamaURL,
                                icon: "house.fill"
                            )
                        }
                        
                        Divider()
                            .background(FWColors.glassBorder)
                        
                        Toggle(isOn: $useCloudFallback) {
                            HStack {
                                Image(systemName: "cloud.fill")
                                    .foregroundColor(FWColors.violet)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Cloud Fallback (OpenAI)")
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundColor(FWColors.textPrimary)
                                    Text("Use OpenAI when local models fail")
                                        .font(.system(size: 12))
                                        .foregroundColor(FWColors.textMuted)
                                }
                            }
                        }
                        .toggleStyle(SwitchToggleStyle(tint: FWColors.violet))
                        
                        if useCloudFallback {
                            SettingsSecureField(
                                title: "OpenAI API Key",
                                placeholder: "sk-...",
                                text: $openAIKey,
                                icon: "key.fill"
                            )
                        }
                    }
                }
                
                // Admin Settings
                SettingsSection(title: "Admin Controls") {
                    Toggle(isOn: $autoApprove) {
                        HStack {
                            Image(systemName: "checkmark.shield.fill")
                                .foregroundColor(FWColors.success)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Auto-approve Agent Actions")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(FWColors.textPrimary)
                                Text("Skip approval for faster debate generation")
                                    .font(.system(size: 12))
                                    .foregroundColor(FWColors.textMuted)
                            }
                        }
                    }
                    .toggleStyle(SwitchToggleStyle(tint: FWColors.success))
                }
                
                // Save button
                GlassButton(
                    title: "Save Settings",
                    icon: "checkmark",
                    variant: .primary
                ) {
                    saveSettings()
                }
                .padding(.top, 8)
                
                Spacer()
            }
            .padding(24)
        }
        .background(FWColors.backgroundGradient)
    }
    
    private func saveSettings() {
        // Save to UserDefaults or config file
        UserDefaults.standard.set(hermesURL, forKey: "hermes_url")
        UserDefaults.standard.set(supabaseURL, forKey: "supabase_url")
        UserDefaults.standard.set(ollamaURL, forKey: "ollama_url")
        UserDefaults.standard.set(autoApprove, forKey: "auto_approve")
        UserDefaults.standard.set(useLocalModels, forKey: "use_local_models")
        UserDefaults.standard.set(useCloudFallback, forKey: "use_cloud_fallback")
    }
}

struct SettingsSection<Content: View>: View {
    let title: String
    let content: Content
    
    init(title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }
    
    var body: some View {
        GlassCard(padding: 24, cornerRadius: 16) {
            VStack(alignment: .leading, spacing: 20) {
                Text(title)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(FWColors.textPrimary)
                
                content
            }
        }
    }
}

struct SettingsTextField: View {
    let title: String
    let placeholder: String
    @Binding var text: String
    let icon: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(FWColors.textSecondary)
            
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .foregroundColor(FWColors.cyan)
                
                TextField(placeholder, text: $text)
                    .font(.system(size: 14))
                    .foregroundColor(FWColors.textPrimary)
                    .textFieldStyle(PlainTextFieldStyle())
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(FWColors.glassBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(FWColors.glassBorderHover, lineWidth: 1)
            )
        }
    }
}

struct SettingsSecureField: View {
    let title: String
    let placeholder: String
    @Binding var text: String
    let icon: String
    @State private var isVisible = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(FWColors.textSecondary)
            
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .foregroundColor(FWColors.violet)
                
                if isVisible {
                    TextField(placeholder, text: $text)
                        .font(.system(size: 14))
                        .foregroundColor(FWColors.textPrimary)
                        .textFieldStyle(PlainTextFieldStyle())
                } else {
                    SecureField(placeholder, text: $text)
                        .font(.system(size: 14))
                        .foregroundColor(FWColors.textPrimary)
                        .textFieldStyle(PlainTextFieldStyle())
                }
                
                Button(action: { isVisible.toggle() }) {
                    Image(systemName: isVisible ? "eye.slash.fill" : "eye.fill")
                        .font(.system(size: 14))
                        .foregroundColor(FWColors.textMuted)
                }
                .buttonStyle(PlainButtonStyle())
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(FWColors.glassBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(FWColors.glassBorderHover, lineWidth: 1)
            )
        }
    }
}
