---
name: nix
description: Write or review Nix flakes, NixOS modules, overlays, packages, and dev shells the Isabel Roses way and matching this user's house style. Use whenever the user touches flake.nix, *.nix, nixpkgs.hostPlatform, overlays, mkShell, agenix/sops-nix secrets, or asks about Nix best practices, packaging .debs, or structuring a small Nix flake.
---

# Nix — Isabel rules + house style

Two authorities, in order: (1) Isabel Roses' Nix writing — especially
`im-not-mad-im-disappointed` — for what is correct Nix; (2) this user's
existing flakes (`waveform-nix`, `openchamber-nix`, `nix` fleet flake) for
how *she* likes correct Nix packaged. When they conflict, say so and follow
the house style.

## The non-negotiables (Isabel)

1. **Never pass `system` to `lib.nixosSystem`.** Set `nixpkgs.hostPlatform`
   as a module. The `system` arg is legacy and ignored once
   `hardware-configuration.nix` sets it.
   ```nix
   myGoodHost = nixpkgs.lib.nixosSystem {
     modules = [ ./hardware-configuration.nix { nixpkgs.hostPlatform = "x86_64-linux"; } ];
   };
   ```
2. **Never put `system` in `specialArgs`.** Pass only `inputs`
   (`specialArgs = { inherit inputs; };`) and index other inputs with
   `pkgs.stdenv.hostPlatform.system` inside modules:
   `inputs.nixpkgs-stable.legacyPackages.${pkgs.stdenv.hostPlatform.system}.nil`.
   (`pkgs.system` is Isabel's old spelling — deprecated alias, warns
   `renamed to/replaced by 'stdenv.hostPlatform.system'` as of 26.05.)
3. **Overlays are system-independent.** Key by name (`overlays.default`),
   body uses `prev` only — never close over `pkgs`, never
   `overlays.<system>` / `overlays.<system>.default` / `default.<system>`.
   ```nix
   overlays.default = final: prev: { hello = prev.callPackage ./default.nix { }; };
   # need the system inside? use prev.stdenv.hostPlatform.system, not an arg.
   ```
4. **Don't `import ./module.nix` needlessly.** Expose the path
   (`nixosModules.default = ./module.nix;`) so `imports` loads it. Only
   `import` when passing args: `import ./module.nix { inherit inputs; };`.
5. **Don't `import nixpkgs { }` bare.** Bare import uses impure
   `builtins.currentSystem`. Use `nixpkgs.legacyPackages.${system}`.
   Only `import nixpkgs { inherit system; config.allowUnfree = true; ... }`
   when you need unfree/broken or custom config/overlays.
6. **No flake-utils.** Five-line `forAllSystems` (read
   `references/house-style.md` for the house variant). Only extra input ever
   justified is `systems.url = "github:nix-systems/default"` for overridable
   systems: `nixpkgs.lib.genAttrs (import systems) (...)`.
7. **Derive dev shells from the package, don't duplicate deps.**
   `mainPkg.overrideAttrs (prev: { nativeBuildInputs = [...] ++ prev.nativeBuildInputs or []; })`
   or `inputsFrom`. Env via `env = { ...; }` (not `shellHook` exports),
   `lib.makeLibraryPath` for `LD_LIBRARY_PATH`. `mkShellNoCC` when no C
   toolchain needed. Overlays belong in the flake's package-set import, not
   in `shell.nix`. Ship nix-direnv `.envrc` (`use flake`).
8. **Multi-host builders: one `lib.evalModules` keyed on `class`.**
   Only `modules`, `specialArgs`, `class` args; `modulesPath` via
   `specialArgs`; bake in `networking.hostName`, `nixpkgs.flake.source`,
   `inputs`; pass per-host facts through `_module.args` (`inputs'`/`self'`
   via `withSystem`), not structural `specialArgs`. Darwin branch returns
   `system = eval.config.system.build.toplevel`. Or just consume
   `tgirlcloud/easy-hosts`.
9. **Secrets: paths, never contents.** Never `builtins.readFile` a secret
   (embeds plaintext in the world-readable store). Feed services via
   `environmentFiles = [ config.age.secrets.x.path ]` (agenix) or
   `config.sops.secrets.x.path`, `sops.templates` for mixed files.
   Default to **agenix** (few standalone tokens), graduate to **sops-nix**
   (secret-dense hosts). Rekey on the most-trusted machine
   (`agenix --rekey` needs an existing private key).
10. **Reference service settings through `config`, don't hardcode twice.**
    `let s = config.services.foo.settings; in ... ${s.HOST} ... ${toString s.PORT}`.

Full code for each rule: read `references/isabel-rules.md`.

## The house style (this user)

Formatting, in any Nix file:

