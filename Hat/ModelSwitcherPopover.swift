//
//  ModelSwitcherPopover.swift
//  Hat
//
//  Quick model switcher popover — switch AI models in 1 click.
//

import SwiftUI

struct ModelSwitcherPopover: View {
    @Binding var isPresented: Bool
    @AppStorage("inferenceMode") private var inferenceMode: InferenceMode = .local
    @AppStorage("apiModelName") private var apiModelName: String = "gpt-5.2"
    @AppStorage("localModelName") private var localModelName: String = "gemma3:4b"
    @AppStorage("selectedProvider") private var selectedProvider: CloudProvider = .google

    @State private var ollamaModels: [String] = []
    @State private var cloudModels: [CloudProvider: [String]] = [:]
    @State private var loadingProviders: Set<String> = []
    @State private var errorProviders: Set<String> = []
    @State private var ollamaError: Bool = false
    @State private var ollamaLoading: Bool = false
    @State private var hoveredModel: String?
    @State private var hoveredFooter: Bool = false

    /// Currently active model name
    private var currentModelName: String {
        inferenceMode == .local ? localModelName : apiModelName
    }

    /// Providers that have API keys configured
    private var configuredProviders: [CloudProvider] {
        CloudProvider.allCases.filter { provider in
            guard let key = KeychainManager.shared.loadKey(for: provider) else { return false }
            return !key.isEmpty
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            if ollamaModels.isEmpty && !ollamaLoading && !ollamaError && configuredProviders.isEmpty && cloudModels.isEmpty {
                emptyState
            } else {
                ScrollView {
                    VStack(spacing: 0) {
                        // Local (Ollama) section — always shown
                        ollamaSection

                        // Cloud provider sections
                        ForEach(configuredProviders, id: \.self) { provider in
                            if !ollamaModels.isEmpty || ollamaLoading || ollamaError {
                                Divider()
                                    .foregroundStyle(Theme.Colors.border)
                            } else if provider != configuredProviders.first {
                                Divider()
                                    .foregroundStyle(Theme.Colors.border)
                            }
                            cloudSection(for: provider)
                        }
                    }
                    .padding(.vertical, 8)
                }
                .frame(maxHeight: 340)

                // Footer
                Divider().foregroundStyle(Theme.Colors.border)
                footerButton
            }
        }
        .frame(width: 240)
        .onAppear { fetchAllModels() }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 4) {
            Text("Nenhum modelo disponivel")
                .font(Theme.Typography.bodySmall)
                .foregroundStyle(Theme.Colors.textMuted)

            Button {
                AdvancedSettingsWindowManager.shared.showWindow()
                isPresented = false
            } label: {
                Text("Configurar modelos \u{2192}")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.accentPrimary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Configurar modelos")
            .accessibilityHint("Abre as configuracoes para adicionar chaves de API")
        }
        .padding(.vertical, 24)
        .padding(.horizontal, 16)
    }

    // MARK: - Ollama Section

    private var ollamaSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            // Section header
            HStack(spacing: 4) {
                Image(systemName: "desktopcomputer")
                    .font(.system(size: 10, weight: .medium))
                Text("LOCAL (OLLAMA)")
                    .font(Theme.Typography.captionBold)
                if ollamaLoading {
                    ProgressView()
                        .controlSize(.mini)
                        .accessibilityLabel("Carregando modelos")
                }
                Spacer()
            }
            .foregroundStyle(Theme.Colors.textMuted)
            .padding(.horizontal, 12)

