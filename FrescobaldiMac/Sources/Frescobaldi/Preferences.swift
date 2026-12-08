import AppKit
import FrescobaldiCore

/// UserDefaults keys and typed accessors. SwiftUI settings use the same keys
/// with @AppStorage.
enum Preferences {
    enum Key {
        static let lilypondPath = "lilypondPath"
        static let engraveOnSave = "engraveOnSave"
        static let editorFontSize = "editorFontSize"
        static let indentWidth = "indentWidth"
        static let showLineNumbers = "showLineNumbers"
        static let claudeAccess = "claudeAccess"
        static let editorFontName = "editorFontName"
        static let lightTheme = "lightTheme"
        static let darkTheme = "darkTheme"
        static let editorLineSpacing = "editorLineSpacing"
    }

    /// Cascadia Code if it's installed (it has coding ligatures; Cascadia Mono
    /// doesn't), otherwise the system's monospaced font.
    static let defaultFontName = "Cascadia Code"
    static let defaultLightTheme = "ivory"
    static let defaultDarkTheme = "charcoal"

    static func registerDefaults() {
        UserDefaults.standard.register(defaults: [
            Key.lilypondPath: "",
            Key.engraveOnSave: false,
            Key.editorFontSize: 13.0,
            Key.indentWidth: 2,
            Key.showLineNumbers: true,
            Key.claudeAccess: true,
            Key.editorFontName: defaultFontName,
            Key.lightTheme: defaultLightTheme,
            Key.darkTheme: defaultDarkTheme,
            Key.editorLineSpacing: 1.0,
        ])
    }

    static var lilypondPath: String { UserDefaults.standard.string(forKey: Key.lilypondPath) ?? "" }
    static var engraveOnSave: Bool { UserDefaults.standard.bool(forKey: Key.engraveOnSave) }
    static var indentWidth: Int { max(1, min(8, UserDefaults.standard.integer(forKey: Key.indentWidth))) }
    static var showLineNumbers: Bool { UserDefaults.standard.bool(forKey: Key.showLineNumbers) }
    /// Let frescobaldi-mcp (Claude) read and edit open documents.
    static var claudeAccess: Bool { UserDefaults.standard.bool(forKey: Key.claudeAccess) }

    /// Theme ids for light and dark mode (see ThemeStore).
    static var lightThemeID: String { UserDefaults.standard.string(forKey: Key.lightTheme) ?? defaultLightTheme }
    static var darkThemeID: String { UserDefaults.standard.string(forKey: Key.darkTheme) ?? defaultDarkTheme }

    /// The editor font family ("" = the system's monospaced font).
    static var editorFontName: String { UserDefaults.standard.string(forKey: Key.editorFontName) ?? "" }

    /// The height of a line of code in the editor, as a multiple of the font's own: 1 is set solid.
    static var editorLineSpacing: Double {
        let stored = UserDefaults.standard.double(forKey: Key.editorLineSpacing)
        return stored >= 1 ? min(stored, 2) : 1
    }

    static var editorFont: NSFont {
        let stored = UserDefaults.standard.double(forKey: Key.editorFontSize)
        let size = CGFloat(stored > 4 ? stored : 13)
        let family = editorFontName
        if !family.isEmpty,
           let font = NSFontManager.shared.font(withFamily: family, traits: [], weight: 5, size: size) {
            return font
        }
        return NSFont.monospacedSystemFont(ofSize: size, weight: .regular)
    }

    /// Installed fixed-pitch font families, for the font setting.
    static func monospacedFontFamilies() -> [String] {
        NSFontManager.shared.availableFontFamilies.filter { family in
            // The bundled writer's face is fixed-pitch, though its Latin subset no longer says so.
            if family == WriterLook.fontFamily { return true }
            guard !family.hasPrefix("."),
                  let font = NSFontManager.shared.font(withFamily: family, traits: [], weight: 5, size: 13)
            else { return false }
            return font.isFixedPitch || font.fontDescriptor.symbolicTraits.contains(.monoSpace)
        }
    }

    /// The LilyPond executable from the setting or the standard locations.
    static func lilypond() -> URL? {
        LilyPondLocator.locate(userSetting: lilypondPath)
    }

    static let didChange = Notification.Name("FrescobaldiPreferencesDidChange")
}

/// Where the bundled resources are. In the app bundle they're in
/// Contents/Resources; with `swift run` they're found next to the package.
enum AppResources {
    static var root: URL {
        if let resources = Bundle.main.resourceURL,
           FileManager.default.fileExists(atPath: resources.appendingPathComponent("Templates").path) {
            return resources
        }
        // Development: .build/<config>/Frescobaldi → package root/Resources
        var url = Bundle.main.executableURL ?? URL(fileURLWithPath: CommandLine.arguments[0])
        for _ in 0..<6 {
            url.deleteLastPathComponent()
            let candidate = url.appendingPathComponent("Resources")
            if FileManager.default.fileExists(atPath: candidate.appendingPathComponent("Templates").path) {
                return candidate
            }
        }
        return Bundle.main.bundleURL
    }

    static var templates: URL { root.appendingPathComponent("Templates", isDirectory: true) }

    /// piano-tables.ily, which Insert Piano Table and the New Score
    /// wizard copy into projects.
    static var pianoTables: URL? {
        let url = root.appendingPathComponent("LilyPond/piano-tables.ily")
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    /// The settings file that makes objects in the preview draggable
    /// (Resources/LilyPond/fmac-edit.ly), for preview engraves with
    /// LilyPond 2.24 or later. Nil if it's missing.
    static var adjustSettings: URL? {
        let url = root.appendingPathComponent("LilyPond/fmac-edit.ly")
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        if let version = AppDelegate.shared.lilypondVersion, version < LilyPondVersion(2, 24, 0) { return nil }
        return url
    }

    /// python-ly and the driver script.
    static var pythonLyTool: PythonLyTool? {
        guard let python = PythonLyTool.findPython() else { return nil }
        let bundled = root.appendingPathComponent("python", isDirectory: true)
        let driver = bundled.appendingPathComponent("fmac_lytool.py")
        var lyDir = bundled
        if !FileManager.default.fileExists(atPath: lyDir.appendingPathComponent("ly/__init__.py").path) {
            // Development: python-ly downloaded by scripts/build-app.sh, or $PYTHON_LY_DIR.
            if let env = ProcessInfo.processInfo.environment["PYTHON_LY_DIR"] {
                lyDir = URL(fileURLWithPath: env)
            } else {
                lyDir = root.deletingLastPathComponent().appendingPathComponent("build/python")
            }
        }
        guard FileManager.default.fileExists(atPath: driver.path),
              FileManager.default.fileExists(atPath: lyDir.appendingPathComponent("ly/__init__.py").path) else {
            return nil
        }
        return PythonLyTool(pythonLyDirectory: lyDir, driverScript: driver, python: python)
    }

    /// The General MIDI sound bank that ships with macOS.
    static let soundBank = URL(fileURLWithPath:
        "/System/Library/Components/CoreAudio.component/Contents/Resources/gs_instruments.dls")
}
