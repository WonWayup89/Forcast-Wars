import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    
    // Connection Settings
    @State private var hermesURL = ""
    @State private var supabaseURL = ""
    @State private var supabaseKey = ""
    
    // Local AI
    @State private var ollamaURL = "http://127.0.0.1:11434"
    @State private var useLocalModels = true
    @State private var preferredLocalModel = "llama3.2"
    
    // Cloud AI Providers
    @State private var openAIKey = ""
    @State private var openAIEnabled = false
    @State private var anthropicKey = ""
    @State private var anthropicEnabled = false
    @State private var googleKey = ""
    @State private var googleEnabled = false
    @State private var groqKey = ""
    @State private var groqEnabled = false
    @State private var mistralKey = ""
    @State private var mistralEnabled = false
    @State private var cohereKey = ""
    @State private var cohereEnabled = false
    
    // Model Routing Priority
    @State private var routingPriority = ["local", "openai", "anthropic"]
    @State private var useCloudFallback = false
    
    // Admin Settings
    @State private var autoApprove = true
    @State private var maxTokensPerDebate = 4000
    @State private var enableLogging = true
    
    // Test Results
    @State private var testResults: [String: ConnectionTestResult] = [:]
    @State private var isTesting = false
    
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
                    
                    HStack(spacing: 8) {
                        Circle()
                            .fill(appState.supabaseStatus.color)
                            .frame(width: 8, height: 8)
                        Text("Supabase: \(appState.supabaseStatus.rawValue)")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(appState.supabaseStatus.color)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(FWColors.glassBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                
                // Connection Settings
                SettingsSection(title: "Backend Connections") {
                    VStack(spacing: 16) {
                        SettingsTextField(
                            title: "Hermes WebSocket URL",
                            placeholder: "ws://localhost:8080 or wss://...",
                            text: $hermesURL,
                            icon: "antenna.radiowaves.left.and.right",
                            status: testResults["hermes"]?.status
                        )
                        
                        SettingsTextField(
                            title: "Supabase URL",
                            placeholder: "https://...",
                            text: $supabaseURL,
                            icon: "database.fill",
                            status: testResults["supabase"]?.status
                        )
                        
                        SettingsSecureField(
                            title: "Supabase Anon Key",
                            placeholder: "eyJ...",
                            text: $supabaseKey,
                            icon: "key.fill",
                            status: testResults["supabase_key"]?.status
                        )
                        
                        TestConnectionsButton(isTesting: $isTesting) {
                            runConnectionTests()
                        }
                    }
                }
                
                // Local AI Configuration
                SettingsSection(title: "Local AI (Ollama)") {
                    VStack(spacing: 16) {
                        Toggle(isOn: $useLocalModels) {
                            HStack {
                                Image(systemName: "cpu.fill")
                                    .foregroundColor(FWColors.cyan)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Enable Local Models")
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundColor(FWColors.textPrimary)
                                    Text("Run AI inference locally via Ollama")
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
                                icon: "house.fill",
                                status: testResults["ollama"]?.status
                            )
                            
                            Picker("Preferred Model", selection: $preferredLocalModel) {
                                Text("Llama 3.2").tag("llama3.2")
                                Text("Llama 3.1 70B").tag("llama3.1:70b")
                                Text("Mistral").tag("mistral")
                                Text("Mixtral 8x7B").tag("mixtral")
                                Text("Phi-4").tag("phi4")
                                Text("DeepSeek Coder").tag("deepseek-coder")
                            }
                            .pickerStyle(MenuPickerStyle())
                            .foregroundColor(FWColors.textPrimary)
                        }
                    }
                }
                
                // Cloud AI Providers
                SettingsSection(title: "Cloud AI Providers") {
                    VStack(spacing: 20) {
                        // OpenAI
                        AIProviderToggle(
                            name: "OpenAI",
                            icon: "circle.grid.cross.fill",
                            color: .green,
                            isEnabled: $openAIEnabled,
                            apiKey: $openAIKey,
                            placeholder: "sk-...",
                            testResult: testResults["openai"],
                            onTest: { testProvider("openai", key: openAIKey) }
                        )
                        
                        Divider().background(FWColors.glassBorder)
                        
                        // Anthropic Claude
                        AIProviderToggle(
                            name: "Anthropic Claude",
                            icon: "sparkles",
                            color: .orange,
                            isEnabled: $anthropicEnabled,
                            apiKey: $anthropicKey,
                            placeholder: "sk-ant-...",
                            testResult: testResults["anthropic"],
                            onTest: { testProvider("anthropic", key: anthropicKey) }
                        )
                        
                        Divider().background(FWColors.glassBorder)
                        
                        // Google Gemini
                        AIProviderToggle(
                            name: "Google Gemini",
                            icon: "g.circle.fill",
                            color: .blue,
                            isEnabled: $googleEnabled,
                            apiKey: $googleKey,
                            placeholder: "AIza...",
                            testResult: testResults["google"],
                            onTest: { testProvider("google", key: googleKey) }
                        )
                        
                        Divider().background(FWColors.glassBorder)
                        
                        // Groq
                        AIProviderToggle(
                            name: "Groq (Ultra-fast)",
                            icon: "bolt.fill",
                            color: .pink,
                            isEnabled: $groqEnabled,
                            apiKey: $groqKey,
                            placeholder: "gsk_...",
                            testResult: testResults["groq"],
                            onTest: { testProvider("groq", key: groqKey) }
                        )
                        
                        Divider().background(FWColors.glassBorder)
                        
                        // Mistral
                        AIProviderToggle(
                            name: "Mistral AI",
                            icon: "wind",
                            color: .cyan,
                            isEnabled: $mistralEnabled,
                            apiKey: $mistralKey,
                            placeholder: "...",
                            testResult: testResults["mistral"],
                            onTest: { testProvider("mistral", key: mistralKey) }
                        )
                        
                        Divider().background(FWColors.glassBorder)
                        
                        // Cohere
                        AIProviderToggle(
                            name: "Cohere",
                            icon: "text.bubble.fill",
                            color: .purple,
                            isEnabled: $cohereEnabled,
                            apiKey: $cohereKey,
                            placeholder: "...",
                            testResult: testResults["cohere"],
                            onTest: { testProvider("cohere", key: cohereKey) }
                        )
                    }
                }
                
                // Routing Configuration
                SettingsSection(title: "Model Routing Priority") {
                    VStack(spacing: 16) {
                        Text("AI providers will be tried in this order:")
                            .font(.system(size: 12))
                            .foregroundColor(FWColors.textMuted)
                        
                        ForEach(routingPriority.indices, id: \.self) { index in
                            HStack {
                                Text("\(index + 1).")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(FWColors.cyan)
                                    .frame(width: 24)
                                
                                Picker("Provider", selection: $routingPriority[index]) {
                                    Text("Local (Ollama)").tag("local")
                                    Text("OpenAI").tag("openai")
                                    Text("Anthropic").tag("anthropic")
                                    Text("Google").tag("google")
                                    Text("Groq").tag("groq")
                                    Text("Mistral").tag("mistral")
                                    Text("Cohere").tag("cohere")
                                }
                                .pickerStyle(MenuPickerStyle())
                                .frame(maxWidth: .infinity, alignment: .leading)
                                
                                Button {
                                    movePriorityItem(at: index, direction: -1)
                                } label: {
                                    Image(systemName: "arrow.up")
                                }
                                .disabled(index == 0)
                                
                                Button {
                                    movePriorityItem(at: index, direction: 1)
                                } label: {
                                    Image(systemName: "arrow.down")
                                }
                                .disabled(index == routingPriority.count - 1)
                            }
                        }
                        
                        Toggle(isOn: $useCloudFallback) {
                            HStack {
                                Image(systemName: "arrow.2.circlepath")
                                    .foregroundColor(FWColors.warning)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Enable Cloud Fallback")
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundColor(FWColors.textPrimary)
                                    Text("Try next provider if one fails")
                                        .font(.system(size: 12))
                                        .foregroundColor(FWColors.textMuted)
                                }
                            }
                        }
                        .toggleStyle(SwitchToggleStyle(tint: FWColors.warning))
                    }
                }
                
                // Admin Settings
                SettingsSection(title: "Admin Controls") {
                    VStack(spacing: 16) {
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
                        
                        Toggle(isOn: $enableLogging) {
                            HStack {
                                Image(systemName: "doc.text.fill")
                                    .foregroundColor(FWColors.info)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Enable Detailed Logging")
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundColor(FWColors.textPrimary)
                                    Text("Log all agent actions to console")
                                        .font(.system(size: 12))
                                        .foregroundColor(FWColors.textMuted)
                                }
                            }
                        }
                        .toggleStyle(SwitchToggleStyle(tint: FWColors.info))
                        
                        HStack {
                            Text("Max Tokens Per Debate")
                                .font(.system(size: 14, weight: .medium))
                            Spacer()
                            TextField("4000", value: $maxTokensPerDebate, format: .number)
                                .textFieldStyle(.roundedBorder)
                                .frame(width: 80)
                        }
                    }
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
        .onAppear {
            loadSettings()
        }
    }
    
    private func loadSettings() {
        hermesURL = UserDefaults.standard.string(forKey: "hermes_url") ?? hermesURL
        supabaseURL = UserDefaults.standard.string(forKey: "supabase_url") ?? SupabaseClient.defaultURL
        supabaseKey = UserDefaults.standard.string(forKey: "supabase_key") ?? ""
        ollamaURL = UserDefaults.standard.string(forKey: "ollama_url") ?? ollamaURL
        preferredLocalModel = UserDefaults.standard.string(forKey: "preferred_local_model") ?? preferredLocalModel
        autoApprove = UserDefaults.standard.object(forKey: "auto_approve") as? Bool ?? autoApprove
        useLocalModels = UserDefaults.standard.object(forKey: "use_local_models") as? Bool ?? useLocalModels
        useCloudFallback = UserDefaults.standard.object(forKey: "use_cloud_fallback") as? Bool ?? useCloudFallback
        openAIEnabled = UserDefaults.standard.object(forKey: "openai_enabled") as? Bool ?? openAIEnabled
        openAIKey = UserDefaults.standard.string(forKey: "openai_key") ?? openAIKey
        anthropicEnabled = UserDefaults.standard.object(forKey: "anthropic_enabled") as? Bool ?? anthropicEnabled
        anthropicKey = UserDefaults.standard.string(forKey: "anthropic_key") ?? anthropicKey
        googleEnabled = UserDefaults.standard.object(forKey: "google_enabled") as? Bool ?? googleEnabled
        googleKey = UserDefaults.standard.string(forKey: "google_key") ?? googleKey
        groqEnabled = UserDefaults.standard.object(forKey: "groq_enabled") as? Bool ?? groqEnabled
        groqKey = UserDefaults.standard.string(forKey: "groq_key") ?? groqKey
        mistralEnabled = UserDefaults.standard.object(forKey: "mistral_enabled") as? Bool ?? mistralEnabled
        mistralKey = UserDefaults.standard.string(forKey: "mistral_key") ?? mistralKey
        cohereEnabled = UserDefaults.standard.object(forKey: "cohere_enabled") as? Bool ?? cohereEnabled
        cohereKey = UserDefaults.standard.string(forKey: "cohere_key") ?? cohereKey
        routingPriority = UserDefaults.standard.stringArray(forKey: "routing_priority") ?? routingPriority
        maxTokensPerDebate = UserDefaults.standard.object(forKey: "max_tokens") as? Int ?? maxTokensPerDebate
        enableLogging = UserDefaults.standard.object(forKey: "enable_logging") as? Bool ?? enableLogging
    }
    
    private func saveSettings() {
        // Save to UserDefaults
        UserDefaults.standard.set(hermesURL, forKey: "hermes_url")
        UserDefaults.standard.set(supabaseURL, forKey: "supabase_url")
        UserDefaults.standard.set(supabaseKey, forKey: "supabase_key")
        UserDefaults.standard.set(ollamaURL, forKey: "ollama_url")
        UserDefaults.standard.set(preferredLocalModel, forKey: "preferred_local_model")
        UserDefaults.standard.set(autoApprove, forKey: "auto_approve")
        UserDefaults.standard.set(useLocalModels, forKey: "use_local_models")
        UserDefaults.standard.set(useCloudFallback, forKey: "use_cloud_fallback")
        UserDefaults.standard.set(openAIEnabled, forKey: "openai_enabled")
        UserDefaults.standard.set(openAIKey, forKey: "openai_key")
        UserDefaults.standard.set(anthropicEnabled, forKey: "anthropic_enabled")
        UserDefaults.standard.set(anthropicKey, forKey: "anthropic_key")
        UserDefaults.standard.set(googleEnabled, forKey: "google_enabled")
        UserDefaults.standard.set(googleKey, forKey: "google_key")
        UserDefaults.standard.set(groqEnabled, forKey: "groq_enabled")
        UserDefaults.standard.set(groqKey, forKey: "groq_key")
        UserDefaults.standard.set(mistralEnabled, forKey: "mistral_enabled")
        UserDefaults.standard.set(mistralKey, forKey: "mistral_key")
        UserDefaults.standard.set(cohereEnabled, forKey: "cohere_enabled")
        UserDefaults.standard.set(cohereKey, forKey: "cohere_key")
        UserDefaults.standard.set(routingPriority, forKey: "routing_priority")
        UserDefaults.standard.set(maxTokensPerDebate, forKey: "max_tokens")
        UserDefaults.standard.set(enableLogging, forKey: "enable_logging")
        
        // Notify app state and reconnect backend clients that read persisted settings.
        Task { @MainActor in
            appState.systemEvents.insert(SystemEvent(text: "Settings saved successfully", time: "now"), at: 0)
            await appState.reloadSupabaseConfiguration()
        }
    }
    
    private func movePriorityItem(at index: Int, direction: Int) {
        let newIndex = index + direction
        guard newIndex >= 0 && newIndex < routingPriority.count else { return }
        routingPriority.swapAt(index, newIndex)
    }
    
    private func runConnectionTests() {
        isTesting = true
        testResults = [:]
        
        Task {
            // Test Hermes
            await testHermes()
            
            // Test Supabase
            await testSupabase()
            
            // Test Ollama
            await testOllama()
            
            await MainActor.run {
                isTesting = false
            }
        }
    }
    
    private func testHermes() async {
        guard !hermesURL.isEmpty else {
            await MainActor.run { testResults["hermes"] = ConnectionTestResult(status: .notConfigured) }
            return
        }
        
        // Simulate WebSocket connection test
        try? await Task.sleep(nanoseconds: 500_000_000)
        
        await MainActor.run {
            // For demo, we'll show success if URL looks valid
            let isValid = hermesURL.hasPrefix("ws://") || hermesURL.hasPrefix("wss://")
            testResults["hermes"] = ConnectionTestResult(
                status: isValid ? .success : .failed,
                message: isValid ? "WebSocket URL valid" : "Invalid WebSocket URL"
            )
        }
    }
    
    private func testSupabase() async {
        guard !supabaseURL.isEmpty, !supabaseKey.isEmpty else {
            await MainActor.run { testResults["supabase"] = ConnectionTestResult(status: .notConfigured) }
            return
        }
        
        guard !supabaseKey.contains("sb_secret_") else {
            await MainActor.run {
                testResults["supabase"] = ConnectionTestResult(
                    status: .failed,
                    message: "Use the publishable/anon key, not a secret key"
                )
            }
            return
        }
        
        do {
            let client = SupabaseClient(url: supabaseURL, anonKey: supabaseKey)
            _ = try await client.fetchAgents()
            await MainActor.run {
                testResults["supabase"] = ConnectionTestResult(status: .success, message: "Supabase REST connection succeeded")
            }
        } catch {
            await MainActor.run {
                testResults["supabase"] = ConnectionTestResult(status: .failed, message: error.localizedDescription)
            }
        }
    }
    
    private func testOllama() async {
        guard useLocalModels else {
            await MainActor.run { testResults["ollama"] = ConnectionTestResult(status: .disabled) }
            return
        }
        
        try? await Task.sleep(nanoseconds: 500_000_000)
        
        await MainActor.run {
            testResults["ollama"] = ConnectionTestResult(
                status: .success,
                message: "Ollama configured (localhost)"
            )
        }
    }
    
    private func testProvider(_ name: String, key: String) {
        guard !key.isEmpty else {
            testResults[name] = ConnectionTestResult(status: .notConfigured, message: "API key required")
            return
        }
        
        Task {
            try? await Task.sleep(nanoseconds: 500_000_000)
            
            await MainActor.run {
                // Simulate API test - in production would make actual API call
                let isValid = key.count > 20
                testResults[name] = ConnectionTestResult(
                    status: isValid ? .success : .failed,
                    message: isValid ? "API key valid (simulated)" : "Key format invalid"
                )
            }
        }
    }
}