- **Pack repeated dotted paths into nested attrsets.** When two or more dotted
  paths share a prefix, write it once as a nested set:
  `services.foo = { enable = true; port = 80; };` — never
  `services.foo.enable = true;` next to `services.foo.port = 80;`.
  A lone leaf stays dotted: `security.rtkit.enable = true;` needs no packing.
- **Prefer lexicographical (`0-9a-z`) order where order doesn't matter** — attrset
  keys, package lists, key lists. Attrset key order never carries semantics; list
  order sometimes does (concatenation order, `mkBefore`/`mkAfter`,
  ordering-sensitive rules), so sort only what order leaves free. `keep-sorted`
  enforces its marked single-line lists; this preference covers everything else.

Small library flakes (`waveform-nix` / `openchamber-nix` template):

- **Input:** github ref:
  `nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";`
- **Thin root:** `flake.nix` is `outputs = inputs: import ./nix inputs;` — all logic in `nix/default.nix`.
- **Systems list** is the single source of truth in `lib/` (`systems = [ "x86_64-linux" "aarch64-linux" ];`),
  `forAllSystems = fn: lib.genAttrs systems (s: fn (pkgsFor s));` where
  `pkgsFor = system: import nixpkgs { inherit system; config.allowUnfree = true; };`
  (unfree comment required) or `nixpkgs.legacyPackages.${system}` when nothing unfree.
- **Platform truth:** `stdenv.hostPlatform.system` everywhere (never bare `pkgs.system`);
  `meta.platforms` on the derivation + `availableOn pkgs.stdenv.hostPlatform` filter in `nix/default.nix`.
- **Packages:** `packages/<name>/package.nix` (destructured args, `callPackage`-injectable, no `with pkgs`)
  + `packages/default.nix` as `pkgs.lib.makeScope pkgs.newScope (self: { ... = self.callPackage ...; })`.
  Public `packages` filtered by `publicNames` + `isUsableOn`; raw scope in `legacyPackages`
  with bookkeeping attrs stripped (`filterAttrs (_: lib.isDerivation)`).
- **Overlays:** `nix/overlay.nix` as `_: prev:` + `prev.callPackage`, with a why-comment. Never reference flake outputs.
- **No `specialArgs` in library flakes.** Modules read an injected set:
  `extpkgs = config._module.args.extpkgs or pkgs;` + throwing `requirePackage` that tells the
  consumer both fixes (apply overlay, or inject `_module.args.extpkgs = inputs.<flake>.legacyPackages.${pkgs.stdenv.hostPlatform.system};`).
  Modules bundle the overlay by *relative import* (`import ../../nix/overlay.nix`), never via flake `self`.
  (`specialArgs = { inherit inputs self; };` is reserved for the host fleet flake.)
- **`versions.nix`** pin file (per-product map); updater scripts in `.github/`.
- **`lib/`** in nixdoc `/** */` style, `lib.makeExtensible`, fail-fast `archOf versions system` (throw on unknown).
- **Formatter/checks/devShell:** `nix/formatter.nix` = `treefmt.withConfig` (nixfmt+deadnix+statix+keep-sorted,
  all from nixpkgs, no extra inputs); `checks.formatting` runs `treefmt --tree-root-file flake.nix --ci`;
  devShell is `mkShellNoCC` + `formatter.runtimeInputs` + `env.DIRENV_LOG_FORMAT = ""`.
  `keep-sorted` markers only on single-line lists. `hydraJobs` as `"${name}-${system}"` attrs. Re-export `lib`.
- **CI depends on it:** `flake-build-action` infers runners from `config.nixpkgs.hostPlatform.system`,
  so `formatter.<system>`, `checks`, and correct `hostPlatform` are load-bearing, not cosmetic.

Skeletons and the `extpkgs`/`requirePackage` pattern: read `references/house-style.md` and copy verbatim. Formatting before/after at the end of the same file.

## Workflow

1. Match the surrounding repo (tarball vs github, `legacyPackages` vs `import`, existing `lib.systems`).
2. New small flake → copy the `waveform-nix` skeleton (`flake.nix` thin root, `nix/default.nix`,
   `packages/default.nix` makeScope, `lib/default.nix`, `versions.nix`, `nix/formatter.nix`).
3. New module → path-exposed output + `extpkgs or pkgs` + `requirePackage` + bundled relative overlay import.
4. New package → `stdenv.mkDerivation`, destructured args, `meta.platforms` + `license`,
   `stdenv.hostPlatform.system` for per-system sources, `dlopen` libs on the wrapper path
   via `wrapProgram --suffix LD_LIBRARY_PATH :` (not `NIX_LDFLAGS` — build-time only,
   invisible to dlopen) for `.deb` unpacks.
5. Verify: `nix flake check` (exercises `checks.formatting`), `nix build .#<name>`,
   `nixfmt` clean, no `system:` arg to `nixosSystem`, no `import nixpkgs {}` without `system`, no flake-utils,
   repeated dotted prefixes packed, order-free lists in `0-9a-z` order.