            if ollamaError {
                Text("Ollama nao encontrado")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.textMuted)
                    .padding(.horizontal, 12)
                    .padding(.leading, 20)
            } else {
                ForEach(ollamaModels, id: \.self) { model in
                    modelRow(name: model, isSelected: inferenceMode == .local && localModelName == model) {
                        selectLocalModel(model)
                    }
                }
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .contain)
    }

    // MARK: - Cloud Section

    private func cloudSection(for provider: CloudProvider) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            // Section header
            HStack(spacing: 4) {
                Image(systemName: "cloud.fill")
                    .font(.system(size: 10, weight: .medium))
                Text(provider.shortName.uppercased())
                    .font(Theme.Typography.captionBold)
                if loadingProviders.contains(provider.rawValue) {
                    ProgressView()
                        .controlSize(.mini)
                        .accessibilityLabel("Carregando modelos")
                }
                Spacer()
            }
            .foregroundStyle(Theme.Colors.textMuted)
            .padding(.horizontal, 12)
            .accessibilityAddTraits(.isHeader)

            if errorProviders.contains(provider.rawValue) {
                Text("Erro ao carregar modelos")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.textMuted)
                    .padding(.horizontal, 12)
                    .padding(.leading, 20)
            } else if let models = cloudModels[provider] {
                let displayModels = Array(models.prefix(20))
                ForEach(displayModels, id: \.self) { model in
                    modelRow(
                        name: model,
                        isSelected: inferenceMode == .api && selectedProvider == provider && apiModelName == model
                    ) {
                        selectCloudModel(model, provider: provider)
                    }
                }
                if models.count > 20 {
                    Button {
                        AdvancedSettingsWindowManager.shared.showWindow()
                        isPresented = false
                    } label: {
                        Text("Ver todos os modelos...")
                            .font(Theme.Typography.caption)
                            .foregroundStyle(Theme.Colors.accentPrimary)
                            .padding(.horizontal, 12)
                            .padding(.leading, 20)
                            .padding(.vertical, 4)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .contain)
    }

    // MARK: - Model Row

    private func modelRow(name: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            action()
        } label: {
            HStack(spacing: 6) {
                // Checkmark or spacer for alignment (20pt leading indent)
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(Theme.Colors.accentPrimary)
                        .frame(width: 14, alignment: .center)
                } else {
                    Color.clear.frame(width: 14)
                }

                Text(name)
                    .font(Theme.Typography.bodySmall)
                    .fontWeight(isSelected ? .medium : .regular)
                    .foregroundStyle(isSelected ? Theme.Colors.accentPrimary : Theme.Colors.textPrimary)
                    .lineLimit(1)
                    .truncationMode(.middle)

                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .contentShape(Rectangle())
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(hoveredModel == name ? Theme.Colors.surfaceHover : Color.clear)
                    .padding(.horizontal, 4)
            )
        }
        .buttonStyle(.plain)
        .onHover { isHov in
            withAnimation(Theme.Animation.hover) { hoveredModel = isHov ? name : nil }
        }
        .accessibilityLabel(isSelected ? "\(name), selecionado" : name)
        .accessibilityHint(isSelected ? "" : "Toque duas vezes para selecionar")
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    // MARK: - Footer

    private var footerButton: some View {
        Button {
            AdvancedSettingsWindowManager.shared.showWindow()
            isPresented = false
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "gearshape")
                    .font(.system(size: 10, weight: .medium))
                Text("Gerenciar modelos...")
                    .font(Theme.Typography.caption)
            }
            .foregroundStyle(Theme.Colors.accentPrimary)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(hoveredFooter ? Theme.Colors.surfaceHover : Color.clear)
                    .padding(.horizontal, 4)
            )
        }
        .buttonStyle(.plain)
        .onHover { isHov in
            withAnimation(Theme.Animation.hover) { hoveredFooter = isHov }
        }
        .padding(.vertical, 8)
        .accessibilityLabel("Gerenciar modelos")
        .accessibilityHint("Abre as configuracoes de modelos")
        .accessibilityAddTraits([.isButton, .isLink])
    }

    // MARK: - Model Selection

    private func selectLocalModel(_ model: String) {
        withAnimation(Theme.Animation.snappy) {
            inferenceMode = .local
            localModelName = model
        }
        isPresented = false
    }

    private func selectCloudModel(_ model: String, provider: CloudProvider) {
        withAnimation(Theme.Animation.snappy) {
            inferenceMode = .api
            selectedProvider = provider
            apiModelName = model
            // Update the API endpoint to match the provider
            UserDefaults.standard.set(provider.defaultEndpoint, forKey: "apiEndpoint")
            provider.saveLastModel(model)
        }
        isPresented = false
    }

    // MARK: - Fetching

    private func fetchAllModels() {
        fetchOllamaModels()
        for provider in configuredProviders {
            fetchCloudModels(for: provider)
        }
    }

    private func fetchOllamaModels() {
        ollamaLoading = true
        ollamaError = false
        Task {
            do {
                let url = URL(string: "http://localhost:11434/api/tags")!
                let (data, response) = try await URLSession.shared.data(from: url)
                guard let httpResponse = response as? HTTPURLResponse,
                      (200...299).contains(httpResponse.statusCode) else {
                    throw URLError(.badServerResponse)
                }
                struct OllamaTagsResponse: Decodable {
                    struct Model: Decodable { let name: String }
                    let models: [Model]
                }
                let decoded = try JSONDecoder().decode(OllamaTagsResponse.self, from: data)
                let names = decoded.models.map { $0.name }.sorted()
                await MainActor.run {
                    ollamaModels = names
                    ollamaLoading = false
                }
            } catch {
                await MainActor.run {
                    ollamaError = true
                    ollamaLoading = false
                }
            }
        }
    }

    private func fetchCloudModels(for provider: CloudProvider) {
        guard let apiKey = KeychainManager.shared.loadKey(for: provider), !apiKey.isEmpty else { return }
        loadingProviders.insert(provider.rawValue)
        errorProviders.remove(provider.rawValue)
        Task {
            do {
                let models = try await ModelFetcher.shared.fetchModels(for: provider, apiKey: apiKey)
                await MainActor.run {
                    cloudModels[provider] = models
                    loadingProviders.remove(provider.rawValue)
                }
            } catch {
                await MainActor.run {
                    errorProviders.insert(provider.rawValue)
                    loadingProviders.remove(provider.rawValue)
                }
            }
        }
    }
}

