import PromptPadCore
import SwiftUI

/// Navbar items are icon-only SF Symbols; the title becomes the tooltip and VoiceOver label.
/// Menus are drawn in SwiftUI so the symbol size applies (AppKit menu styles ignore it).
enum NavbarStyle {
    static let iconFont = Font.system(size: PromptPadStyle.navbarIconSize, weight: .light)
}

struct NavbarLabel: View {
    let title: String
    let systemImage: String
    var showsMenuIndicator = false

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: systemImage)
                .font(NavbarStyle.iconFont)
                .frame(minWidth: 26, minHeight: 26)
            if showsMenuIndicator {
                Image(systemName: "chevron.down")
                    .font(.system(size: 8, weight: .semibold))
            }
        }
        .foregroundStyle(.secondary)
        .contentShape(Rectangle())
        .help(title)
        .accessibilityLabel(title)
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

/// Edit / Preview switch as two symbols (replaces the system segmented control).
struct DisplayModeToggle: View {
    @Binding var mode: EditorDisplayMode

    var body: some View {
        HStack(spacing: 2) {
            ForEach(EditorDisplayMode.allCases) { option in
                Button {
                    mode = option
                } label: {
                    Image(systemName: option.systemImage)
                        .font(NavbarStyle.iconFont)
                        .foregroundStyle(option == mode ? .primary : .secondary)
                        .frame(width: 34, height: 28)
                        .background {
                            if option == mode {
                                RoundedRectangle(cornerRadius: 5)
                                    .fill(Color.primary.opacity(0.08))
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(option.title)
                .accessibilityLabel(option.title)
                .accessibilityAddTraits(option == mode ? .isSelected : [])
            }
        }
        .padding(2)
        .background(RoundedRectangle(cornerRadius: 7).strokeBorder(Color.secondary.opacity(0.25)))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Editor mode")
    }
}

private extension EditorDisplayMode {
    var systemImage: String {
        switch self {
        case .edit: return "pencil"
        case .preview: return "eye"
        }
    }
}
