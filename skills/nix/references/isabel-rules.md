# Isabel Roses — Nix rules with code

Source posts (isabelroses.com/blog): `im-not-mad-im-disappointed` (9 Jan 2025 —
the rule-dense core), `custom-lib-nixossystem` (7 Feb 2025 → easy-hosts),
`nix-shells` / Dev dependencies (7 Jun 2024), `experimenting-with-nix`
(25 May 2024), `nixos-and-secrets` (8 May 2026), `nix-pds-guide` (4 Nov 2025).
Repos: `tgirlcloud/easy-hosts` (flake-parts module), `isabelroses/dotfiles`
(sops-nix in use).

## 1. `nixpkgs.hostPlatform`, never `system`

```nix
# BAD — legacy input, ignored once hardware-configuration.nix sets it
myBadHost = nixpkgs.lib.nixosSystem {
  system = "x86_64-linux";
  modules = [ ./hardware-configuration.nix ];
};
# GOOD
myGoodHost = nixpkgs.lib.nixosSystem {
  modules = [ ./hardware-configuration.nix { nixpkgs.hostPlatform = "x86_64-linux"; } ];
};
```

Never add `system` to `specialArgs` either. Pass `inputs`, index with
`pkgs.stdenv.hostPlatform.system` (Isabel wrote `pkgs.system`; that alias
warns `renamed to/replaced by 'stdenv.hostPlatform.system'` as of 26.05):

```nix
outputs = { nixpkgs, ... } @ inputs: {
  nixosConfigurations.mySystem = nixpkgs.lib.nixosSystem {
    specialArgs = { inherit inputs; }; # do NOT add `system`
    modules = [
      ({ pkgs, inputs, ... }: {
        nixpkgs.hostPlatform = "x86_64-linux";
        environment.systemPackages = [
          inputs.nixpkgs-stable.legacyPackages.${pkgs.stdenv.hostPlatform.system}.nil
        ];
      })
    ];
  };
};
```

## 2. System-independent overlays

`overlays.x86_64-linux`, `overlays.x86_64-linux.default`,
`default.x86_64-linux` are all wrong. Correct:

```nix
{
  outputs = inputs: {
    overlays.default = final: prev: {
      hello = prev.callPackage ./default.nix { };
    };
  };
}
```

Uses `prev` (never closed-over `pkgs`). Need the system inside? `prev.stdenv.hostPlatform.system`.

## 3. Module exposure

```nix
# BAD — wasteful eval
outputs = inputs: { nixosModules.default = import ./module.nix; };
# GOOD — path, loaded by `imports`
outputs = inputs: {
  nixosModules = {
    noImport = ./module.nix;
    importWithArgs = import ./module.nix { inherit inputs; }; # only to pass args
  };
};
```

## 4. `legacyPackages` over `import nixpkgs`

```nix
# BAD — bare import uses impure builtins.currentSystem
outputs = { nixpkgs, ... }: let pkgs = import nixpkgs { }; in { /* ... */ };
# GOOD
outputs = { nixpkgs, ... }: let
  system = "aarch64-linux";
  pkgs = nixpkgs.legacyPackages.${system};
in {
  packages.${system}.default = pkgs.callPackage ./default.nix { };
};
# GOOD forAllSystems
outputs = { nixpkgs, ... }: let
  forAllSystems = function:
    nixpkgs.lib.genAttrs nixpkgs.lib.systems.flakeExposed
      (system: function nixpkgs.legacyPackages.${system});
in {
  packages = forAllSystems (pkgs: { default = pkgs.callPackage ./default.nix { }; });
};
# Unfree/broken variant — the ONLY case for import:
forAllSystems = function:
  nixpkgs.lib.genAttrs nixpkgs.lib.systems.flakeExposed
    (system: function (import nixpkgs { inherit system; config.allowUnfree = true; }));
```

