import PromptPadCore
import SwiftUI
#if os(macOS)
import AppKit
#endif

/// Bottom-right dustbin. Gray when idle; after a throw it shows a full bin and bounces,
/// the way the classic Mac trash bulged once something was dropped in.
struct DustbinButton: View {
    let isEnabled: Bool
    let action: () -> Void

    @State private var isFull = false
    @State private var bounce = 0
    @State private var wiggle = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button {
            action()
            playThrow()
        } label: {
            Image(systemName: isFull ? "trash.fill" : "trash")
                .font(.system(size: 17, weight: .regular))
                .foregroundStyle(.secondary)
                .symbolEffect(.bounce.down, value: bounce)
                .rotationEffect(.degrees(wiggle ? -12 : 0), anchor: .bottom)
                .frame(width: 38, height: 38)
                .background(.ultraThinMaterial, in: Circle())
                .overlay(Circle().strokeBorder(Color.secondary.opacity(0.18)))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 0.85 : 0.35)
        .help("Clear the page (it is kept in Stashed Notes)")
        .accessibilityLabel("Clear page")
    }

    private func playThrow() {
        // Land after the page has crumpled into the corner.
        DispatchQueue.main.asyncAfter(deadline: .now() + DustbinAnimation.crumpleDuration) {
            TrashSound.play()
            isFull = true
            bounce += 1
            if !reduceMotion {
                withAnimation(.interpolatingSpring(stiffness: 600, damping: 6)) { wiggle = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                    withAnimation(.interpolatingSpring(stiffness: 300, damping: 5)) { wiggle = false }
                }
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + DustbinAnimation.crumpleDuration + 1.4) {
            withAnimation(.easeOut(duration: 0.25)) { isFull = false }
        }
    }
}

enum DustbinAnimation {
    static let crumpleDuration = 0.38
}

/// Shrinks, tilts and fades the page into the bottom-right corner (towards the bin).
struct CrumpleIntoBin: ViewModifier {
    let isCrumpling: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .scaleEffect(isCrumpling && !reduceMotion ? 0.04 : 1, anchor: .bottomTrailing)
            .rotationEffect(.degrees(isCrumpling && !reduceMotion ? 14 : 0), anchor: .bottomTrailing)
            .opacity(isCrumpling ? 0 : 1)
            .blur(radius: isCrumpling && !reduceMotion ? 2 : 0)
    }
}

enum TrashSound {
    /// Finder's own crumple sound, read from the system at runtime (not redistributed).
    private static let finderEmptyTrash =
        "/System/Library/Components/CoreAudio.component/Contents/SharedSupport/SystemSounds/finder/empty trash.aif"

    static func play() {
        #if os(macOS)
        let sound = NSSound(contentsOfFile: finderEmptyTrash, byReference: true) ?? NSSound(named: "Pop")
        sound?.play()
        #endif
    }
}

/// Top-bar menu listing stashed notes; choosing one swaps it back into the editor.
struct StashMenu: View {
    let notes: [StashedNote]
    let stashDirectory: URL?
    let onRestore: (StashedNote) -> Void

    var body: some View {
        Menu {
            if notes.isEmpty {
                Text("No stashed notes yet")
            } else {
                Section("Restore to page") {
                    ForEach(notes.prefix(20)) { note in
                        Button("\(Self.dateFormatter.string(from: note.date)) — \(note.title.isEmpty ? "Untitled" : note.title)") {
                            onRestore(note)
                        }
                    }
                }
            }
            #if os(macOS)
            if let stashDirectory {
                Divider()
                Button("Show All in Finder") {
                    NSWorkspace.shared.activateFileViewerSelecting([stashDirectory])
                }
            }
            #endif
        } label: {
            NavbarLabel(title: "Stashed", systemImage: "archivebox", showsMenuIndicator: true)
        }
        .navbarMenuStyle()
        .help("Stashed notes — earlier pages, kept out of sight")
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        formatter.doesRelativeDateFormatting = true
        return formatter
    }()
}
