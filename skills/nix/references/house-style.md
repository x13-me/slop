# House style — small-flake template (waveform-nix / openchamber-nix)

Copy these skeletons verbatim for new small flakes. Fleet flake (`nix/`)
differs deliberately (github refs, `specialArgs = { inherit inputs self; }`,
global `allowUnfree`) — match the file you are in.

## flake.nix (thin root)

```nix
# Thin flake root: all outputs live in `./nix` (see `nix/default.nix`).
{
  description = "Tracktion Download Manager and Waveform Free on Nix";

  inputs = {
    # github ref: correct git-rev pinning, changelog tooling, fleet consistency.
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs = inputs: import ./nix inputs;
}
```

## nix/default.nix (all outputs)

```nix
# Main flake outputs (imported by the thin `flake.nix`).
# Small-flake layout, no flake-parts/flake-utils/haumea:
# `forAllSystems` is just `lib.genAttrs` over `legacyPackages`.
{ nixpkgs, ... }:

let
  inherit (nixpkgs) lib;
  myLib = import ../lib { inherit lib; };
  inherit (myLib) systems;

  # Unfree set on the package set itself when upstream ships no free artifact
  # (an allowUnfreePredicate list would need editing per product added).
  # Nothing unfree? Use `nixpkgs.legacyPackages.${s}` directly instead.
  pkgsFor = system: import nixpkgs { inherit system; config.allowUnfree = true; };
  forAllSystems = fn: lib.genAttrs systems (s: fn (pkgsFor s));

  scopeFor = pkgs: import ../packages { inherit pkgs; };
  publicNames = [
    # keep-sorted start
    "my-package"
    # keep-sorted end
  ];
  isUsableOn = pkgs: _: pkg:
    lib.isDerivation pkg
    && !(pkg.meta.broken or false)
    && lib.meta.availableOn pkgs.stdenv.hostPlatform pkg;
  packages = forAllSystems (pkgs:
    let scope = scopeFor pkgs;
    in lib.filterAttrs (isUsableOn pkgs) (lib.getAttrs publicNames scope));
  formatterFor = pkgs: pkgs.callPackage ./formatter.nix { };
  legacyPackages = forAllSystems (pkgs: lib.filterAttrs (_: lib.isDerivation) (scopeFor pkgs));
in
{
  inherit packages;
  apps = forAllSystems (pkgs:
    let
      built = packages.${pkgs.stdenv.hostPlatform.system};
      mkApp = name: { type = "app"; program = "${built.${name}}/bin/${name}"; };
      defaultName = lib.findFirst (name: built ? ${name}) publicNames;
    in
    lib.mapAttrs (name: _: mkApp name) built // lib.optionalAttrs (defaultName != null) {
      default = mkApp defaultName;
    });
  devShells = forAllSystems (pkgs:
    let formatter = formatterFor pkgs; in {
      default = pkgs.mkShellNoCC {
        packages = [ pkgs.git ] ++ formatter.runtimeInputs;
        env.DIRENV_LOG_FORMAT = "";
      };
    });
  checks = forAllSystems (pkgs:
    let formatter = formatterFor pkgs; in {
      formatting = pkgs.runCommandLocal "my-flake-formatting-check" {
        src = lib.cleanSource ../.;
        nativeBuildInputs = [ formatter ];
      } ''
        cd "$src"
        treefmt --tree-root-file flake.nix --ci
        touch "$out"
      '';
    });
  formatter = forAllSystems formatterFor;
  hydraJobs =
    let
      jobsFor = system:
        let
          available = packages.${system};
          present = lib.filter (name: available ? ${name}) publicNames;
        in
        map (name: lib.nameValuePair "${name}-${system}" available.${name}) present;
    in
    lib.listToAttrs (lib.concatMap jobsFor systems);
  lib = myLib;
}
```

## packages/default.nix (makeScope)

```nix
pkgs: pkgs.lib.makeScope pkgs.newScope (self: {
  my-package = self.callPackage ./my-package/package.nix { };
  # shared internal sources stay in scope but out of `publicNames`,
  # so they land in legacyPackages only:
  # builtSource = self.callPackage ./built-source/package.nix { };
})
```

## lib/default.nix (nixdoc, extensible)

```nix
{ lib }:
lib.makeExtensible (_final: {
  /**
    Nix systems this flake builds for.
    Single source of truth: `nix/default.nix` derives `forAllSystems` from this list.
  */
  systems = [ "x86_64-linux" "aarch64-linux" ];

  /**
    Map a Nix system to the arch token upstream uses in artifact filenames.
    Fails fast on unknown systems so a bad matrix entry errors at eval time.
  */
  archOf = versions: system:
    versions.systems.${system}.arch or (throw "my-flake: no arch mapping for system ${system}");
})
```

