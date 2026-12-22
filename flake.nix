{
  description = "Carpe Diem dev shell";

  # why: flake.lock pins the exact Flutter; keep environment.flutter in pubspec.yaml in sync (CI reads it)
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

  outputs =
    { nixpkgs, ... }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShellNoCC {
          packages = [
            pkgs.flutter347
            pkgs.just
            pkgs.lefthook
            # why: macOS openrsync ignores --chmod, so flutter < 3.50 copies FlutterMacOS read-only and lipo fails
            pkgs.rsync
          ];
        };
      });
    };
}