## 5. No flake-utils; overridable systems via nix-systems

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    systems.url = "github:nix-systems/default";
  };
  outputs = { nixpkgs, systems, ... }: let
    forAllSystems = function:
      nixpkgs.lib.genAttrs (import systems)
        (system: function nixpkgs.legacyPackages.${system});
  in {
    packages = forAllSystems (pkgs: { default = pkgs.callPackage ./default.nix { }; });
    overlays.default = final: prev: { hello = prev.callPackage ./default.nix { }; };
  };
}
```

## 6. Dev shells derive from the package

```nix
# flake.nix drives both outputs from one forAllSystems
packages = forAllSystems (pkgs: { default = pkgs.callPackage ./default.nix { }; });
devShells = forAllSystems (pkgs: { default = pkgs.callPackage ./shell.nix { }; });
```

```nix
# shell.nix — derive, don't duplicate
{ clippy, rustfmt, callPackage, rust-analyzer, lib, libglvnd }:
let mainPkg = callPackage ./default.nix { }; in
mainPkg.overrideAttrs (prev: {
  nativeBuildInputs = [ clippy rustfmt rust-analyzer ] ++ (prev.nativeBuildInputs or [ ]);
  # env vars as data, not shellHook exports; no default.nix? mkShell { packages = [...]; inputsFrom = [...]; }
  env = {
    RUSTFLAGS = "-lEGL -lwayland-client";
    LD_LIBRARY_PATH = lib.makeLibraryPath [ libglvnd ];
  };
})
```

`mkShellNoCC` when no C toolchain needed. Overlays live in the flake's
package-set import. Templates: `templates.<name> = { path = ./comfy; description = ...; };`.
nix-direnv `.envrc`: `if has nix_direnv_version; then use flake fi`.

## 7. Custom `lib.nixosSystem` (→ easy-hosts)

```nix
{ inputs, lib ? inputs.nixpkgs.lib, ... }:
{ modules ? [ ], specialArgs ? { }, class ? "nixos", }:
let
  modulesPath = "${inputs.nixpkgs}/nixos/modules";
  baseModules = import "${modulesPath}/module-list.nix";
in
lib.evalModules {
  inherit class;
  specialArgs = { inherit inputs modulesPath; } // specialArgs;
  modules = baseModules ++ modules ++ [
    { config._module.args = { inherit baseModules modules; }; }
  ];
}
```

Plus: bake in `networking.hostName = name`,
`nixpkgs.flake.source = inputs.nixpkgs.outPath`; flake-parts-style
`inputs'` via `withSystem`
(`inputs'.foo.packages.bar` instead of
`inputs.foo.packages.${pkgs.stdenv.hostPlatform.system}.bar`);
darwin branch returns `system = eval.config.system.build.toplevel`.
Read order for reimplementing: nixpkgs `flake.nix` →
`nixos/lib/eval-config.nix` → `eval-config-minimal.nix` → `lib/modules.nix`.

## 8. Secrets (agenix default, sops-nix at scale)

```nix
# NEVER: password = builtins.readFile ./secret;  # lands in world-readable store
# agenix host config
{ age.secrets.pds = { file = ./pds.age; mode = "600"; owner = "pds"; group = "pds"; }; }
# sops-nix host config
{ sops = {
    defaultSopsFile = ./secrets/shush.yaml;
    age.sshKeyPaths = [ "/etc/ssh/ssh_host_ed25519_key" ];
    secrets."hello" = { owner = "isabel"; group = "users"; mode = "0400"; };
};}
# consume by PATH in both cases
{ config, ... }: {
  services.bluesky-pds = {
    enable = true;
    environmentFiles = [ config.age.secrets.pds.path ]; # or config.sops.secrets.pds.path
    settings = { PDS_PORT = 3000; PDS_HOSTNAME = "example.com"; };
  };
}
# sops templates for mixed secret/plaintext files
{ config, ... }: {
  sops.templates."mailserver.env".content = ''
    SMTP_USER=isabel
    SMTP_PASSWORD=${config.sops.placeholder."mailserver/smtp_password"}
  '';
}
```

`secrets.nix` (agenix recipients): `"secret1.age".publicKeys = [ isabel host1 ];`.
Decision rule: handful of standalone tokens → agenix; secret-dense hosts
(mail server) → sops-nix (one file scales). Rekey on the trusted machine
(`agenix --rekey` needs an existing private key). PQ age keys:
`age-keygen -pq -o key.txt` (age ≥ 1.3.0).

## 9. Reference settings through `config`

```nix
{ config, ... }: let s = config.services.bluesky-pds.settings; in {
  services.nginx.virtualHosts.${s.PDS_HOSTNAME} = {
    serverAliases = [ ".${s.PDS_HOSTNAME}" ];
    locations."/".proxyPass = "http://127.0.0.1:${toString s.PDS_PORT}";
  };
}
```
