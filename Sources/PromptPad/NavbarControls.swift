import PromptPadCore
import SwiftUI

/// Navbar typography: every word in the top bar uses the editor's serif, so the chrome reads
/// as part of the page. AppKit-backed styles (segmented pickers, borderless menus) ignore custom
/// fonts, so these controls are drawn in SwiftUI.
enum NavbarStyle {
    static let font = Font.custom(PromptPadStyle.editorFontName, size: PromptPadStyle.navbarFontSize)
    static let iconFont = Font.system(size: PromptPadStyle.navbarFontSize - 2)
}

struct NavbarLabel: View {
    let title: String
    let systemImage: String
    var showsMenuIndicator = false

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: systemImage)
                .font(NavbarStyle.iconFont)
            Text(title)
                .font(NavbarStyle.font)
            if showsMenuIndicator {
                Image(systemName: "chevron.down")
                    .font(.system(size: 8, weight: .semibold))
            }
        }
        .foregroundStyle(.secondary)
        .contentShape(Rectangle())
    }
}

extension View {
    /// Menu whose label is drawn by SwiftUI (so `NavbarLabel`'s font is honoured).
    func navbarMenuStyle() -> some View {
        self
            .menuStyle(.button)
            .buttonStyle(.plain)
            .menuIndicator(.hidden)
            .fixedSize()
    }
}

/// Edit / Preview switch in the navbar font (replaces the system segmented control).
struct DisplayModeToggle: View {
    @Binding var mode: EditorDisplayMode

    var body: some View {
        HStack(spacing: 2) {
            ForEach(EditorDisplayMode.allCases) { option in
                Button {
                    mode = option
                } label: {
                    Text(option.title)
                        .font(NavbarStyle.font)
                        .foregroundStyle(option == mode ? .primary : .secondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 3)
                        .background {
                            if option == mode {
                                RoundedRectangle(cornerRadius: 5)
                                    .fill(Color.primary.opacity(0.08))
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(option == mode ? .isSelected : [])
            }
        }
        .padding(2)
        .background(RoundedRectangle(cornerRadius: 7).strokeBorder(Color.secondary.opacity(0.25)))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Editor mode")
    }
}
