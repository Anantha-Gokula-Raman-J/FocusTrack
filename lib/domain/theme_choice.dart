/// The Appearance choice (settings.md). Stored in the JSON as the additive
/// v1 key `themeMode` using [name]: "system" | "light" | "dark".
enum ThemeChoice {
  system,
  light,
  dark;

  /// Tolerant read: absent, unknown or non-string values are [system], so an
  /// older or newer file never fails to load because of this key.
  static ThemeChoice parse(Object? value) => ThemeChoice.values.firstWhere(
    (choice) => choice.name == value,
    orElse: () => ThemeChoice.system,
  );
}
