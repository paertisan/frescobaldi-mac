import AppKit
import CoreText
import FrescobaldiCore

/// The writer's look: the editor set like a typescript, after iA Writer and
/// the writing mode of the Lattice LaTeX editor this app's scores are music
/// examples for. One face (iA Writer Mono), open lines, a page of one quiet
/// neutral with the notes in the plainest ink, and a single blue for the
/// insertion point. The code stays code and the preview stays beside it; only
/// the typography and the colors change.
///
/// It is three ordinary settings (font, line spacing, the light and dark
/// themes) set together by View > Use the Writer Look, each still its own in
/// Settings > Editor.
enum WriterLook {
    /// The family the bundled face registers as.
    static let fontFamily = "iA Writer Mono S"
    static let lineSpacing = 1.5

    /// The bundled faces (Resources/Fonts: iA Writer Mono, OFL-1.1, its
    /// Latin subset), for this process only: nothing is installed on the Mac.
    static func registerFonts() {
        let folder = AppResources.root.appendingPathComponent("Fonts", isDirectory: true)
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        for file in files where file.pathExtension.lowercased() == "ttf" {
            CTFontManagerRegisterFontsForURL(file as CFURL, .process, nil)
        }
    }

    /// Whether the bundled face is there to use.
    static var fontAvailable: Bool {
        NSFontManager.shared.font(withFamily: fontFamily, traits: [], weight: 5, size: 13) != nil
    }

    /// Whether the settings are the look's already.
    static var isOn: Bool {
        Preferences.lightThemeID == EditorTheme.writerLight.id && Preferences.darkThemeID == EditorTheme.writerDark.id
            && Preferences.editorFontName == fontFamily && Preferences.editorLineSpacing == lineSpacing
    }

    /// Set the font, the line spacing and both themes to the look.
    static func apply() {
        let defaults = UserDefaults.standard
        if fontAvailable { defaults.set(fontFamily, forKey: Preferences.Key.editorFontName) }
        defaults.set(lineSpacing, forKey: Preferences.Key.editorLineSpacing)
        defaults.set(EditorTheme.writerLight.id, forKey: Preferences.Key.lightTheme)
        defaults.set(EditorTheme.writerDark.id, forKey: Preferences.Key.darkTheme)
        NotificationCenter.default.post(name: Preferences.didChange, object: nil)
    }
}

extension EditorTheme {
    /// Writer Light and Writer Dark: one neutral page, the notes in the text
    /// color, and everything LilyPond adds around them a step back in three
    /// quiet hues. No line is highlighted; the insertion point is the one
    /// bright thing on the page.
    private static func writer(id: String, name: String, dark: Bool, background: UInt32, chrome: UInt32,
                               selection: UInt32, text: UInt32, muted: UInt32, faint: UInt32, caret: UInt32,
                               accent: UInt32, slate: UInt32, sage: UInt32, umber: UInt32) -> EditorTheme {
        let muted = hex(muted), faint = hex(faint), slate = hex(slate), sage = hex(sage), umber = hex(umber)
        return EditorTheme(
            id: id, name: name, collection: "Built-in", isDark: dark, background: hex(background), foreground: hex(text),
            insertionPoint: hex(caret), selection: hex(selection), selectionForeground: nil, currentLine: nil,
            gutterText: faint, gutterCurrentText: muted, gutterBackground: nil, chrome: hex(chrome),
            tokenColors: [
                .comment: faint, .string: sage, .keyword: slate, .command: slate,
                .dynamic: umber, .articulation: umber, .spanner: muted,
                .rest: muted, .duration: muted, .number: muted, .scheme: umber,
                .delimiter: muted, .barCheck: faint, .variable: slate,
                .contextName: slate, .property: slate, .markupText: sage, .lyricText: sage,
            ],
            accent: hex(accent))
    }

    static let writerLight = writer(
        id: "writer-light", name: "Writer Light", dark: false, background: 0xF7F7F5, chrome: 0xEFEFEC,
        selection: 0xCDE9F6, text: 0x1A1A1A, muted: 0x77777A, faint: 0xA3A3A6, caret: 0x15BDEC, accent: 0x0E8FB8,
        slate: 0x3F6680, sage: 0x56704A, umber: 0x8A6234)

    static let writerDark = writer(
        id: "writer-dark", name: "Writer Dark", dark: true, background: 0x1B1B1C, chrome: 0x151516,
        selection: 0x1E4656, text: 0xE6E6E3, muted: 0x9A9A9C, faint: 0x6C6C70, caret: 0x15BDEC, accent: 0x3FC3EA,
        slate: 0x8DB6D0, sage: 0xA4B894, umber: 0xCDA670)
}
