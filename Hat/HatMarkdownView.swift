import SwiftUI
import MarkdownUI

// MARK: - Custom Hat Markdown Theme

extension MarkdownUI.Theme {
    static let hat = MarkdownUI.Theme()
        .text {
            ForegroundColor(Theme.Colors.textPrimary)
            FontSize(13)
        }
        .heading1 { configuration in
            configuration.label
                .markdownTextStyle {
                    FontWeight(.bold)
                    FontSize(20)
                    ForegroundColor(Theme.Colors.textPrimary)
                }
                .markdownMargin(top: 16, bottom: 8)
        }
        .heading2 { configuration in
            configuration.label
                .markdownTextStyle {
                    FontWeight(.semibold)
                    FontSize(17)
                    ForegroundColor(Theme.Colors.textPrimary)
                }
                .markdownMargin(top: 14, bottom: 6)
        }
        .heading3 { configuration in
            configuration.label
                .markdownTextStyle {
                    FontWeight(.semibold)
                    FontSize(15)
                    ForegroundColor(Theme.Colors.textPrimary)
                }
                .markdownMargin(top: 12, bottom: 4)
        }
        .code {
            FontFamily(.custom("SFMono-Regular"))
            FontSize(12)
            ForegroundColor(Theme.Colors.textPrimary)
            BackgroundColor(Theme.Colors.surfaceTertiary)
        }
        .codeBlock { configuration in
            CodeBlockView(
                language: configuration.language,
                content: configuration.content,
                label: configuration.label
                    .markdownTextStyle {
                        FontFamily(.custom("SFMono-Regular"))
                        FontSize(12)
                        ForegroundColor(Theme.Colors.textPrimary)
                    }
            )
            .markdownMargin(top: 8, bottom: 8)
        }
        .blockquote { configuration in
            HStack(spacing: 0) {
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(Theme.Colors.accentPrimary.opacity(0.4))
                    .frame(width: 2.5)
                configuration.label
                    .markdownTextStyle {
                        ForegroundColor(Theme.Colors.textSecondary)
                        FontSize(13)
                    }
                    .padding(.leading, 12)
            }
            .markdownMargin(top: 8, bottom: 8)
        }
        .link {
            ForegroundColor(Theme.Colors.accentPrimary)
        }
        .strong {
            FontWeight(.semibold)
        }
        .listItem { configuration in
            configuration.label
                .markdownMargin(top: 2, bottom: 2)
        }
        .thematicBreak {
            Divider()
                .overlay(Theme.Colors.border)
                .markdownMargin(top: 12, bottom: 12)
        }
        .table { configuration in
            configuration.label
                .markdownMargin(top: 8, bottom: 8)
        }
        .tableCell { configuration in
            configuration.label
                .markdownTextStyle {
                    FontSize(12)
                }
                .padding(.vertical, 4)
                .padding(.horizontal, 8)
        }
}

// MARK: - Code Block View (with header + copy button)

private struct CodeBlockView<Label: View>: View {
    let language: String?
    let content: String
    let label: Label

    @State private var showCopied = false
    @State private var isHovered = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var resolvedLanguage: String {
        (language ?? "codigo").lowercased()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 0) {
                Text(resolvedLanguage)
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundStyle(Theme.Colors.textMuted)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .accessibilityLabel("Linguagem: \(resolvedLanguage)")

                Spacer(minLength: 8)

                copyButton
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)

            MaeDivider()

            label
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Theme.Colors.surfaceTertiary)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Metrics.radiusSmall, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Metrics.radiusSmall, style: .continuous)
                .stroke(Theme.Colors.border, lineWidth: 0.5)
        )
    }

    private var copyButton: some View {
        Button(action: copy) {
            HStack(spacing: 4) {
                Image(systemName: showCopied ? "checkmark" : "doc.on.doc")
                    .font(.system(size: 11, weight: .medium))
                Text(showCopied ? "Copiado!" : "Copiar")
                    .font(.system(size: 11, weight: .regular))
            }
            .foregroundStyle(
                showCopied
                    ? Theme.Colors.success
                    : (isHovered ? Theme.Colors.textSecondary : Theme.Colors.textMuted)
            )
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .frame(minHeight: 24)
            .background(
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(isHovered ? Theme.Colors.surfaceHover : Color.clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(reduceMotion ? nil : Theme.Animation.hover) {
                isHovered = hovering
            }
        }
        .accessibilityLabel(showCopied ? "Código copiado" : "Copiar código")
        .accessibilityHint("Copia o conteúdo deste bloco de código para a área de transferência")
    }

    private func copy() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(content, forType: .string)
        withAnimation(reduceMotion ? nil : Theme.Animation.snappy) {
            showCopied = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            withAnimation(reduceMotion ? nil : Theme.Animation.smooth) {
                showCopied = false
            }
        }
    }
}

struct HatMarkdownView: View {
    let markdown: String

    private var trimmedMarkdown: String {
        markdown.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        if trimmedMarkdown.isEmpty {
            EmptyView()
        } else {
            Markdown(markdown)
                .markdownTheme(.hat)
                .tint(Theme.Colors.accentPrimary)
                .textSelection(.enabled)
        }
    }
}