// MARK: - Interactive Model Tag (shared wrapper for MaeTag)

struct InteractiveModelTag: View {
    @AppStorage("inferenceMode") private var inferenceMode: InferenceMode = .local
    @AppStorage("apiModelName") private var apiModelName: String = "gpt-5.2"
    @AppStorage("localModelName") private var localModelName: String = "gemma3:4b"
    @State private var showModelSwitcher = false
    @State private var isHovered = false

    private var modelName: String {
        inferenceMode == .local ? localModelName : apiModelName
    }

    private var modelIcon: String {
        inferenceMode == .local ? "desktopcomputer" : "cloud.fill"
    }

    var body: some View {
        Button {
            showModelSwitcher.toggle()
        } label: {
            HStack(spacing: 4) {
                Image(systemName: modelIcon)
                    .font(.system(size: 9, weight: .medium))
                Text(modelName)
                    .font(Theme.Typography.micro)
                    .lineLimit(1)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 8, weight: .medium))
                    .foregroundStyle(isHovered || showModelSwitcher ? Theme.Colors.textSecondary : Theme.Colors.textMuted)
            }
            .foregroundStyle(showModelSwitcher ? Theme.Colors.textPrimary : Theme.Colors.textSecondary)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(.ultraThinMaterial)
            .background(
                showModelSwitcher
                    ? Theme.Colors.glassSurfaceElevated
                    : (isHovered ? Theme.Colors.glassSurfaceSecondary : Theme.Colors.textSecondary.opacity(0.06))
            )
            .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .stroke(
                        isHovered || showModelSwitcher ? Theme.Colors.glassBorderSubtle : Color.clear,
                        lineWidth: 0.5
                    )
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hov in
            withAnimation(Theme.Animation.hover) { isHovered = hov }
        }
        .popover(isPresented: $showModelSwitcher) {
            ModelSwitcherPopover(isPresented: $showModelSwitcher)
        }
        .accessibilityLabel("Modelo atual: \(modelName). \(inferenceMode == .local ? "Local" : "Nuvem")")
        .accessibilityHint("Toque duas vezes para trocar de modelo")
        .accessibilityAddTraits(.isButton)
    }
}