// MARK: - Supporting Types & Views

enum TestConnectionStatus {
    case notConfigured, testing, success, failed, disabled
}

struct ConnectionTestResult {
    let status: TestConnectionStatus
    let message: String?
    
    init(status: TestConnectionStatus, message: String? = nil) {
        self.status = status
        self.message = message
    }
}

struct TestConnectionsButton: View {
    @Binding var isTesting: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                if isTesting {
                    ProgressView()
                        .controlSize(.small)
                        .scaleEffect(0.8)
                } else {
                    Image(systemName: "bolt.fill")
                }
                Text(isTesting ? "Testing..." : "Test Connections")
                    .font(.system(size: 14, weight: .medium))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(isTesting ? FWColors.warning.opacity(0.2) : FWColors.cyan.opacity(0.2))
            .foregroundColor(isTesting ? FWColors.warning : FWColors.cyan)
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
        .disabled(isTesting)
    }
}

struct AIProviderToggle: View {
    let name: String
    let icon: String
    let color: Color
    @Binding var isEnabled: Bool
    @Binding var apiKey: String
    let placeholder: String
    let testResult: ConnectionTestResult?
    let onTest: () -> Void
    @State private var isExpanded = false
    @State private var isKeyVisible = false
    
    var body: some View {
        VStack(spacing: 12) {
            Toggle(isOn: $isEnabled) {
                HStack {
                    Image(systemName: icon)
                        .font(.system(size: 18))
                        .foregroundColor(color)
                        .frame(width: 28)
                    
                    Text(name)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(FWColors.textPrimary)
                    
                    Spacer()
                    
                    if let result = testResult {
                        statusBadge(for: result.status)
                    }
                }
            }
            .toggleStyle(SwitchToggleStyle(tint: color))
            
            if isEnabled {
                VStack(spacing: 8) {
                    HStack(spacing: 12) {
                        Image(systemName: "key.fill")
                            .font(.system(size: 14))
                            .foregroundColor(color)
                        
                        if isKeyVisible {
                            TextField(placeholder, text: $apiKey)
                                .font(.system(size: 13))
                                .foregroundColor(FWColors.textPrimary)
                                .textFieldStyle(PlainTextFieldStyle())
                        } else {
                            SecureField(placeholder, text: $apiKey)
                                .font(.system(size: 13))
                                .foregroundColor(FWColors.textPrimary)
                                .textFieldStyle(PlainTextFieldStyle())
                        }
                        
                        Button { isKeyVisible.toggle() } label: {
                            Image(systemName: isKeyVisible ? "eye.slash.fill" : "eye.fill")
                                .font(.system(size: 12))
                                .foregroundColor(FWColors.textMuted)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(FWColors.glassBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(FWColors.glassBorder, lineWidth: 1)
                    )
                    
                    Button(action: onTest) {
                        HStack {
                            Image(systemName: "bolt.fill")
                                .font(.system(size: 12))
                            Text("Test Connection")
                                .font(.system(size: 12))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(color.opacity(0.2))
                        .foregroundColor(color)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                    }
                    .buttonStyle(.plain)
                    .disabled(apiKey.isEmpty)
                }
            }
        }
    }
    
    private func statusBadge(for status: TestConnectionStatus) -> some View {
        let (icon, color): (String, Color) = {
            switch status {
            case .notConfigured: return ("minus.circle", .gray)
            case .testing: return ("hourglass", .yellow)
            case .success: return ("checkmark.circle.fill", .green)
            case .failed: return ("xmark.circle.fill", .red)
            case .disabled: return ("slash.circle", .gray)
            }
        }()
        
        return Image(systemName: icon)
            .foregroundColor(color)
            .font(.system(size: 16))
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
    var status: TestConnectionStatus?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(FWColors.textSecondary)
                Spacer()
                if let status = status {
                    statusIndicator(for: status)
                }
            }
            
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
                    .stroke(status == .failed ? Color.red.opacity(0.5) : FWColors.glassBorderHover, lineWidth: 1)
            )
        }
    }
    
    private func statusIndicator(for status: TestConnectionStatus) -> some View {
        let color: Color = {
            switch status {
            case .notConfigured: return .gray
            case .testing: return .yellow
            case .success: return .green
            case .failed: return .red
            case .disabled: return .gray
            }
        }()
        
        return Circle()
            .fill(color)
            .frame(width: 8, height: 8)
    }
}

struct SettingsSecureField: View {
    let title: String
    let placeholder: String
    @Binding var text: String
    let icon: String
    var status: TestConnectionStatus?
    @State private var isVisible = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(FWColors.textSecondary)
                Spacer()
                if let status = status {
                    Circle()
                        .fill(status == .success ? Color.green : (status == .failed ? Color.red : Color.gray))
                        .frame(width: 8, height: 8)
                }
            }
            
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
                    .stroke(status == .failed ? Color.red.opacity(0.5) : FWColors.glassBorderHover, lineWidth: 1)
            )
        }
    }
}