## nix/overlay.nix (composable)

```nix
# System-independent on purpose: `prev.callPackage` only, never flake outputs.
_: prev: {
  my-package = prev.callPackage ../packages/my-package/package.nix { };
}
```

## Module pattern (no specialArgs, extpkgs injection)

```nix
# modules/nixos/default.nix
{ config, lib, pkgs, ... }:
let
  # Read via `config._module.args`, not an `@args` capture, so consumers can
  # inject a package set without touching specialArgs.
  extpkgs = config._module.args.extpkgs or pkgs;
  requirePackage = extpkgs.callPackage ../../packages/my-package/require.nix { inherit lib; }
    or (throw ''
      my-flake: no package set. Either apply the overlay
      (`nixpkgs.overlays = [ (import ../../nix/overlay.nix) ];`)
      or inject one:
        _module.args.extpkgs = inputs.my-flake.legacyPackages.${pkgs.stdenv.hostPlatform.system};
    '');
in
{
  # Bundle the overlay by relative import (not via flake `self`) so one
  # module import suffices and no cycle is possible:
  nixpkgs.overlays = [ (import ../../nix/overlay.nix) ];
  # ... options + config using requirePackage / extpkgs ...
}
```

Outputs: `nixosModules = { default; my-module; };`,
`homeManagerModules = { default; };` (+ `homeModules` compat alias if needed).

## versions.nix (pin file)

```nix
{
  my-package = {
    version = "1.2.3";
    systems = {
      x86_64-linux = { arch = "amd64"; deb = "<sri-hash>"; url = "https://..."; };
      aarch64-linux = { arch = "arm64"; deb = "<sri-hash>"; };
    };
  };
}
```

Updater scripts live in `.github/`.

## Package head (deb-unpack idiom)

Destructured args only; `system = stdenv.hostPlatform.system;` for per-system
sources; `meta.platforms` + `license`; `dlopen`ed libs on the wrapper's
`LD_LIBRARY_PATH` via `--suffix` (keeps user entries first), never plain RPATH
(`NIX_LDFLAGS` is build-time only — ld.so/dlopen never read it):

```nix
{ lib, stdenv, fetchurl, dpkg, autoPatchelfHook, makeWrapper, alsa-lib, freetype, curl, gtk3, xorg }:
let
  versions = import ../../versions.nix;
  release = versions.my-package;
  system = stdenv.hostPlatform.system;
  dlopenLibs = [ curl gtk3 xorg.libX11 ];
in
stdenv.mkDerivation {
  pname = "my-package";
  inherit (release) version;
  src = fetchurl { url = release.url; hash = release.systems.${system}.deb; };
  nativeBuildInputs = [ autoPatchelfHook dpkg makeWrapper ];
  propagatedBuildInputs = [ alsa-lib freetype ] ++ dlopenLibs;
  dontConfigure = true;
  dontBuild = true;
  installPhase = ''
    runHook preInstall
    mkdir -p unpacked
    dpkg-deb --fsys-tarfile "$src" | tar -x -C unpacked
    install -Dm755 unpacked/usr/bin/my-package $out/bin/my-package
    # dlopen resolves libs via LD_LIBRARY_PATH; NIX_LDFLAGS is build-time only.
    wrapProgram $out/bin/my-package \
      --suffix LD_LIBRARY_PATH : "${lib.makeLibraryPath dlopenLibs}"
    runHook postInstall
  '';
  meta = {
    description = "...";
    homepage = "https://...";
    license = lib.licenses.unfree;
    mainProgram = "my-package";
    platforms = [ "x86_64-linux" ];
  };
}
```

## Formatting (packing and ordering)

Two preferences for any Nix file — module bodies, host configs, packages:

```nix
# BAD — repeated dotted prefixes, unsorted keys and lists
{
  services.grafana.enable = true;
  services.grafana.settings.server.domain = "grafana.x13.me";
  environment.systemPackages = [ pkgs.vlc pkgs.git pkgs.hello ];
}

# GOOD — prefix packed once, keys and order-free lists lexicographical (0-9a-z)
{
  environment.systemPackages = [
    pkgs.git
    pkgs.hello
    pkgs.vlc
  ];
  services.grafana = {
    enable = true;
    settings.server.domain = "grafana.x13.me"; # lone sub-leaf: dotted is fine
  };
}
```

- Pack any prefix two or more dotted paths share; a single leaf needs no
  packing (`security.rtkit.enable = true;`).
- `0-9a-z` means digits before letters. Attrset key order never carries
  semantics; list order sometimes does (concatenation order, `mkBefore`/`mkAfter`,
  ordering-sensitive rules) — order those for meaning, not alphabet.
- `keep-sorted` enforces the marked single-line lists (see `nix/formatter.nix`);
  this preference covers everything it doesn't mark.
