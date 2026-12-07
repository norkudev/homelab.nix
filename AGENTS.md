# AGENTS.md

Rules for AI assistants working in this repository. Read before editing.

## Architecture

This flake is built on [flake-parts](https://github.com/hercules-ci/flake-parts)
and [import-tree](https://github.com/denful/import-tree): there is a single
module system for the whole flake, and **every `.nix` file under `modules/` is
a top-level module** of that system: `flake.nix` feeds `./modules` to
`inputs.import-tree`, which recursively imports every one of them.

The structure is feature-centric and bottom-up: each `.nix` file under
`modules/` is a *feature module* (flake class), the aspects it publishes
live in the flake-parts module library —
`flake.modules.nixos.<...>` for the NixOS side and
`flake.modules.homeManager.<...>` for the home-manager side — and hosts list
the aspects they consume in `imports` instead of nesting features via
`imports` in feature files. See the Design section below.

The `modules/` tree is organized by domain:

- **`base.nix`** (top-level, alongside `nixpkgs.nix`) — the shared base
  config every host needs (nix, nixpkgs, base packages, fonts, boot,
  networking, locale, maintenance, the default shell). It is shared
  infrastructure, not an opt-in feature, but it is consumed like any other
  aspect: every host file lists `base` in its `imports`. Values a host may
  legitimately override (time zone, kernel, host platform, package set) are
  `lib.mkDefault`, so a plain assignment in the host file wins.
- **`hosts/`** — one file per machine (`hosts/<host>.nix`). A host file
  contains *everything specific* to that host: the hardware scan results,
  the list of aspects the host opts into (always including `base`), the
  per-host user groups (`extraGroups`), the host name, and the
  home-manager wiring. `_template.nix` is a minimal host skeleton for
  copying (import-tree skips it, so it never evaluates).
- **`users/`** — one file per user (`users/<user>.nix`): a multi-context
  aspect. The NixOS side (`flake.modules.nixos."user.<user>"`) creates the
  common account every host shares (`isNormalUser`, shell, description);
  the home-manager side (`flake.modules.homeManager.<user>`) is the user
  identity (username, home directory, state version). Hosts list the NixOS
  side among their aspects and add per-host `extraGroups`; which user-side
  aspects the user gets on a host is listed by that host in its file.
- **`features/`** — opt-in features, one file per feature
  (`hyprland.nix`, `browsers.nix`, ...). A feature can have a system side
  (`flake.modules.nixos.<name>`), a user side
  (`flake.modules.homeManager.<name>`), or both.

Wiring inside `modules/` happens through the **flake-parts module library**
(`flake.modules`), not file imports:

| Aspect                          | Defined in                | Meaning                                                      |
| ------------------------------- | ------------------------- | ------------------------------------------------------------ |
| `config.nixos.hosts` (option)   | `nixpkgs.nix` / host files | Host names that get a flake output; each host file adds its own name |
| `flake.modules.nixos."base"`    | `base.nix`                | Shared base config every host needs; every host file lists it in its `imports` |
| `flake.modules.nixos.<host>`    | `hosts/<host>.nix`        | Everything specific to one host: the NixOS module, written as `config.flake.modules...` because the file also sets `config.nixos.hosts` |
| `flake.modules.nixos.<name>`    | `features/<name>.nix`     | Opt-in NixOS feature a host lists in its `imports`           |
| `flake.modules.nixos."<name>.base"` / `.<name>.gui` | `features/<name>.nix` | Variants of a feature, so each host picks what it needs (top-level *quoted* names) |
| `flake.modules.nixos."user.<user>"` | `users/<user>.nix` | The user's NixOS account (common settings); hosts list it and add `extraGroups` |
| `flake.modules.homeManager.<user>` | `users/<user>.nix`     | home-manager module for one user: identity                   |
| `flake.modules.homeManager.<name>` | `features/<name>.nix`   | User side (home-manager) of an opt-in feature, same file as its system side; hosts list it in `home-manager.users.<user>.imports` |
| arg `pkgs`                      | `nixpkgs.nix`             | Single shared nixpkgs instance (allowUnfree)                 |

Consumption is plain `imports` addressing the library by name:

```nix
# in the host's NixOS module (flake.modules.nixos.<host>)
imports = with inputs.self.modules.nixos; [ hyprland noctalia desktop ... ];
home-manager.users.norkudev = {
  imports = with inputs.self.modules.homeManager; [ norkudev git zsh ... ];
};
```

`modules/flake.nix` generates one `nixosConfigurations.<host>` output per
entry in `config.nixos.hosts` via `lib.nixosSystem`
(`modules = [ inputs.self.modules.nixos."<host>" ]`), plus one
`checks.<system>.<host>` toplevel build per host so `nix flake check` fails
on a broken configuration.

Available module arguments: `config`, `lib` (nixpkgs lib, injected by
flake-parts), `inputs` (flake inputs, including `self` — the flake's own
outputs, hence `inputs.self.modules`), `pkgs` (via `config._module.args` in
`modules/nixpkgs.nix`). Destructure only what a module uses.

## Design

Features are the unit of design. A feature defines **what it does** in each
configuration context it has (NixOS side, home-manager side) by publishing
aspects; hosts and users only **list** the aspects they consume. Rules an
agent must preserve:

- **One feature = one file** in `modules/features/`. The NixOS and the
  home-manager side of the same feature live in that one file (*multi
  context aspect*) — see `browsers.nix`, `noctalia.nix`.
- A feature that only makes sense graphically or only headless is split into
  **variants**: separate top-level *quoted* module names under the feature
  name — `flake.modules.nixos."bitwarden.base"` /
  `flake.modules.nixos."bitwarden.gui"`, `bluetooth.*`, `qmk.*` — so each
  host picks what it needs. Do not nest them (`qmk = { base; gui; }`):
  flake-parts class-tags every top-level name of `flake.modules`
  individually, so a nested attrset would become one bogus module and
  `qmk.base` would stop resolving.
- Single-context features (NixOS-only like `hyprland.nix`,
  home-manager-only like `zsh.nix`) are *simple aspects* and need
  no extra structure.
- **Hosts are the composition layer**:
  `hosts/<host>.nix` is the aspect list (always including the shared
  `base` aspect from `modules/base.nix`) plus machine-specific settings.
  Never import one feature's aspect from another feature's file.
- The `flake.modules` option is declared by flake-parts' opt-in `modules`
  module (`inputs.flake-parts.flakeModules.modules`), imported in
  `modules/flake.nix`: recent flake-parts no longer accept undeclared flake
  output attributes, and the opt-in module adds class type checking (a
  home-manager module loaded into a NixOS configuration is a simple type
  error). Do not remove that import or re-invent the wiring via custom
  deferred options or `flake-file` — the library *is* the wiring (aspects
  are inert until a host lists them).
- If a new need matches a recurring aspect pattern that is not used here yet
  (conditional, collector, constants, DRY, factory), adapt that pattern to
  `flake.modules` — do not invent an ad-hoc structure.

## Layout

```
flake.nix                # flake-parts wrapper around import-tree(./modules)
modules/                 # top-level flake-parts modules (import-tree)
├── flake.nix            # flake outputs (one per host); imports the
│                        # flake-parts `modules` opt-in module (declares
│                        # flake.modules with class checking)
├── nixpkgs.nix          # shared package set + system.default + nixos.hosts option
├── base.nix             # shared base config every host needs
│                        # (flake.modules.nixos."base"; mkDefault where a
│                        # host may override)
├── hosts/
│   ├── _template.nix    # minimal host skeleton for copying (import-tree
│   │                    # skips `/_` files: never evaluated)
│   └── <host>.nix       # one file per host: aspect list (incl. base),
                         # per-host user groups, hardware scan results,
                         # home-manager wiring, host name
├── users/
│   └── <user>.nix       # per user: the NixOS account
                         # (flake.modules.nixos."user.<user>") +
                         # home-manager identity
                         # (flake.modules.homeManager.<user>)
└── features/
    ├── <name>.nix       # one file per opt-in feature: system side
    │                    # (flake.modules.nixos.<name>), user side
    │                    # (flake.modules.homeManager.<name>), or both
    └── ...

dotfiles/                # non-.nix assets, referenced by relative path
```

A host's *system* configuration is `modules/hosts/<host>.nix` — the aspect
list (always including the shared `base` aspect), the per-host user groups,
the hardware, and the home-manager wiring in one file; its *user*
configuration is `modules/users/<user>.nix`. Home Manager is not a separate
tree — each user module is published as
`flake.modules.homeManager.<user>` (plus the account as
`flake.modules.nixos."user.<user>"`) and each host wires it into
`home-manager.users.<user>`.

A program the user runs in a shell or GUI lives in the user side of a feature
(home-manager), never in `environment.systemPackages`. System-wide packages
(CLI tools, services, machine-wide GUI apps) live in `modules/base.nix`
(all hosts share the same list) or in a feature's system side (opt-in per
host).

## Invariants (do not break)

1. **Every `.nix` under `modules/` is auto-imported as a top-level module.**
   It must return a module attrset: `{ config, lib, pkgs, inputs, ... }: { ... }`.
   If a file is a helper rather than a module, prefix its name with `_`
   (import-tree skips `_`-prefixed files) and `import` it explicitly.
2. **No importing sibling module files to compose configuration.** Never
   write `imports = [ ./foo.nix ]` between modules. Modules compose through
   the module library: a feature publishes
   `flake.modules.<class>.<name>`, and the host that consumes it lists
   `inputs.self.modules.<class>.<name>` (or the
   `with inputs.self.modules.<class>; [ ... ]` shorthand) in its `imports`.
   `inputs` here is read *lexically* from the flake-level module arguments —
   NixOS/home-manager module systems have no `inputs` argument, so a nested
   module body that references `inputs.self.modules` must be written inside a
   module function whose lexical scope includes the flake-level `inputs`
   (as all host/feature/user files do).
3. **One package set.** Use the `pkgs` module argument everywhere, for both
   NixOS and home-manager (`home-manager.useGlobalPkgs = true`). Never
   `import inputs.nixpkgs`, never use a second nixpkgs instance or
   `legacyPackages`.
4. **`nixpkgs.pkgs = pkgs` in `modules/base.nix`** (listed by every host
   in its `imports`), so the NixOS system and the flake's modules share the
   externally created instance. `nixpkgs.config` must stay untouched — NixOS
   asserts it is empty when `nixpkgs.pkgs` is an externally created
   instance.
5. **No nested module systems.** Do not wrap files in `lib.mkNixOSModule` /
   `lib.mkHomeManagerModule`, and do not call `lib.nixosSystem` from anywhere
   other than `modules/flake.nix`.
6. **Keep `flake.nix` minimal** (flake-parts + import-tree only). All output
   logic lives in `modules/flake.nix`.
7. **flake-parts mixing rule.** A module must not combine top-level `flake`
   attributes with top-level `config`/`options` attributes. Feature and user
   files set only `flake.*`, so they write it at the top level; host files
   also set the flake-level option `config.nixos.hosts`, so their aspect goes
   under `config.` (`config.flake.modules.nixos.<host>`).
8. **home-manager wiring**: hosts that manage user settings list the
   `flake.modules.nixos."home-manager"` aspect (common options, no host names
   inside) among their imports and set
   `home-manager.users.<user> = { imports = with inputs.self.modules.homeManager; [ <user> <user-side aspects> ... ]; }`
   in their host file — the wrapper attrset is this host's list of everything
   that user gets (user module + user-side features).
   `users/<user>.nix` publishes both sides of the user: the account
   `flake.modules.nixos."user.<user>"` (hosts list it among their aspects
   and add the per-host `users.users.<user>.extraGroups`) and the identity
   `flake.modules.homeManager.<user>`, whose module runs in the
   home-manager context and gets `pkgs` from
   `home-manager.useGlobalPkgs = true`.
9. **Keep the `modules` opt-in import.** `modules/flake.nix` imports
   `inputs.flake-parts.flakeModules.modules`; that declares the
   `flake.modules` option (recent flake-parts reject undeclared flake output
   attributes) and provides its merging + class type checking. Without it,
   the moment two files publish aspects the eval fails with "defined multiple
   times while it's expected to be unique".
10. **Dotfiles and other non-`.nix` assets** (lua, css, config files, images)
    live in the top-level `dotfiles/` directory, organized per consumer
    (e.g. `dotfiles/hyprland/`, `dotfiles/noctalia/`, `dotfiles/nvim/`).
    Modules reference them via relative paths from the file's location:
    `modules/features/<f>.nix` and `modules/users/<u>.nix` are both two
    levels deep (`source = ../../dotfiles/hyprland/...`). Do not put them under
    `modules/`.
11. Keep `README.md` accurate when the layout or the design changes —
    including its Design section, the aspect-wiring list, and the
    aspect-pattern examples (file names must still exist).

## Recipes

**New shared system config** (applies to all hosts): edit `modules/base.nix`
(the shared `base` aspect every host lists). If a change should only apply to
some hosts, set it in the host file instead — the base values that may differ
(time zone, kernel, host platform, package set, DHCP) are `lib.mkDefault`, so
a plain assignment in the host file overrides them.

**New opt-in feature**: new file `modules/features/<name>.nix`. Pick the
shape first (simple / multi context / variants, see the Design section). The
file publishes aspects; no option declarations are needed. A feature can
publish a system side — `flake.modules.nixos.<name> = { pkgs, ... }: { ... };`
— and/or a user side — `flake.modules.homeManager.<name> = { pkgs, ... }: { ... };`
— in the same file (see `browsers.nix`, `noctalia.nix`). Hosts list the
aspects they consume in their host file. Dotfiles for the feature live in
`dotfiles/<name>/` (see `hyprland.nix`).

**Feature with variants** (e.g. a CLI + GUI split, so each host picks what
it needs): one file publishes several *top-level quoted* names under the
feature name — `flake.modules.nixos."<name>.base"` and
`flake.modules.nixos."<name>.gui"` — each a plain module; nothing else.
Hosts list the variants they consume in their host file (see `bitwarden.nix`).

**New host**: `cp modules/hosts/_template.nix modules/hosts/<host>.nix` and
adapt the template (it is a minimal headless skeleton; import-tree skips
`_`-prefixed files, so the template itself never evaluates): set
`config.nixos.hosts = [ "<host>" ]`, set
`config.flake.modules.nixos."<host>"` to the host's NixOS module (under
`config.` — see invariant 7) — the aspect list it consumes (always `base`
first, then its features and users: `imports = with inputs.self.modules.nixos; [ ... ]`,
plus variants via `with inputs.self.modules; [ nixos."<name>.base" ... ]`),
the new machine's hardware scan results, the per-host user groups
(`users.users.<user>.extraGroups` — the account itself comes from the
`"user.<user>"` aspect listed in the imports), `networking.hostName`, and
(if a desktop) the home-manager wiring (the `home-manager` aspect among the
imports and
`home-manager.users.<user> = { imports = with inputs.self.modules.homeManager; [ <user> <user-side aspects> ... ]; }`
— the user module plus the user-side features that user gets on this host).
The shared base config (nix, nixpkgs, base packages, ...) comes from the
`base` aspect — do not copy it. No other wiring — `modules/flake.nix`
generates the flake output automatically. `git add` the new file first: nix
only sees staged files.

