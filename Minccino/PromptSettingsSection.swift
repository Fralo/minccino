import MinccinoCore
import SwiftUI

/// Edits the prompt sent with every polish action (FR-013, FR-014, FR-016).
struct PromptSettingsSection: View {
    @Environment(AppModel.self) private var model
    @State private var draft = ""

    var body: some View {
        Section("Prompt") {
            TextEditor(text: $draft)
                .font(.body)
                .frame(height: 120)
                .accessibilityLabel("Prompt")
            Text("Your selected text is sent after this prompt.")
                .font(.caption)
                .foregroundStyle(.secondary)
            if PolishPrompt(draft) == nil {
                Text("The prompt cannot be empty.")
                    .foregroundStyle(.secondary)
            }
            HStack {
                Button("Reset to Default") {
                    SettingsStore.resetPrompt()
                    model.prompt = .default
                    draft = PolishPrompt.default.text
                }
                .disabled(model.prompt.isDefault)
                Spacer()
                Button("Save") {
                    guard let prompt = PolishPrompt(draft) else { return }
                    SettingsStore.savePrompt(prompt)
                    model.prompt = prompt
                }
                .disabled(PolishPrompt(draft) == nil || draft == model.prompt.text)
            }
        }
        .onAppear { draft = model.prompt.text }
    }
}
