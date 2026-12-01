import KeyboardShortcuts

extension KeyboardShortcuts.Name {
    /// Default ⌥⌘P, bisa diubah di Settings.
    static let togglePet = Self("togglePet", default: .init(.p, modifiers: [.option, .command]))
}