**New user**:
- `modules/users/<user>.nix`: publish both sides —
  `flake.modules.nixos."user.<user>"` (the common NixOS account:
  `isNormalUser`, shell, description) and
  `flake.modules.homeManager.<user>` (the home-manager identity:
  `home.username`, `home.homeDirectory`, `home.stateVersion`).
- Program settings live in the user side of `modules/features/<name>.nix`
  (`flake.modules.homeManager.<name>`), not in the user file.
- Wire it per host: in each host that creates the user, add
  `inputs.self.modules.nixos."user.<user>"` to the host's aspect imports
  (quoted names are referenced by explicit access, not bare string), set
  the per-host `users.users.<user>.extraGroups`, and (if that host
  manages the user's settings) add the user aspect to the imports of
  `home-manager.users.<user>` (inside the
  `with inputs.self.modules.homeManager; [ ... ]` list) plus the user-side
  features that user should get on that host in the same list.
  Service users that only one host needs (e.g. a dedicated daemon user) stay
  in that host file.

## Verification

```sh
nix flake show .                                        # evals all outputs (quick check)
nix flake check .                                       # builds every host (checks output)
nixos-rebuild build --flake .#home-desktop              # full build
nixos-rebuild switch --flake .#home-desktop             # deploy
nix eval .#nixosConfigurations.home-desktop.config.system.build.toplevel
```

Run the build (or at least `nix flake show .`) after any change before
considering the task done.

**Note on new files**: nix evaluates the *committed+staged* state of the git
tree (it warns when the tree is dirty). Untracked files are **not** part of
the flake source — `git add` new modules before evaluating, or they will
silently be missing ("attribute ... missing" errors).
