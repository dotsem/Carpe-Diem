enum RightPanelPresentation {
  overlay,
  docked;

  static RightPanelPresentation fromString(String name) {
    return RightPanelPresentation.values.firstWhere(
      (e) => e.name == name,
      orElse: () => RightPanelPresentation.overlay,
    );
  }
}

enum Absorption {
  replace,
  append;

  static Absorption fromString(String name) {
    return Absorption.values.firstWhere(
      (e) => e.name == name,
      orElse: () => Absorption.replace,
    );
  }
}
