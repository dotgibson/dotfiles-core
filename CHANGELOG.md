## [Unreleased]

## [v7.27.0] - 2027-01-01

### Added

- **Android (Termux), OpenBSD and NetBSD join the fleet** (`scripts/os-repos.txt`).
  `dotfiles-Termux`, `dotfiles-OpenBSD` and `dotfiles-NetBSD` get every Core release from now on,
  as community-maintained repos, and have their own columns in `PORTING-MATRIX.md`.
- **`up`, `clip`, `serve` and the tmux address pill work on OpenBSD and NetBSD.** `up` knows
  `pkg_add` and `pkgin` (`zsh/60-update.zsh`), copying over SSH uses `openssl` where there is no
  `base64` (`bin/clip`), and both address lookups read `ifconfig`, with or without the `/24`
  NetBSD adds to it. `serve` on FreeBSD prints its addresses now too.

### Changed

- **macOS 15 test machines are banned before GitHub retires them** (`scripts/modern-baseline.yml`).
  GitHub starts winding them down on 2027-08-02 and stops them on 2027-11-29.
- **The Alpine test runs on Alpine 3.25** (`.github/workflows/ci.yml`). Support for 3.21 ended on
  2026-11-01.
- **The editor moves to dotfiles-nvim v1.1.3** (`nvim.lock`, was v1.1.2). The first start on a new
  machine no longer stops at `-- More --`, and Mason skips the tools that cannot run on Android
  ([dotfiles-nvim v1.1.3](https://github.com/dotgibson/dotfiles-nvim/releases/tag/v1.1.3)).

### Fixed

- **The daily update no longer fails on a parser Neovim is still building**
  (`maint/dotfiles-maint.sh`). Some syntax parsers need another one (C++ needs C). On a new
  machine the second could still be building, and the whole parser update stopped with an error.
  It is now finished first, like any other half-installed parser.
- **The scheduled daily run respects `DOTFILES_OFFLINE`** (`maint/dotfiles-maint.sh`). It is set
  in a zsh startup file, which no scheduler reads, so only `maint-run` ever saw it. The runner
  now asks the shell, and an offline box also skips the Mason upgrades.
- **`maint-run --undo` takes back only the last update** (`maint/dotfiles-release.sh`). With two
  checkouts on a box, it could also revert one that was last updated weeks before.
- **`maint-install 07:00 --auto` is refused** instead of setting the time and dropping `--auto`,
  and `--auto` says so where the package manager runs through `doas` (`zsh/55-maint.zsh`).
- **A Mason tool that times out ends that step** (`maint/mason-upgrade.lua`), so the next tool no
  longer builds beside it.
- **`./bootstrap.sh` finishes after an automatic update that asked for it**
  (`lib/bootstrap-lib.sh`). When the daily update's note named only that one repo, the run
  stopped at its last step with exit 1 and no message, so the note stayed and every new shell
  kept asking for the same command.
- **The example for installing extra tools with mise works again** (`examples/mise.tools.toml`).
  Five rows used mise's `ubi:` backend, which mise has removed. They use mise's own short names now.
- **A home-folder install replaces a Starship older than 1.28.1** (`lib/home-tools.tsv`), which
  fixes GHSA-m9f3-8c77-j6v5. It used to keep 1.28.0.
- **The weekly atuin check stops re-filing an answer Core already acts on**
  (`scripts/research/verify-atuin-guard.sh`). Since 18.28.0 atuin keeps history when its daemon
  is down, and the shell guard already stands down there. The check now speaks up if a newer
  atuin starts losing history again.
- **`PORTING-MATRIX.md` says how Debian and Kali really get eight tools**: `yazi`, `viddy`,
  `ouch`, `jnv`, `ast-grep`, `hyperfine`, `watchexec` and `jj` arrive as pinned binaries.

## [v7.26.1] - 2026-12-31

### Added

- **Void Linux joins the fleet** (`scripts/os-repos.txt`). `dotfiles-Void` gets every Core
  release from now on, as a community-maintained repo, and has its own columns in
  `PORTING-MATRIX.md`.

### Changed

- **Git's file-system monitor is off by default** (`git/gitconfig`). It leaves one background
  process running for every repo that is touched, including each tmux, zsh and Neovim plugin: 74
  of them, about 389 MB, on a new Bazzite machine. For one big repo, turn it on there with
  `git config core.fsmonitor true`. Processes already running stop at the next restart.

- **The editor moves to dotfiles-nvim v1.1.2** (`nvim.lock`, was v1.1.1). On a new machine it
  installs its language servers, formatters and linters by itself again, and leaves out the ones
  that cannot install there. Opening a file whose linter is not installed no longer stops on an
  error
  ([dotfiles-nvim v1.1.2](https://github.com/dotgibson/dotfiles-nvim/releases/tag/v1.1.2)).

### Fixed

- **Typing is no longer garbled on a home-folder install** (`lib/home-lib.sh`). The zsh it
  downloads could not find its terminal descriptions, so it could not move the cursor and `pwd`
  showed as `pwdpw`. New installs are right, and an existing one is repaired by its next
  daily update or `./bootstrap.sh` run.
- **A home-folder install no longer tries `sudo` at every prompt.** The prompt's sudo marker did,
  and for someone who may not use sudo each try was an error in the system log. The marker is
  off there (`zsh/00-tools.zsh`).
- **`core-doctor` on a home-folder install stops listing nine tools as missing** that such an
  install never brings, and stops naming a package manager that is not yours to use, such as
  Bazzite's `brew`.
- **`--home-remove` names every folder it keeps**, including `~/.atuin`, where your shell history
  and its key can be.

## [v7.26.0] - 2026-12-31

### Added

- **Install everything inside your home folder, with no admin rights**
  (`./bootstrap.sh --home-only`, `lib/home-lib.sh`). For SteamOS, Bazzite and machines you do
  not administer. zsh, Neovim, tmux and about 40 command-line tools come from pinned,
  SHA-256-checked downloads (`lib/home-tools.tsv`, x86-64 and ARM), bash hands over to zsh, and
  nothing can ask for a password. What the system already has is left alone unless it is too
  old. The choice is remembered, so the daily update and later runs stay in the home folder,
  and a re-run upgrades the tools. `up` says the system updates itself there. An OS repo gets
  the flag with this release.
- **FreeBSD joins the fleet** (`scripts/os-repos.txt`). `dotfiles-FreeBSD` gets every Core
  release from now on, as a community-maintained repo, and has its own columns in
  `PORTING-MATRIX.md`.
- **The desktop works on FreeBSD** (`linux-desktop/`, `lib/desktop-lib.sh`). The bar reads CPU,
  memory, battery and network without `/proc` or `/sys`, `--desktop` turns on xrdp and the
  session bus through `rc.conf`, and the bar and the prompt show FreeBSD's logo. The wallpaper
  is FreeBSD's own, when `wallpapers-freebsd-kde` is installed. Shutting down from the power
  menu asks for your password in a terminal, unless your account may already do it. An OS repo
  gets the desktop once it declares its packages.
- **The desktop works on Void Linux** (`linux-desktop/`, `lib/desktop-lib.sh`). `--desktop`
  enables dbus, elogind and xrdp as runit services, and writes the two xrdp ones, because Void
  has no xrdp package. The bar shows Void's logo. Void ships no wallpaper, so its
  logo is drawn in the middle of the dark background; that needs `void-artwork` and
  `librsvg-utils`. An OS repo gets the desktop once it declares its packages.
- **Undo a home-folder install with one command** (`./bootstrap.sh --home-remove`). It removes
  the tools, links and daily job that `--home-only` set up, takes its block out of
  `~/.bashrc`, and puts back the files it had moved aside. Files you have changed, shell
  history and plugin data are kept and named. `--dry-run` lists everything first.

### Changed

- **The editor moves to dotfiles-nvim v1.1.1** (`nvim.lock`, was v1.1.0). Opening Neovim can
  no longer fill a small machine's memory while it builds the `gitcommit` parser. A box that
  cannot build parsers skips them instead of showing an error for each one, the `:` line stops
  erroring on openSUSE, Mason stops retrying tools it cannot install, and snippets with regex
  transforms work on FreeBSD
  ([dotfiles-nvim v1.1.1](https://github.com/dotgibson/dotfiles-nvim/releases/tag/v1.1.1)).

### Fixed

- **Restart and shut down work over RDP** (`linux-desktop/polybar/scripts/power-menu.sh`). When
  the system lets only someone at the machine itself shut it down, the bar's power menu did
  nothing for a person signed in over RDP. It now asks for your password in a terminal.
- **The terminal draws its symbols over RDP, whatever the system's language**
  (`lib/desktop-lib.sh`). With no language set, or one that is not installed, the prompt showed
  question marks in place of its icons. The desktop now falls back to `C.UTF-8`.
- **`maint-install` no longer says ✓ when nothing was scheduled** (`zsh/55-maint.zsh`). On a
  machine without `crontab` it printed `command not found: crontab`, then a ✓, and turned
  automatic updates on, but nothing ever ran. It now stops with an error, and does the same when
  crontab, systemd or launchd refuses the job.
- **Signing in to GitHub no longer blocks automatic updates** (`git/gitconfig`). `gh auth login`
  wrote its settings into `~/.gitconfig`, which is a link into the dotfiles checkout, and the
  daily job skips every release while the checkout has an edited file. Git now uses `gh`'s
  login for GitHub out of the box, so `gh` has nothing to write. A machine that already has the
  edit needs `git restore core/git/gitconfig` once, before it can take this release.
- **`up` works on Alpine again** (`zsh/60-update.zsh`). Alpine's setup makes `sudo` an alias for
  `doas`. `up` took the alias for the real program, so every upgrade stopped with
  `command not found: sudo`.
- **`up` works on FreeBSD** (`zsh/60-update.zsh`). It only looked for the Linux and macOS package
  managers, so it stopped with "no supported package manager found", and the daily "updates
  available" line never appeared.
- **`up` works on Void Linux** (`zsh/60-update.zsh`). It did not know Void's package manager,
  xbps, so it stopped with "no supported package manager found". The prompt also shows Void's
  logo.
- **`maint-install --auto` no longer ends in a red `pkttyagent` error** on a box without polkit,
  such as a plain Debian. The setup had worked; loginctl was looking for a password helper that
  root does not need.
- **The Linux drop-down terminal no longer fills the window behind it with dots**
  (`linux-desktop/i3/term`). The two shared one tmux session, so opening the drop-down shrank
  the big window to its size. The drop-down has its own session, `dropdown`, now.
- **tmux 3.2 starts without an `invalid option: cursor-style` error** (`tmux/tmux.conf`). The
  option arrived in tmux 3.3, and Enterprise Linux 9 ships 3.2a.
- **The daily run says so when a Neovim syntax parser does not build** (`maint/dotfiles-maint.sh`).
  It logged a ✓ and left new highlight rules on an old parser, which can make Neovim's `:` line
  print an error on every key.
- **The daily run no longer reports a failed tmux plugin on NixOS** (`maint/dotfiles-maint.sh`).
  Nix supplies tmux's plugin manager as a read-only copy, which it took for missing, so it
  tried to download itself and the step ended in ✗ every day. A real plugin failure is still
  reported.
- **The daily run repairs a half-installed Neovim syntax parser** (`maint/dotfiles-maint.sh`).
  Closing Neovim while one was still building left it without its version file, and that one
  gap stopped every parser from updating, every day.
- **The daily run no longer leaves compilers running after it ends** (`maint/dotfiles-maint.sh`).
  It closed Neovim while missing syntax parsers were still building, so they were never
  installed and every run started them again. One of them, `gitcommit`, makes gcc use memory
  without limit, enough to fill the swap of a 4 GB machine. The run waits for the builds now,
  stops any that take too long, and builds with a setting that avoids the runaway.
- **The tmux bar shows your IP address on FreeBSD** (`tmux/scripts/tmux-netinfo.sh`). The
  segment asked `ip` or macOS's `ipconfig`, so it stayed blank where only `ifconfig` exists.
  Bootstrap's by-hand hint for the login shell names FreeBSD's `pw` there too.
- **The daily run no longer waits ten minutes on tmux plugins on FreeBSD**
  (`maint/dotfiles-maint.sh`). FreeBSD's `timeout` also waits for anything the command leaves
  running, and the plugin steps leave a tmux server.

## [v7.25.0] - 2026-12-29

### Added

- **A box can keep itself up to date** (`maint-install --auto`, `maint/dotfiles-release.sh`).
  Every day it installs the newest published release of its dotfiles, if there is one, then
  runs the usual maintenance and upgrades system packages, whether or not there was a release.
  A release that stops the shell from starting is put back by itself; `maint-run --undo` puts
  one back by hand. Off by default. System packages stay manual where the OS repo does not
  allow unattended upgrades (Kali, Arch, Gentoo, Alpine, NixOS, openSUSE Tumbleweed and
  MicroOS). Where it does, `--auto` adds a sudo rule for exactly those upgrade commands. New
  packages in a release still need `./bootstrap.sh`, and the shell says so.
- **`PKG_UNATTENDED_ARGS`**, an optional capability: extra arguments for the unattended system
  upgrade, so Debian can tell dpkg to keep edited config files instead of stopping to ask.

### Fixed

- **The Linux lock screen hides the desktop** (`linux-desktop/picom/`). picom treated i3lock as
  an unfocused window and made it 5% see-through, so open windows and their text showed
  behind it. It is solid now, up to the corners of the screen.
- **The Linux drop-down terminal no longer uses the CPU while hidden** (`linux-desktop/i3/`).
  It started at login, and a Ghostty window hidden before it was ever shown keeps repainting:
  without a GPU, about half of what a visible terminal costs, all day. The first `alt-space`
  starts it now, so that one press takes a moment longer.
- **Ghostty's stars stand still on Linux** (`linux-desktop/ghostty/shaders/space.glsl`). They
  were meant to, but every redraw moved them to a new place, so they jumped while typing.
- **`maint-run` upgrades the tools Mason installed in Neovim** (`maint/mason-upgrade.lua`). It
  only refreshed Mason's catalogue, so language servers and formatters stayed at the version
  they were first installed at.

## [v7.24.0] - 2026-12-28

### Changed

- **Ghostty on the Linux desktop looks like the Mac's** (`linux-desktop/ghostty/`,
  `linux-desktop/picom/`, `linux-desktop/i3/config`). Its corners are the Mac's 18px instead
  of 9, and the ring keeps its width round the curve: Ghostty draws it (`ring.css`), because
  i3's is square and picom only trimmed its outside away. The Mac's star field is behind the
  text too, standing still, because moving it costs two CPU cores without a graphics card.
- **The Linux bar and windows sit where the Mac's do** (`linux-desktop/polybar/`,
  `linux-desktop/i3/`). Measured on a Mac screenshot: the bar's islands have 9px corners
  instead of half-round ends and start 10px from the sides, and a window stops 2px above the
  bottom of the screen.

### Fixed

- **The right end of the Linux bar is no longer cut off on a narrow screen**
  (`linux-desktop/i3/display-setup`). At 1280px, where a VM starts, the power button and the
  island's round end were past its edge. Below 1400px the clock now gives up the space it
  does not use, and the free-disk readout is left out.

## [v7.23.0] - 2026-12-28

### Added

- **The Linux desktop can show the dotgibson mark in the bar, and open Ghostty without a
  graphics card** (`linux-desktop/i3/display-setup`, `linux-desktop/i3/term`). `dotgibson` in
  `~/.config/dotfiles/desktop-logo` puts the mark, gradient ring included, where the distro's
  logo is; `ghostty` or `alacritty` in `~/.config/dotfiles/desktop-terminal` picks the terminal
  instead of the OpenGL check. Both are off by default; dotfiles-Debian's bootable image is
  what they are for.
- **`make test-vm` puts a release or a branch on a test VM** (`scripts/test-vm.sh`), for the
  distros nobody has a physical machine for. `try fedora v7.22.1` installs that release and
  its desktop, `--core <branch>` tests Core before it is released, `--reset` first rolls the
  Proxmox VM back to its `ready` snapshot, and `save` makes that snapshot. The VMs are listed
  in `~/.config/dotfiles/test-vms`, not in the repo, and a reset is refused unless Proxmox's
  own name for the VM id matches.
- **CI restarts itself when GitHub has no Mac free** (`.github/workflows/rerun-unassigned.yml`,
  `scripts/rerun-unassigned.sh`). `audit (macos-latest)` is a required check, and a shortage of
  Mac runners cancelled it before a step had run, which blocked the merge until someone
  restarted it by hand. Only that case is retried, up to eight attempts; a real failure, a
  timeout or a run a newer push replaced is left alone.
- **`keep [name]` starts or rejoins a tmux session that survives a dropped ssh connection**
  (`zsh/30-functions.zsh`). Run it on the server, before the long job. Closing it or detaching
  from it ends the login too. An ssh login says so in one line when a session is still running,
  and Tab after `keep` lists them.

### Changed

- **`PORTING-MATRIX.md` says Arch installs every tool `core-doctor` checks for.** Its
  `ouch`, `jnv`, `lnav`, `gping`, `hyperfine`, `watchexec`, `shellcheck`, `shfmt` and
  `git-absorb` cells are now read from `dotfiles-Arch`'s package list, and viddy, carapace
  and op are pinned downloads there instead of a `paru -S` hint.
- **During ssh, the tmux on your own machine stays in charge** (`tmux/tmux.conf`,
  `tmux/scripts/tmux-nest.sh`, `zsh/30-functions.zsh`). Its bar no longer disappears, `C-a` is
  always its prefix, so new panes and windows open locally, and the bar names the server the
  active pane is on. An ssh login is now a plain shell: no tmux starts there, so there is no
  session restore to wait for and one exit leaves. `DOTFILES_SSH_TMUX=1` in a server's
  `~/.zshenv` brings the auto-attach back there. A tmux inside another one (`keep`) uses `C-b`
  and shows its bar once it has a second window. This replaces v7.20's hand-over, which hid the
  local bar and gave up its keys for every ssh; `F12` still does that by hand, bar included.
- **`scripts/test-vm.sh` keeps the repo in `~/code/dotgibson/` on the VM**, as on the other
  machines, instead of the home folder.

### Fixed

- **`maint-run` no longer compiles ruby on Alpine.** A runtime the box builds from source
  (`ruby.compile = true`) is now left out of the daily upgrade, and the run says when an update
  is waiting. One ruby patch release had held it for 20 minutes with nothing on screen.
- **`maint-run` no longer installs runtimes you never asked for.** A bare `mise upgrade` installs
  every missing tool the config declares. The run now upgrades only what is already installed;
  `mise install` is still how you add one.
- **tmux older than 3.7 no longer opens with `unknown command: new-pane`**
  (`tmux/tmux.reset.conf`). The check for floating panes passed on every version.
- **The Linux bar's round ends come back after a checkout moves.** `polybar/launch.sh` skipped
  the font link whenever fontconfig still listed the font, and its cache goes on listing a link
  that is dead. It now checks where the link points.
- **Gentoo's desktop shows a Gentoo wallpaper** when `x11-themes/gentoo10-backgrounds` is
  installed, instead of the drawn one.
- **`bootstrap.sh` no longer asks for a password when sudo doesn't need one.** At a terminal it
  always ran `sudo -v`, which prompts if any matching rule wants a password, even beside a
  password-free one. On openSUSE that prompt is for root's password. It now asks only when sudo
  really needs an answer.

## [v7.22.1] - 2026-12-25

### Changed

- **The Linux desktop looks like the Mac's** (`linux-desktop/`, `lib/desktop-lib.sh`). The
  terminal font is now JetBrainsMono Nerd Font at the Mac's letter and line size. The configs
  had copied `CaskaydiaCove Nerd Font` from the Mac's Ghostty config, but the Mac never showed
  it: the name was in single quotes, which Ghostty keeps as part of the name, so it fell back
  to its built-in JetBrains Mono. `--desktop` installs both families (pinned,
  SHA-256-checked); the bar keeps CaskaydiaCove, as sketchybar does. Alacritty is as
  see-through as Ghostty (0.75), the focused window's right edge is blue instead of purple, and
  the bar's logo and workspace numbers are spaced as on the Mac.

## [v7.22.0] - 2026-12-25

### Added

- **The Linux desktop is Core's, so every distro can have it** (`linux-desktop/`,
  `lib/desktop-lib.sh`, `blib_main` in `lib/bootstrap-lib.sh`). i3, the three-island polybar,
  picom and Alacritty over RDP were built for Kali in dotfiles-Debian; the configs move here,
  with the bar's logo and the wallpaper picked per distro and the colours generated from
  `theme/palette.toml`. An OS repo turns it on by declaring `bootstrap_desktop()`, which
  installs its own package names: `./bootstrap.sh --desktop` then also installs the
  CaskaydiaCove Nerd Font (pinned, SHA-256-checked), enables xrdp on systemd or OpenRC, makes
  an RDP login open i3 where the distro's xrdp would not, opens 3389 in firewalld, and links
  the configs. For a distro that packages no xrdp (Arch, Gentoo), `blib_build_xrdp` builds it
  and its Xorg driver from pinned commits. It makes the TLS certificate a package left out, and
  reports an xrdp that has no X server to start. A distro that ships no wallpaper gets one
  drawn from the palette, and one whose Xfce panel has no layout of its own gets a single menu
  bar, shown when the pointer touches the top edge. Without the hook the flag is unknown, exactly
  as before, and a headless box is untouched.

## [v7.21.0] - 2026-12-21

### Added

- **Core tools without compiling, on any Linux distro** (`lib/tool-assets.tsv`,
  `blib_install_tool_assets` in `lib/bootstrap-lib.sh`). yazi, viddy, ouch, jnv, ast-grep,
  hyperfine, watchexec and jj are probed by Core but not packaged everywhere: Kali has none
  of them, Fedora and Gentoo only hyperfine. An OS repo can now call
  `blib_install_tool_assets` after its own package install, and each tool that is still
  missing is fetched as a pinned release binary, checked against its SHA-256 and copied to
  `~/.local/bin`. A tool already on PATH is skipped, so the package manager always wins. A
  checksum mismatch installs nothing. x86_64 and aarch64 are pinned; a glibc-only build is
  skipped on a musl box. `DOTFILES_TOOL_ASSETS=0` turns it off, and
  `make update-tool-assets` refreshes the hashes after a version bump.
- **Ansible in the global mise tools** (`mise/config.toml`). `ansible = "latest"` installs the
  full community package into its own venv, so `ansible-playbook`, `ansible-galaxy` and
  `ansible-vault` are on PATH after `mise install`. It uses mise's registry short name on
  purpose: that entry exposes the ansible-core commands, which an explicit `pipx:ansible`
  would not. Installs through uv, which every OS layer already ships. A new box gets it from
  bootstrap. An already-provisioned box keeps its own `~/.config/mise/config.toml` (a copy,
  never overwritten; bootstrap only reports the drift), so run `mise use -g ansible` there.

### Fixed

- **lazygit no longer edits the vendored `core/` copy on first launch.** lazygit 0.66+
  migrates the deprecated `gui.branchColors` key and writes `~/.config/lazygit/config.yml`
  back — a symlink into `core/lazygit/config.yml` — so a box read as **TAMPERED** and its
  next sync stalled. The branch colours now sit at `gui.theme.branchColorPatterns`, the
  form lazygit itself writes, so there is nothing left for it to migrate. lazygit older
  than 0.66 ignores that key and simply shows `main`/`master` uncoloured.

### Changed

- **The atuin daemon guard version-gates itself off on atuin ≥ 18.28.0** (`zsh/00-tools.zsh`,
  `zsh/30-functions.zsh`, `atuin/config.toml`). The guard works around atuin silently
  discarding history when the daemon is enabled but unreachable — a premise the
  atuin-guard-verify dispatch measured GONE at 18.28.0 (dotgibson/dotfiles-core#1326): atuin
  now writes the row locally and warns on stderr. On an atuin at or above the fix the guard
  reads the version once (cached), unhooks, and leaves the daemon setting untouched, since its
  degrade (`ATUIN_DAEMON__ENABLED=false`) would otherwise delete the autostart launcher Alpine
  and macOS depend on. Below 18.28.0 it behaves exactly as before; the 18.24–18.27 gap is
  unmeasured, so the gate is conservative and keeps the guard active there. `core-doctor`
  reports the stood-down state and version. The anchor recording the last version the discard
  premise HELD at (18.23.0) is unchanged; a new boundary (`_CORE_ATUIN_DISCARD_FIXED_AT`) drives
  the gate.
- **Core releases have a weekly ceiling and four out-of-band triggers**
  (`RELEASE-STRATEGY.md` §2). Routine content batches into at most one release a week,
  cut after Monday's freshness PR; a security fix, a regression on a real box, a dead
  fan-out or a sync PR held red by a Core defect ships the same day as a patch. Changes
  that vendor nothing out never justify a release on their own. A new subsection says how
  a release reaches the two upkeep tiers: four hand-merged repos behind the canary, six
  community repos that auto-merge and are not, and `dotfiles-Windows` in neither. The
  stale "every 1–2 days" measurement is replaced with the pace the tags actually show.
- **Community-maintained repos take Core releases by auto-merge** (`sync-fanout.yml`,
  `scripts/os-repos.txt`). A trailing `# community` marker in the fleet list now marks
  dotfiles-Arch, -Fedora, -NixOS, -Alpine, -Gentoo and -openSUSE. Their sync PR is set to
  auto-merge (squash) and lands once that repo's required checks pass; MacBook, Debian and
  the role repos still merge by hand, canary first. Every reader of the list now strips a
  trailing comment with the whitespace before it, and `freshness.yml`'s clone loop, which
  only skipped whole-line comments, strips trailing ones too.

## [v7.20.1] - 2026-12-14

### Fixed

- **A fleet with no community-maintained repo no longer stops every release fan-out**
  (`.github/workflows/sync-fanout.yml`). The step that reads the `# community` markers from
  `scripts/os-repos.txt` ran `grep` under `set -euo pipefail`, and `grep` exits 1 when
  nothing matches: removing the last marker would have aborted the fan-out before a single
  repo was cloned, on every release. No match now means "no auto-merge repos"; only a real
  `grep` error (an unreadable list) still stops the step.

- **Making a pane or window on your own box mid-ssh no longer needs F12 first**
  (`tmux/tmux.conf`). Nested-tmux passthrough sends every key, C-a included, to the remote
  tmux, so a split beside the ssh meant fn+F12, split, and F12 again on the way back.
  While passthrough is on, C-b is now this tmux's prefix: `C-b |` / `C-b c` act here, the
  new pane drops passthrough by itself, and returning to the ssh pane restores it.
  `C-b C-b` sends a literal C-b through. C-a still goes to the remote box.

- **The v7.20.0 fan-out was refused by its own audit** (`scripts/gen-porting-matrix.sh`).
  dotfiles-Debian's Kali Mac-parity tier (dotgibson/dotfiles-Debian#108) now installs
  `gping`, `lnav`, `shellcheck`, `shfmt` and `git-absorb` from apt, but the package table
  still asserted each Kali cell as "available, not installed", so `gen-porting-matrix
  --check` failed and `sync-fanout` opened no PRs. The five cells are now derived (`=`).

## [v7.20.0] - 2026-12-13

### Added

- **Nested tmux over ssh: one bar, one prefix, a depth pill** (`tmux/scripts/tmux-nest.sh`).
  With tmux on every box, `ssh host` from a tmux pane used to mean two status bars and an
  outer tmux eating `C-a`; the workaround was to skip tmux over ssh, which threw away the
  live session a dropped link should leave behind. Now a zsh `ssh` wrapper puts the OUTER
  session in passthrough for the length of an interactive login (prefix None, key table
  `off`, status hidden) and restores it when ssh returns, Ctrl-C and dropped links included.
  **F12** toggles passthrough by hand, and moving to another pane or window re-syncs it. The
  inner bar grows a cyan `󰒋 host · L2` pill when it runs over ssh or more than one tmux layer
  deep; the count travels as `LC_DOTFILES_DEPTH` (new `SendEnv` in `ssh/config`, accepted by
  the stock `AcceptEnv LANG LC_*` on Debian/Ubuntu/Kali/macOS). Remote commands, `-N`/`-f`/
  `-T`/`-W`, non-ttys and shells outside tmux go straight to `command ssh`;
  `DOTFILES_TMUX_NEST=0` turns the automatic half off. OS layers that skip tmux over ssh
  (dotfiles-Debian, dotfiles-Windows) can drop that skip once this release lands.

### Fixed

- **Mouse scrolling and drag-to-copy in tmux** (`tmux/tmux.conf`, `tmux/tmux.reset.conf`).
  Nested-tmux passthrough swapped the session's key table for `off`, which held only F12,
  so while ssh'd out the mouse wheel and drag were dropped unless the far side asked for
  the mouse: an ssh to a box without tmux could not be scrolled back or selected at all.
  The `off` table now carries tmux's own wheel/drag/click defaults. Separately, dragging a
  selection now copies it to the system clipboard (through `clip`) on release and keeps
  it highlighted; before, the drag only selected and the copy needed a `y`.
- **Shell output vanishing from tmux scrollback** (`zsh/00-tools.zsh`). A full-screen
  program that dies without restoring the terminal leaves the pane on the alternate screen,
  and the shell carried on there: nothing written on the alternate screen enters tmux's
  history, and tmux 3.8's default wheel binding hands the wheel to an alternate-screen pane
  instead of entering copy mode, so the output could neither be scrolled nor recovered with
  `capture-pane`. Inside tmux, every prompt now switches the pane back to the main screen
  first (`?1047l`, a no-op on a healthy pane).
- **starship: the Kali dragon no longer touches the user name.** The glyph draws wider
  than its cell and swallowed the one space after it; `[os.symbols] Kali` now has two.

## [v7.19.0] - 2026-12-11

### Added

- **`make fleet-health`** (`scripts/fleet-health.sh`): one live table of every fleet repo
  (the vendoring fleet plus Core, Windows, htpx, dotfiles-nvim and dotfiles-web) with its
  release, vendored Core vs the latest Core release, the CI verdict on the head of `main`
  (every check run on that commit folded into passing / failing / pending), and its open
  PRs, open issues and stale issues (untouched for 30 days, `--stale-days N`). Reads
  everything from the GitHub API through `gh`, so it needs no cloned fleet and runs in a few
  seconds. Exits 1 when a repo is failing CI or behind Core. The terminal twin of
  dotfiles-web's `/status` board, which reads the same signals the same way.

### Changed

- **The editor moves to dotfiles-nvim v1.1.0** (`nvim.lock`, was v1.0.0). On Neovim 0.13,
  `<Esc>` also clears built-in multicursors, put text flashes like yanked text, and
  `scrolloffpad=1` holds the `scrolloff` margin at end of file; on every version, fzf-lua is
  the `vim.ui.select` provider (lazy-loaded, skipped when `fzf` is absent). Every 0.13 feature
  is version-gated, so the fleet floor stays Neovim 0.12. Also carries the editor gate's
  async-`:checkhealth` fix and no undo file for secret-bearing buffers
  ([dotfiles-nvim v1.1.0](https://github.com/dotgibson/dotfiles-nvim/releases/tag/v1.1.0)).

### Fixed

- **`verify-atuin-guard.sh` measures again on atuin 18.24.0 and later** (#1308, #1309).
  atuin 18.24.0 (upstream #4380) moved its default data dir to `~/.atuin/data`, falling back
  to `$XDG_DATA_HOME/atuin` only when that dir already exists. The detector's fresh sandbox
  had none, so the seed DB landed where the script never looked and every scheduled run of
  both premises reported `unmeasurable`. The sandbox now pre-creates the legacy data dir, and
  a seed that lands under `~/.atuin/data` anyway is named as such. `bench-atuin-daemon.sh`
  had the same hole (it would have skipped silently) and gets the same fix. The daemon socket
  default does not depend on the data dir, so `_core_atuin_daemon_guard` is unaffected.

## [v7.18.1] - 2026-12-10

### Fixed

- **tmux status pills are evenly placed.** Every pill is separated by exactly one space and
  sits flush to the bar's edges (the right island had stacked a 4-cell gap before the OS
  segment). The session pill now leads with a state icon (console, prefix, copy mode)
  instead of reserving two blank cells after the name. Tabs use `absolute-centre`, and
  `window-status(-current)-style` is pinned to `default` so a stray `underscore` cannot
  pull the tab's underline a cell off centre. OS repos should append segments to
  `status-right` as `" #(script)"`, with a leading space only.

## [v7.18.0] - 2026-12-05

### Added

- **`claude-routines-call.yml` runs a caller's own routines.** Any `routine:` other than
  `os-package-availability` now runs the caller's `.claude/commands/<routine>.md`, with
  `issue-title`, and optional `fetch-depth`, `siblings` (repos cloned beside it, or
  `@<manifest>`) and `verify-script` inputs. `--allowedTools` is read from the routine's
  own `allowed-tools:` frontmatter rather than restated in YAML, and the CLI version comes
  from `scripts/tool-versions.env`. This lets Offense, Defense, Windows, web and htpx drop
  their bespoke 120–270-line `claude-routines.yml` for a short caller once it ships. `distro`
  is now optional, required only by `os-package-availability`.

- **`CLAUDE.fleet.md`: the agent rules every repo shares, authored once.** Nine OS and
  Role repos each carried the same ~20 lines in their `CLAUDE.md` — the layer model, the
  read-only `core/` rule and the `read-tree` sync mechanism — and the copies had started
  to drift. The file rides in `core/` as a `core.vendor` entry, so each repo can replace
  its copy with one `@core/CLAUDE.fleet.md` import once this release fans out. It lives
  in Core rather than `dotgibson/.github` because an `@` import only resolves to a file
  on disk, and `core/` is the one place every consumer already has.

### Changed

- **`atuin-guard-verify.yml` measures again, but only when atuin ships a release.** It was
  made dispatch-only in #687 because the weekly answer never changed, which left nothing
  re-checking the premise behind the atuin daemon guard: atuin is the one tool the fleet
  does not pin. A weekly `gate` job now compares upstream's latest release with the
  `CORE_ATUIN_*_VERIFIED_AGAINST` anchors in `zsh/00-tools.zsh` and runs the measurement
  only when upstream is newer. A dispatch still measures unconditionally.

- **`CLAUDE.fleet.md` carries the no-attribution rule for every repo.** dotfiles-web,
  dotfiles-Fedora and dotfiles-Debian each forbade co-author trailers, PR footers and
  tool-named branches in their own `CLAUDE.md`, while Core and the rest did not say. The
  rule is now fleet policy, authored once, so it reaches every repo with the next fan-out.

- **`GITHUB-APP-AUTH.md` names dotfiles-Windows' `vendor-sync.yml`.** The three Windows sync
  bots became one matrix workflow (dotgibson/dotfiles-Windows#304), which also carries the
  fail-when-no-App-token step. The doc also listed dotfiles-web's `fleet-sync.yml` as falling
  back silently, which it no longer does; every self-PR bot in the fleet now carries the step.

- **`CHANGELOG.md` keeps `v6.0.0` and newer; `v5.5.0` and older moved to
  `docs/archive/CHANGELOG-v5-and-older.md`.** The file had passed 16,000 lines, two thirds of
  it releases nothing reads: `CHANGELOG.recent.md`, the release tooling and the site's
  version switcher all take only the newest sections. The old entries are moved unedited.

- **The five closed design records moved to `docs/archive/`.** `V5-PROPOSAL.md`,
  `V8-PROPOSAL.md`, `NON-MUTABLE-HOST-PROPOSAL.md`, `NVIM-SPLIT-PROPOSAL.md` and
  `GITHUB-APP-MIGRATION.md` each already opened with a "closed record" status line, but
  sat beside the live docs at the repo root, where they were read as current. Content is
  unchanged; every in-repo citation now names the new path, and `docs/` joins the audit's
  `META_PREFIXES` so a future archived record needs no allowlist edit. Comment-only
  changes ride along in vendored files.

### Removed

- **The non-mutable-host research apparatus.** `research-nonmutable.yml`,
  `research-nonmutable-vm.yml`, the `scripts/research/nonmutable-*.sh` probes, the R2
  prototype declarations and the R4 patches answered R1–R6 once; the findings shipped in
  `v7.6.0`–`v7.9.0` and are recorded in `docs/archive/NON-MUTABLE-HOST-PROPOSAL.md` §5.
  Both workflows were `workflow_dispatch`-only and nothing ran them. About 3,200 lines go;
  git history keeps them. The suite's check that the three prototypes still validate goes
  with them, since their real successors are linted in their own repos, and
  `modern-baseline.yml` rule 8's runner-job count drops from 59 to 52.

## [v7.17.0] - 2026-12-03

### Added

- **`modern-baseline.yml` rule 11: an explicit `cache-mode: write` or `write-only` is banned.**
  GitHub's cache-mode setting (GA 2026-09-10) defaults low-trust triggers to `read`, and a
  reusable workflow may request `write` even when its caller's trigger defaults to `read` —
  the fleet's shape exactly, since the OS repos call Core's `*-call.yml` at a moving `@vN`
  tag, so one line in a callee could widen cache access for every caller. `write` is a no-op
  on a trusted trigger and a widening on a low-trust one, `write-only` still saves, so neither
  has a use; `read`/`none` still narrow. `check-modern.sh` reads the value the way rules 5b
  and 9 do (anchored to the key, value bare or quoted, a trailing comment tolerated) and
  also takes the key itself quoted (`"cache-mode": write` is the same declaration to the
  runner — a review catch), workflows only, and it never requires the key, so the pinned
  actionlint — which does not know `cache-mode` yet — is untouched. Free on arrival: 0
  occurrences in the fleet (#1253).

### Fixed

- **A self-PR bot that cannot mint the fleet App token now fails instead of quietly
  opening a PR that never runs CI.** `freshness.yml`'s two PR-opening jobs fall back to
  `GITHUB_TOKEN` when the mint is skipped or fails, and GitHub starts no workflow for a PR
  that token opens — so the run stayed green while the PR sat `BLOCKED` waiting on required
  contexts that would never arrive (dotgibson/dotfiles-Windows#265, dotgibson/dotfiles-nvim#16).
  Each job now ends with a step that reds the run when no token was minted, after the PR
  step, so the PR still opens and `notify-failure` files the red run as an issue. It says
  which half was missing: the org secret or variable not shared with the repo, or the App
  not installed on it. `dotfiles-nvim` is registered as the fourth `EXTRA_REPOS` self-PR
  install in `scripts/fleet-app-scope.sh` and `GITHUB-APP-AUTH.md` — its `freshness.yml`
  has minted since #1123 and was never on the list — and the doc records the registration
  no register here can see: `FLEET_APP_PRIVATE_KEY` must be shared with every self-PR repo.

- **Tools installed with `mise use -g` are wired on a fresh shell.** Band-00 detection ran
  before `mise activate` put a mise tool's install dir on PATH, so every one came up with no
  `HAVE_*` flag, alias or init, and core-doctor's "not wired" block could only name per-tool,
  per-version dirs that `mise activate` rewrites on each `cd` — a fix that did not exist. The
  shims dir (`${MISE_DATA_DIR:-${XDG_DATA_HOME:-~/.local/share}/mise}/shims`) is the one fixed
  path mise keeps, one entry per installed tool, so it joins the bindir list in
  `zsh/00-tools.zsh` and its mirror `blib_user_bindirs_on_path` — first in the list, hence
  LAST in PATH order: `mise activate` still puts the real install dirs ahead of it, so which
  binary runs is unchanged. One more `-d` stat, no fork. A test pins the flag and the order.
  A shim is not the binary, though (a review catch): mise does not rewrite it when the tool
  it fronts is upgraded, so `_cache_eval` and `_cache_completion` keyed on its mtime would
  have served a stale init — or a negative cache — forever. Behind a shim they now key on
  `<mise data>/installs/<tool>`, whose mtime moves whenever a version is installed or
  removed; two tests pin the upgrade and the negative-cache reopening (#1257).
- **`fleet-gate-delta.sh` no longer judges a head that could not see a sibling when that head
  also carries a ✗.** The refusal keyed on `audit FAILED (--require-siblings`, which
  `audit-core.sh` prints only when nothing else failed — so a red `main` plus a failed sibling
  clone (the very case the delta exists for) skipped that sibling's gates in both runs and
  passed as judged. It now keys on the summary line the audit prints whenever any sibling
  was missing, inside `--compare`, where the suite drives it (two new cases); the red output
  also says that a reworded gate message reads as a new failure. `fleet-protection.sh`'s
  `policies=` column cites the documented endpoint it reads (#1254).
- **`make bench` reads hyperfine 2.0's export and measures the same thing on 1.x and 2.x.**
  2.0 (2026-10-07) moved `results[0].mean` under `summary.time_wall_clock` (schema 2), so
  every box already on it — Arch, Homebrew — failed closed with "could not parse hyperfine
  JSON"; the reader now takes either shape, and the stub exports both. 2.0 also stopped
  wrapping the command in `sh -c`, so `-N` is passed explicitly and a 1.x box no longer
  measures the shell's own fork into Core's startup (#1250).
- **`mise/config.toml` sets `idiomatic_version_file_enable_tools = ["node", "python", "ruby"]`.**
  The `legacy_version_file = true` line it replaces has not existed as a setting since mise
  2025.10: idiomatic files (`.nvmrc`, `.python-version`, `.ruby-version`) are off by default
  and opt-in per tool, so the comment's promise that repos "just work" was not being kept
  (#1250).
- **`fleet-vocabulary.sh` runs under mawk, Debian's and Ubuntu's default awk.** Its
  Makefile walker used `t` both as a function-local scalar and as a global array, which mawk
  refuses at parse time ("illegal reference to local variable t") — 130 behavioural cases
  red on any such box, invisible on CI's gawk and on the busybox and BSD lanes. The array is
  renamed.
- **`PORTING-MATRIX.md` footnote ¹⁶ says which viddy Leap 16.x ships.** Tumbleweed's
  `repo-oss` carries the Rust 1.3.1 line; Leap 16.0/16.1 carry the pre-rewrite Go 0.4.0, the
  same build ¹⁶ already describes for Alpine, and ¹⁸'s Leap entry now says so too. No cell
  changes; viddy stays a deliberate decline on openSUSE (#1260).
- **`PORTING-MATRIX.md` catches up with dotgibson/dotfiles-openSUSE#229 and the Kali lane
  move.** openSUSE now installs `jnv` (cargo), `gping`, `lnav` (Tumbleweed), `watchexec`,
  `git-absorb` and `ast-grep`, which footnotes ¹¹, ¹⁷, ¹⁹, ²¹, ²⁴, ²⁵ and ²⁶ had not been told
  (their counts and exception lists contradicted the generated table and ²¹ itself); ²⁷ no
  longer tells openSUSE to port a carapace block it has ported; ³² no longer calls Kali the
  single direnv gap now that `dotfiles-Debian` installs it for all three targets; the intro
  no longer credits the Kali column to Offense, and the repo-status note no longer calls
  Offense a Debian-family repo or Debian's floor "the only version-floor gate"; the
  "Transcribed from" sentence about headers no file carries any more is gone (#1251).

### Changed

- **CI tool pins: Claude Code CLI 2.1.285 → 2.1.300, Neovim 0.12.5 → 0.12.6** (its
  `NVIM_SHA256` refreshed through `make update-tool-checksums`). Both routine: no `# held:`
  comment, no security note in either release line (#1252).
- **`zsh-syntax-highlighting` pin roll `0bfcb582e71d` → `e6683f20e5c3` (#1267), recorded
  late.** The freshness bot landed it and it shipped in v7.15.1 without an entry; the
  upstream compare is one commit, +6/−1 in `highlighters/main/main-highlighter.zsh`, which
  stops the path highlighter looping forever when `$PWD` has been deleted (upstream #819).
  Plugin code this time, not docs — recorded here so the next host that pulls it knows what
  moved (#1254).
- **`.claude/tool-decisions.md` carries the 2026-10-06 and 2026-10-13 tool-scout outcomes**
  that the routine could not write itself: `jaq`, `scc`, `mise bootstrap`/`dotfile_groups`,
  mise background global-tool updates and mise dotfiles management declined, and delta as
  lazygit's diff pager (lazygit 0.66 + delta 0.20) on watch until both floors reach every
  lane (#1250).
- **Prose counts, corrected:** the fan-out is ten repos, not nine (`ci.yml`, `common.sh`,
  `22-ci-classify.sh`); `CLAUDE.md` says ~1,500 footnote lines and the doc-consistency agent
  40 footnotes; `core.manifest`'s layer summary names every layer it lists (#1251).

### Removed

- **The temporary `ubuntu-26.04` audit leg is gone.** `ubuntu-latest` now resolves to Ubuntu
  26.04 (the `audit (ubuntu-latest)` job of `main`'s 2026-12-01 `ci.yml` run reports 26.04.1
  LTS), so the extra leg only duplicated the required one. `ci.yml`'s audit matrix is back to
  `ubuntu-latest` and `macos-latest`, and `.github/actionlint.yaml` is deleted, since the
  `ubuntu-26.04` label was its only entry. The luacheck cache key keeps `matrix.os`, so the
  cache is not busted for nothing (#1201).

## [v7.16.0] - 2026-10-14

### Added

- **`sync-core.sh` refuses to vendor an unreleased commit.** `make sync` defaults to `main`,
  so an ad-hoc run put one repo on a `main` tip no release pointed at (dotgibson/dotfiles-Arch#203,
  stamped `v7.14.0-11-g200ebaa`, 32 minutes before v7.15.0 was tagged): unreleased behaviour
  landed in one repo ahead of the fleet, `core.version` understated what `core/` carried, and
  fleet-drift flagged it the next morning. The sync now classifies the resolved commit by the
  same alias-proof `git describe` it already stamps into `core.lock` and exits 1 unless the
  commit sits exactly at a `vX.Y.Z` tag. A tagless (greenfield) Core still syncs; a checkout
  that lacks the commit or its tags is told to fetch rather than called unreleased. The fan-out
  is unaffected (it passes the released SHA). `SYNC_ALLOW_UNRELEASED=1` is the explicit,
  logged override. `--dry-run` refuses too, so a rehearsal says what the real run would.

## [v7.15.1] - 2026-10-14

### Fixed

- **`PORTING-MATRIX.md` footnote ¹² no longer says `1password-cli` has no `::gentoo` atom.**
  The main tree carries `app-admin/op-cli-bin` (2.23.0, `~amd64 ~arm64`), a twin of GURU's
  `app-misc/1password-cli` (2.39.0, also `~arch`). GURU stays the route because it is newer,
  so ¹² now names the twin and says why it is not added, and ¹³ points at ¹². No cell changes;
  dotfiles-Gentoo's package list, bootstrap and keywords are untouched (dotgibson/dotfiles-Gentoo#214).
- **`PORTING-MATRIX.md` no longer says a privileged Gentoo bootstrap installs no gum.**
  dotgibson/dotfiles-Gentoo#218 adds `charm.land/gum/v2` to that path's go-install block,
  because gum has no ebuild and `gentoo/mise-tools.toml` covers only `--user`. Footnote ³⁰
  now names both providers. Footnote ³¹'s module-path table gains a `gum` row (six of eight
  rows now need more than the repo URL), and its "go-installed by no `bootstrap.sh`" line
  now names dotfiles-Gentoo. No cell changes.

## [v7.15.0] - 2026-10-11

### Security

- **GitHub now refuses a tag-pinned action in every Core-vendoring repo, and
  `make fleet-protection` goes red if one stops.** `sha_pinning_required` was on in only
  `dotfiles-core` and `dotfiles-MacBook`. It is now on in all eleven repos the script
  audits, which makes GitHub enforce rule 3 of the CI floor server-side: on sibling repos'
  own workflows, and on anything that reaches `main` without the text gate. The moving
  major survives. GitHub exempts reusable workflows ("can still be referenced by tag"), and
  a re-run of `dotfiles-Alpine`'s `lint-call.yml@v7` passed under enforcement. The new
  `--require-sha-pin` mode turns it on idempotently, keeps each repo's `allowed_actions`,
  and re-reads the server before it reports success. The admin report now fails a repo
  whose setting is off or cannot be read. It also reports `allowed_actions` and the count
  of Actions execution-protection policies, without gating either. CI's `--rulesets-only`
  run still skips the block, because it has no repo admin. Composite actions are not
  exempt, so `dotfiles-nvim` first SHA-pinned its `setup-core-tools@v7` references
  (dotgibson/dotfiles-nvim#9) and then turned the setting on too (#1226).

### Added

- **`TOOLS_OPTIN=none` says "nothing is opt-in".** A repo that installs every tool
  `core-doctor` probes had no way to declare it. An empty `TOOLS_OPTIN` means "not declared"
  and falls back to the default opt-in list, so on such a box a failed install of `lnav`,
  `ouch`, `jnv` and the rest rendered `·` instead of `✗`. `none`, alone, is now the explicit
  empty set: `_core_doctor_optin` treats every probed tool as expected, in the render and in
  `--json`. `check-capabilities.sh` accepts it and refuses `none` mixed with tool names. Empty
  keeps its meaning. A Core that predates this reads `none` as a list naming one nonexistent
  tool, which gives the same answer, so a repo can declare it before every box has upgraded.
  `dotfiles-Fedora` is the first user.

- **A Core PR is checked against the real sibling repos before it merges.** The new
  `fleet-gates` job in `ci.yml` clones the fleet beside Core and runs the audit's fleet-wide
  gates (§5f, §9m-§9p, theme and desktop-parity drift) that every other leg skips because it
  checks out Core alone. That gap let #1210 merge green and then refuse the v7.14.0 fan-out
  on dotfiles-Debian's stale `TOOLS_OPTIN` (#1239). The job is meant to be a required check,
  so it judges a delta: `scripts/fleet-gate-delta.sh` audits the PR's base and head against
  the same clones and fails only on a failure the PR adds. A sibling that drifts on its own
  therefore cannot block unrelated Core PRs. A failure already on `main` is a warning. A red
  means the sibling fix lands first, which is the fleet ratchets' existing order. The job holds
  no token, because the gates run sibling code (#1240).

### Changed

- **`PORTING-MATRIX.md` catches up with dotgibson/dotfiles-openSUSE#229.** openSUSE's
  `install/packages.txt` now lists Core's opt-in set: `hyperfine`, `ShellCheck`, `shfmt`,
  `lnav`, `git-absorb`, `gping`, `watchexec` and `python3-uv`; `jnv` comes from a
  `bootstrap.sh` cargo build. `lnav` installs on Tumbleweed only: Leap 16.0/16.1 do not ship
  it, so zypper skips it there and Leap's `TOOLS_OPTIN` keeps it opt-in. Each of the eight openSUSE cells in `gen-porting-matrix.sh` is now
  derived (`=`). Before that, `gen-porting-matrix.sh --check` exited 2 against the live fleet,
  which also hid every other drift check. The `uv` cell drops its ²¹ mark. That was openSUSE's
  last cell-level mark, so the `TOOLS_OPTIN` gate no longer demands that openSUSE list Core's
  whole opt-in set. Footnote ²¹'s coverage table gives openSUSE its own column and counts four
  repos whose `bootstrap.sh` installs from the family. Footnote ³⁰ no longer says openSUSE skips
  `uv`. The `TOOLS_OPTIN` gate's tests read the real matrix and keyed on that `uv` cell, so they
  now use Gentoo's column, whose `jj` and `ast-grep` marks also exercise the alias path.

- **`PORTING-MATRIX.md` now records that Arch installs `jujutsu`, `difftastic` and
  `ast-grep`.** dotgibson/dotfiles-Arch#201 adds all three to Arch's `install/packages.txt`.
  dotfiles-Arch declares no `TOOLS_OPTIN`, so `core-doctor` falls back to
  `_CORE_DOCTOR_OPTIN`, which lists none of them, and showed a ✗ on every fresh Arch box.
  Arch's three cells in `gen-porting-matrix.sh` are now derived (`=`), not asserted; the
  rendered table is unchanged. Footnote ⁸ no longer says Arch lists `jj` "only as a
  commented opt-in" (#1262).

- **`PORTING-MATRIX.md` footnote ²¹ now counts Fedora among the repos that install this
  family.** dotgibson/dotfiles-Fedora#209 puts `hyperfine`, `ShellCheck`, `shfmt`, `lnav` and
  `git-absorb` in Fedora's `install/packages.txt`. Its `bootstrap.sh` cargo-builds `ouch`,
  `gping` and `watchexec`. The footnote said "two repos' `bootstrap.sh`" and "the other seven
  repos", and its table grouped Fedora with the detect-only repos. The table now has its own
  Fedora column, the counts read three and six, and new notes cover two Fedora specifics:
  `ouch` is built without `unrar`/`bzip3`, and Fedora has no `--no-extras` to decline these
  tools. Footnotes ⁸ (`jj`), ¹¹ (`ast-grep`), ¹⁷ (`jnv`), ¹⁹ (`gping`), ²⁴ (`lnav`),
  ²⁵ (`watchexec`), ²⁶ (`git-absorb`) and ³⁰ (`uv`) made the same per-repo claims and now name
  Fedora too. ³⁰ also records that `mise exec go@latest` no longer downloads Go under Core's
  `auto_install = false`, so the five bootstraps that use it (Arch, openSUSE, Alpine, Gentoo,
  Fedora) need `mise install go@latest` first. The ²¹ notes and the `_CORE_DOCTOR_OPTIN`
  comment in `zsh/30-functions.zsh` say how `core-doctor` classifies these rows on Fedora:
  it declares `TOOLS_OPTIN=none` (dotgibson/dotfiles-Fedora#212), the empty-set form added
  in this release, so a failed install there shows `✗`, not `·`.
- **`/release-readiness` actually checks the editor pin.** The scheduled job allows
  `./scripts/check-nvim-freshness.sh` as a literal command, but the routine only named the
  script loosely. The first run (#1245) ran neither form: it reached for `gh release list`, was
  refused, and reported a current `nvim.lock` as unverified. Step 4 now lists the three
  fleet-state commands exactly as the job grants them, says no other tool is needed for the
  editor row, and spells out the exit codes. Exit 0 with `✓` means current, exit 0 with a
  SKIP means unverified, exit 2 means behind, and exit 1 means the lock is broken.
- **`/release-readiness` checks the fleet-wide gates against the sibling repos before a
  tag.** A Core PR's CI checks out Core alone, so every gate that reads a sibling (§9m-§9p,
  theme and desktop-parity drift) skips there. Until now the first run that could see a
  sibling break was `sync-fanout`'s pre-fan-out audit, after the tag was cut. That is how
  #1210's correct Kali matrix cells merged green and then redded the v7.14.0 fan-out on
  dotfiles-Debian's stale `TOOLS_OPTIN` (#1239). The weekly job now checks Core out beside
  the fleet and runs `audit-core.sh --scope none` before the routine, with both tokens
  withheld from that step because the gates run sibling code. Any `✗` there is a HOLD, and
  a gate that could not see its sibling is reported as unverified, not as a pass. This is
  the fallback half of #1240. The PR-time half is the `fleet-gates` job (#1243, under
  Added), which closed #1240.
- **`RELEASE-STRATEGY.md` no longer lists making `audit-arch` and `audit-alpine` required
  checks as future work.** The `main` ruleset already requires both, alongside the Ubuntu and
  macOS audit legs, and it binds admins too. The "Still worth doing" item still pointed at the
  classic branch-protection settings page that the fleet retired. The CI bullet now says what
  the ruleset enforces.

### Fixed

- **Three Arch version stamps in `PORTING-MATRIX.md` had fallen behind `extra`.** Re-checked
  2026-10-11 against `archlinux.org`:
  - Footnote ²⁵'s Arch/Homebrew `watchexec` bullet goes from 2.7.3 (`2.7.3-1`) to **2.8.0**
    (`2.8.0-1`). `formulae.brew.sh` also has 2.8.0, so the two moved together again and the
    shared bullet stays shared.
  - Footnote ³²'s Arch `direnv` stamp goes from 2.37.1-1 to **2.38.2-1**.
  - The Arch `neovim` row in `scripts/fleet-package-versions.tsv` goes from 0.12.5 to
    **0.12.6**. The rendered table is regenerated with `gen-porting-matrix.sh --local`; it is
    still above the ≥ 0.12.0 floor.

  None of these changes a package name or a cell. Surfaced by `/os-package-availability arch`
  (dotgibson/dotfiles-Arch#197). The AUR names that report could not reach (`carapace-bin`,
  `sesh-bin`, `1password-cli`, `viddy`) were checked separately through the AUR RPC, and all
  four still resolve.

## [v7.14.0] - 2026-09-29

### Security

- **The CI floor bans the `pull_request_target` trigger.** It runs a fork's pull request in
  the base repo's context, with its secrets and a write-capable token, which is the
  precondition for a "pwn request". GitHub starts blocking it by default on 2026-11-02 for
  repos on the default policy, and rule 10 of `scripts/modern-baseline.yml` makes that
  permanent whatever a policy later allows. `check-modern.sh` reads the `on:` block itself:
  the scalar, flow and block forms, quoted or bare, and first-level entries only. A comment,
  a branch filter or an `env:` value that names the trigger does not fire. That is why it is
  not a `banned_patterns` entry, which would red the baseline's own rule 1 rationale. It was
  free to add: no repo in the org declared the trigger on its default branch (#1215).
- **The `pull_request_target` ban now reaches every repo that calls `lint-call.yml@v7`.**
  The reusable workflow's `actionlint` job gains a step that runs `check-modern.sh
  --banned-triggers caller`: rule 10 alone, from the Core checkout, over the caller's own
  workflows, including ones not yet committed. It blocks from the start, because every
  caller was measured clean first. Rule 10's walker is now one function that both the
  floor and the new mode call, so the fleet check cannot drift from Core's. A caller that
  pins the workflow to a SHA newer than the `v7` tag gets a warning, not a false red.
  `dotfiles-Windows`, `dotfiles-web` and `htpx` do not call `lint-call.yml`, so they are
  not covered yet. All three are clean today (#1215).

### Fixed

- **The openSUSE Tumbleweed `tree-sitter-cli` row moves to 0.27.0.** Tumbleweed's `tree-sitter`
  went 0.26.8 → 0.27.0 (checked 2026-09-29; 0.26.8 has left the index), and both Leap 16.x
  lanes stay at 0.26.8. All three still clear the ≥ 0.26.1 floor. Footnote ⁵ also named the
  split-off library `libtree-sitter0_26` for every openSUSE lane. That library is named for its
  soname, so Tumbleweed now ships `libtree-sitter0_27`. Reported by
  dotgibson/dotfiles-openSUSE#217.

- **The relink fix now names which checkout to run.** `core-doctor`'s relink row and the
  "relink pending" nudge used to say `run ./bootstrap.sh --links-only`. On a box with both an
  OS checkout and a role checkout, running the wrong one moved the whole Core surface onto
  that repo's vendored Core, possibly an older one, and the doctor then read `current`. The
  line now names the loaded checkout's own script, for example
  `run ~/dotfiles-Offense/bootstrap.sh --links-only`, quoted when the path needs it (#1213).
  The `other` state no longer stops at "last relinked from another checkout". It appears
  after a partial `--only`/`--skip` run of the other checkout, or a moved one. It now names
  both fixes, since either checkout's full `--links-only` run re-stamps the box. Which one
  _should_ own Core stays an open question in #1211 (#1218).

- **`make audit` from a fleet shell no longer reds four cases CI calls green.** The
  behavioral suite's host scrub now also drops `BROWSER` and every `ATUIN_*` variable.
  Core's own `00-tools.zsh` exports `BROWSER=w3m` on a headless box (WSL included), and an
  operator who opted into the atuin daemon exports `ATUIN_DAEMON__ENABLED=true`. Both leaked
  into the cases that pin the unset state: the GUI and macOS browser cases, and the daemon
  guard's never-opted-in pair. That is how the v7.13.0 cut went red locally on a tree CI
  had passed. Every case that wants one of these variables sets it explicitly.
- **An operator who exports a Core knob no longer reds `make audit` either.** Exporting
  `CORE_SHADOW_CLASSICS=0` in `~/.zshenv`, as the v7.13.0 notes suggest, failed the
  suite's "knob unset" shadow case. The host scrub now unsets every `CORE_*` variable that
  `zsh/` reads, including one read arithmetically as `((CORE_X))` with no `$`. The list is
  derived from the sources, ignoring comments, so a new knob is covered without an edit. `core-doctor`'s `unknown` relink row also drops its "live check" hint. That check
  proved the capability contract was live, not that this box had relinked, so a pass read
  as "you're fine" when it wasn't (#1204).
- **The weekly `/freshness-triage` routine can now check the CLI tool pins it reports on**
  ([#1203](https://github.com/dotgibson/dotfiles-core/issues/1203)). Its "CLI tool pins" row
  asks for each `scripts/tool-versions.env` pin against upstream, but neither the routine's
  `allowed-tools` nor the job's mirrored `--allowedTools` granted a release lookup, so the
  row came back "not checked" (#1193). Both lists now grant the read-only
  `gh release view` and `npm view`, and the routine says which to use for which pin.

### Changed

- **A bootstrap no longer downgrades Core on a box with two checkouts.** An OS repo and a
  role repo stacked on it each vendor Core, and each bootstrap linked the whole Core surface
  from its own copy. So running the OS repo's bootstrap after the role repo's could quietly
  swap in an older Core, and `core-doctor` then read `current`. The shared driver now checks
  the Core already linked. If it comes from another checkout with a newer `core.version`, the
  run leaves every Core link alone, still wires its own layer, says why, and leaves the relink
  stamp as it was. `--force-core` overrides. An unreadable version or an equal one relinks as
  before (#1211).
- **The maintenance bots' Claude Code CLI pin rolls forward, 2.1.281 → 2.1.285.** The weekly
  freshness review ([#1193](https://github.com/dotgibson/dotfiles-core/issues/1193)) found it
  the only `scripts/tool-versions.env` pin behind upstream that is not deliberately held. It is
  an npm install, so there is no `*_SHA256` to refresh. `shfmt` stays held at 3.13.1 (#813).
- **CI audits on Ubuntu 26.04 ahead of the `ubuntu-latest` switch.** `ci.yml`'s audit
  matrix gains a temporary `ubuntu-26.04` leg, because `ubuntu-latest` rolls to 26.04 between
  2026-10-19 and 2026-11-19 and the new image changes or removes tools. The leg is not a
  required check, so a 26.04 break shows up before the switch without blocking a merge. It
  comes out once the rollout completes. The luacheck cache key now includes the matrix OS so
  the two Ubuntu legs do not restore each other's natively built tree. `.github/actionlint.yaml`
  returns to declare the label, because the pinned actionlint 1.7.12 does not know it yet and
  would red the audit on every leg (#1200).
- **The fleet's pinned shfmt moves 3.13.1 → 3.14.1, ending the #813 hold**
  ([#1217](https://github.com/dotgibson/dotfiles-core/issues/1217)). The hold assumed the
  bump would add `::warning::` nags to consumer repos that pass today. Measured against every
  sibling's `main`, none of the ten `lint-call.yml` consumers passes today, and 3.14.1 leaves
  each one's count of drifting files unchanged. The one consumer where shfmt _blocks_ is
  `dotfiles-MacBook`'s `make fmt-check`, and it was rewritten first to a form both versions
  agree on ([dotfiles-MacBook#275](https://github.com/dotgibson/dotfiles-MacBook/pull/275)).
  `SHFMT_SHA256` is refreshed, and the `tool-versions.env` note now says where the next
  output-changing bump can bite. Core's own scripts are unaffected, since Core does not run
  shfmt.
- **`make fleet-protection` now reports each repo's Actions execution settings.** After the
  ruleset rows, the default run lists whether GitHub itself refuses a tag-pinned action
  (`sha_pinning_required`, the server-side twin of `check-modern.sh` rule 3) and the
  `allowed_actions` policy. The rows are reported, not gated: they never change the exit
  code until the fleet decides whether to enforce them. An unreadable setting prints as `?`,
  not as "not required". They need repo admin, so `--rulesets-only`, the CI mode, skips them
  and says so. The first run shows SHA pinning required on 2 of the 11 repos it covers:
  `dotfiles-core` and `dotfiles-MacBook`. `--help` now prints the whole header instead of a
  fixed line range that had fallen out of date (#1226).

### Added

- **`jc` is part of the stack: it turns command output into JSON.** `ps aux | jc --ps`,
  `jc dig example.com` and a few hundred other parsers hand `jq` something to transform.
  Before this, Core's JSON tools could transform, grep and explore JSON but could not
  produce it from `ps`, `ss` or `dig`. It is its own command with no alias, probed by
  `zsh/00-tools.zsh` and listed in core-doctor's `data / net` group. Every OS repo now
  installs it. `PORTING-MATRIX.md` gains a `jc` row and footnote ⁴⁰, which records the two
  exceptions: openSUSE Leap 16.x has no package, so it is declared opt-in there, and
  Gentoo's `dev-python/jc` is testing-keyworded only (#1208).

### Documentation

- **`/modernize` now re-checks its standing watches on every run.** Some floor changes wait
  on an upstream event, so the routine gains a _Standing watches_ list and reports each one
  as still watching or trigger met. It starts with two. One is workflow dependency locking
  (#1223), which would extend the SHA-pin rule to an action's transitive and composite
  `uses:` once GitHub ships a public preview. Rule 3 in `scripts/modern-baseline.yml` now
  names that gap. The other is the retirement of the `macos-15` and `windows-2022` runners
  (#1222).

- **The README's install steps now put the OS layer before a role repo.** Offense used to be
  shown cloned and bootstrapped on its own, but it ships no OS layer: Kali needs
  `dotfiles-Debian` first, and Defense needs whichever OS repo the box runs. The WSL
  mirrored-networking note now points at `dotfiles-Debian/wsl/windows.wslconfig.example`,
  because Offense no longer carries that file.
- **`PORTING-MATRIX.md` no longer promises installs that don't happen.** Kali's `yazi` and
  `viddy` cells read `cargo²¹` (available, not installed): `dotfiles-Debian` installs Kali's
  `cargo` but cargo-builds nothing with it. Footnote ¹³ says Arch only _hints_ the AUR
  `1password-cli`, and that the vendor-repo setup is key-first rather than rolled back.
  Footnote ¹⁵ drops a `go install` fallback for glow/gum that never existed. Footnote ¹⁸
  counts four openSUSE installers and two `curl | sh` routes now that yazi's is gone. The
  lineage notes name NixOS as its own lineage and Offense as a role layer on
  `dotfiles-Debian`. Found by the weekly doc-audit (#1192).
- **`PORTING-MATRIX.md` footnotes ⁵ and ³³ stop saying `dotfiles-Fedora` has no version floors**
  ([dotfiles-Fedora#203](https://github.com/dotgibson/dotfiles-Fedora/issues/203)).
  dotfiles-Fedora#193 landed both floors on 2026-09-17: the `# min:` pair on `neovim` and
  `tree-sitter-cli`, a warn-only `NEOVIM_FLOOR`, a tree-sitter cargo fallback that runs only
  below `TREESITTER_FLOOR`, and a floor-agreement gate. Both footnotes now describe that, and
  ³³ drops its claim that Fedora was the last non-rolling target without a floor.

## [v7.13.0] - 2026-09-25

### Added

- **Each box now records which Core it last relinked against, and says when it is behind.**
  `core.lock` records what a repo vendored, and nothing recorded what a box had relinked. So
  the fallback deletion in #763 had to guess when the fleet had re-bootstrapped, and the only
  check was a one-liner typed on each host. `bootstrap.sh` (via `blib_main`, or
  `blib_write_relink_stamp` for a bootstrap off the driver) now writes
  `${XDG_STATE_HOME:-~/.local/state}/dotfiles-core/bootstrap.lock`, host state in
  `core.lock`'s read-never-sourced shape. It holds `core_sha`, `core_tag`, the lib that ran,
  the mode and when. A dry run, an `--only`/`--skip` partial wiring or an aborted run leaves
  the previous stamp. An identical re-run touches nothing, so the scaffolded `check-links.sh`
  idempotency witness stays silent. `core-doctor` gains a `relink` row and a `.relink` key in
  `--json`, which print `relinked at v7.11.0 — repo vendors v7.12.0, run ./bootstrap.sh
  --links-only`. A "relink pending" line fires at shell start only on a real mismatch
  (`CORE_RELINK_NUDGE=0` silences it). A box bootstrapped before this reads `unknown`, never
  red. `bootstrap-test.yml`'s links-only leg asserts the stamp wherever the vendored lib knows
  it (#1154).
- **`CORE_SHADOW_CLASSICS=0` stops Core taking over standard command names.** An operator
  who works on other people's machines trains habits on Core that fail elsewhere.
  `cd`→`z` jumps by frecency where `cd` would have errored on a typo, and `rm -i` teaches
  you to expect a prompt that no foreign box gives. Exported before the shell loads Core
  (in `~/.zshenv`), the knob skips every alias in `zsh/20-aliases.zsh` that takes over a
  standard name: `ls`, `cat`, `cd`, `vim`, `diff`, `rm`/`cp`/`mv`, `mkdir`, `tree`, `du`,
  `ps`, `top`/`htop`, `watch`, `df`, `ping` and `help`. The names that collide with
  nothing (`ll`, `la`, `lt`, `llt`, `catp`, `cdi`, `bat`) stay. It is unset by default,
  so nothing changes for anyone who does not set it. In `aliases.md` each governed row now
  has a Note that starts with _shadow_, and the suite reads the shadow set from those
  comments, so a new shadow without the gate fails. Removing the shadows outright was
  decided against until a real incident is recorded, the same bar as #692 (#1155).

### Documentation

- **The bash 3.2 floor stays, and `PORTABILITY.md` §1 now says why.** Retiring it for
  `lib/*.sh` behind a re-exec stage-0 was costed first (#1153). It would shed about 30
  lines of `lib/`. The injection guard stays because namerefs still expand a subscript, the
  §5k gate stays re-scoped, and a `blib_main` stage-0 misses `dotfiles-MacBook`, the only
  host on 3.2. `RELEASE-STRATEGY.md` §2 records it as a candidate declined before it reached
  the Breaking Backlog.

## [v7.12.0] - 2026-09-24

### Security

- **The CI floor's template-injection rule now covers push-trigger ref names and workflow
  inputs.** Rule 7 of `scripts/modern-baseline.yml` bans an attacker-influenced `${{ }}`
  expression inside a `run:` body, and it named `github.head_ref` — the fork branch on a
  pull request — but not `github.ref_name`, which on a `push` or tag event is the same
  attacker-chosen string by another trigger (git refnames allow `$ ; & | ( ) { }`). It now
  bans `github.ref_name` and, for uniformity, `github.base_ref`. And its `inputs.` exemption,
  earned by the composite `setup-core-tools/action.yml`, was applied to every gated file,
  which left bare `inputs.*` ungated in the workflows — where it is `workflow_dispatch` free
  text or a value a sibling repo feeds one of Core's `*-call.yml@vN` workflows. A new rule
  7b (`banned_run_interpolation_contexts_workflow_only`) bans it under `.github/workflows/`
  alone. Both were free: every occurrence in the tree was already routed through `env:`
  (#1160).

- **The CI floor bans `secrets: inherit`, and Core stops documenting it.** The caller
  example at the top of `claude-routines-call.yml`, the shape the seven OS repos were told
  to copy, passed `secrets: inherit`. That hands the called `@v7` workflow every secret the
  caller repo holds, declared or not, at a moving tag the caller does not pin. The seven live
  callers had already moved to the explicit `CLAUDE_CODE_OAUTH_TOKEN:` mapping, so only the
  comment was wrong, and it now shows the mapping. A new rule 9 in `scripts/modern-baseline.yml`
  (`banned_call_secrets`) reads the value the way rule 5b reads `write-all`: anchored to the
  key, bare or quoted, a trailing comment tolerated. It was green on arrival, and no workflow
  in the fleet passes it (#1160).

### Changed

- **Two zsh plugin pins roll forward in `zsh/45-plugins.zsh`** (#1156, the freshness bot):
  `zsh-history-substring-search` `14c8d2e0ffae` → `a0bdb0d47dba` and `zsh-syntax-highlighting`
  `2fc57d63067c` → `0bfcb582e71d`. This is the one change in the release that reaches a
  host, so it is recorded here even though a bot landed it — `CONTRIBUTING.md` has no
  carve-out for automation. Both ranges were read against the upstream compare: the first is
  two commits touching only `README.md` (+2/-2, a zplug snippet fix), the second one commit
  adding an Arch install path to `INSTALL.md` (+8/-0). So the pins move and no plugin code
  does; the other six pins were already current.
- **The scaffold's README is now linted for real, and held to Core's.** The suite drove the
  scaffolded repo's markdown leg through a shim that records argv and exits 0, so the README
  `new-os-repo.sh` writes was never judged by the `.markdownlint.jsonc` it writes beside it,
  and its hand-copied shield block could drift from Core's unnoticed (#1162).
  `35-new-os-repo.sh` now runs the real `markdownlint-cli2` on it wherever the tool is
  installed (CI's main leg installs the pinned one), and asserts the header and every
  shield link definition match Core's `README.md` with the repo name swapped. `dotgibson-*`
  (Core's release, on purpose) and `ci-url` (`lint.yml`, not `ci.yml`) are the stated
  exceptions.
- **`new-os-repo.sh` writes the fleet's shield row into the README it scaffolds.** A checkup
  that fetched every badge and link target across the fifteen public READMEs found the two
  newest repos opening with no shield row at all — `dotfiles-NixOS` because this scaffold
  wrote none, and its generated `.markdownlint.jsonc` deliberately left out the MD033
  allowance the row needs ("a fresh OS repo has no showcase page"). The scaffold now writes
  the eight-badge row above the title, the link definitions at the end, the CI badge pointing
  at the `lint.yml` it also writes, and the scoped `MD033` `allowed_elements` stanza the
  siblings carry — so the next repo starts where dotfiles-NixOS had to be brought to by hand
  ([dotfiles-NixOS#11](https://github.com/dotgibson/dotfiles-NixOS/pull/11)). The same
  checkup fixed a dead bash link here (#1151), two logo slugs simple-icons no longer ships in
  each of `dotfiles-Windows` and `dotfiles-Defense`, and `dotfiles-Offense`'s Python badge,
  which read CPython's GitHub releases — it publishes tags — and rendered "no releases or repo
  not found".
- **Two tool pins roll forward: `markdownlint-cli2` 0.23.2 → 0.23.3 and the maintenance
  bots' Claude Code CLI 2.1.273 → 2.1.281.** The weekly freshness review (#1159) found them
  the only pins behind upstream that are not deliberately held. `markdownlint-cli2` 0.23.3
  only updates dependencies, and both versions pin the `markdownlint` library at 0.41.1, so
  no rule is added, renamed or given a new default in Core or in the `lint-call.yml`
  consumers. The pre-commit hook's `rev` moves with it, because §9 keeps the two in step.
  Both are registry installs, so there is no `*_SHA256` to refresh. `shfmt` stays held at
  3.13.1 (#813).
- **Both atuin guard premises re-measured against 18.23.0; both `VERIFIED_AGAINST` anchors move**
  ([#1158](https://github.com/dotgibson/dotfiles-core/issues/1158), run 35956975589). Upstream
  released 18.23.0 on 2026-09-22, one minor past the 18.22.0 the anchors in `zsh/00-tools.zsh`
  carried. One `atuin-guard-verify` dispatch, checksum and build-provenance verified:
  silent discard `holds` (its report job skipped), and autostart self-healing is `moved`
  exactly as it was on 18.22.0. `absent` and `stale` spawn a daemon and land their row, and
  `wedged` blocks on the pidfile lock and loses it (upstream `atuinsh/atuin#4114`, still open).
  That is the shape #1102 already answers by probing and warning rather than standing down, so
  the auto-filed #1177 asks nothing new of Core. Editing an anchor is a claim that the premise
  was re-measured at that version, so this is that claim and not a version bump.

  18.23.0 continues 18.22.0's direction, and the block now says so: an FTS index over captured
  command output and a sync engine replacing the event bus both sit behind the socket, with no
  client-side spool or direct-write fallback (the one PR that would have changed the client's
  connect shape, atuin #4168, closed unmerged). A dead socket still discards, and
  `atuinsh/atuin#3382` (accept-but-silent) is still open, so the steer away from socket
  activation stays.

### Fixed

- **The test suite no longer writes to the developer's real `~/.config/zsh/.zshrc`.** Every
  fixture moves `HOME` into the sandbox, but an interactive fleet shell also exports
  `ZDOTDIR=~/.config/zsh`, and the driver defaults `ZDOTDIR` only when it is unset. So a
  `make audit` (or `make release`) run from such a shell had the driver and scaffold
  fixtures re-point the real `$ZDOTDIR/.zshrc` into a temp dir, deleted at exit, and the
  next shell started bare. The same inherited mise activation state made sandboxed shells
  error on an untrusted `mise/config.toml`, so the audit went red locally while CI stayed
  green. `test-core.sh` now unsets `ZDOTDIR`, the four `XDG_*_HOME` dirs and every
  `MISE_*`/`__MISE_*` variable before any fragment runs, and `05-suite-shape.sh` asserts
  that none survive. The `test/check-links.sh` that `new-os-repo.sh` scaffolds clears the
  same variables itself.
- **The fan-out count gate no longer reads binary files.** `_core_fanout_count_hits` ran its
  awk over every tracked file, `assets/demo.gif` included, so every `make audit` printed a
  gawk `Invalid multibyte data detected` warning under a UTF-8 locale. It now skips any file
  containing a NUL byte. It does not use `grep -I`, because BusyBox grep accepts that flag
  and ignores it. The verdict never changed (a GIF makes no fan-out claim); the audit's
  output is quieter.
- **`new-os-repo.sh` writes the `LICENSE` its README shield advertises.** The shield row
  added above carries an MIT License badge linking `blob/main/LICENSE`, but nothing wrote
  that file (it is in neither `core.manifest` nor `core.vendor`), so a new repo's first
  push would show `license | not identified` and a link that 404s. The scaffold now writes
  Core's `LICENSE` (the whole fleet's, byte for byte) with the birth year, and the
  generated `.markdownlint.jsonc` names the real reason `MD041` is off: the README opens
  with the back-to-top anchor and shield row, not an H1.

### Documentation

- **`PORTING-MATRIX.md` and the README stop contradicting the fleet**
  ([#1174](https://github.com/dotgibson/dotfiles-core/issues/1174), from the #1157 sweep).
  The sesh row's Arch cell asserted `AUR⁹`, but `dotfiles-Arch` go-installs sesh and says
  the AUR `sesh-bin` is not needed; it is now `go⁹`, and footnote ⁹ names Arch among the
  go-install consumers. Footnote ³³ gave Gentoo's `~arch` neovim range two ways eleven lines
  apart (0.12.5 and 0.12.3); both now read 0.12.5, as the TSV does. Footnote ³⁴ said jq 1.8.2
  reached "all three" supported Alpine stable branches; Alpine carries four, and 3.21 is
  still on 1.7.1. The README's install steps gain the Defense clone and name Debian and
  NixOS among the Linux distros, matching the "all ten bootstraps" line beneath them.

- **Every registered README hero is now filmed** — the tenth, `dotfiles-NixOS`'s, landed as
  [dotfiles-NixOS#8](https://github.com/dotgibson/dotfiles-NixOS/pull/8), so the "still to
  be filmed" prose in `CLAUDE.md`, `assets/hero-repos.txt` and `assets/README.md` is retired.
  It was the one row no rootless chroot could film — its host guard asserts
  `sudo nixos-rebuild switch --upgrade` and `up -n` probes `$PATH` for it — so it was filmed
  on NixOS-WSL, and `assets/README.md` gains "Filming the NixOS hero": the two-rebuild
  install, nixpkgs' own render kit (vhs 0.11.0, not the 0.12.0 that writes no gif), the
  Adwaita Mono rejection the `❖` fallback needs, and the trap that is NixOS-WSL's alone — a
  `nixos-rebuild switch` resets the kernel-global `binfmt_misc` table, which every distro on
  the machine shares, so the distro you drive from loses `wsl.exe` until it is re-registered
  (the recipe is there). The install also surfaced
  [dotfiles-NixOS#6](https://github.com/dotgibson/dotfiles-NixOS/issues/6): `home.nix` named
  two attributes nixpkgs does not have, invisible to that repo's parse-only gate. `§9k`'s
  rule stands: a registered tape with no gif is a skip, so a re-render that has not landed
  never blocks the gate.
- **`PORTING-MATRIX.md` gains an eza fleet-version table (footnote ³⁹), against a 0.23.5
  floor.** 0.23.5 added `--hyperlink=auto` and lines-of-code counting, and an older eza
  rejects the flag outright. The `/tool-scout` scan in
  [#1158](https://github.com/dotgibson/dotfiles-core/issues/1158) held it on a watch that ends
  only when every lane is at or above that version, and until now nothing recorded where the
  lanes sit. `scripts/fleet-package-versions.tsv` now carries seventeen rows, each read from
  the distro's own index. Seven are at or above; Alpine edge/3.24/3.23 and Gentoo stable are
  one patch short on 0.23.4; Ubuntu 24.04 (0.18.2), both Leap backports (0.20.4), Debian 13
  (0.21.0) and Alpine 3.22/3.21 are further back. `gen-porting-matrix.sh` registers the block
  and marks the eza row. Core enforces no eza floor, and `zsh/` passes no flag that needs one.

## [v7.11.0] - 2026-09-18

### Changed

- **`gen-desktop-parity.sh`'s registry is the placement shape `gen-theme.sh` already has**
  ([#1144](https://github.com/dotgibson/dotfiles-core/issues/1144), second of two; closes it).
  The move onto the shared library (#1145) kept its registry as it was: a `repo<TAB>path`
  array with the one block id held apart in a constant — the same facts as a
  placement `BLOCKS` (`id path repo`), permuted, because there was exactly one block. It is
  now that `BLOCKS`: one block, two rows, the same id on both, and the sibling checkout is
  resolved through the library's `region_block_path` rather than a second copy of the
  `resolve_repo_dir` + `-e .git` rule. With that, all four region generators declare exactly
  one registry, named `BLOCKS`, whose first column is the block id — the prefix contract the
  first half of #1144 documented — and the region-library bullet in `CLAUDE.md` stops saying
  the registries are "still four different shapes". Both live copies verify byte-identically;
  what stays this script's is the policy (an absent sibling is exit 3, a present sibling with
  a missing file or region is exit 1), which no registry column carries.

- **The four region generators' registries are one shape — and the measurement says two,
  not one** ([#1144](https://github.com/dotgibson/dotfiles-core/issues/1144), first of two).
  One symptom was left by #1129 deliberately: `gen-theme.sh` and `gen-aliases.sh` each had a
  `BLOCKS` that meant different things, `gen-porting-matrix.sh`'s registry was three parallel
  variables (`BLOCK_IDS`, `LOCAL_BLOCKS`, `FV_TOOLS`), and `gen-desktop-parity.sh` held its one
  block id outside its registry altogether. The issue asked whether the differences were
  accidental or real before anything converged. Column by column they are **two honest
  shapes**: a _placement_ registry (`id path repo`) for blocks that live in many files, some
  in sibling repos — theme has it, desktop-parity has the same facts permuted — and a
  _descriptor_ registry (`id …`) for a single target document whose rows say how to render
  each block — aliases has it, porting-matrix had it split three ways. They do not merge: the
  five-column union would put a constant path on 21 alias rows and two empty columns on 18
  theme rows, documenting nothing. What they share is a **prefix contract**, now documented
  and read by `scripts/lib/gen-region.sh`: one registry per generator, named `BLOCKS`, a TSV
  heredoc, column 1 the block id, the columns declared in the comment above it.

  **What that bought.** `gen-porting-matrix.sh`'s three variables are one
  `id<TAB>scope<TAB>tool` table, so three of its preflight checks — a subset or a tool naming
  an unregistered id, a tool mapped twice — are impossible by construction and are gone; the
  comment warning the suite off matching `LOCAL_BLOCKS` when it grepped `^BLOCK_IDS=` is gone
  with them, because there is one variable. The behavioural suite's four bespoke `awk`
  source parsers (five with `PKG_ROWS`) are one library call, `region_registry_from_script`,
  which lives beside the shape it parses. `gen-theme.sh`'s hand-rolled sibling resolver and
  by-file preflight grouping are the library's `region_resolve_targets` and
  `region_preflight_targets`, which `gen-desktop-parity.sh` takes next. `aliases.md`,
  `PORTING-MATRIX.md` and every themed consumer regenerate byte-identically.

  **One behaviour moved, on purpose.** "Is this sibling checked out?" is now the fleet's one
  rule everywhere — `resolve_repo_dir`, then `-e <dir>/.git` — where `gen-theme.sh` alone had
  tested the bare directory, so a same-named directory that was not a clone read as checked
  out there and as absent in `gen-porting-matrix.sh` and `gen-desktop-parity.sh`. It now
  reads as absent (exit 3, reported) in all three.

- **The last generator is on the shared library, the last off-grammar marker is gone, and
  the pair that lived in two other repos was renamed without a red in between**
  ([#1129](https://github.com/dotgibson/dotfiles-core/issues/1129)).
  `gen-desktop-parity.sh` was the outlier on both counts: its markers carried no `core:`
  prefix and no block id — `grep -Fx` against two hardcoded literals, in a file format that
  could therefore hold exactly one generated region forever — and it kept its own awk
  renderer, its own count checks and its own atomic install. It now calls
  `scripts/lib/gen-region.sh` like the other three, and every live copy carries
  `<!-- core:desktop-parity:gen parity -->`. **There is no second marker regex left in this
  repo.**

  **The interesting part is the sequencing, not the diff.** This generator's only live
  marker pairs are in `dotfiles-Windows/desktop/PARITY.md` and
  `dotfiles-MacBook/sketchybar/PARITY.md`, so Core and those repos could not change a string
  in one commit — whichever side moved first would red the other, and
  `.github/workflows/parity-check.yml` clones both siblings from `main` weekly and runs
  `--check --strict`. So it took three: Core learned the canonical form while still
  _accepting_ the id-less pair
  ([#1143](https://github.com/dotgibson/dotfiles-core/pull/1143)), the two siblings were
  renamed one repo at a time
  ([dotfiles-Windows#272](https://github.com/dotgibson/dotfiles-Windows/pull/272),
  [dotfiles-MacBook#259](https://github.com/dotgibson/dotfiles-MacBook/pull/259)), and the
  legacy arm goes here. The gate was green at every step, including the mixed state where
  one copy was renamed and the other was not — which was checked, not assumed.

  **A copy left behind now reds, and that is a new assertion rather than a side effect.** A
  legacy marker no longer matches the grammar at all, so it is not a marker — it is prose.
  Without a check the walker would pass such a file through untouched, the byte comparison
  would compare it against itself, and `--check` would report green over a copy it no longer
  covers: coverage loss reading as health. `region_preflight_file` turns that into
  `registered block is missing: parity`, and the behavioural suite pins it in the failing
  direction.

  **Severity is translated on purpose, and the code says so.** The library returns 2 — _this
  document is structurally broken_. This generator still exits **1**, because an unmarked
  copy is the drift being gated rather than an absence, and `audit-core.sh` §9i is written
  around exactly that; propagating the library's return code would file a broken marker as
  "the gate could not run". No gate id moved, and §9i, §9d, §9g and §9h contain no marker
  literals at all.

  One user-visible message changed: an `end` before its `gen` is now reported as
  `unterminated 'core:desktop-parity:gen parity' region` rather than the generator's own
  _appears before_. That is the point rather than collateral — since
  [#1141](https://github.com/dotgibson/dotfiles-core/pull/1141) the preflight and the
  walker report the same faults in the same words, and keeping a hand-written ordering grep
  for a nicer sentence would have left exactly one hand-written marker check alive in the
  repo. Two checks the old generator could not express at all came free: a **crossed or
  nested** pair, and a **block id nobody renders** — the second being unrepresentable under a
  grammar with no ids.

  **What #1129 did not do, on purpose.** Its third listed symptom was that the registries are
  per-generator and structurally different, and they still are: two generators call theirs
  `BLOCKS` and mean different columns, one has three parallel registries, and one holds its
  block id outside the registry entirely. Four awk parsers in the suite read those registries'
  _source shape_ — a coupling `gen-porting-matrix.sh` already documents as load-bearing — so a
  rename there is a suite change first. Landing it on top of a three-repo marker rename would
  have made any red impossible to attribute. Measured and deferred in
  [#1144](https://github.com/dotgibson/dotfiles-core/issues/1144), which also asks the prior
  question: whether those four shapes are one thing wearing four names, or four honest small
  ones.

- **The docs learned the second vendored line — Core is on _both_ ends of a vendoring
  contract now**
  ([#1126](https://github.com/dotgibson/dotfiles-core/issues/1126)).
  Step 5 of `NVIM-SPLIT-PROPOSAL.md` §3.5, and the last: it describes what steps 1-4 did
  rather than what they were meant to do. `ARCHITECTURE.md`'s topology section opened with
  _"Core flows in one direction — authored here, copied out"_ and drew a diagram to match;
  `CLAUDE.md`, `README.md` and `ARCHITECTURE.md` each listed `nvim` in the column naming
  what Core **owns**. The diagram now has an arrow pointing _in_, the inbound lock is
  explained where `core.lock` is (`nvim.lock` names its source because, unlike Core's, that
  source is not implicit — `dotfiles-Offense/companion.lock` has carried the same shape for
  the same reason), and the editor is described as reaching a machine in three hops:
  `dotfiles-nvim` → `dotfiles-core` → that repo's `core/`, with `dotfiles-Windows` skipping
  the middle one.

  **`RELEASE-RUNBOOK.md` gained a fifth flow.** `## 5. Cut a dotfiles-nvim release` sits
  beside htpx's — the other repo the fleet vendors _from_ — so the header table, which had
  said four, now says five and carries a row whose "fans out to" column points inward. The
  old §5 and §6 shifted to §6 and §7; the one citation of them in the tree
  (`sync-fanout.yml`) moved with them. §1.1 gained the step it had been missing: the editor
  pin moves **at a Core release and nowhere else** (§7(3)), which `release-readiness`
  already told a reader while the runbook itself did not.

  **Two premises in the issue were wrong, and the prose says what is true instead.** htpx
  was said to "already document the shape" — it does, in exactly one place, so for
  `VENDORING.md`, `ARCHITECTURE.md`, `README.md` and `CLAUDE.md` this _created_ the inward
  prose rather than extending a precedent. And _"the colour rule now spans two repos"_ is
  true for the opposite reason to the obvious one: `nvim/` was never a `gen-theme` target
  and has never carried a `# core:theme:gen` block, because the editor holds zero hex
  literals and asks the plugin. What crossed the boundary is the **assertion** —
  `dotfiles-nvim` vendors `theme/palette.toml` _out_ of Core and runs the tokyonight-pin and
  `M.style` checks that `gen-theme.sh --refresh` can only make with a live Neovim, so they
  now run on every pin bump instead of nowhere at all.

  **The sweep went wider than the six files named**, because the same staleness sat
  elsewhere: `RELEASE-STRATEGY.md` — the _policy_ the runbook answers to — still batched the
  editor pin into the weekly freshness PR and still said `freshness.yml` rolls it forward,
  both of which #1123 and §7(3) had already contradicted; it and `RELEASE-RUNBOOK.md` also
  still sourced `dotfiles-Windows`' `nvim/` mirror from Core, which #1124 changed. Smaller
  corrections in `GITHUB-APP-AUTH.md`, `SECURITY.md`, `CONTRIBUTING.md`, `PORTABILITY.md`,
  the two `tool-scout` files (which pointed the scout at a vendored, gate-protected
  lockfile), the bug-report template (which invited editor bugs into the wrong repo) and
  `V8-PROPOSAL.md`, whose extract-or-freeze deferral is now resolved. In
  `PORTING-MATRIX.md` only footnote prose moved: footnotes ⁵ and ³³ attribute the Neovim
  0.12 floor to the repo that authors the pin. **The floor itself is unchanged**, and the
  generated blocks were not touched.

  `NVIM-SPLIT-PROPOSAL.md` flips **DECIDED → SHIPPED** with this entry, since §3.5
  completes here. All five steps ride the same release, so the file still names no version.

- **Core stopped running the editor's tests — and the gate that had been lodging with
  them moved somewhere it actually runs**
  ([#1125](https://github.com/dotgibson/dotfiles-core/issues/1125)).
  Step 4 of `NVIM-SPLIT-PROPOSAL.md` §3.5. `scripts/test/15-nvim.sh` (802 lines of headless
  Neovim fixtures), `scripts/nvim-reachability.sh` and the nvim half of
  `scripts/test/80-nvim-reachability.sh` were **byte-identical** to the copies
  [`dotfiles-nvim`](https://github.com/dotgibson/dotfiles-nvim) has run since
  [#1122](https://github.com/dotgibson/dotfiles-core/issues/1122) — there against a pinned,
  SHA-verified Neovim with the committed plugin pins installed, which is the one thing Core's
  runners structurally cannot do. Retiring them drops duplicates, not coverage, and that was
  checked by diffing the files rather than by trusting the plan.

  **The second file was two gates wearing one name.** Below the nvim half sat the `#633`
  routine `allowed-tools` ⇄ workflow `--allowedTools` mirror, which has nothing to do with
  the editor and would have been deleted by anyone reading the filename. It survives as
  `scripts/test/24-routine-allowed-tools.sh` — and _24_, not _80_, because `NN >= 60` is the
  zsh band: `scripts/test/60-loader.sh` ends the whole run when `SCOPE_SHELL` is off or zsh
  is missing, so at 80 the mirror never ran under `--scope nvim`, `--scope atuin` or
  `--scope none`. It is python3 and two file reads, so it now sits in the always-run
  pure-bash band, ungated.

  **luacheck stays, for a corrected reason.** §7(2) kept it because _it catches a corrupt
  sync_; since [#1123](https://github.com/dotgibson/dotfiles-core/issues/1123) that is
  §9q's job, which compares `nvim/`'s committed tree against `nvim.lock` byte for byte,
  offline and always-on. §4 is defence in depth over a vendored tree and now says so. §4b
  (the live reachability run) retired with the script it drove; the walk happens in
  `dotfiles-nvim`'s own audit, on the same tree, before the release `nvim.lock` pins — which
  is what `core.manifest`, `CONTRIBUTING.md` and `VENDORING.md` now say instead of citing a
  section that no longer exists. Section ids are stable, so `4b` is retired, never reused.

  `.github/workflows/ci.yml` keeps its Neovim install: the
  [#829](https://github.com/dotgibson/dotfiles-core/issues/829) regression in
  `scripts/test/73-maint-runner.sh` still needs a real editor. That step's comment records
  that its `if:` is keyed on the wrong axis for that consumer — tracked separately rather
  than changed here. One stale citation found while reading around this: §2 of the proposal
  gave Core's luacheck gate the id `§2`, which has been `§4` for as long as it has existed.

- **The marker-region walker is one library, and the generator with the most consumers
  gained the two structural checks it never had**
  ([#1129](https://github.com/dotgibson/dotfiles-core/issues/1129)).
  Four generators — `gen-theme.sh`, `gen-aliases.sh`, `gen-porting-matrix.sh` and
  `gen-desktop-parity.sh` — each re-derived "find the markers, replace what is between
  them, write the file atomically", and each detected a _different subset_ of the ways a
  marker pair can be malformed. `scripts/lib/gen-region.sh` is now that walker, the
  grammar, the structural preflight and the install, once. This release moves
  `gen-theme.sh` onto it; the other three follow.

  **The duplication was the symptom; the gap was the defect.** `gen-theme.sh` renders 16
  blocks across files that are symlinked into `$HOME` on every box, plus two in sibling
  repos — and it was the one generator that could not see a **crossed or nested** marker
  pair, and never checked that every `gen` had exactly one matching `end`.
  `gen A, gen B, end A, end B` has one marker of each kind per id, so its per-block count
  could not notice, and its walker consumed the inner `gen` as stale body — silently
  dropping block B from the file. `gen-aliases.sh` and `gen-porting-matrix.sh` had both
  checks; the script whose output ships to every host had neither. Both now fail with
  exit 2 and name themselves, which is a **behaviour change**: input that used to pass
  quietly is now refused loudly.

  The second fix is structural. `gen-theme.sh`'s preflight counted markers with a
  _second, hand-written regex_ rather than the one its walker used, which is how it came
  to count `gen` markers alone while the walker honoured both kinds. `region_markers`
  derives its answer by running the walker's own matcher, so a marker the walker would
  honour can no longer be one the structural checks overlook.

  **No marker string changed, and none will here.** `core:theme`, `core:aliases` and
  `core:porting-matrix` are already the `core:<ns>:gen <id>` grammar, and `core:theme` in
  particular is a cross-language contract: `dotfiles-Windows` runs its own
  `gen-theme.ps1` over the same markers, with its own palette, registry and Pester suite,
  which Core neither calls nor gates. The one off-grammar namespace is
  `desktop-parity` — no `core:` prefix, no block id — and its only live marker pairs sit
  in two sibling repos, so it is sequenced separately.

  The gate ids are untouched: §9d, §9g, §9h and §9i classify each generator's `--check`
  exit code and contain no marker literals at all. `scripts/test/43-gen-region.sh` tests
  the grammar and the walker once, and each generator's fragment keeps the cases that
  prove it still wires the library up in its own namespace.

- **The next major is policy now: triggered by a non-empty Breaking Backlog, never
  scheduled — and the cost of cutting one lives beside the commands that cut it**
  ([#1118](https://github.com/dotgibson/dotfiles-core/issues/1118)).
  Scoping `v8.0.0` at `v7.10.0` found nothing to scope: no open PRs, nothing **breaking**
  under `[Unreleased]`, and every milestone at `open_issues = 0` — the **Breaking Backlog**
  included. That is the third time. `V8-PROPOSAL.md` was written in exactly this state at `7.3.0` and closed
  _DECIDED — no major comes out of this proposal_; `NON-MUTABLE-HOST-PROPOSAL.md` was then
  named the right next major until R2 measured the `os.capabilities` schema **additive**,
  and shipped as four minors instead. Each time the answer was re-derived from scratch,
  because it was recorded in a closed proposal rather than in policy.

  `RELEASE-STRATEGY.md` now states the rule the repo has been following without saying so:
  a major is cut **when the Breaking Backlog is non-empty and a release is due**, and an
  empty backlog means there is no major to scope — a healthy state, not a gap. The three
  dissolved themes are cited as the record. What settles it every time is the second
  tiebreaker in `RELEASE-RUNBOOK.md` §1.0 — _if nothing a host already uses changes
  meaning, it is at most a MINOR_ — and a candidate that dissolves under it was never major
  content.

  `RELEASE-RUNBOOK.md` gains the other half: the five costs of actually cutting one,
  promoted out of `V8-PROPOSAL.md` §7, which says outright that they _belong to **any**
  major_ and which has been stranded inside a closed record for a release that never
  happened. The `@vN` sweep and why it goes first; the `dotfiles-Windows` hand bump no gate
  catches, where forgetting cost a full major behind for five releases; Core's own in-tree
  `vN` strings behind §8a, §8a-bis and §8a-ter — the entry counts them with a snippet rather
  than a frozen number, because §7's _"roughly thirty"_ is **52 across 13 files** today; the
  `core_lock_expected_tree` ordering rule measured at `v6.0.0`; and the fleet App
  installation list that is not in git, which 403'd at the end of `v7.9.0`.

  Neither file is in `core.manifest` or `core.vendor`, so none of this ships to a host.

- **Two more generators lost their hand-rolled walkers, and `--local` kept the one
  behaviour only it uses**
  ([#1129](https://github.com/dotgibson/dotfiles-core/issues/1129)).
  `gen-aliases.sh` and `gen-porting-matrix.sh` now call `scripts/lib/gen-region.sh` for the
  marker grammar, the block walker and the structural preflight, leaving them the parts
  that are actually theirs: the alias extractor and the matrix's fleet readers. Between
  them that is **180 lines deleted against 68 added**, and `aliases.md` and
  `PORTING-MATRIX.md` both regenerate byte-identically.

  The two were already copies — `gen-aliases.sh`'s walker was labelled _"gen-theme.sh's
  build_file, HTML-comment markers"_ and `gen-porting-matrix.sh`'s _"gen-aliases.sh's,
  HTML-comment markers"_ — so the diagnostics were already identical but for a prefix.
  That is exactly why the library takes the namespace, the program name and the
  registry-hint as parameters: every message these two emit is unchanged to the byte,
  including the remediation that names `BLOCKS` in one and `BLOCK_IDS` in the other, and
  the ~35 exact-string assertions in `scripts/test/41-gen-matrix-parity.sh` needed no edit.

  **The subset render is the one thing that was not shared, and now is.**
  `gen-porting-matrix.sh --local` re-renders only the blocks whose inputs are in-repo and
  passes every other block's on-disk body through verbatim, so the region is a no-op in the
  byte comparison rather than an empty one — the seam that lets `--check` answer on a lone
  clone. It is still the only caller of that arm, which makes it the library feature most
  likely to be quietly broken later, so `scripts/test/43-gen-region.sh` pins both it and
  the direction that matters more: a crossed pair is still refused when **neither** block
  is in the render subset. `--local` narrows what is rendered, never what is checked.

- **`dotgibson/dotfiles-nvim` exists, and one of §7's answers was corrected while shipping
  it** ([#1122](https://github.com/dotgibson/dotfiles-core/issues/1122)).
  Step 1 of `NVIM-SPLIT-PROPOSAL.md` §3.5. The editor is now authored in
  [`dotfiles-nvim`](https://github.com/dotgibson/dotfiles-nvim) with its history preserved:
  the `nvim/` tree object is **identical on both sides**, so step 2's non-negotiable —
  Core's first sync back must be byte-identical
  ([#1123](https://github.com/dotgibson/dotfiles-core/issues/1123)) — is true by
  construction rather than by inspection. That repo's gate does what Core's structurally
  cannot: it installs the committed pins with `:Lazy! restore`, starts the editor, and runs
  `:checkhealth gerrrt`. **Core has not changed yet** — it still authors `nvim/`, nothing is
  vendored, and steps 2–5 are untouched.

  **§7(1) was written against a premise that does not hold.** It says `gen-theme.sh` writes
  a `# core:theme:gen` block into the nvim colours. There is no such block and there never
  was — `scripts/gen-theme.sh:11` and `theme/palette.toml:9` both say why, in the same
  words: _nvim never had the problem; it holds zero hex literals and asks the plugin._ The
  editor was the exception that proved _"colour is generated, not typed"_, not a consumer
  of it.

  The coupling §7(1) was reaching for is real and runs the other way. `gen-theme.sh
  --refresh` resolves the palette **from** the tokyonight revision pinned in
  `nvim/lazy-lock.json`, at the style in `palette.lua`, and refuses unless
  `theme/palette.toml`'s `source_commit` and `style` agree with those two — the only machine
  check tying the palette to the editor, and one that is maintainer-only, needs a live nvim,
  and never runs on the `--check` path. Across the whole fleet it ran **nowhere**. After the
  split the pin moves in one repo while the palette lives in another, so that check now runs
  in the repo where the pin moves: `dotfiles-nvim` vendors `palette.toml` beside a
  `theme/.core-ref` — the shape `dotfiles-Windows` already uses — and asserts both values in
  pure bash on every pin bump, reading an empty parse as its own failure because two empty
  strings compare equal.

  `NVIM-SPLIT-PROPOSAL.md` records the correction in §7(1) and in §2.1, §2.3, §3.2 and §3.4,
  which each repeated the same wrong claim. `scripts/os-repos.txt` gains the
  DELIBERATELY-ABSENT note the proposal's closing paragraph asked for: the arrow points the
  other way, and the name belongs in `fleet-app-scope.sh`'s `EXTRA_REPOS` if the App is ever
  installed there — not in the fleet list.

- **The last off-grammar marker learns its canonical form, and accepts both while the two
  sibling repos catch up**
  ([#1129](https://github.com/dotgibson/dotfiles-core/issues/1129)).
  `desktop-parity` was the one namespace outside the `core:<ns>:gen <id>` grammar — no
  `core:` prefix, no block id, matched with `grep -Fx` against two hardcoded literals, in a
  file format that could therefore hold exactly one block forever.
  `scripts/gen-desktop-parity.sh` now writes `<!-- core:desktop-parity:gen parity -->` and
  **accepts the old pair as well**.

  **The prefix is provenance, not tidiness.** `core:` names the repo whose generator owns
  the region, and these blocks live in `dotfiles-Windows/desktop/PARITY.md` and
  `dotfiles-MacBook/sketchybar/PARITY.md` — files whose only clue that _dotfiles-core_
  rewrites them is the marker itself. By the same rule `dotfiles-Offense`'s own
  `gen-views.sh` is correctly `companion:` and always was.

  **Both forms, because the targets are in other repos.** Core and the two siblings cannot
  change a string in one commit: whichever side moved first would red the other, and
  `.github/workflows/parity-check.yml` clones both siblings from `main` weekly and runs
  `--check --strict`. So Core learns the new form first, the siblings are renamed next, and
  the legacy arm goes once no live copy carries it.

  The asymmetry is the mechanism: the legacy pair is **accepted on read and never emitted
  on write**. A render echoes whichever marker the target file carries, verbatim, so a
  sibling still on the old pair stays green and nothing rewrites a marker in another repo's
  file — which would be a cross-repo edit disguised as a render. A **mixed** pair is
  refused, though, because it renders perfectly and is therefore invisible to every other
  check: one marker claiming an id while the other does not is a file disagreeing with
  itself, and a count of one `gen` and one `end` is valid in every combination.

  Severity is unchanged: a malformed marker here is exit **1**, not 2, because _an unmarked
  copy is the drift being gated, not an absence_ — the contract §9i classifies on.

- **The nvim split is decided: A2 — extract into `dotfiles-nvim`, Core keeps vendoring it**
  ([#1120](https://github.com/dotgibson/dotfiles-core/issues/1120)).
  `NVIM-SPLIT-PROPOSAL.md` had sat at `DECISION PENDING` since 2026-09-14, after three
  earlier deferrals (v4, `V5-PROPOSAL.md` §11, `V8-PROPOSAL.md` §10), and its own gate said
  the author picks A2 or B _on the file_. Nothing downstream could be filed until that
  happened — the milestone's issue queue did not exist yet, by design. A2 is picked, and
  **none of the three conditions §5 named as recommendation-flipping fired**: the editor has
  not settled, the drift check needs no second integrity model, and §7(1) resolves cleanly.

  The four open questions are answered rather than left to the migration, because they were
  the conditions on the recommendation. The theme answer is the one that mattered:
  `dotfiles-nvim` **vendors `theme/palette.toml`**, so _"colour is generated, not typed"_
  stays true on both sides of the vendor boundary. (The mechanism was **corrected while
  step 1 shipped** — see the entry above: the generated block this originally described
  does not exist, and what the nvim repo carries is the assertion `--refresh` makes, not a
  generator run.) luacheck stays in Core over the vendored copy as an integrity check;
  Core bumps `nvim.lock` **with the next Core release**, never on every nvim release, or the
  churn returns through the lock.

  Deciding is not shipping: nothing has moved, §3.5 is now the runbook, and the file flips
  to SHIPPED when it has. A2 is a **minor** — `core/nvim` keeps its path, `core.manifest`
  keeps its entry and `blib_link_core` is untouched (§3.4), which per `RELEASE-STRATEGY.md`
  is the whole test. One consequence recorded up front: `dotfiles-nvim` is a repo Core
  vendors _from_, not one Core fans out _to_, so it does not belong in
  `scripts/os-repos.txt`.

- **`dotfiles-Windows` vendors the editor from `dotfiles-nvim` directly, and the fleet-drift
  row that judged it became a two-lock compare** ([#1124](https://github.com/dotgibson/dotfiles-core/issues/1124),
  [dotfiles-Windows#271](https://github.com/dotgibson/dotfiles-Windows/pull/271)).
  `NVIM-SPLIT-PROPOSAL.md` §3.5 step 3. Windows vendors no `core/`, but it always consumed
  the editor alone through a bespoke mirror pinned to a Core ref that had nothing to do with
  when the editor changed — §3.1 called that the tell. It now pins `dotgibson/dotfiles-nvim`
  releases in a root-level `nvim.lock` wearing _this_ repo's field names, so the two are peers
  on one release line rather than a mirror and its source. That sync moved **no editor bytes**:
  the same byte-identical guarantee step 2 met, now observed on the second consumer.

  **The Core-side change was forced, not cosmetic.** `fleet-drift.sh`'s Windows row ran
  `_classify_subtree`, which asked — inside _Core's_ object store — whether the recorded sha
  contained Core's latest `nvim/` change. A `dotfiles-nvim` sha is not in Core's history at
  all, so the moment Windows re-pinned, that check would have fallen through to `_classify`
  and reported `DIFFERS (sha not in local history)` on a perfectly healthy repo: red forever,
  with remediation advice that could not help. The ancestry question also stopped being the
  right one — both sides now pin the same upstream, so `_classify_nvim_pin` compares the two
  recorded releases instead. Offline: no `dotfiles-nvim` objects, no network, no clone.

  **Ahead is a note, not drift**, for the reason [#371](https://github.com/dotgibson/dotfiles-core/issues/371)
  established on the Unix side. Windows' bot syncs weekly; Core adopts an editor release only
  with a Core release (§7(3)). Windows carrying a _newer_ editor than `nvim.lock` is therefore
  the ordinary between-releases state, and reddening it would make the dashboard cry wolf most
  weeks. `BEHIND` is the signal that the weekly bot stopped. Ordering is a three-field numeric
  compare — `v1.9.0` sorts after `v1.10.0` lexically, and a string compare would call a
  genuinely newer editor stale, then advise a re-sync that changes nothing.

  `_classify_subtree` is **deleted**: Windows was its only caller, and its whole rationale
  (_"a release that changed no `nvim/` files"_) evaporated once the two sides stopped being
  measured against each other's history. Seven new legs in `scripts/test/31-fleet-drift.sh`
  cover the replacement, added deliberately **after** the `--strict` legs, which assert on the
  row rather than the exit code precisely because the fixture root had no `dotfiles-Windows`
  clone. (`scripts/fleet-drift.sh`, `scripts/test/31-fleet-drift.sh`,
  `.github/workflows/fleet-drift.yml`, `.github/workflows/freshness-dashboard.yml`,
  `RELEASE-RUNBOOK.md`, `.claude/commands/drift-triage.md`, `NVIM-SPLIT-PROPOSAL.md`)

- **Core vendors the editor instead of authoring it: `nvim/` is now a pinned copy of
  `dotfiles-nvim`, behind `nvim.lock`**
  ([#1123](https://github.com/dotgibson/dotfiles-core/issues/1123)).
  Step 2 of `NVIM-SPLIT-PROPOSAL.md` §3.5, and the one that actually moves the boundary.
  `nvim.lock` records which `dotgibson/dotfiles-nvim` revision this Core carries;
  `scripts/sync-nvim.sh` refreshes the pair. The direction is the whole point: `core.lock`
  is written **by** this repo **into** each OS repo, this one is written **into** this repo
  by a source it does not control — `dotfiles-Offense`'s `companion.lock` is the same shape
  for the same reason, which is why it carries `nvim_repo` and `nvim_branch` that
  `core.lock` has no need of.

  **The first sync moved nothing, and that was the requirement.** Core's `nvim/` tree object
  and `dotfiles-nvim`'s were already the same `60fe8d8`, so `git diff --stat -- nvim/`
  across the first `sync-nvim.sh` is empty — which is what keeps the fleet's next `core.lock`
  bump free of editor content, so the extraction reaches every host invisibly. Nothing an OS
  repo consumes changed: `core/nvim` keeps its path, `core.manifest` keeps its single
  directory entry, `blib_link_core` is untouched.

  The transport is `git read-tree --prefix=nvim/`, not `git subtree` and not a copy loop.
  `dotfiles-nvim`'s history was rewritten by `filter-repo` at extraction, so it shares no
  commit with this repo and there is no subtree to pull; staging the upstream tree _object_
  is also the only transport that cannot perturb bytes or modes, without which the
  byte-identical assertion would not mean anything.

  **The drift gate is §9q**, and it needs no network, no tool and no object store: the lock
  records `nvim_tree` — the tree hash itself — so the check is `git rev-parse HEAD:nvim`
  against one line of a file. `core-integrity.sh` answers the same question for an OS repo's
  `core/` by resolving the pinned commit, which it can because that repo fetched it; Core
  holds no `dotfiles-nvim` objects, and a gate that self-skips offline would be
  green-because-absent in exactly the clone where a corrupt sync landed. So it is the same
  tree-hash integrity model §5 asked for rather than a second one — made always-on. luacheck
  **stays** over the vendored copy (§7(2)): it is the cheapest leg in the gate, and a corrupt
  sync is a failure a vendored tree has and a source tree cannot.

  **The freshness job traded a leg for a nudge.** Rolling the editor's plugin pins moved to
  `dotfiles-nvim`, which has a real Neovim to test a bump against; `scripts/update-nvim-plugins.sh`
  and its `nvim-plugins` job are gone from here. In their place `scripts/check-nvim-freshness.sh`
  reports how many editor _releases_ `nvim.lock` is behind — releases, because that is the unit
  §7(3) decided in: Core adopts the editor **with a Core release**, never on every nvim release,
  and without something measuring the lag _"at Core's pace"_ decays into _"never"_. It opens no
  PR by design. Two things fall out: the freshness dashboard no longer installs a Neovim it
  had stopped needing, and `freshness-triage` may now run the check itself — the old script was
  denied a token-bearing job because `:Lazy! sync` executes upstream build hooks, and the new
  one only `git ls-remote`s.

### Removed

- **Two capability keys the schema accepted and nothing ever read**
  ([#1128](https://github.com/dotgibson/dotfiles-core/issues/1128)).
  `PKG_PENDING_EXIT_NONE` and `PKG_PENDING_EXIT_SOME` arrived with R2's non-mutable-host
  prototype keys (`NON-MUTABLE-HOST-PROPOSAL.md` §4.1) to describe a count verb whose
  answer is its exit status — `rpm-ostree upgrade --check --unchanged-exit-77`. They were
  declared optional, validated properly (numeric, 1-255, no leading zero, never both, only
  beside `PKG_COUNT_PENDING`), and **the consumer that would have read them was never
  written**. `PKG_APPLY_PENDING_EXIT` covers the staged question that did ship, and it is
  the key `zsh/02-capabilities.zsh` and the maint runner actually read.

  **Why a schema removal is a minor here and would not be in general.**
  `scripts/check-capabilities.sh` is vendored, seven OS repos run it from their own
  `core/`, and an unknown key is a hard failure — so dropping a name is normally the
  reverse-ratchet shape [#1104](https://github.com/dotgibson/dotfiles-core/issues/1104)
  documents, where Core breaks a repo that was doing nothing wrong. It is safe in this one
  case for one measured reason: **nothing declares them.** Re-verified before merging
  rather than taken from the issue — all twelve `os/*.capabilities` across the fleet, in
  both the working trees and `origin/main`, plus the three R2 prototypes under
  `scripts/research/nonmutable/`. Zero hits, so no repo's declaration changes validity and
  all twelve still validate unchanged.

  **The retirement is pinned, not merely absent.** `scripts/test/55-capabilities.sh` loses
  eight assertions that existed only for these keys and gains one asserting the name now
  lands on the unknown-key arm — because "we deleted it" and "it cannot come back without
  its consumer" are different claims, and only the second is worth a test. The `#1057`
  leading-zero rationale moved rather than died: it was written once and cited from both
  copies of the check, and `PKG_APPLY_PENDING_EXIT` is the only copy now.

  Prose was corrected where it describes the tree as it **is** — the validator's own
  header, `examples/os.capabilities.example`, `scripts/research/README.md` — and left
  where it records what R2 and R5 **measured**, which is still true as written. The §4.1
  table keeps the row, marked retired, because six later passages in that document cite
  the key by name and a table that never introduces it would leave them dangling.

### Fixed

- **The reusable showcase-dispatch header promised a tolerance it had already
  withdrawn** ([#1127](https://github.com/dotgibson/dotfiles-core/issues/1127)).
  `.github/workflows/notify-web-call.yml`'s AUTH paragraph told readers that
  `WEBHOOK_SECRET` _"survives as a deprecated no-op purely so callers still passing it keep
  working"_. There is no such input. `v7.0.0` removed the declaration — the one removal that
  was genuinely waiting on a MAJOR, recorded as discharged in `GITHUB-APP-AUTH.md` and in
  `scripts/sync-core.sh:390`.

  **Stale would have been the benign version; this was inverted.** Removing an accepted
  `workflow_call` secret is a breaking change to a published contract precisely because a
  caller that keeps passing it _fails workflow validation before its own code runs_ — the
  reason the removal was held for v7 in the first place. A maintainer opening the reusable
  to decide whether their caller was safe to leave alone read the opposite of the truth, and
  this file is the contract the fleet's callers consume at `@v7`. The header now names the
  removal and its consequence, and points at the section that owns the reasoning.

  `.github/workflows/notify-web.yml` carries the same paragraph but stops at the PAT's
  deletion and claims nothing about a surviving input — it is not a reusable and never
  declared one. Checked rather than assumed; unchanged. The declaration was the only wrong
  site: the `FLEET_APP_PRIVATE_KEY` description twelve lines below it already called itself
  _the SOLE active dispatch credential_.

- **The `#829` regression ran on vendored-editor bumps and was skipped on the diffs that
  can break it** ([#1136](https://github.com/dotgibson/dotfiles-core/issues/1136)).
  `.github/workflows/ci.yml` installs Neovim only when the `nvim` axis is true. Until
  [#1125](https://github.com/dotgibson/dotfiles-core/issues/1125) that was right — the
  binary's main consumer was `scripts/test/15-nvim.sh`, which genuinely was about `nvim/`.
  With that retired upstream the sole remaining consumer is
  `scripts/test/73-maint-runner.sh`'s
  [#829](https://github.com/dotgibson/dotfiles-core/issues/829) regression, whose subject is
  `maint/dotfiles-maint.sh` — and `ci-classify.sh` maps `maint/*` to `shell`. So editing the
  test installed the editor; editing the code it guards did not.

  It could not go red, either: the fragment skips on `have nvim` alone, and the behavioral
  suite reaches the audit as _one_ backgrounded pass/fail (`scripts/audit-core.sh:270`), so
  its skips never reach `--strict`'s tool-skip counter.

  The Linux install now fires on `nvim OR shell`, which is seconds of pinned tarball. **macOS
  stays on the nvim axis**, deliberately asymmetric: `brew install neovim` is minutes, and
  paying it on every macOS shell leg would buy a second run of an OS-agnostic test. The
  narrower trigger still earns its keep — that fragment is written to the bash 3.2 floor on
  purpose, and macOS is the only leg that executes it on 2007's bash.

  Teaching `ci-classify.sh` to set `nvim=true` for `maint/*` was rejected: that axis means
  _"the editor tree changed"_ and also drives audit `§4` and every `SCOPE_NVIM` section, so
  overloading it to mean _"install a tool"_ would make it lie — and
  `scripts/test/22-ci-classify.sh` pins its behaviour with fixtures.

- **`V8-PROPOSAL.md` §7 said where its cost list went, instead of quietly disagreeing with it**
  ([#1130](https://github.com/dotgibson/dotfiles-core/issues/1130)).
  Promoting the MAJOR cost list into `RELEASE-RUNBOOK.md` §1.1 left §7 a frozen duplicate of a
  living checklist — the worse failure mode, because a reader who finds §7 first gets numbers
  that were already wrong. It had drifted twice over: _"roughly thirty"_ in-tree `v7` strings
  were **52 across 13 files** by `v7.10.0`, and it predates the fleet App installation cost
  altogether. §7's status note now points at the runbook and names its own drift, rather than
  promising a sync a closed record cannot keep — the lesson `GITHUB-APP-MIGRATION.md` already
  draws about frozen files that track live state.

- **The App-installation register named the wrong failure for a missing self-PR install**
  ([#1116](https://github.com/dotgibson/dotfiles-core/issues/1116)).
  `scripts/fleet-app-scope.sh` printed one sentence over every fatal `MISSING` row —
  _"is a push target and the App cannot reach it — this is the v7.9.0 403"_ — and
  `fleet-app-scope.yml`'s job summary and the issue it files said the same. That is true of
  the fan-out targets and false of the three installs that exist for a repo's _own_
  self-PRs. It went wrong the first time it mattered. PR #1111 added `dotfiles-Windows` to
  the expected set on the strength of an install that, it turns out, had never existed, and
  the register then told its reader that a release was about to 403 on a repo the fan-out
  has never pushed to.

  The row now classifies against the fan-out list before it composes. A fan-out target
  keeps the 403, said precisely: it lands on the _push_, at the end of a release. A self-PR
  install reports its own failure instead — the mint _inside_ that repo answers `404` on
  `/repos/<owner>/<repo>/installation`, its bots fall back to `GITHUB_TOKEN`, and their PRs
  go back to sitting `BLOCKED`, **while every one of those jobs stays green**. That is the
  shape issue #1110 predicted, and the shape that had been running unwatched since
  `dotgibson/dotfiles-Windows#268`. The non-fatal `!` arm carries the class too, and
  `scripts/test/90-policy-gates.sh` holds the derivation — matched on the `CORE_OS_REPOS[*]`
  membership test, not on the English — so the two kinds cannot be collapsed back into one
  sentence by a later edit.

  `GITHUB-APP-AUTH.md` takes the general lesson under _A new fleet repo is TWO
  registrations_: it is a rule about this whole install list, not only about fan-out
  targets, and **the org half goes first**. Either order leaves the register red for a
  while; only one of them leaves real machinery quietly broken while it is.

## [v7.10.0] - 2026-09-17

### Added

- **The autostart premise now measures a wedged daemon — the one shape that made the guard's
  old `autostart` stand-down wrong rather than merely unhelpful**
  ([#1091](https://github.com/dotgibson/dotfiles-core/issues/1091)).
  `scripts/research/verify-atuin-guard.sh --premise autostart` measured four arms,
  `{absent, stale} × {hook, plain}`: a socket that is gone, and a socket file whose listener
  exited. Neither is a daemon whose PID is _alive_ and which has simply stopped serving — and
  atuin decides whether to autostart from the **pidfile alone**, so in that shape the one
  process that cannot serve is also the one blocking its own replacement, indefinitely
  (upstream `atuinsh/atuin#4114`, open against 18.22.0).

  That matters because `zsh/00-tools.zsh` unhooks `_core_atuin_daemon_guard` entirely under
  `ATUIN_DAEMON__AUTOSTART`, on the strength of atuin supervising its own daemon — and on
  Alpine and macOS that stand-down is the only mitigation there is. A `wedged × {hook, plain}`
  pair now measures it, built by starting a real daemon and unlinking its socket out from
  under it. Six arms, and the report, the JSON and the derived coverage sentence all follow
  from the arm list rather than restating it.

  Three things the shape forced, each of which was a real defect while it was missing.
  `prove_unreachable` reads `/proc/net/unix` for a LISTEN row on the path, and a wedged daemon
  **still has one** — the kernel keeps the bound name after the directory entry is gone — so
  the arm proves unreachability from the vanished name plus a refused connect instead. The
  wedged pair is also the only point in a run where two daemons are alive at once, which the
  single-daemon teardown machinery cannot tell apart; the wedged one is therefore reaped by
  pid **before** the socket-scoped stop runs, and reversing those two left a real autostart
  daemon committing into the closing drain control, turning a clean `holds` into a `moved`
  about rows nothing upstream wrote. And a daemon that _exits_ with its socket cannot exhibit
  the shape at all, so that is `unmeasurable` with its own sentence rather than a quiet pass.

  Covered by three cases in `scripts/test/52-atuin-autostart.sh` on two new stub modes: one
  that heals absent and stale and fails only wedged (so no four-arm run could have caught it),
  one that dies on unlink, and an assertion that the finding names the pidfile mechanism
  rather than an absent socket — the two have different remedies, and unlinking a stale socket
  or counting failed spawns reaches the wedged shape exactly zero times.

  **It is not free, and the number is stated rather than absorbed.** Each wedged arm starts a
  real daemon, waits a fixed second to confirm it survived losing its socket, and runs a full
  stop-and-prove teardown; the self-test drives that through more than a dozen stub builds.
  Measured on a loaded dev box, the `atuin` scope went from **309s to 672s**, so
  `atuin-guard-verify.yml`'s self-test job moves from a 15-minute ceiling to 25 — 15 was no
  longer clear of the slowest observed run, it was inside it. `ci.yml` is unaffected in the
  common case: it has run this scope only when the detector, `zsh/00-tools.zsh` or `atuin/`
  actually change since #699.

- **The fan-out proves the App installation covers its targets, and a register asks the same
  question between releases** ([#1071](https://github.com/dotgibson/dotfiles-core/issues/1071)).
  The fan-out's write scope is the GitHub App's _installation_, deliberately — hardcoding a
  repository list on the mint would be a second copy of `scripts/os-repos.txt` that could
  drift. But that installation is `repository_selection=selected` and nothing compared the two
  lists, so registering a repo in `os-repos.txt` left half the registration undone with no gate
  to say so.
- **The bash 3.2 floor gate learns the half that never runs at all.** §5k has covered the
  features 3.2 does not _have_ since #874 — they parse, then fail at run time. #1075 found
  the other half: syntax 3.2's parser _refuses_, where `bash -n` rejects the file and
  nothing in it executes. `scripts/lib/common.sh :: _core_bash32_parse_hits` is the new
  scanner, called from §5k beside `_core_bash4_hits` over the same files, and kept a
  separate helper because the older one's contract explicitly promises "a builtin or a
  syntax bash 3.2 does not have", which this is not.

  **The entry is a `case` opening a command substitution with bare patterns**, and it is a
  trap rather than a hazard. Measured against a bash 3.2.0 built for the purpose, not
  inferred from the CI red — all four parse on bash 5:

  ```text
  x=$(case $v in a) echo A;; esac)             3.2: syntax error near `;;', ALWAYS
  x="$(case $v in a) echo A;; esac)"           3.2: fine — until an arm contains a '
  x="$(case $v in a) echo "it's";; esac)"      3.2: unexpected EOF looking for matching '
  x="$(case $v in (a) echo "it's";; esac)"     3.2: FINE — the leading ( is the fix
  ```

  So the double quotes are what make it _work_, and the construct can sit in the tree
  parsing perfectly until somebody edits English prose in a case arm. That is how it
  arrived: a research script's verdict string came to read _the snapshot's copy won_, went
  green on bash 5 through `bash -n`, ShellCheck and three Linux legs, and reddened only on
  `macos-latest`, eleven minutes in. The needle is therefore the bare pattern and not the
  apostrophe — a leading `(` on every pattern fixes both shapes, so the rule has one fix
  and no judgement call. `while`, `if` and `until` bodies inside a substitution are
  unaffected, and so are backticks; it is `case` alone.

  Green on arrival over all 121 tracked shell files, which is the property #748's ledger
  asks of a new gate. Seven arms in the scanner suite pin it, and the two fixtures the
  scanner flags are exactly the two a real 3.2 refuses while the three it passes are
  exactly the three a real 3.2 accepts. Both documented gaps are named in the helper: a
  `case` appearing later inside a multi-command substitution, and a substitution whose
  subject holds parentheses — the latter excluded deliberately, because without that clamp
  a prose arm reading `echo "built in place"` supplies a second ` in ` and the rule fires
  on correct code.
- **A harness for R1's last three unmeasured cells** (`NON-MUTABLE-HOST-PROPOSAL.md` §5,
  #1052). `scripts/research/nonmutable-r1-cells.sh`, behind a new `r1cells` input on
  `research-nonmutable-vm.yml`. Two of the three are claims a **shipped** declaration
  already makes, which no run has asked a host to confirm.

  **`dnf search` on a booted bootc host** — `dotfiles-Fedora/os/fedora.atomic.capabilities`
  declares `PKG_SEARCH=dnf search`; R1 probed only `dnf install` there (a refusal that
  arrives after resolving 317 packages) and only `dnf -q provides` in a container. It is
  asked **before** the leg's bootstrap passes, because R6 measured that a provision run
  writes a COPR repo file and breaks every later `dnf`, and **as the user**, because the
  key is declared with no escalator. `makecache` goes first: against a cold cache every
  query is a false miss, which is a fact about the harness, not the target.

  **`chsh` across a NixOS switch** — the cell was open because a `build-vm` guest carries
  no `/etc/nixos/configuration.nix`. So the workflow builds a **second generation** on the
  runner and the guest activates it over the shared `/nix/store` — no evaluation, no
  network, no store write of its own. It is built as `-A vm` and its system closure read
  back out of the runner script, not as `-A system`: that attribute builds a real machine
  and asserts a root filesystem and a bootloader this configuration never declares, because
  the vm variant supplies both implicitly — and hand-declaring them would leave gen2's
  fstab disagreeing with the machine actually running, which `switch-to-configuration` acts
  on. The whole gen2 step is best-effort with the probe outside it, after the first dispatch
  showed the failure mode that matters: an _optional_ fidelity upgrade running under
  `set -e` took the _required_ measurement down with it. Without a store path the script
  replays the current generation's activation and says so in the report. The action is
  `test`, not `switch`: `switch` also
  installs a boot loader, which a guest booted from QEMU's `-kernel` has none of, and the
  activation half is where `users-groups` runs. The full verb runs afterwards anyway, so
  the run records _why_ it fails rather than the bare exit status. Both a declared user
  (root) and an imperative one (`useradd`, which `users.mutableUsers` permits) are chsh'd,
  because reverting only the declared one would be a narrower boundary than
  `dotfiles-NixOS/bootstrap.sh` claims.

  **An `/etc` edit across `transactional-update dup`** — the loss case transactional-update(8)
  documents (a file changed both during the update and afterwards in the running system)
  cannot be waited for, so it is forced: the snapshot is opened **first** with `run`, both
  halves are written, and the `dup` closes it with `--continue`. Opening first is what
  makes a no-op `dup` harmless — there is already a dirty snapshot to close. Four markers
  separate carried from shadowed from absent, and the payload rides beside them: the two
  writes `blib_set_login_shell` makes. Phase 2 fills in its own table and leads with the
  guard that matters — **the booted subvolume did not change, so this round measured
  nothing** — because a failed transaction deletes its own snapshot and every row would
  otherwise read as "carried".
- **`sync-fanout` checks that the fleet App installation covers every target before it
  clones anything** (#1071). The fan-out's write scope is the GitHub App's _installation_,
  deliberately — hardcoding a repository list on the mint would be a second copy of
  `scripts/os-repos.txt` that could drift. But that installation is
  `repository_selection=selected` and nothing compared the two lists, so registering a repo
  in `os-repos.txt` left half the registration undone with no gate to say so.

  It shipped exactly once. `dotfiles-NixOS` joined the fleet in #1064; the v7.9.0 fan-out
  cloned, audited and synced all ten repos and then failed on the tenth push —
  `Permission to dotgibson/dotfiles-NixOS.git denied to dotgibson-fleet-sync[bot]` — after
  every expensive step had already run (#1070).

  A pre-flight in `sync-fanout.yml` now reads the installation with the token it has just
  minted and fails **before the first clone**, naming the repo and the Organization-Owner fix.
  A `check_only: true` dispatch runs the pre-flights and stops, so the scope can be checked
  _before_ a release instead of discovered at the end of one.

  **The comparison itself lives in `scripts/fleet-app-scope.sh`**, the App-installation
  register, rather than inline in the workflow: the same question is worth asking on a
  schedule, and a second spelling of it is how a gate ends up covering a different list than
  the thing it gates. The register derives the expected set the way every fleet gate derives
  the fleet (`os-repos.txt` through `load_os_repos`, plus the two exceptions
  `GITHUB-APP-AUTH.md` names — no second copy of the list) and reports **both** directions: a
  push target the App cannot reach, and a repo installed that nothing writes to.

  **The two halves of the question are readable from opposite environments**, which shapes the
  whole change. The _grant_ half (installation present, un-suspended, holding exactly the
  documented verbs) needs an org-admin token, so it runs on a maintainer box via
  `make fleet-app-scope`. The _reach_ half (which repos does it cover?) needs an installation
  token no local environment can mint, so it runs in CI — which a **scheduled** job can do,
  and `.github/workflows/fleet-app-scope.yml` now does every Monday, red plus a deduplicated
  issue. Each half reports its own coverage, an unread half is never a pass, and a real finding
  outranks one, so the bare reporter stays green locally while `--check` exits 3 there.

  The fan-out's pre-flight _warns_ rather than blocking when it cannot read: a blind check must
  not deny every repo its PR, which is the failure the fan-out loop already exists to avoid.
  Its mint now names `permission-metadata: read`, the verb that read spends. Not a fix for a
  live defect — a narrowed mint turns out to keep the mandatory grant, verified against the
  live API — but a mint that does not say what it spends is one nobody can audit.
- **`PKG_UNLISTED_TOOLS` — a declaration says which verb binaries its package list
  deliberately does not name** ([#1087](https://github.com/dotgibson/dotfiles-core/issues/1087)).
  A new optional capability key, read only by `check-capabilities.sh --packages`.

  That cross-check warns when a `PKG_*` verb's leading binary is absent from the repo's
  `install/packages.txt`, to catch a verb naming a tool nothing installs — `paru`, `nala`.
  Measured across all twelve fleet declarations on 2026-09-16, it fired on **essentially
  every verb the fleet declares**: Debian 10 warnings, openSUSE and Fedora and Alpine and
  Gentoo 8 each, Arch 7, and `capabilities` is a prerequisite of `lint` in each repo's
  Makefile — so eight repos printed that wall on every run. The signal it was built for was
  buried in it, and a gate that is ~100% false-positive teaches people to skim past it.

  The cause is that **three unrelated things** make a binary absent from a package list,
  and only the repo knows which applies: the base system ships it (`apt-get`, `dnf`,
  `zypper`, `rpm`, `systemctl`), a package the repo _does_ list provides it under another
  name (`checkupdates` from `pacman-contrib`, `equery` from `gentoolkit`), or the repo
  ships it itself (`gentoo-pkg-pending`, symlinked onto PATH by its own bootstrap). Core
  cannot tell them apart, and a hardcoded table of package-manager binaries here would be
  exactly the per-manager knowledge #763 deleted from Core — so the declaration says so.

  Measured with the key declared, all ten noisy declarations go to **zero**. The first
  attempt at the narrower fix is recorded because it is the tempting one: skipping only
  `PKG_INSTALL`'s own binary zeroes six declarations and cuts Debian 10 → 2, but leaves
  `fedora.atomic` at 3 and `opensuse.microos` at 5 — the staged hosts run four base
  binaries across their verbs, not one manager, so "the package manager" was never the
  right category.

  **Kept honest from both ends**, so an exemption list cannot rot into a blanket silencer:
  a name no declared verb runs is a **failure** (a stale entry silences a future verb
  nobody vetted), and a name the repo's own `packages.txt` installs is a **failure** (the
  exemption is simply false). Entries match as whole tokens, so `rpm` does not cover
  `rpm-ostree`. The contradiction is reported once per tool rather than once per verb —
  `dnf` leads six of Fedora's verbs, and the first draft printed the same line six times,
  which is the noise this key exists to remove.

  **Additive**: omitting the key is exactly the old behaviour, verified against all twelve
  declarations, so nothing in the fleet changes until a repo opts in. The sibling repos
  adopt it one PR each; this is the half that lets them.

- **Footnotes ⁵ and ³³ enumerate from the TSV instead of from prose, and the mechanism that
  already did it for jq stopped being jq-only**
  ([#1082](https://github.com/dotgibson/dotfiles-core/issues/1082)). Footnote ³³'s neovim
  table was hand-written and was **wrong four times in four months** — dotfiles-Gentoo#116
  (the stable ebuild was 0.11.7 while the footnote read the tree as current),
  dotfiles-Alpine#170 (three of five supported branches below the floor, quoted as one fleet
  answer for a release cycle), dotfiles-openSUSE#178 (an exemption that stopped being true the
  day Leap 16.0 shipped) and dotfiles-Fedora#192. Footnote ⁵ had the same problem in
  per-platform prose rather than a table. `scripts/fleet-package-versions.tsv` was built for
  exactly this and held **one tool**, because `render_fleet_versions()` hard-coded
  `local tool="jq"`.

  It now takes `<tool> <block-id>`, and a third registry beside `BLOCK_IDS`/`LOCAL_BLOCKS` —
  `FV_TOOLS`, id→tool — says which block renders which. **Declared, not derived from the id**,
  for the same reason `LOCAL_BLOCKS` is declared: `fleet-versions` is jq's and says so nowhere
  in its name, and deriving would forbid any tool whose name is not a legal marker id. Two
  couplings went with it: `render_block` replaces the per-id `case` in `render_for` **and** the
  one on the `--local` path, so a block registered with nothing behind it is now a loud 2 on
  every path rather than on one; and the fleet-version tables render lazily, which is what
  lets the registry carry N tools without N shell variables bash 3.2 cannot key by id.

  **The landing commit moves no generated byte for jq.** `fleet-versions` keeps its id, so
  `PORTING-MATRIX.md`'s existing block is untouched and the `--check` diff stays readable.

  `preflight` gained the check that closes the defect CLASS rather than its instance: the
  `FV_TOOLS` tools and the TSV's `floor` lines must be the same set, **both directions**. With
  one tool, "a tool in the TSV that no block renders" was impossible. With N it is the same
  failure in a new costume — rows recorded, nothing rendering them, and the footnote they were
  recorded for back to prose nothing can contradict. Nothing else in the repo would have said
  so.

  **Every row was re-read from the distro's own index on 2026-09-17**, not transcribed from the
  footnotes — stamping a `verified` date on a number nobody re-derived is the failure this file
  exists to end. Alpine's five branches from `APKINDEX`, Fedora 43/44 from `mdapi` and 45/rawhide
  from `dl.fedoraproject.org`, Arch and Homebrew from their JSON APIs, openSUSE's three lanes
  from `download.opensuse.org`'s `primary.xml`, Gentoo's keywords from `packages.gentoo.org`,
  Debian from `sources.debian.org` and Ubuntu from Launchpad. That immediately found a fifth
  correction: footnote ⁵ said Gentoo's `tree-sitter-cli` stable was **0.26.11** with 0.26.12
  `~`-keyworded on every arch; **0.26.12 is stable** on amd64, arm, arm64, ppc, ppc64 and x86.

  Two rules the rows now follow, both load-bearing and both written into the TSV header.
  `<version>` is the **upstream triple**, never the distro build string: the floor comparison
  truncates either way, but `update-fleet-versions.sh` compares the recorded string to the
  probe's answer, so `0.12.2-r0` would read as drift on the first bot run and be rewritten.
  And `<probe>` is `-` **whenever the probe would answer a different question** — the Gentoo
  rows record the newest STABLE-keyworded ebuild while Repology reports the newest ebuild
  regardless of keyword, and openSUSE ships the tree-sitter CLI in a package called
  `tree-sitter`, a different project. A wrong `<probe>` there produces a green audit and a bot
  PR that quietly deletes the finding, and no gate catches it; it is a review item, and the
  header now says so.

  What stays hand-written is the argument, which is ³⁴'s contract unchanged. ³³ keeps its
  four-mechanism account and loses only the table; the `Gentoo, fixed` row does not migrate
  because a counterfactual about a `>=` keyword line is not an observation of any target, and
  Debian's `no — see ²⁸` does not because a derived verdict cell cannot hold a cross-reference.
  ⁵ keeps all five platform traps — the Mac `tree-sitter-cli`-not-`tree-sitter` inversion, the
  openSUSE inversion against it, Gentoo's keyword and maintainer-needed hedges, Fedora's
  blocking F43 lane, Alpine's version-vs-presence guard — and loses only its numbers.

  `update-fleet-versions.sh` now names a **whole tool** whose project slug answered nothing,
  separately from the per-row `?` lines: fifteen of those read as fifteen unlucky lanes rather
  than one wrong name, and the tool name is used verbatim as the Repology slug. Reported, never
  failed — a permanently wrong slug should not red the weekly bot, and the staleness reporter
  already names any row past `FRESH_DAYS` on every `make audit`.

  Four new cases in `scripts/test/41-gen-matrix-parity.sh`, the fixture now derived from
  `FV_TOOLS` so a fourth tool costs a registry line and no test edit. The one that matters
  asserts **each block renders its own tool's rows and names it in the header**: a renderer
  still keyed to jq would print jq's rows into all three regions and file every row's
  provenance under one id, and every pre-existing assertion would still pass — the coverage
  loop sees the id, the widths are uniform, the verdicts derive correctly. Verified by
  re-introducing the defect: three cases red, naming `no-own-rows`, `wrong-header` and
  `leaked-jq` per block.

- **A repo that loses the ruleset binding `main` now pages a human**
  ([#1081](https://github.com/dotgibson/dotfiles-core/issues/1081)). `fleet-protection.yml` was
  the last weekly fleet sweep whose only output was a red run: it wrote a job summary, exited
  non-zero, and stopped there, while `fleet-drift.yml` and `fleet-app-scope.yml` both filed a
  deduplicated issue through `notify-failure-call.yml`. It now does too.

  The asymmetry mattered more here than anywhere, because this sweep is the one whose _own_
  origin story is a blind spot: it exists because a Core fan-out was pushed straight to `main`
  on two repos — one with no ruleset at all, one carrying an admin bypass
  (`dotgibson/dotfiles-Alpine#146`) — and nobody noticed. A check that catches the recurrence
  into a tab nobody watches reproduces the defect it was written to close.

  The `details` string names the fix path, which is local and needs admin credentials
  (`make fleet-protection`, then `--migrate`), and says that the job runs `--rulesets-only` so
  classic protection is unread by design. It also warns not to assume _which_ finding fired:
  no ruleset, a bypass actor and _could not read_ are three different verdicts the script
  keeps distinguishable, and all three are rc=1.

- **The job counts `check-modern`'s rule 8 argues from are gated, so they stop drifting**
  ([#1081](https://github.com/dotgibson/dotfiles-core/issues/1081)). Rule 8's rationale in
  `scripts/modern-baseline.yml` claimed _all 47 runner jobs here already set one_ and
  _cheap while the fleet is at 47/47_ over a tree holding **58**. Eleven runner jobs had
  been added and nothing read the sentence against the tree.

  Not cosmetic, which is the reason to gate it rather than retype it. Rule 8's whole
  argument is that the property is held _universally_ today and the floor is therefore
  cheap to encode — `58/58` **is** the evidence for "cheap", so `47/47` over a tree of 58
  withdraws the argument while still looking like it makes it.

  `scripts/check-modern.sh` grew a `--job-census`, and rule 8's own job walk moved behind
  the same helper that answers it, so the number the prose quotes and the number the rule
  enforces cannot be two different things. `scripts/test/90-policy-gates.sh` holds all six
  claim sites to it — three in the rationale, one in the rule's `uses:` aside, one in the
  test fragment that asserts the rule's shape.

  **Keyed on the claim, not the number**, which is §9m's rule for §9m's reason: three
  numbers are legitimately correct in that one comment about three different sets (runner
  jobs, reusable-call jobs, and the six `*-call.yml@vN` workflows Core owns), so a check on
  bare integers would red on lines that are right. A claim the gate can no longer _find_ is
  a finding too — otherwise rewording the prose silently retires the check.

### Changed

- **The atuin guard no longer stands down under `autostart` — it probes, and warns without
  disabling** ([#1102](https://github.com/dotgibson/dotfiles-core/issues/1102), measured in run
  35171886253). `_core_atuin_daemon_guard` used to unhook itself entirely whenever
  `ATUIN_DAEMON__AUTOSTART` was set, on the premise that atuin supervises its own daemon there.
  A sixth harness arm measured that premise against **18.22.0** and it does not hold: `absent`
  and `stale` both spawn a daemon and land their row, while a daemon whose pid is _alive_ and
  which has stopped serving is never replaced — atuin reads that pid as health. Worse than
  upstream's own report, the client does not merely decline to spawn, it blocks on the pidfile
  lock and then exits 1 (`ERROR error=timed out waiting for lock`). That covers Alpine and
  macOS, where the stand-down meant nothing was watching at all.

  **What it does not do is the part worth reading.** The obvious fix — stop standing down, let
  the existing degrade path run — exports `ATUIN_DAEMON__ENABLED=false`, and under `autostart`
  that removes the _spawn_ itself, permanently defeating the only launcher those two machines
  have. So the guard now stays hooked and probes, and on a failed connect changes **nothing**:
  no export, no degrade flag. A socket that is merely unreachable is still a cue rather than a
  fault — `precmd` runs before the first command, so on a box where nothing has spawned the
  daemon yet that is the normal state, and warning there would put a new line of startup noise
  on exactly the machines this is meant to help.

  The one thing it announces is the wedge, and the discriminator is upstream's own broken test
  read the other way round: a live pid in the pidfile _while nothing answers the socket_ is the
  definition of the shape, because that pid is what blocks the respawn. One warning naming the
  pid to kill, then it unhooks — "once" stays structural. Fork-free, as everything on that path
  must be: a `[[ -r ]]`, a `read` from a redirect and a `kill -0` are all builtins. The
  numeric-glob guard on the pid is load-bearing rather than defensive — `kill -0 0` signals the
  whole process group and always succeeds, so an empty or garbage pidfile would otherwise read
  as wedged on every box that has one.

  `core-doctor` reports it as a third state rather than folding it into the two it had: this
  shell is neither healthy nor degraded, the daemon is still enabled and still the launcher, and
  the pid is carried through to `--json` as `wedged_pid` because the pid _is_ the remedy. Six
  cases in `scripts/test/71-prompt-atuin.sh`, all six red against the previous guard, including
  the four garbage-pidfile shapes.

- **`extract` pins `ouch`'s pre-0.8.0 unpack location, so one archive gives one tree on every
  box** ([#1045](https://github.com/dotgibson/dotfiles-core/issues/1045)). ouch 0.8.0
  (`ouch-org/ouch#962`) changed its default: an archive now unpacks into `./<basename>/` instead
  of the CWD, with a new `--here` restoring the old shape. `zsh/30-functions.zsh` still called
  `ouch decompress` bare, and the fleet is split _today_ — openSUSE Leap ships 0.5.1, Alpine's
  index 0.6.1, GURU 0.8.2, Arch 0.8.3 — so the same `extract foo.tar.gz` scattered into `$PWD`
  on one supported box and nested into `./foo/` on another, with no error on either. Everything
  around that call assumed the CWD: the tarbomb guard `mkdir`s its own containment directory and
  cd's into it (ouch then nested a second one inside), the clobber guard tests CWD-relative names
  (so it could veto a collision that could not happen while missing one that could), and the
  hand-rolled `tar`/`unzip` fallback for a box with no ouch never moved at all.

  `extract` now **probes** `ouch decompress --help` for `--here` and passes it where it exists.
  That is `PORTING-MATRIX.md`'s `sd` rule (footnote ²²) — sniff a version only where the version
  is honest, otherwise ask the CLI what it can do — and it is fail-safe in a way a version
  compare is not: a build without `--here` is a build that already extracts into the CWD, so the
  flag comes out absent exactly where passing it would have been wrong. One fork, paid only by an
  interactive `extract`, never on the startup path.

  **A second, older divergence came out of measuring the first.** ouch writes a single
  decompressed `.gz`/`.bz2` into the CWD on _every_ version, while `gunzip`/`bunzip2` write next
  to the archive — which is the target the clobber guard checks (`${abs:r}`). On an ouch box
  `extract /sub/f.gz` therefore overwrote `./f`, a path the guard never looked at: measured here,
  a file in `$PWD` was destroyed with no warning and nothing landed beside the archive. ouch now
  runs from the archive's own directory for those two formats, so the guard and the unpack agree.

  Four behavioural cases cover the ouch arm in `scripts/test/65-functions.sh`, on a new
  `check_ouch` helper. Nothing in the suite had ever executed that branch — `check`/`check_dep`
  run `zsh -fc`, where `HAVE_OUCH` is unset — which is how a change of default reached the fleet
  without a red test. Three of the four go red against the previous code.

- **`NON-MUTABLE-HOST-PROPOSAL.md` is SHIPPED, and the milestone closes without a major**
  (#1053, the §4.6 rollout tracker). Its header still read _PROPOSED — a minor, not a
  major_, describing §4 as the thing still to do, after every step of §4.6 had landed and
  every issue filed from it had closed. Those steps, and the release each shipped in: `up`,
  the shell-start nudge, the maint runner and `core-doctor` learning the staged host
  (#1049, `v7.6.0`); `bootstrap-test.yml`'s
  `provisioner:` input, the sweep's VM-only skip and the register's `real-bootstrap` gate
  (#1050, `v7.7.0`); the **atomic** variant in `dotfiles-Fedora`
  (dotgibson/dotfiles-Fedora#186) and the **transactional** variant in `dotfiles-openSUSE`
  (dotgibson/dotfiles-openSUSE#191), whose matrix columns rendered in `v7.8.0` and
  `v7.9.0`; and `dotfiles-NixOS`, the **declarative** target and the tenth repo, with the
  home-manager boundary R3 measured (#1051, `v7.9.0`). Every repo Core vendors into is
  pinned at `v7.9.0`. So the status line becomes _SHIPPED — a closed record_, the way
  `V5-PROPOSAL.md`'s did, each runbook step carries the issue and release that discharged
  it, and §5's exit criteria record that **both** consequences the research flagged as
  outliving it are discharged too — dotgibson/dotfiles-openSUSE#201 moved the login-shell
  writes _inside_ the pending snapshot (the `/etc` loss case #1052 measured), and the
  `blib_set_login_shell` declarative arm shipped with the NixOS repo itself, printing the
  `users.users.<you>.shell` declaration instead of running `chsh`.

  **`V8-PROPOSAL.md` is corrected in the same pass**, because it is where this repo keeps
  its roadmap findings and it was carrying a claim measurement disproved: the non-mutable
  host as _"the right **next** major"_ whose schema break makes every vendoring repo
  re-author its declaration. R2 measured it **additive** — six _optional_ keys, zero
  re-authors — so §10 gains a second `*Closed.*` finding beside the "one source, generated
  outward" one it already carries, in the same voice: right about the destination, wrong
  about the bump class. That is twice in a row a roadmap theme's predicted major dissolved
  under measurement, and with it the next major's content is again unwritten.

  **Three comment blocks stopped being true when the keys shipped**, and are fixed here
  rather than left for a reader to trip over. `scripts/check-capabilities.sh`'s
  `CAP_OPTIONAL` note called them _"Four OPTIONAL keys … READ BY NO CONSUMER YET"_ while
  citing #1049 as a reader two lines below itself — there are six, four are read, and three
  fleet repos declare against them. `scripts/test/55-capabilities.sh` said the same, plus
  _"the relaxation stays exactly one key wide, on exactly one provisioner"_ when the
  validator has had **two** relaxations of `PKG_COUNT_PENDING` since R5 (declarative, and
  any host declaring `PKG_APPLY_PENDING`) — both already pinned by cases, only the prose was
  stale. And `scripts/research/README.md` was still titled for R1 alone; the phase is
  closed through R6 and is now marked **archived**, the way the atuin guard beside it is.
  No logic changed in any of the three. `examples/os.capabilities.example` now points a new
  declaration at the three that _ship_ rather than at R2's prototypes.
  (`NON-MUTABLE-HOST-PROPOSAL.md`, `V8-PROPOSAL.md`, `scripts/check-capabilities.sh`,
  `scripts/test/55-capabilities.sh`, `scripts/research/README.md`,
  `examples/os.capabilities.example`)

- **`mise/config.toml` stopped asserting an impossibility mise never had**
  ([#1045](https://github.com/dotgibson/dotfiles-core/issues/1045)). The `lockfile = true`
  block concluded that mise _"does not lock a GLOBAL config's tools"_, from a measurement of a
  bare `mise lock` returning `! No tools configured to lock`. The measurement was right and the
  conclusion was not — `mise lock` targets only the active **project** config root by design,
  and `mise lock --global` is the form that locks this file. Re-measured on the _same_ mise
  2026.5.16 the comment cites: `mise lock --global --dry-run` resolves all 11 declared tools
  across all 7 platforms into `~/.config/mise/mise.lock`. So the flag was never the obstacle,
  and the block's own stated goal — floating `lts`/`latest`/`stable` that still resolve
  identically on boxes provisioned a month apart — is reachable.

  What survives the correction is the reason it is not reached _yet_: that lockfile is written
  **per box**, and this file is copied rather than symlinked, so a lock generated on one machine
  reaches no other. Shipping one fleet-wide has to answer the header's trade — "your local copy
  always wins" and "this is the pinned toolchain everywhere" cannot both be true of the same
  file — which is a design decision and belongs to `/runtime-freshness`, the routine `CLAUDE.md`
  gives this file to. No behaviour changed here and no lockfile was generated.

  Also corrected three lines below: the global-only-settings note still said this file is
  _symlinked_ to `~/.config/mise/config.toml`, which the file's own header has contradicted at
  length since bootstrap started adopting it instead.

- **One pin bumped on the weekly freshness review, one re-held, and the routine that could
  not tell them apart given its history back** ([#1047](https://github.com/dotgibson/dotfiles-core/issues/1047)).
  `scripts/tool-versions.env` is the class no bot covers, so the routine re-audits all ten
  against upstream by hand each week. Eight were still current; the two that were not split:

  | Pin | Was | Now | |
  | --- | --- | --- | --- |
  | `CLAUDE_CODE_VERSION` | 2.1.265 | **2.1.273** | the routine bots' own CLI |
  | `SHFMT_VERSION` | 3.13.1 | 3.13.1 | **held again** — see below |

  claude-code is patch-only drift in the CLI eight `claude-routines.yml` jobs install, with no
  security fix and no forcing function; it rides along with the review that noticed it. No
  checksum step: claude-code is an npm registry install, deliberately outside the `*_SHA256`
  block, `update-tool-checksums.sh`'s five-asset table and §9b's `_check_sha` list. Nothing
  in `.pre-commit-config.yaml` moves either, so §9 stays green untouched.

  **shfmt stays at 3.13.1, and 3.14.1 does not reopen the question.** The hold was decided
  in #813 because 3.14.0 changed shfmt's _output_, not just its behaviour, and the pin exists
  only so `setup-core-tools` installs one verified shfmt for MacBook and the distro/role lint
  workflows — where the step is advisory (`::warning::`, not red), so a bump would not break
  them, it would nag on every run until each repo reformats, with no diff in this repo to warn
  you. 3.14.1 _adds_ output changes on top of that (literal tabs kept in `<<-` heredoc bodies,
  heredoc indentation corrected inside command substitutions), so it moves the cost up, not
  down. The condition is unchanged: bump it alongside a reformat pass across the consumers.

  **The report proposed merging it anyway, and the reason is the interesting part.** The
  routine said so itself in its method caveat — _"this checkout is a shallow clone (single
  commit), so I couldn't read local bump history"_. Its `--allowedTools` have granted
  `Bash(git log:*)` and `Bash(git diff:*)` all along; the checkout simply left nothing for
  them to read, so a deliberate park was indistinguishable from an overlooked pin. Two fixes,
  because either alone leaves a hole:

  - `freshness-triage`'s checkout takes `fetch-depth: 0`, joining `release-readiness`,
    `release-notes`, `shell-review` and `drift-triage`, which each already carry it with a
    comment saying which `git log` a shallow clone would starve.
  - The reason moves to where clone depth cannot hide it: a `# held:` comment above
    `SHFMT_VERSION` in the pin file the routine reads every week regardless, and a paragraph
    in `.claude/commands/freshness-triage.md` making the convention a rule — a pin carrying
    a `# held:` note is reported as **Hold** restating the standing reason, and only a newer
    release that removes the cost (or adds a security fix) reopens it.

- **R1's three remaining cells are measured, and the research phase's last open question is
  closed** (`NON-MUTABLE-HOST-PROPOSAL.md` §5, #1052, runs 35130669056 and 35133704599).
  Two of the three were claims a _shipped_ declaration already made.

  **`dnf search` on a booted bootc host holds as declared.** A hit is exit 0 in 1.2 s **as
  the user**, and an unprivileged `dnf -q makecache` populates the cache first — so
  `dotfiles-Fedora/os/fedora.atomic.capabilities`'s `PKG_SEARCH=dnf search` needs no
  escalator on an atomic host any more than on a mutable one. The read-only half of `dnf`
  is untouched by the read-only root; only the transaction is refused. The new fact is that
  a **miss is also exit 0**, so hit and miss are indistinguishable by status on dnf5 and a
  consumer has to read the output. Nothing reads that status today, which is why this
  changes no code — but it is what a future "is it available?" reader would get wrong.

  **The `/etc` loss case on a transactional host is confirmed, and it lands on the driver's
  own writes.** A file changed both inside a staged snapshot and afterwards in the running
  system keeps only the snapshot's copy on the next boot; a running-only edit made after the
  snapshot opened does carry forward, exactly as transactional-update(8) documents. Measured
  with markers written at three distinguishable moments, plus the real pair: **`/etc/shells`
  lost its post-snapshot append, and the `chsh`'d login shell kept the snapshot's value.**
  That matters because `PKG_INSTALL` on that host _is_ a staging verb, so every provisioning
  run leaves a snapshot open behind it and `blib_set_login_shell` writes into a copy of
  `/etc` the next boot discards, silently. The remedy belongs in `dotfiles-openSUSE`'s
  transactional arm, not in a declaration key, and is tracked as
  dotgibson/dotfiles-openSUSE#199.

  Two `transactional-update` facts fell out of the same run: `dup` refuses outright when any
  enabled repo fails to refresh (zypper exit 4) and deletes its own snapshot on the way out.
  So the transition those markers crossed was the preceding `run` snapshot rather than a
  completed `dup` — recorded as the weaker claim it is. Opening the snapshot _before_ the
  update is the only reason the experiment survived the failure.

  **`chsh` across a NixOS activation reverts — but only for a user the configuration
  declares.** Measured across a _real_ second generation, with two users chsh'd to the same
  path: `root`, which `users.users.root.shell` declares, came back with the declared shell;
  an imperative `useradd` account kept its hand-set one. So `users.mutableUsers = true` does
  not mean hand edits stick — it means the merge leaves undeclared users alone while
  rewriting every declared user's shell on each activation. The hand edit survives exactly
  where nobody needs it to, and is reverted on the operator's own account, which is the
  measurement `dotfiles-NixOS/bootstrap.sh`'s _"would work here … and is still wrong"_ has
  been asserting without. `/etc/shells` is not regenerated to include the new shell either.

  Two things that would mislead a future reader, recorded with it: `chsh` warns _"invalid
  shell"_ for a path outside `/etc/shells` and **takes anyway** (exit 0, a warning not a
  refusal); and `switch-to-configuration test` exited **4** while activation ran normally —
  the non-zero was `home-manager-root.service` failing, not the activation.

  And R1's oldest loose end is tied off: `nixos-rebuild` has exited 1 on these guests since
  iteration 3 with no recorded cause. Running the full `switch` after the verdict names it —
  the **bootloader** half, `grub-install` refusing an ext2 VM disk (_"will not proceed with
  blocklists"_). The activation half had already completed, so a `build-vm` guest can be
  activated but never switched; no future harness should read a `switch` failure there as a
  fact about NixOS.

- **The 2026-09-15 `/tool-scout` scan's four declines are in the ledger**
  ([#1045](https://github.com/dotgibson/dotfiles-core/issues/1045)). `rip2`, `tlrc`, `bottom`
  and routing Core's zsh fzf widgets through `fzf --tmux`, each with the reasoning that decided
  it, appended to `.claude/tool-decisions.md`'s Declined table. The scan itself could not write
  them — its ledger edit was permission-blocked, so it printed the rows at the end of the report
  instead. That is the failure mode the ledger exists to prevent: a decline that lives only in a
  closed issue is a decline the next scan re-proposes, which is how `hexyl` came back six days
  after #395 rejected it. Three of the four are lateral-tool declines (`no capability delta`);
  the fourth records a design argument about picker behaviour that would otherwise be re-made
  every time fzf ships a tmux feature.

- **`scripts/os-repos.txt` no longer claims to be the only step.** Its header said "THIS
  FILE IS THE ONLY EDIT", which is why #1064 stopped there; it now names the App
  installation as the second registration, with the Organization-Owner path to add it.
  The same correction lands in `VENDORING.md`'s onboarding section (with why this is _not_
  a return of the four-copies problem #669 removed: those were four copies of one fact,
  this is one fact in each of two systems that cannot read each other) and in the guidance
  `scripts/new-os-repo.sh` prints after scaffolding a repo.
- **Both atuin guard premises re-measured against 18.22.0; both `VERIFIED_AGAINST` anchors move**
  ([#1045](https://github.com/dotgibson/dotfiles-core/issues/1045), run 35163334747). Upstream
  released 18.22.0 on 2026-09-09, one minor past the 18.21.0 the anchors in `zsh/00-tools.zsh`
  carried — which `scripts/research/README.md` names as the cue to re-measure. One
  `atuin-guard-verify` dispatch, checksum and build-provenance verified: `holds` on the
  silent-discard premise and `holds` on autostart self-healing, with the hermetic detector
  self-test green beside them. Both report jobs skipped, which is how that workflow says
  `holds`. Editing an anchor is a claim that the premise was re-measured at that version, so
  this is that claim and not a version bump.

  **18.22.0 raises the guard's stakes rather than lowering them**, and the block now says so:
  the release moves history deletion (atuin #4045) and sync (#4055) into the daemon and adds
  command-output capture with a periodic flush (#4070), so a dead-socket window costs more than
  the single history row it cost on 18.19.0. It also adds a _second_ socket under
  `/tmp/atuin-$UID` for the pty-proxy — the same directory as the guard's first candidate, which
  is not a collision because the candidate list names `atuin.sock` explicitly. Recorded so the
  next reader does not have to re-derive it.

  **And a gap the four arms have always had is now written down where the stand-down lives.**
  `absent` has no socket, `stale` has a socket file with no process — neither is a daemon whose
  PID is _alive_ but which is not serving. atuin autostarts from the pidfile alone, so a wedged
  PID blocks the respawn indefinitely (upstream `atuinsh/atuin#4114`, open against 18.22.0), and
  that is the one arm where standing down is wrong — on Alpine and macOS, where autostart is the
  only mitigation there is. Tracked as a new harness arm in #1091, deliberately not bundled
  here: adding an arm inside a re-measurement would conflate "upstream moved" with "we started
  measuring more".

- **`GITHUB-APP-AUTH.md` documents `Metadata: read`**, the fourth permission the
  installation API actually returns. GitHub grants it mandatorily and offers no way to
  switch it off, so a doc naming three verbs against an API returning four is how the new
  grant assertion would have been "corrected" into permanent red. Also: `fleet-app-scope.yml`
  joins the per-mint consumer table, and `freshness.yml`'s row said ×2 for three mint steps.
- **`RELEASE-RUNBOOK.md`** stops asserting the App is "installed on every target repo" and
  says what now checks it, plus a troubleshooting row for the symptom itself — nine pushes
  and a 403 on the tenth.
- **`scripts/freshness-dashboard.sh`** said of the fleet App that there is "nothing to
  probe here". There was: its reach. The board now links the register that probes it
  rather than recomputing it (it holds no App mint, deliberately).
- **§3 keeps the parser's message instead of discarding it.** `bash -n` and `zsh -n` ran
  under `2>/dev/null`, so a syntax failure reported `bash syntax error: <file>` and nothing
  else — no line, no reason. When the only leg that disagrees is macOS's bash 3.2, that is
  the entire question, and #1075 spent a CI round trip bisecting a file by hand for want of
  a line number that was sitting in the stderr the check was throwing away. Both now pass
  the message to `fail_detail`. §5k's new rule above catches one construct locally; this
  covers every other way a parser can refuse, including the gaps that rule names.
- **nvim plugin pins move forward for five plugins.** `fzf-lua`, `gitsigns.nvim`,
  `nvim-tree.lua`, `render-markdown.nvim` and `schemastore.nvim` advance to upstream HEAD —
  the set a 2026-09-16 re-run of the fleet health board's signals (#794) found stale, four
  days after #965 rolled the previous one. The other three signals were green on the same
  run: all **ten** vendored `core/` trees pristine at `v7.9.0` (the tables count
  `dotfiles-NixOS` for the first time, #1064); every repo current except `dotfiles-Windows`,
  whose 28-commit gap is its Tuesday `nvim-sync` cron rather than drift — the one Core
  commit in the range that touches `nvim/` landed after this week's run; and all eight zsh
  plugin pins current.

  Every new SHA is a strict fast-forward of the one it replaces (`status=ahead`,
  `behind_by=0` in all five), and each range was read before promotion:

  - **`fzf-lua`** `05e44d3` → `02bc882`, 3 commits: a `keymap_edit` action fix in
    `path.lua`, emmylua 0.25.1 type-lint fixes, CI vimdoc autogen. The fix lands on a
    picker Core binds (`require("fzf-lua").keymaps`) — editing a mapping from that picker
    now resolves its source location.
  - **`gitsigns.nvim`** `f2421c5` → `8d79f24`, 9 commits: a unified diff panel (staging,
    cursor preservation, `--diff=none`), `nowait` blame bindings, and
    `refactor(compat)!: drop support for Neovim 0.10`. The breaking commit is inert here —
    the fleet floor is Neovim 0.12.0 (`scripts/tool-versions.env`, `PORTING-MATRIX.md`).
    `M.diff` gained an `opts` parameter ahead of its callback, with an `@overload` for the
    old arity; Core does not call it. All eight entry points Core does bind are
    **byte-identical** across the range: `nav_hunk`, `stage_hunk`, `reset_hunk`,
    `stage_buffer`, `preview_hunk`, `blame_line`, `diffthis` and `:Gitsigns select_hunk`.
  - **`nvim-tree.lua`** `882c54f` → `8d81449`, 1 commit: `experimental.session_restore_nvim`
    flips to `true` by default. It requires Neovim 0.13+, so it is inert at the fleet's
    floor; when the floor crosses it, it restores tree buffers for the sessions
    `persistence.nvim` already saves rather than competing with them. Core sets no
    `experimental` key, so it takes the default either way.
  - **`render-markdown.nvim`** `a778444` → `640a3ec`, 1 commit: the 8.14.0 release commit
    alone — changelog, doc date, `M.version` string, tests. Its headline feature
    (multiline table cells) was already at the pin this replaces.
  - **`schemastore.nvim`** `72d144a` → `71cd030`, 3 commits: two catalog refreshes plus a
    workflow change that drops a PAT. Data and `.github/` only.

  Nothing renames or removes an API Core calls.

### Fixed

- **§5f's ledger documented a nine-repo fleet — every stated ratio was one repo behind.**
  The ledger _rows_ were correct and `dotfiles-NixOS` (#1064) is in all of them, so the
  gate has been measuring the right thing; it was the comment block above them that still
  read `/9`, along with "hand-forked _nine_ ways" and "whether the other _eight_ picked
  them up". All nine figures now read against the ten-repo fleet, and each was **derived
  from the ledger rows and the exemption `case`** rather than hand-counted:
  `blib_resolve_su` 9/10, `blib_sudo_keepalive_start` 8/10, `blib_user_bindirs_on_path`
  8/10, `blib_note_fail` 9/10, `blib_failures_report` 10/10, `blib_wire_summary` 9/10,
  `blib_install_core_guard` 10/10, `BLIB_DRY` 10/10, `blib_main` 9/10.

  Two distinctions the old text blurred and this keeps: the six exemptions are Defense ×4
  and MacBook ×2, so `blib_user_bindirs_on_path` is 8/10 with **one** exempt and
  `dotfiles-MacBook` genuinely _short_ — not a tenth exemption — and `blib_wire_summary`
  has no exemption at all. The forward-looking MacBook note now says its row would read
  10/10, not 9/9, if that repo's surface ever shrank to what `blib_main` covers.

  **The driver ratchet itself is complete and was not the problem**: 9 of 10 on
  `blib_main`, `dotfiles-MacBook` outside by design, 10/10 compliant. NixOS arrived
  already on the driver, so the repo that moved the denominator did not reopen the
  ratchet. `scripts/new-os-repo.sh` loses its "eight callers" count for the same reason
  the ratios drifted — the issue reference says everything the number did, and cannot go
  stale.

- **Rule 4 can see an image bound to a shell variable** — the surface that hid three
  unpinned refs from it ([#1099](https://github.com/dotgibson/dotfiles-core/issues/1099)).
  This is #1055's finding one level up, and worth naming as a pattern: that one was rule 4
  keyed on a _tool name_ (`docker`), so podman walked past it; this one is the same rule
  keyed on a _command_, so `img='nixos/nix:latest'` fed through a matrix and run as
  `"$IMAGE"` walked past it too. A gate keyed on where a hazard usually appears misses it
  wherever it appears next.

  The new scan is **deliberately narrower than the command scan, and has to be**. A command
  line supplies the context that says "this argument is an image"; an assignment supplies
  none, so the value has to carry that evidence itself. It therefore requires a registry- or
  namespace-qualified reference — `quay.io/fedora/x:44`, `nixos/nix:latest` — and skips a
  bare `img=alpine:3.21`, which nothing in the token distinguishes from `START=12:30`. That
  is the same bare-name gap the command scan already documents, reached from the other side,
  and it is now the only one left in the rule.

  Held by a third rule-4 assertion carrying both halves in one fixture, because the
  narrowness _is_ the rule: the two qualified refs fire, while a pinned ref, a
  `localhost:5000/…` build, a bare `alpine:3.21`, a `START=12:30` and an
  `URL=https://example.com:8080/x` all stay silent. Red against the previous script, green
  against this one, and green on a tree where the three refs are pinned — so it distinguishes
  a rule that passes from one that never matches.

- **The research matrix's three container images were unpinned, two of them mutable
  `:latest`** ([#1099](https://github.com/dotgibson/dotfiles-core/issues/1099)).
  `research-nonmutable.yml` picks its image in the plan job's `case` and hands it to the
  matrix, so `quay.io/fedora/fedora-bootc:44`, `registry.opensuse.org/opensuse/tumbleweed:latest`
  and `nixos/nix:latest` never appeared on a command line — the later jobs only ever see
  `docker pull "$IMAGE"`. `check-modern.sh` rule 4 reads command lines and `FROM`, not shell
  assignments, so the file passed the floor green while the same file already pinned
  `registry.fedoraproject.org/fedora:44@sha256:61beafd3…` twelve lines further down. Drift
  against its own established shape, not an exemption.

  All three now carry a digest. **Pinning a rolling image is a deliberate trade and the file
  now says so**: tumbleweed and nixos/nix move continuously, so a digest freezes what the
  harness measures — right for a research run, since a measurement nobody can reproduce is
  not a measurement, but it means the digests must be refreshed whenever the research is
  re-run, or a later run reports a 2026-09 image as if it were current. The comment claiming
  the matrix legs "pin by variable" was a euphemism for _not pinned_; it is now simply true.
  The pull step's name carried the whole reference, which a digest turns into an unreadable
  hundred-character title, so it names `matrix.target` instead.

  Pinning the three was only half of
  [#1099](https://github.com/dotgibson/dotfiles-core/issues/1099); the entry above is the
  other half, which teaches the rule to see the surface that hid them.
- **Three external container images ran unpinned, and the gate that forbids exactly that
  could not see them**
  ([#1055](https://github.com/dotgibson/dotfiles-core/issues/1055)). `check-modern.sh`
  rule 4 requires an `@sha256:` digest on every container image. It was keyed on the tool
  name `docker` and read one physical line at a time — so `research-nonmutable-vm.yml`,
  which drives containers with _podman_, builds one from a heredoc `Containerfile`, and
  wraps a long command across `\` continuations, reached three images with no digest at
  all while the floor reported zero violations:

  ```text
  FROM quay.io/fedora/fedora-bootc:42               a Containerfile FROM — no surface matched it
  docker.io/library/registry:2                      `sudo podman run` — podman was not in the verb scan
  quay.io/centos-bootc/bootc-image-builder:latest   podman, AND behind three `\` continuations
  ```

  The third is the one to lead with: a `:latest` tag, re-resolved every run by
  `--pull=newer`, executed `--privileged`. All three are now digest-pinned, and
  `--pull=newer` is gone — chasing a moving tag is its whole job, and against a digest it
  does nothing but mislead the next reader. bootc-image-builder publishes no semver tag
  upstream, only `latest` and raw git SHAs, so `latest@sha256:…` _is_ its pinned form.

  **Rule 4 now covers the surfaces that hid them.** The command scan is engine-agnostic
  (`docker|podman`, with `create` beside `run|build|pull`), joins `\` continuations into
  one logical line, and reads a Containerfile `FROM`. Widening a tolerant `name:tag` scan
  that way drags in tokens that merely _look_ like images, so it now tests each whitespace
  token **anchored** and skips what cannot be pinned: a port map (`-p 5000:5000`), a `:ro`
  mount, a `--flag=value`, a `"$IMAGE"` variable, the image being built by `-t`, and a local
  registry or a `localhost/…` image built in the same job. Without that filter the rule
  reds on the very file it was widened for, over work nobody can fix.

  Rule 4 had no behavioural coverage before this — it was "green on this tree", which cannot
  tell a rule that passes from one that never matches. Two assertions now hold it, one per
  half, and the positive one asserts the continuation hit at the _chain head_ line, which a
  per-line scan cannot produce. Two LATENT gaps stay open deliberately, named in the code: a
  bare `docker run alpine` with no tag — that same tag requirement is what stops a
  multi-stage `FROM builder` from ever false-firing — and a `FROM` buried mid-line.

  The generalisable lesson is in the shape of the old rule, not in the images: it was keyed
  on a tool name rather than on the hazard, so a workflow reaching for a different container
  runtime walked straight past it. A third gap, named beside those two, is that lesson
  recurring one level up: keying on a _surface_ leaves an ASSIGNMENT hiding the literal just
  as well as a different runtime did. `research-nonmutable.yml` picks its image in a `case`
  and runs `docker run … "$IMAGE"`, so three refs — two of them mutable `:latest` — never
  reach a command line at all. Scanning shell assignments wants its own filter and its own
  tests rather than a bolt-on here, so it is filed as
  [#1099](https://github.com/dotgibson/dotfiles-core/issues/1099) and documented in the rule,
  which is the only honest way to hold a known miss.

- **`--list` was silent about a third of `PORTING-MATRIX.md`, and the test asserting
  otherwise passed** ([#1096](https://github.com/dotgibson/dotfiles-core/issues/1096)).
  `scripts/gen-porting-matrix.sh --list` is documented in its own `--help` as "every cell's
  provenance", but only `render_commands` and `render_packages` ever wrote to `$LISTFILE`:
  63 `commands` rows and 288 `packages` rows against **zero** for `fleet-versions`, whose
  table carries 17 targets. `render_fleet_versions` referenced neither `LISTFILE` nor
  `MODE`.

  It now emits three cells per target, and the distinction is the point: the version and
  the `verified` date are _recorded_ in `scripts/fleet-package-versions.tsv`, while the
  `vs ≥ floor` verdict is _computed_ from the version against the floor row — so that cell
  cites **both** lines it depends on, because provenance naming only the version row would
  hide the half that moves on a floor bump. Line numbers come from `awk`'s `NR` over the
  whole file rather than a counter over the comment-filtered stream, so `file:line` points
  at the line a reader opens.

  **The more interesting half was the test.** `scripts/test/41-gen-matrix-parity.sh` already
  asserted "`--list` names each cell's provenance" and passed throughout, because it
  spot-checks four individual rows and never asked whether a block was missing. The new
  assertion derives the expected set from `BLOCK_IDS` and fails until every registered
  block appears, the way `preflight` already refuses an unregistered marker — verified by
  removing the emission and watching it red, in the state where the old spot-check still
  went green.

  `--list --local` consequently becomes a real narrowed listing instead of the usage error
  #1092 made it: that refusal existed only while the in-repo block contributed no rows,
  where scoping would have produced an empty listing that exited 0.

- **`PORTING-MATRIX.md` was silent about Fedora on both halves of the nvim-treesitter
  requirement, and the report that noticed named the wrong release**
  ([#1010](https://github.com/dotgibson/dotfiles-core/issues/1010)). The non-mutable-host
  harness measured `neovim` 0.11.5 and `tree-sitter-cli` 0.25.10 on a `fedora-bootc:42`
  container and read them as Fedora's answer. Fedora 42 went **EOL on 2026-05-13** and that
  quay tag has been frozen since; `dotfiles-Fedora`'s own `packages.yml` declares the lanes
  as **F43/F44 blocking**, F45 and rawhide advisory. Re-measured 2026-09-16 against
  `packages.fedoraproject.org` and `mdapi.fedoraproject.org`, and the finding survives on a
  release somebody is actually on: **F43 carries `neovim` 0.11.6-1.fc43 and
  `tree-sitter-cli` 0.25.10-2.fc43, below both floors** (≥ 0.12.0, ≥ 0.26.1), while F44, F45
  and rawhide clear both at 0.12.5 and 0.26.11.

  Footnote ³³ therefore names **five** targets rather than four, and a **fourth mechanism**.
  Fedora is neither a frozen archive (Debian), nor a keyword split (Gentoo), nor frozen
  concurrent branches (Alpine, openSUSE Leap): it **rebases inside a release for some
  packages and not others**, so F44 crossed 0.11 → 0.12 in `updates` while F43 ends its life
  on the 0.11 branch. That makes upgrading release the only lever on F43 — the mechanic ³⁴
  already records for jq on this same distro, and the exact inverse of Alpine's in-place
  backport. Footnote ⁵'s Fedora line, which said only _verify ≥ 0.26.1, else mise/cargo_,
  gains the same per-lane spread it already gave Alpine.

  `dotfiles-Fedora` repeats Alpine's asymmetry precisely: a floor recorded in prose for
  nvim-treesitter's _dependency_ and nothing at all for its _host_, which leaves it the last
  repo in the fleet with no floor guard. Filed as dotfiles-Fedora#192; it moves no matrix
  cell, because the package table has no Fedora column to derive.

  **The harness pin is the part that generalises.** Both research workflows pinned
  `fedora-bootc:42` (and a digest-pinned `fedora:42`) for a question about _host shape_, and
  its package versions were then read as the distro's. Both now pin **`:44`**, a blocking
  lane. R1–R6's verb findings stand as measured on `:42` and
  `NON-MUTABLE-HOST-PROPOSAL.md` keeps saying so — what it now also says is that their
  package versions are not evidence about the fleet. Footnote ³³'s closing rule widens with
  it: ask the keyword question, the branch question **and the rebase question**.

  Not fixed here, and filed as
  [#1082](https://github.com/dotgibson/dotfiles-core/issues/1082): ³³'s table is
  hand-written prose that has now gone stale four times (dotfiles-Gentoo#116,
  dotfiles-Alpine#170, dotfiles-openSUSE#178, this), while
  `scripts/fleet-package-versions.tsv` — dated rows, a derived verdict, a weekly bot —
  exists for exactly that and holds only `jq`.
- **`--dry-run` hid the only thing it had to say: that it would displace your `~/.zshrc`**
  ([#1057](https://github.com/dotgibson/dotfiles-core/issues/1057)). `blib_write_zshrc_loader`'s
  `BLIB_DRY` branch announced _would write managed ~/.zshrc loader_ and returned — it never
  tested `[[ -f "$rc" ]]`, so `blib_wire_summary` closed the plan with `0 backed up` and the
  real run then warned `backed up existing ~/.zshrc -> ~/.zshrc.pre-dotfiles.…`. Wiring is
  otherwise all symlinks into paths Core owns; this is the **one** action in the pass that
  touches a file the user wrote, on exactly the box where it matters — a migrating machine
  with a hand-written zshrc — and the dry run is what they read _before_ consenting.
  `#1026` fixed the real run's tally and left this half behind, which made it the only
  backup site in the library that did not preview: `blib_link` has said _would back up +
  link_ and `blib_install_system_file` _would back up + write_ all along. The phrase here is
  deliberately the latter's, so the library has one grep for "a backup was planned", and it
  is emitted **after** the "would write" line because that is the order the real run acts
  in. A `BLIB_DRY` twin of `#1026`'s test pins the count, the absent backup file and the
  untouched skeleton; a second case pins the fresh box, where nothing is displaced and
  nothing is counted.
- **Any host could buy its way out of a required package verb by declaring a reboot probe**
  ([#1057](https://github.com/dotgibson/dotfiles-core/issues/1057)). `scripts/check-capabilities.sh`
  relaxes `PKG_COUNT_PENDING` in two cases, and only the `PROVISIONER=declarative` one was
  gated on the provisioner. The other accepted `PKG_APPLY_PENDING` from anybody — so a
  mutable repo declaring the entirely truthful `PKG_APPLY=sudo systemctl reboot` beside
  `PKG_APPLY_PENDING=test -e /var/run/reboot-required` (Debian and Ubuntu both have that
  file) could drop the count verb and stay green. `up` then reads the absent verb as the
  `-1` sentinel and goes permanently silent about available updates, on a host with a
  perfectly good unprivileged count verb, with the gate asserting the declaration is
  complete. The arm is now **`atomic` only**, which is what was measured: the root-only
  refusal is rpm-ostree's (_AutomaticUpdateTrigger not allowed for user_). The fleet's one
  transactional host answers `zypper -q list-updates` as the user and declares it, so it
  never needed the exemption — all twelve declarations still validate unchanged.
  `scripts/gen-porting-matrix.sh` carries the same rule in awk under a comment reading
  _ONE RULE, TWO READERS_, and moved with it; no rendered cell changes.
- **A leading zero made an exit status mean something else, silently**
  ([#1057](https://github.com/dotgibson/dotfiles-core/issues/1057)). `(( ))` re-expands a
  named variable as an arithmetic expression, so an all-digit string starting with `0` is
  **octal**: `PKG_APPLY_PENDING_EXIT=077` validated as 63, and `099` was an invalid-octal-digit
  error that `(( ))` reported by returning false — into a script deliberately running
  without `set -e`, which discarded it. `00` and `000` walked past the "omit it to mean
  zero" rule as well, because the reject arm only ever matched the literal `0`. Two copies
  of the check had it (`PKG_PENDING_EXIT_NONE`/`_SOME` and `PKG_APPLY_PENDING_EXIT`) and
  both are fixed together, since a fix to one would have left the other lying. An exit
  status is written `77`, never `077`, so the class is refused rather than decoded; `10#`
  keeps the surviving comparison decimal regardless. Ten cases pin it. This was in the
  weekly review's _Clean_ list — correctly, as to control flow, and the arithmetic was the
  part nobody had run.
- **The capability cross-check told openSUSE to install the shell builtin `test`**
  ([#1057](https://github.com/dotgibson/dotfiles-core/issues/1057)). `--packages` warns when
  a verb's leading token is absent from `install/packages.txt`; MicroOS answers the staged
  question with `test -e /run/reboot-needed`, and no distro packages `test`, so no edit to
  any list could ever silence it. Builtins are skipped now. This is the one narrowing the
  check can make portably — it runs on a CI Ubuntu box against Fedora, Arch and Alpine
  declarations, so asking whether `zypper` exists _there_ would answer about the wrong
  machine, while a builtin is a builtin everywhere. It is a small correction to a noisy
  check: measured across the fleet, every mutable declaration already draws 7–10 of these
  warnings (Debian 10, all of them `apt-get`/`apt-cache`/`dpkg`), which the code comment
  has always anticipated and which is now tracked separately.
- **The R4 prototype patches promised a package the package manager had dropped**
  ([#1090](https://github.com/dotgibson/dotfiles-core/issues/1090)). `dotfiles-openSUSE`'s
  `zypper_install` silently drops names `zypper se --match-exact` cannot find on that
  MicroOS snapshot — recording a `_note_fail` and moving on — but yazi's hint was keyed on
  `TU_STAGED`, the run's **tally**, so it fired whenever any of the other ~40 packages had
  staged. Trigger: yazi absent from the enabled repos, which is real (it has lived in a
  devel repo). The operator was told _yazi is in the next snapshot — live after the
  reboot_, the `elif` skipped the advice naming the fix, and after the reboot yazi was
  simply not there. That is the doctor-hint class exactly: a hint promising what the
  package manager did not do. The patch now records the staged **names** and asks about
  yazi; the tally keeps counting, because the closing "N package(s) transacted" line is a
  genuine count. Membership is a padded whole-token test, so `yazi-fm` does not answer for
  `yazi`.
- **The R4 Fedora patch could leave a truncated COPR file and brick `dnf` for the rest of
  the run** ([#1090](https://github.com/dotgibson/dotfiles-core/issues/1090)). It curled
  the repo file straight into `/etc/yum.repos.d` under `>/dev/null 2>&1 || true`. Measured
  against curl 8.18.0: a 404 writes nothing — that is `-f` working, and it is the case
  anyone would test — but a connection dropped **mid-body** exits 18 with the partial
  bytes already on disk, and a 197-byte `[copr]\nbaseurl=…` fragment is a broken `.repo`.
  dnf parses every file in that directory, so one bad line fails **every later dnf call**
  with _Error in configuration file_: not just lazygit, but the rest of the bootstrap and
  the box afterwards. R6 had already measured that downstream cost from the other
  direction, when the reusable job's curl shim wrote the word `shim` to an `-o` path (run
  34938554648) — on a real box there is no shim to blame. It now downloads to a temp file
  and `install`s it only on success, so the directory either gets the whole file or none
  of it; curl runs unprivileged, since only the move into `/etc` needs the escalator; and
  the failure is reported instead of swallowed twice.
- **`nonmutable-r6.sh` split its report across two files when `--out` was relative**
  ([#1090](https://github.com/dotgibson/dotfiles-core/issues/1090)). `: >"$out"` truncates
  against the invocation cwd, then `cd "$repo_dir"` sends every later `say`/`excerpt`
  somewhere else: measured, 286 bytes at the path the caller named and 1,469 bytes hidden
  under the repo. Latent — both workflow call sites pass an absolute path — and now one
  file of 1,755 bytes either way. The script already records the twin of this hazard, in
  the comment on `resolve_all`'s local `out`.

  All three were found by the weekly `/shell-review` (#1057) and are prototype patches
  under `scripts/research/`, vendored nowhere. They are fixed here because §4.3 says a
  repo PR starts from them, so a defect left in place is one that gets copied out. Both
  patches were regenerated mechanically against their recorded base commits and re-checked
  with `git apply`; the declarations they create still validate.

- **The `fleet-versions` block went unchecked on every lone clone — including all of CI**
  ([#1046](https://github.com/dotgibson/dotfiles-core/issues/1046)).
  `PORTING-MATRIX.md` has three generated blocks, and only two of them read the sibling OS
  repos: `fleet-versions` renders from `scripts/fleet-package-versions.tsv`, in this repo.
  But the whole of `--check` sat behind the fleet resolve — `resolve_fleet` exits 3 about
  125 lines before that table is ever rendered — so §9h skipped **as a unit** and filed an
  environment SKIP over an input it was holding. A hand-edit to that table was invisible to
  the gate everywhere the fleet was not beside the repo, which is every CI leg and every
  git worktree.

  `scripts/gen-porting-matrix.sh --local` is the scoped half: it selects the new
  `LOCAL_BLOCKS` registry, resolves no fleet, and passes every other marked region through
  **exactly as found on disk** — so the existing byte-exact whole-file compare reduces to
  "do the local blocks match" and the `%x` sentinel, `core_files_identical` and the
  `git diff --no-index` report are reused rather than copied. 3 is unreachable under it, by
  construction, which is the property §9h now classifies on rather than inferring.

  **It is a write mode too, deliberately.** A gate that reds on a box whose only repair
  needs a fleet that box does not have is a gate nobody can act on, so the failure names
  `scripts/gen-porting-matrix.sh --local` — and `41-gen-matrix-parity.sh` asserts that what
  it writes is byte-identical to what the full render writes, that it leaves the
  fleet-derived regions untouched, and that a broken marker in a region it does **not**
  render is still the structural 2. §9h's exit-3 arm now reports a pass for the in-repo
  block beside a **scoped** skip naming the two tables that genuinely were not covered;
  `--strict` and `--require-siblings` keep their meanings.
- **The fleet App register called `dotfiles-Windows` surplus, and the doc told an Org Owner
  to remove it** ([#1110](https://github.com/dotgibson/dotfiles-core/issues/1110)).
  `GITHUB-APP-AUTH.md`'s install list withheld that repo on the grounds that it vendors no
  `core/`, is absent from `scripts/os-repos.txt` and is not a fan-out target. All three are
  still true, and none of them is why the install is there any more. Its three weekly sync
  bots — `nvim-sync.yml`, `starship-sync.yml`, `theme-sync.yml` — opened their PRs with
  `GITHUB_TOKEN`, so GitHub's recursion guard meant `ci.yml` never fired, no required context
  ever arrived, and every sync PR sat `BLOCKED` until a human closed and reopened it
  (dotgibson/dotfiles-Windows#265). They now mint the App token in the shape `freshness.yml`
  uses (dotgibson/dotfiles-Windows#268), which is the **self-PR** justification `dotfiles-core`
  has held since #1071 — so the same reasoning that puts Core on the list puts Windows on it.

  The install already existed, so nothing was broken; the risk ran the other way.
  `scripts/fleet-app-scope.sh` reported it under _"installed but nothing writes to it"_ — a
  `_fatal` row, so the weekly register was **red** — and acting on either that or the doc would
  have taken those three bots back to weekly manual reopens. Because they degrade rather than
  fail, the only symptom would have been sync PRs quietly going `BLOCKED` again. The expected
  set is now thirteen repos, the consumer table carries the three bots as its own row, and the
  grant half is untouched: they take a strict subset of the verbs the App holds and
  deliberately not `Workflows: write`.

  **One gate moved with it, and was found dead on the way.**
  `scripts/test/90-policy-gates.sh` holds the script's expected set to the doc section, and its
  forbidden-pair check read `EXTRA_REPOS` through `grep -o 'dotfiles-[A-Za-z]*'` — which can
  never match `htpx`, the only name it still forbids. That was survivable only while
  `dotfiles-Windows` was also forbidden and _did_ match; reducing the list to `htpx` alone would
  have left the assertion vacuous and passing. It now parses every token in the declaration,
  and asserts the declaration is still the single line that parse assumes.

- **Three Core docs said `dotfiles-Defense` still hand-rolls its band-85 role stage.** It
  shipped `blib_link_role_layer` in #976 (its own dotfiles-Defense#292, 2026-09-13), and
  `wire_defense_stage` exists nowhere in that repo outside its vendored `core/` copies of
  these very files. The claim was triplicated **by design** — `core.manifest`,
  `lib/bootstrap-lib.sh` and `PORTING-MATRIX.md` each cited the others as corroboration —
  so it could not self-correct, and two of the three are vendored out to the whole list.
  `lib/bootstrap-lib.sh` had become self-contradictory, asserting the fork at `:832` while
  documenting and implementing the adopted path at `:1670` and `:1849`. All three are now
  past tense, and the retired `BLIB_DRY`-fork paragraph is gone: that divergence is what
  the helper existed to end, and both repos now go through `_blib_dry()`.
- **Seven places said `PORTING-MATRIX.md` had two generated blocks**, three of them
  mis-attributing the third's source and two of them — `.claude/commands/doc-audit.md` and
  `.claude/agents/doc-consistency.md` — telling the doc-audit routine that the footnote
  region is entirely hand-written. That is how a generated block living inside footnote ³⁴
  stayed outside the auditor's remit. Both now point at `BLOCK_IDS` as the registry rather
  than naming a count, and flag the one overlap. Also corrected: `Makefile`'s `make help`
  line, `PORTING-MATRIX.md`'s size (~1,350 → ~1,570 lines) and its hand-written footnote
  count (~1,100 → ~1,230).
- **`atuin-guard-verify`'s report still described the stand-down #1102 removed, and filed an
  issue recommending the fix that had just shipped**
  ([#1112](https://github.com/dotgibson/dotfiles-core/issues/1112)). The detector measures
  **upstream** — nothing in it sources `zsh/00-tools.zsh` except a `grep` for the anchor, and
  the verdict is computed from `ARM_SPAWN` alone. That is right, and is unchanged here: `moved`
  is the honest answer while `atuinsh/atuin#4114` is open. What was wrong is everything the run
  then _said_. The finding string ended _"and the guard's stand-down leaves this shape
  unprotected"_, and the remedy paragraph still listed **"probe but warn instead of disabling"**
  as something to consider — which shipped in #1102.

  The cost is measurable rather than theoretical: the weekly routine filed
  [#1109](https://github.com/dotgibson/dotfiles-core/issues/1109) at `04:01Z`, **two minutes
  after #1106 merged at `03:59Z`**, recommending the change that had just landed. The report is
  the issue body, so it would have recurred every run.

  Re-measured before touching anything — `--premise autostart` against atuin **18.22.0** (the
  anchor, `same`) on `Linux x86_64 glibc`: `moved`, with `absent` and `stale` × `{hook, plain}`
  all spawning and landing their row, and both `wedged` arms spawning **no** at delta 0, rc 1.
  Identical to the run #1109 reports. The upstream fact has not moved; Core's answer to it
  already had.

  So the report now leads with what Core already does, and asks what is **left**: a socket
  health check upstream (`atuinsh/atuin#4114`), or a shape the guard's warning does not
  recognise. The trap paragraph stays, narrowed to the thing that is still wrong — the degrade
  path, which under `autostart` deletes the spawn Alpine and macOS depend on. The same
  correction lands in `.github/workflows/atuin-guard-verify.yml`, `scripts/research/README.md`,
  `scripts/test/52-atuin-autostart.sh`'s comments, `PORTING-MATRIX.md` (whose §autostart
  paragraphs contradicted the one #1106 added, in the same document), and
  `.claude/commands/tool-scout.md` — that last one being the guidance a future `/tool-scout`
  follows on _seeing_ a `moved` verdict, which until now warned the reader off the fix that
  shipped.

- **Footnote ³¹ listed six `go install` rows while its own prose counted seven** — `duf`
  was missing, though `dotfiles-Alpine/bootstrap.sh:493` go-installs it. The prose was the
  correct half: with `duf` the set is seven and exactly five need a major-version suffix, a
  `cmd/` subpath or a different host, so the row was added and the sentence left alone.
- **`core status`'s dispatch comment omitted `--deep`**, which `_core_status_render`'s
  `--help` line has advertised and the function has parsed all along — drift inside the
  block whose stated job is to be the one source the completion, the did-you-mean and the
  usage lines all read.
- **The README's optional-flags tour omitted Arch's `--no-flatpak` and Gentoo's
  `--no-extras`**, both real, and `.claude/agents/doc-consistency.md` still called this an
  _eleven_-repo system — the auditor's own charter, stale since `dotfiles-NixOS` made the
  whole system twelve.

## [v7.9.0] - 2026-09-16

### Added

- **`PORTING-MATRIX.md` renders the atomic and declarative editions** — the two columns
  #1062 could not add (runbook step 5 of `NON-MUTABLE-HOST-PROPOSAL.md` §4.6, #1051).
  `dotfiles-Fedora` gains `Atomic=os/fedora.atomic.capabilities` as a second label beside
  `Workstation` (the idiom openSUSE already uses for three), and `dotfiles-NixOS` gets a
  column of its own.

  **What blocked them was one line.** `scripts/gen-porting-matrix.sh` refused any
  declaration missing a key `CMD_ROWS` names — and both of these legally omit
  `PKG_COUNT_PENDING`, which `scripts/check-capabilities.sh` permits under
  `PROVISIONER=declarative` and whenever `PKG_APPLY_PENDING` is declared beside it. That is
  why #1062 shipped openSUSE's transactional column, which declares the count verb, and
  deferred Fedora's, which does not.

  The generator now renders an absent key **only where the validator would accept its
  absence**, keyed to the same two conditions so one rule has two readers. A **staged** host
  shows the verb it does have with the question it answers outside the code span —
  `` `rpm-ostree status --pending-exit-77` (staged?) `` — because it cannot cheaply say how
  many packages are pending (that verb is root-only there) but can say whether a change is
  already staged, which is what the nudge runs. A **declarative** host shows `—`:
  packages-pending is not a thing NixOS knows, and the nearest question needs root and
  lists derivations. Anywhere else a missing verb is still `exit 2`, which is what keeps
  the gate honest for the eight mutable declarations.

  The cell builder now compares **rendered** strings rather than raw values when collapsing
  a multi-label column to one — the old code rebuilt the code span from a raw value plus
  whatever placeholder the last loop pass left behind, which is wrong the moment one
  declaration renders something that is not a code span.

  Pinned by four arms in the parity suite (the staged tail, the bare dash, neither
  relaxation → 2 naming the column _and_ its label, and that `declarative` excuses the
  count verb and nothing else) over a fixture fleet that grew `dotfiles-NixOS` and the two
  relaxed declarations. The pre-existing "a declaration missing a verb is a structural
  failure" assertion is the load-bearing one and is untouched: widening the relaxation to
  any absent key fails it, plus two of the four new arms.

  `PKG_COLUMNS` is deliberately unchanged — `dotfiles-NixOS` ships no `install/packages.txt`
  (`nix/home.nix` owns the package set), so the packages table, its 8-field row assertion
  and §9p's five-repo `TOOLS_OPTIN` list are all untouched. Footnote ³⁵ is now scoped to the
  Workstation half, since the atomic edition genuinely does have a standalone index refresh.
  (`scripts/gen-porting-matrix.sh`, `PORTING-MATRIX.md`,
  `scripts/test/41-gen-matrix-parity.sh`)

- **`dotfiles-NixOS` is the fleet's tenth Core-vendoring repo** (runbook step 5 of
  `NON-MUTABLE-HOST-PROPOSAL.md` §4.6, #1051). NixOS is the one non-mutable target that
  could not be a variant of an existing repo — R4 measured it as _"no package list in
  Fedora's format, no `dnf`-shaped verbs, and a different owner for packages and the shell
  declaration"_ — so `scripts/os-repos.txt` grows by one and every register that counts the
  fleet grows with it.

  **The boundary the new repo ships is R3's measurement, not a preference.**
  `nix/` owns packages, `PATH`, tpm and the login-shell declaration; the bootstrap driver
  owns every link and the zsh entry, and `home.nix` declares no `home.file` and no
  `programs.zsh`. The driver relinks whatever home-manager links, silently and without a
  backup (a differing symlink is a relink, not a foreign file); home-manager tolerates that
  for every path whose content matches and refuses to activate **at all** over the one whose
  bytes differ — `$ZDOTDIR/.zshrc`, where `-b` cannot help because it backs up only a
  _regular_ foreign file, never a foreign symlink. One file, total deadlock. The repo's
  `blib_set_login_shell` arm prints `users.users.<name>.shell = pkgs.zsh;` instead of running
  `chsh`, because a hand-set login shell is exactly the state `nixos-rebuild switch` does not
  reproduce — the repo's own arm, not a lib change.

  Core's side is the registration and the sweep it forces: the §5f helper ledger gains
  `dotfiles-NixOS` on **all nine** rows (§5f credits the whole `blib_main` contract to a
  driver adopter, so a partial ledger is `advanced` → fail, once per missed row), §9m's
  fan-out count moves 32 tracked claims from nine to ten, and `assets/hero-repos.txt` gains
  its row — with the tape rendered and the **gif deliberately pending**, which §9k weighs as
  a skip rather than a red.
  (`scripts/os-repos.txt`, `scripts/audit/40-fleet-registers.sh`, `scripts/lib/common.sh`,
  `assets/hero-repos.txt`, `ARCHITECTURE.md`, `CLAUDE.md`, `PORTABILITY.md`,
  `PORTING-MATRIX.md`, `RELEASE-STRATEGY.md`, `RELEASE-RUNBOOK.md`, `VENDORING.md`,
  `SECURITY.md`, `README.md`, `core.vendor`)

- **`scripts/fleet-protection.sh`'s `REPOS` array is now gated against `scripts/os-repos.txt`**
  — the second fleet list, and the one nothing compared. #669 deleted three hardcoded
  fallback arrays precisely so a registered repo could not vanish from a gate;
  `fleet-protection.sh` kept one for a real reason (it also audits `dotfiles-core`, and asks
  GitHub rather than the disk), and nothing checked it. Verified while adding the tenth repo:
  no audit fragment, no test fragment and no workflow referenced it. The failure mode is the
  quiet one — a repo missing from the array is not a red gate, it is branch protection nobody
  is auditing on a repo that looks covered because every other register lists it. The new
  assertion is **bidirectional**, unlike the §5f ledger's own integrity check (which catches a
  typo but not an omission — and an omission is what the next `os-repos.txt +1` produces).
  (`scripts/test/90-policy-gates.sh`, `scripts/fleet-protection.sh`)

### Fixed

- **`new-os-repo.sh` stamped the annotated TAG OBJECT as vendoring provenance, not the
  peeled commit** (#1065). Its default `CORE_BRANCH` is `refs/tags/v7`, and it resolved
  that with `git ls-remote <remote> <ref> | awk 'NR==1'` — which for an annotated tag
  returns the tag object. Not "the first of two lines": asked plainly, that is the _only_
  line there is, so the peeled ref has to be requested explicitly. Measured at v7.8.0 —
  `refs/tags/v7` → `a96cf64c58b5` (a tag object), `refs/tags/v7^{}` → `a4907d555d9f` (the
  commit every `core.lock` in the fleet records). Every scaffolded repo therefore committed
  `chore(core): vendor Core at <tag object>`, contradicting the rule `ARCHITECTURE.md` and
  `VENDORING.md` both state outright and the block's own comment ("the provenance must name
  one commit").

  **The tree was never wrong** — `core_vendor_materialize` hands the SHA to `git read-tree`,
  which peels — so this was a false claim rather than a broken vendor. Confirmed on the
  repo that found it: `dotfiles-NixOS`'s `core/` tree is `760df33cf00e`, byte-identical to
  `dotfiles-Alpine`'s at v7.8.0.

  **The same read was in `sync-core.sh`, one step from `core.lock`.** It defaults to a
  branch and the fan-out passes a SHA, so no live path reached it — but that script's own
  usage text says _"pass a released tag"_, and there the tag object would have been written
  into `core.lock` as `core_sha`, where all ten siblings record the commit. Both callers now
  go through one resolver, `core_vendor_remote_commit` in `scripts/lib/core-vendor.sh`
  (Core-only, already sourced by both), which asks for the bare **and** peeled ref in one
  network call and prefers the peeled one **by shape rather than by position**.

  Deliberately **not** changed: `tag-release.sh`'s read of `refs/tags/$MAJOR`. That one
  wants the raw ref value, because `--force-with-lease` compares the _ref's_ value — which
  for an annotated tag _is_ the tag object — and it peels separately for its ancestry
  check. Peeling there would break the lease.

  Pinned by six assertions against a local fixture remote with a real annotated tag (no
  network): the peel, the object type, the lightweight-tag and branch cases, and that a bare
  SHA stays **unresolvable** so the fan-out's local `rev-parse` fallback is untouched. The
  fixture asserts its own premise first — that the tag object and the commit actually differ
  — because the whole test would pass vacuously on a lightweight tag.
  (`scripts/lib/core-vendor.sh`, `scripts/new-os-repo.sh`, `scripts/sync-core.sh`,
  `scripts/test/32-sync-core.sh`)

## [v7.8.0] - 2026-09-15

### Changed

- **`PORTING-MATRIX.md`'s openSUSE column renders the transactional edition** (runbook step
  4 of `NON-MUTABLE-HOST-PROPOSAL.md` §4.6, dotgibson/dotfiles-openSUSE#191 / #195).
  `scripts/gen-porting-matrix.sh`'s registry names the third declaration,
  `Transactional=os/opensuse.microos.capabilities`, in the Leap idiom, so the commands
  table's upgrade / install / remove cells now carry `Transactional: sudo
  transactional-update dup` / `-n pkg in` / `-n pkg rm` beside the two zypper flavours;
  every other cell is unchanged (the transactional edition is a Tumbleweed base and reads
  its archive). Registry order is render order, and the section comment says so. The
  Fedora atomic column follows once dotgibson/dotfiles-Fedora#189 lands. The generator's
  fixture fleet carries the third declaration too, so the parity suite pins a
  three-label cell beside the one-value cell.
  (`scripts/gen-porting-matrix.sh`, `PORTING-MATRIX.md`, `scripts/test/41-gen-matrix-parity.sh`)

## [v7.7.0] - 2026-09-15

### Added

- **`bootstrap-test.yml` learns the staged host: the `provisioner:` input, the sweep's
  VM-only skip, the register's `real-bootstrap` gate, and the scaffold's stamps** (#1050,
  runbook step 2 of `NON-MUTABLE-HOST-PROPOSAL.md` §4.6). A container is not the host
  (no `/run/ostree-booted`, a writable `/usr`), so a variant repo's stubbed provision walked
  its mutable branch and never reached the staging path (R6, measured). `provisioner:
  atomic|transactional` (empty = mutable, unchanged) exports `BOOTSTRAP_PROVISIONER` into
  the provision-stub run, shims `rpm-ostree bootc transactional-update snapper btrfs`,
  makes the `rpm` shim answer `-q` with 1 so the variant's base-image filter keeps its
  names, and fails the leg unless the run prints the staged closing line ("reboot to
  apply"). `scripts/fleet-bootstrap-matrix.py` skips such a caller (the unstubbed sweep
  would install down the mutable branch) and names it VM-only via a `::notice::` that
  `real-bootstrap.yml` writes into the run summary. `scripts/fleet-coverage.sh` grows a
  derived `real-bootstrap` gate: `sweep` for a mutable caller, `real-bootstrap none <why>`
  required of a provisioner-only repo, and a caller-less repo inherits its `bootstrap-test`
  declaration. `scripts/new-os-repo.sh` stamps `PROVISIONER` / `PKG_APPLY` /
  `PKG_APPLY_PENDING` as commented examples into the capability stub and shows the staging
  shape of a provision hook in the starter bootstrap. (`scripts/test/{33-bootstrap-matrix,
  35-new-os-repo,56-fleet-vocabulary}.sh`)

## [v7.6.0] - 2026-09-15

### Added

- **`up`, the shell-start nudge, the maint runner and `core-doctor` learn the staged
  host** (#1049, runbook step 1 of `NON-MUTABLE-HOST-PROPOSAL.md` §4.6). Three optional
  declaration keys — `PROVISIONER`, `PKG_APPLY`, `PKG_APPLY_PENDING` (+ `_EXIT`) — are read
  for the first time, and every branch is on a key the nine mutable repos never declare, so
  their behaviour and their nudge cache are byte-identical. On an atomic (bootc) or
  transactional (MicroOS) host: `up` closes with `staged — reboot to apply: <PKG_APPLY>`
  (the verb is printed, never run), `up -n` with no count verb says the host stages instead
  of "nothing to upgrade", and the nudge prints **`󰚰 update staged — reboot to apply`** in
  place of a count. The STAGED question is asked by the refresh (`_pkgup_refresh`, and
  the maint runner after its optional apply) and cached as lines 3–4 of `pkg-updates`
  (`staged`/`idle` + the kernel's boot id), so the per-shell path stays fork-free and a
  reboot silences the line at the next shell. `MAINT_UNATTENDED_UPGRADE` under `atomic`
  is stage-only and logs `staged — reboot to apply (never run by this runner)`;
  `declarative` (NixOS) is treated as mutable, `_pkgup_mgr` answers the `PROVISIONER`
  token when no manager is on PATH (so `up` no longer refuses NixOS), and `core-doctor`'s
  install hint says "reboot to use" over a staged change and "add it to `home.packages` /
  `environment.systemPackages`" on a declarative host. Unit tests are the R5 shim replay:
  the research declarations' package half against stub managers answering with the
  measured exit statuses. (`zsh/02-capabilities.zsh` `_core_cap_staged`,
  `zsh/60-update.zsh`, `maint/dotfiles-maint.sh`, `zsh/30-functions.zsh`,
  `scripts/test/{65-functions,73-maint-runner,74-zsh-helpers}.sh`)

- **The R4 harness for the non-mutable host research, and its answer** (#1004). Two
  prototype patches under `scripts/research/nonmutable/r4/` give `dotfiles-Fedora` and
  `dotfiles-openSUSE` an atomic / transactional _variant_ (a host marker, a second
  declaration relinked by `bootstrap_wire_pre_loader`, a staging path, a "reboot to
  apply" line); `scripts/research/nonmutable-variant.sh` applies and runs them on the
  booted guests, and `research-nonmutable-vm.yml`'s `r4=true` input drives the run,
  reboot and re-run. Measured verdict, in `NON-MUTABLE-HOST-PROPOSAL.md` §5: **variant**
  (118 + 18 and 65 + 10 lines; NixOS stays a new repo). The `trailing-whitespace`
  pre-commit hook now leaves `*.patch` alone — a blank diff context line is a lone space.

- **`PKG_APPLY_PENDING` / `PKG_APPLY_PENDING_EXIT`, the staged-change probe, for the
  non-mutable host research** (R5 of `NON-MUTABLE-HOST-PROPOSAL.md`, #1004).
  `scripts/check-capabilities.sh` accepts the pair (optional; the probe needs `PKG_APPLY`
  beside it, the exit is 1–255) and lets `PKG_COUNT_PENDING` be absent when it is
  declared — on an atomic host the "is there something newer" verb is root-only
  (measured), so the nudge reports the staged state instead. Read by no consumer yet; the
  bootc and MicroOS prototypes under `scripts/research/nonmutable/` declare it. Also the R5
  harness (`scripts/research/nonmutable-r5.sh`, the VM legs' `r5=true`, a registry-backed
  bootc origin). (`scripts/check-capabilities.sh`, `examples/os.capabilities.example`,
  `scripts/test/55-capabilities.sh`)

- **The R6 harness for the non-mutable host research, and the research phase's close**
  (#1004). `scripts/research/nonmutable-r6.sh` runs the reusable `bootstrap-test.yml` legs'
  own recipes inside the three container images against the R4 variant, plus the same
  stubbed run with `BOOTSTRAP_PROVISIONER` forced — the seam the variant patches carry so
  a container can reach the staging path at all; `research-nonmutable.yml`'s `r6=true`
  drives it. `NON-MUTABLE-HOST-PROPOSAL.md` §5 carries the CI matrix a target is born
  with, the VM-only gap list, and the note that every exit criterion is met — the next
  step is the §4 rewrite to PROPOSED.

- **`NON-MUTABLE-HOST-PROPOSAL.md` is PROPOSED** (#1004). §4 is now the proposal — a
  minor, not a major: the six optional capability keys (shipped), three consumer changes
  (`up` and the nudge, the maint runner, `core-doctor`), one CI input
  (`bootstrap-test.yml` `provisioner:`), atomic / transactional variants for
  `dotfiles-Fedora` and `dotfiles-openSUSE`, and a `dotfiles-NixOS` repo with the
  home-manager boundary written down — with §4.6 as the per-repo runbook and every line
  citing §5's measurements. The former §6 and §8 stay as the record of what a major would
  have cost and what was asked.

### Fixed

- **The `~/.zshrc` loader's backup is counted** (#1026). `blib_write_zshrc_loader` backed up
  a pre-existing real `~/.zshrc` and warned about it, but never bumped `BLIB_BACKED`, so the
  closing tally said `0 backed up` on the same run that printed the backup (the R3 research
  run on Fedora exposed it). Every backup site now counts; the bootstrap-lib suite asserts it.

## [v7.5.0] - 2026-09-14

### Added

- **Four prototype `os.capabilities` keys, for the non-mutable host research** (R2 of
  `NON-MUTABLE-HOST-PROPOSAL.md`, #1004). `scripts/check-capabilities.sh` accepts
  `PROVISIONER` (`mutable` | `atomic` | `transactional` | `declarative`), `PKG_APPLY` (the
  verb that makes a staged change live), and `PKG_PENDING_EXIT_SOME` / `_NONE` (a count
  verb whose answer is its exit status) — all optional, all read by no consumer yet — and
  lets `PKG_COUNT_PENDING` be absent under `PROVISIONER=declarative`. Every existing
  declaration validates unchanged. The three prototype declarations they were written for
  live under `scripts/research/nonmutable/`, each validated, with the R2 verdict
  (additive — no schema version, no re-author) in their README. (`scripts/check-capabilities.sh`,
  `examples/os.capabilities.example`, `scripts/test/55-capabilities.sh`)
- **The R3 harness for the non-mutable host research, and its answer** (#1004).
  `scripts/research/nonmutable/home.nix` is a home-manager module that tries to own
  everything the driver wires as out-of-store links into the vendored `core/`;
  `scripts/research/nonmutable-home-manager.sh` applies it, runs the repo's
  `bootstrap.sh --links-only` over the result, switches again and records who owns each
  path. `research-nonmutable.yml` gained a `homemanager` leg (Fedora 42, standalone) and
  `research-nonmutable-vm.yml`'s NixOS guest applies it as a NixOS module. Measured
  verdict, in `NON-MUTABLE-HOST-PROPOSAL.md` §5: **coexist** — the driver overwrites
  home-manager's links silently, home-manager tolerates the driver's links but refuses to
  activate over its zsh entry, so a fleet `home.nix` owns packages, the shell declaration,
  tpm and PATH and declares no files.

### Fixed

- **The sudo keepalive no longer dies on a non-interactive run whose sudo needs no
  password** (#1018, found by the non-mutable-host research on a booted bootc guest). The
  prime was a bare `sudo -v`, and sudoers' default `verifypw=all` makes `-v` prompt unless
  _every_ rule matching the user is NOPASSWD — Fedora's stock wheel rule beside a NOPASSWD
  drop-in is one passworded rule too many, so a run with no terminal ended "authentication
  failed" on a host where every command was passwordless. `blib_sudo_keepalive_start` now
  primes by how the run can answer: `-v` at a terminal; `-A -v` when `SUDO_ASKPASS` is set;
  otherwise `-n -v`, then `-n true`, then a warning that names the actual problem (no
  terminal and a password required) before the driver's "cannot provision packages" line.
  (`lib/bootstrap-lib.sh`, `scripts/test/85-escalation.sh`)

## [v7.4.4] - 2026-09-13

### Changed

- **`new-os-repo.sh` scaffolds the starter bootstrap in the driver form** (#999). A repo
  born from the generator declares what it is (`BOOTSTRAP_NAME`, `BOOTSTRAP_OS`,
  `BOOTSTRAP_LOGIN_SHELL=0` — a starter must not `chsh`), links its ZDOTDIR entry pair in
  `bootstrap_wire_post_loader`, and hands over to `blib_main` — the shape all eight fleet
  repos on the driver have (#986) rather than the one they just left. The starter's hand
  copy of the link step (and of `blib_link`'s backup suffix, "keep the two in step") goes,
  and so does its `zsh/zshrc.zsh` copy of the loader: the driver writes the managed
  `~/.zshrc` and seeds `$ZDOTDIR/.zshrc` as a symlink to it, one definition for the fleet.
  The generated `test/check-links.sh` asserts that shape, stands a placeholder in for the
  tpm clone (the one network fetch in the wiring; the suite tests links, not GitHub), and
  keeps its three idempotency witnesses — which now hold the driver to the same bar.
  (`scripts/new-os-repo.sh`, `scripts/test/35-new-os-repo.sh`)

### Fixed

- **A second bootstrap run invokes no mutating command** (#999, found by holding the
  driver to the scaffold's idempotency witness). `blib_link_core` ran `chmod +x` on Core's
  tmux scripts and `bin/` tools and `mkdir -p`/`chmod 700` on `~/.ssh` on EVERY run, and
  `blib_install_core_guard` rewrote an identical pre-commit hook every time — no-ops on
  disk, but a witness that logs every `mkdir`/`chmod` reads each as a change. Every one
  now asks first (`_blib_ensure_exec`, `_blib_private_dir`, a byte compare against the
  hook text held in `_blib_core_guard_hook`) and the hook's bytes are unchanged.
  (`lib/bootstrap-lib.sh`)

## [v7.4.3] - 2026-09-13

### Changed

- **Alpine is on the bootstrap driver, MacBook is exempt by design — the `blib_main` row
  closes at 8/9 + 1 exempt** (closes #986; dotgibson/dotfiles-Alpine#194, on v7.4.2). Alpine
  declares doas-first (`BOOTSTRAP_SU_PREFER=doas`) and the driver resolves with it; its
  `~/.zshenv` ZDOTDIR shim takes the post-loader slot, and its root-probe test now pins the
  declaration plus the hand-over instead of a literal `blib_resolve_su` call. MacBook's
  `--json`/`--uninstall`/`--quiet` surface and its own reporting channel are a consumed
  contract the driver does not model, so §5f records the exemption with that reason
  rather than a gap — the assertion is that no bootstrap in the fleet is on the pre-driver
  shape by accident. Eight repos run on the driver; the starter that `new-os-repo.sh`
  writes is the one bootstrap still in the old shape (#999).
  (`scripts/audit/40-fleet-registers.sh`)

- **Arch is on the bootstrap driver — the `blib_main` row reads 7/9** (#986;
  dotgibson/dotfiles-Arch#174, on v7.4.2). The rolling-release repo declares its
  exit-1-on-any-miss contract (`BOOTSTRAP_STRICT_DEFAULT=1`) instead of hand-rolling it;
  the Arch check is `bootstrap_guard`, the pacman phase is `bootstrap_provision` with the
  body unchanged, the dry-run preview is `bootstrap_check`, and its `-E` ERR trap stays,
  stepping aside for the driver's own `return` verdicts. 446 → 421 lines.
  (`scripts/audit/40-fleet-registers.sh`)

- **Offense and Gentoo are on the bootstrap driver — the `blib_main` row reads 6/9** (#986;
  dotgibson/dotfiles-Offense#328, dotgibson/dotfiles-Gentoo#187, both on v7.4.2). The two
  lazy-escalation repos: Offense declares `BOOTSTRAP_ROLE=offensive`, no login shell and
  `BOOTSTRAP_SU=lazy`, so only `--install` escalates, inside its own hook; Gentoo declares
  lazy too and keeps its `--user` fallback — the guard resolves an escalator and downgrades
  to user mode when there is none, the provision hook primes the keepalive itself, and
  `provision_user` folds into `bootstrap_provision`. Both keep their package bodies verbatim.
  619 + 1316 → 551 + 1236 lines. (`scripts/audit/40-fleet-registers.sh`)

## [v7.4.2] - 2026-09-13

### Fixed

- **openSUSE is recorded on the `blib_install_core_guard` row — the row closes at 9/9** (#986;
  follow-up to #992). A `blib_main` caller is credited with the whole helper contract, and the
  driver installs the Core guard openSUSE's own bootstrap never had, so §5f read the repo as
  `advanced` on that row the moment dotgibson/dotfiles-openSUSE#186 merged — the state the
  v7.4.1 fan-out audit meets. Same shape as Defense in #988. (`scripts/audit/40-fleet-registers.sh`)

## [v7.4.1] - 2026-09-13

### Fixed

- **`blib_main` always exports `BLIB_DRY` as 0 or 1, and `BOOTSTRAP_SU=lazy` also skips the
  driver's sudo keepalive** (#990, #991 — two defects in #985, each found by the next adopter).
  The driver exported `BLIB_DRY` only on a dry run, so a hook written `((BLIB_DRY)) || return 0`
  — valid bash, clean under every linter — died with `unbound variable` under `set -u` on the
  first REAL run: the stubbed full-provision CI leg, the one path a dry-run test cannot cover
  (dotgibson/dotfiles-Debian#78's first run). And `lazy` told the driver not to resolve an
  escalator but still wrapped `bootstrap_provision` in the keepalive, which would prime sudo
  on a repo whose run may never need it (Offense without `--install`) and fail outright where
  the escalator is not sudo. Both knobs are now always 0/1 and lazy means the hook owns
  escalation end to end; the fixture in `scripts/test/37-bootstrap-driver.sh` reads
  `BLIB_DRY` bare on purpose and runs a lazy case with `BLIB_SU` unset. (`lib/bootstrap-lib.sh`)

### Changed

- **openSUSE is on the bootstrap driver — the `blib_main` row reads 4/9** (#986;
  dotgibson/dotfiles-openSUSE#186). The repo whose closing report exits 2 whenever an optional
  install did not complete now declares that contract (`BOOTSTRAP_STRICT_DEFAULT=1`,
  `BOOTSTRAP_FAIL_EXIT=2`, `--tolerate-failures` flipping the default off through
  `bootstrap_flag`) instead of wrapping the driver's report in a private one; its OS check,
  the `--only`/`--skip` exclusion and the links-only WSL note are `bootstrap_guard`, zypper
  provisioning is `bootstrap_provision` with the body unchanged, and the Leap capability
  re-link takes the pre-loader slot. 716 → 657 lines. (`scripts/audit/40-fleet-registers.sh`)

- **Fedora and Debian are on the bootstrap driver — the `blib_main` row reads 3/9** (#986;
  dotgibson/dotfiles-Fedora#181, dotgibson/dotfiles-Debian#78). The two the survey called the
  driver's shape verbatim: each keeps its OS guard and preflight as `bootstrap_guard`, its
  package phase as `bootstrap_provision` with the body unchanged, its dry-run preview as
  `bootstrap_check`, and its own flags through `bootstrap_flag`; Debian also uses the
  pre-loader slot for the distro tier's capability re-link and the closing hook for its
  shadowed-tools report — the two slots the survey said had to exist. Fedora's `make check`
  ran the vendored links gate through the driver on a Fedora box and a real `--dry-run`
  printed the 38-package plan and wrote nothing. Together with Defense that is 753 + 962 + 270
  → 660 + 876 + 205 lines. (`scripts/audit/40-fleet-registers.sh`)

- **Defense is the first repo on the bootstrap driver — the §5f ledger records it** (#986;
  dotgibson/dotfiles-Defense#292, after v7.4.0 vendored `blib_main` there). Its `bootstrap.sh`
  now declares what it is and hands over to the driver, so `blib_main` gets its first ledger
  entry and `blib_install_core_guard`, the row Defense had always been short on, is satisfied
  by the driver installing the guard on a fresh clone. The scanner credits a `blib_main` caller
  with the whole helper contract, so every other row it held stays `ok` with the names gone from
  the file. (`scripts/audit/40-fleet-registers.sh`)

## [v7.4.0] - 2026-09-13

### Fixed

- **`RELEASE-STRATEGY.md` promised a "predictable monthly rhythm" the tags have never
  shown.** The summary, the §2 cadence table and the whole _"Tagged releases (monthly +
  security)"_ subsection said Core is cut _"once a month on a fixed day"_ and argued why
  monthly beats weekly and quarterly. Measured from `v1.0.0` (2026-06-18) to `v7.3.0`
  (2026-09-09): **78** `vX.Y.Z` releases in 87 days, one every day or two, with **seven
  majors**, the last three within ten days of each other. `V8-PROPOSAL.md` §6 flagged the
  gap and offered the choice — move the claim to the practice, or declare the practice a
  deviation. The claim moved. The section is now _"Tagged releases (on demand)"_: cut when
  `[Unreleased]` holds something a host should receive and the audit is green, `X.0.0`
  when it holds a breaking bullet (which `tag-release.sh` enforces anyway), preferably
  after Monday's freshness PR has baked — a guideline, not a gate. It keeps the measured
  history as the evidence and says why the fan-out churn the monthly argument feared never
  arrived: `sync-fanout.yml` opens the nine PRs unattended and a host relinks only when a
  major says so, so a small release is a small sync, and releasing _more_ often is what
  keeps a sync boring. `monthly` appeared in no other document, so nothing else moved.
  The proposal's own numbers were wrong the way §2 of that document warns about — it
  said 84 tags and the last _four_ majors; the count included alias tags — and are
  corrected there in the same change. (`RELEASE-STRATEGY.md`, `V8-PROPOSAL.md`)

- **`lint-call.yml`'s owned-block remediation text pointed at the wrong file.** A failing
  caller was told the gh/uv/ty completions run from `core/zsh/45-plugins.zsh`; #579 moved
  them to `00-tools.zsh` (`_cache_completion`, generated into fpath before compinit), and
  `_core_owned_block_owner` already said so. The message now names `00-tools.zsh` for all
  four. (`.github/workflows/lint-call.yml`)

- **`RELEASE-RUNBOOK.md` told you to tag the new major alias at the merged tip; every other
  source says the release commit.** Four sites, one defect. §1.1 step 5's inline comment
  claimed `make publish` _"creates vX.Y.Z AT origin/main"_; the MAJOR bullet said the new
  alias is _"created fresh at the merged tip"_; the worked v4→v5 example handed you a
  copyable `git tag -fa v5 origin/main -m v5`; and `tag-release.sh --help` repeated
  _"moves the vN alias AT origin/main"_, with its own failure message naming origin/main for
  a tag it creates somewhere else.

  **The code has been right the whole time, and says why at length.**
  `scripts/tag-release.sh` resolves `RELEASE_SHA` by walking `origin/main` for the commit
  that SET `core.version` to this value — _"THE guard, and it must identify the RELEASE
  COMMIT — not merely today's tip"_ — because `core.version` does not change again until
  the next release, so _"origin/main carries this version"_ stays true for every commit that
  lands afterwards. Tag the tip and you sweep work still sitting under `[Unreleased]` into a
  release whose GitHub body `release.yml` then builds from the `[vX.Y.Z]` section, leaving
  those changes shipped and undescribed. `--publish` already prints
  `origin/main has advanced N commit(s) since the release — tagging the release commit, not
  the tip` when it happens.

  `RELEASE-STRATEGY.md` was already correct (`git tag -fa vN vN.0.0^{commit}`), which is what
  makes this the shape the runbook's own header warns about: _"When they disagree,
  `RELEASE-STRATEGY.md` wins; fix this"_ — and the one handing out commands was the wrong
  one. On a MAJOR the consequence is the sharp end: `vN+1` lands on later unrelated work
  while the immutable `vN.0.0` points at the release, two refs for one release disagreeing,
  and every caller pinned `@vN+1` follows the wrong one. `main` is 2 commits past `v7.3.0`
  as this lands, so the window is open now rather than hypothetical.

  The worked example also gains the `^{commit}` peel and the reason for it — the release
  tags are annotated, so an unpeeled name makes the alias a _nested_ tag instead of the
  direct-to-commit ref `make publish` creates.

  Found by inspecting `fix/runbook-major-alias-release-commit`, a branch pushed 2026-08-17
  that never opened a PR and was still correct a month later.

- **`PORTING-MATRIX.md` was blind to openSUSE Leap 16 in three places, from the
  `/os-package-availability` routine (dotfiles-openSUSE#178, #962).** Footnote ³³'s neovim
  table exempted openSUSE by name — _"its neovim row is not currently affected"_ — and Leap
  16.0 ships `neovim` **0.11.3-bp160.2.1**, below the 0.12 floor nvim-treesitter's `main`
  hard-requires, while Leap 16.1 (0.12.4) and Tumbleweed (0.12.5) clear it. That is the
  concurrently-supported-branches shape the footnote attributes to Alpine, so it now names
  **four** targets, carries the three openSUSE rows, and records the remedy
  dotfiles-openSUSE#181 shipped (`# min:0.12.0`, a warn-only `NEOVIM_FLOOR`, a floor gate in
  its package test). The openSUSE cell in the neovim row moved to `` `neovim` ≥ 0.12.0 `` on
  the same regen — derived from that `# min:`, not hand-typed.

  Footnote ³⁴'s generated jq table had one openSUSE Leap row, **15.x at 1.6**, probed through
  `repology:opensuse_leap_15_6` — a release EOL since 2026-04-30 and the only Leap Repology
  indexes at all, so `make update-fleet-versions` could never move it and the table was
  silent about both releases openSUSE users are on. `scripts/fleet-package-versions.tsv` now
  carries Leap 16.1 (1.8.2, at or above) and Leap 16.0 (1.7.1, below _by version_), read from
  `download.opensuse.org` with a `-` probe, so the weekly bot reports them as needing a
  human rather than re-stamping an EOL row. The _"do not build a guard on `jq --version`"_
  paragraph names openSUSE Leap as a second backport lane beside the Debian family: 16.0's
  `1.7.1-160000.4.1` is openSUSE-SU-2026:21318-1 (CVE-2026-49839), a security rebuild that
  did not bump the version.

  Footnote ²⁴'s _"every distro in the table above ships lnav"_ is softened — lnav is
  Tumbleweed-only on openSUSE, absent from Leap 16.0 and 16.1 — and its openSUSE row gains
  the `(Tumbleweed; **not** Leap 16.0/16.1)` hedge footnote ¹⁰ already uses for difftastic.
  Footnote prose and a data file, so nothing in the Tool column's marks moved.

### Added

- **`blib_main` — the bootstrap driver, and the per-repo hook `V8-PROPOSAL.md` §4.2(3)
  named** (#976). Every `bootstrap.sh` in the fleet hand-rolled the same skeleton around its
  genuinely OS-specific part: the flag loop, the `core/` guard, the two `source` lines,
  `blib_select`, the PATH prelude, the `blib_resolve_su` branch, the wiring sequence and the
  closing report — measured at ~1,290 of the fleet's 7,390 bootstrap lines, in nine copies
  that agree until they do not (Defense could not parse `--only zsh,git`; four repos rendered
  `--help` four different ways). The driver owns that skeleton once — `--links-only`,
  `--dry-run`/`-n`, `--strict`, `--only`/`--skip` in both spellings, one `--help` — and calls a
  small set of NAMED hooks the repo defines: `bootstrap_guard`, `bootstrap_check` (report-only,
  skipped under `--links-only`), `bootstrap_provision` (a full run only, never faked under
  `--dry-run`, under a resolved escalator and the sudo keepalive), `bootstrap_wire_pre_loader`
  and `_post_loader` (two slots, because Alpine's `~/.zshenv` must follow the managed `~/.zshrc`
  while a distro tier's capability re-link must precede it), `bootstrap_closing`,
  `bootstrap_flag` (a repo flag, with a return code for one that takes a value) and
  `bootstrap_usage`. Declarations carry the rest: `BOOTSTRAP_OS` / `BOOTSTRAP_ROLE` (which
  overlays to wire), `BOOTSTRAP_SU=lazy` (Offense resolves inside `--install`),
  `BOOTSTRAP_SU_PREFER=doas` (Alpine), `BOOTSTRAP_LOGIN_SHELL=0` with the new
  `blib_login_shell_hint` (the report-only guard Defense and Offense each carried),
  `BOOTSTRAP_STRICT_DEFAULT` and `BOOTSTRAP_FAIL_EXIT` (Arch's always-exit-1 and openSUSE's
  documented exit 2 survive adoption unchanged). Nothing new is linked onto a host and nothing
  a host reads changes meaning — the driver calls the same helpers in the same order the repos
  already call by hand, which is why §4.4 chose this over an overlay and why it ships as a
  minor. `scripts/test/37-bootstrap-driver.sh` drives it end to end against a fixture repo
  (hook order under each flag, dry-run inertness, the tally and `--strict`, the declared exit
  policy, selection reaching `blib_select`, a value-taking repo flag). §5f credits a
  `blib_main` caller with the whole helper contract and adds `blib_main` as a ratchet row.
  MacBook stays outside the driver by design: its `--json` / `--uninstall` / `--quiet` surface
  is a consumed contract, and the driver's job is to absorb the other eight. Defense is the
  pilot (dotgibson/dotfiles-Defense#292, after this ships and syncs). (`lib/bootstrap-lib.sh`,
  `scripts/audit/40-fleet-registers.sh`, `scripts/test/37-bootstrap-driver.sh`, `V8-PROPOSAL.md`)
- **Audit §5l: a vendored `scripts/*.sh` entry must have a consumer that actually RUNS it**
  (#975; `V8-PROPOSAL.md` §10 Q3). `core.vendor`'s own header calls its `scripts/` block "the
  five things an OS repo actually runs from core/", and §1e walks the closure from the
  `# entry` roots so a vendored script cannot reach an unvendored file — but nothing checked
  the other direction. `scripts/check-links.sh` showed the cost: vendored in #852 with its
  consumer named "as intent rather than as a file" (the four Makefiles that inlined the block
  would switch "on the next sync"), it then rode nine releases into nine repos with no caller,
  and no gate could say so. The four Makefiles have now switched (dotgibson/dotfiles-Fedora#179,
  dotgibson/dotfiles-Debian#76, dotgibson/dotfiles-Gentoo#185, dotgibson/dotfiles-openSUSE#184
  — Fedora's ran green for real: 25 links, 1 seeded), the entry names them as files, and the
  new gate reads each checked-out sibling's Makefile, pre-commit config, workflows, `test/`,
  `tests/` and top-level scripts — comment lines and prose excluded — through
  `_core_vendor_consumer_hits` in `scripts/lib/common.sh`, fixture-tested in both directions.
  It blocks only on a fully cloned fleet and records an environment skip otherwise, the same
  posture as §5f and §5g; the per-script consumer counts print either way. (`scripts/audit/40-fleet-registers.sh`,
  `scripts/lib/common.sh`, `scripts/test/90-policy-gates.sh`, `core.vendor`, `V8-PROPOSAL.md`)

- **`V8-PROPOSAL.md` — the design record for the next major.** Core is at `7.3.0` with an
  empty backlog, no open PRs, and a Breaking Backlog milestone holding zero issues, so a
  major had no content to find. Same situation `V5-PROPOSAL.md` was written into, and the
  same answer: write the content down where it can be argued with. The thesis is **the OS
  repo stops carrying code Core owns** — v5 made the OS layer declare, v6 made the vendored
  payload only Core, v7 deleted the last fallbacks, and what is left is the other
  direction: portable logic stranded OUTSIDE Core, hand-maintained N times, which no gate
  has ever been allowed to fail on.

  What earns the major is the one thing neither the roadmap nor `V5-PROPOSAL.md` names:
  three legs of `lint-call.yml` ship advisory with a promise to flip, two of them printing
  `This warning becomes a BLOCKING failure in the next Core release` to users since
  2026-08-21 and 2026-09-06 — and three releases have passed without flipping them. Not
  neglect. Callers pin `@v7`, a MOVING major tag, so a flip on a minor turns every OS repo
  red the moment `auto-tag` advances it, before a maintainer could act; `lint-call.yml:297`
  calls that _"red-on-arrival by construction"_. A MAJOR is the only mechanism the fleet
  owns that dissolves it: `RELEASE-RUNBOOK.md` §1.1 step 5 mints `v8` fresh and leaves `v7`
  **frozen**, so one simultaneous fleet-wide break becomes nine independent opt-ins, each
  repo adopting on the day it merges its own bump PR.

  **Two claims the release was expected to rest on did not survive contact, and the
  proposal records both rather than quietly correcting them.** The roadmap asserts that
  consolidating `bootstrap.sh` _"changes the symlink contract, so every host
  re-bootstraps"_; it does not — that contract IS `blib_link_core` / `blib_link_os_layer` /
  `blib_link_role_layer` (`lib/bootstrap-lib.sh:558,718,826`), which already live in Core
  and which every repo already calls. v5 earned its major there because #663 added a NEW
  overlay, and absent one this is a large refactor of OS-repo-owned code, which the bump
  table calls MINOR however many lines it touches. Whether the per-repo hook becomes an
  overlay is left OPEN, as §4.4, with the smaller claim recommended. The second: the
  `audit-core.sh` split was expected to change what a consumer receives in the #676 mould,
  and `scripts/audit-core.sh` is absent from `core.vendor` — it ships to nobody, so it
  rides along and earns nothing.

  Measurements the proposal is built on, all re-derived rather than inherited: §5f's
  ledger has **four helpers at 1/9**, every one adopted by `dotfiles-Gentoo` alone, and
  `dotfiles-MacBook` — the reference implementation — is absent from four of eight rows
  while being the size outlier at 1,604 lines against Arch's 418 (it was 1,505 when
  `V5-PROPOSAL.md` §11 deferred this; nothing was done and it grew). `audit-core.sh` is
  3,059 lines over 47 sections that run `1 1c 1d 1e 1b 1c …` — **`1c` is defined twice**,
  `1b` runs after `1e`, `5l` is deliberately skipped — which is verbatim the condition
  `test-core.sh`'s header cites for the #699 split, one file later; splitting it four ways
  costs **698 ms against the whole file's 2,405 ms** of ShellCheck on identical content.
  And `dotfiles-MacBook` calls no `lint-call.yml` at all, so the canary cannot canary the
  gates this release flips.

  Recorded as a proposal, not a plan: nothing here has shipped, and §10 carries the
  non-goals (the non-mutable host as the right NEXT major, the nvim split needing its own)
  plus the finding that the "one source, generated outward" milestone has already shipped
  as minors and should be closed rather than scheduled.

### Changed

- **Defense closes the last row — the four `bootstrap-lib` helpers are compliant fleet-wide,
  and #973 is done** (dotgibson/dotfiles-Defense#291). A report-only bootstrap that installs
  nothing and escalates nothing has no best-effort step of its own to ledger and nothing to
  resolve an escalator for, so `blib_note_fail` and `blib_resolve_su` are exempt for this repo
  with those reasons written into the §5f case — the same standard the day's other two
  exemption changes were held to (Offense lost one, MacBook gained one). It does adopt
  `blib_failures_report`: the scaffold it calls can still record a tpm-clone failure, and a
  closing "complete" over that was the exact silence the ledger exists to end; a new
  `--strict` there turns a non-empty tally into exit 1. The header's measured figures now
  read 9/9 compliant on all four rows, against 1/9 when the day started. (`scripts/audit/40-fleet-registers.sh`,
  `V8-PROPOSAL.md`)

- **MacBook adopted the ledger helpers and the `lint-call.yml` caller — the §5f rows read
  8/9, and the ratchet `V8-PROPOSAL.md` §4.2 named is done in a day** (#973;
  dotgibson/dotfiles-MacBook#247, #248). The proposal called MacBook's row the single
  highest-value one: the reference implementation carried a private `FAILURES`/`fail_note`/
  `print_ledger` that already half-bridged to the lib — resetting `BLIB_FAILED` before the
  wiring step and folding it back after — plus one bare `sudo tee`. `fail_note` is now a
  shim over `blib_note_fail`, the closing tally is `blib_failures_report`, the reset and
  fold are gone (the reset would have dropped a miss recorded before wiring), `warn_note`
  stays local because the lib has no warnings channel, and the one `tee` runs through
  `blib_resolve_su` / `blib_priv`. Its keepalive row is **exempt**, with the reason in the
  fragment: `os/macos.capabilities` declares nothing privileged and a refresher loop around
  one write behind an interactive confirm would be theatre — the opposite reason to the
  role-repo exemption Offense just lost. §10 Q4 is answered too: MacBook calls
  `lint-call.yml` (SHA-pinned like its other callers), so #961's "eight is the whole
  denominator" is nine; its four repo-owned zsh files measured clean on all three legs
  first. Seven repos adopted in one day against a tracker that had read 1/9 for a week
  after #867 closed; Defense, which installs nothing, is the one gap left on three rows.
  (`scripts/audit/40-fleet-registers.sh`, `V8-PROPOSAL.md`)

- **Offense adopted the four `bootstrap-lib` helpers — the §5f rows read 7/9, and its
  keepalive exemption is gone** (#973; dotgibson/dotfiles-Offense#326). The role repo had been
  exempt from `blib_sudo_keepalive_start` on the reasoning that a role layer installs no long
  package sets. Its own `--install` says otherwise: the Kali route runs the whole offensive apt
  list — "go get coffee", the comment reads — behind a one-shot `sudo -v` that primed once and
  expired mid-run, the exact hang the helper exists for. That is the second time the
  "installs no packages" claim was wrong for this repo (#748 was the first, for
  `blib_user_bindirs_on_path`), so the exemption is retired and the rationale comment now says
  why an exemption is a claim the repo's own file can contradict. Defense keeps both of its
  exemptions: it installs nothing and probes nothing. The ledger lines in
  `scripts/audit/40-fleet-registers.sh` add `dotfiles-Offense`, the header figures move to 7/9,
  and MacBook is the one repo left. (`scripts/audit/40-fleet-registers.sh`, `V8-PROPOSAL.md`)

- **Arch adopted the four `bootstrap-lib` helpers — the §5f rows read 6/9** (#973;
  dotgibson/dotfiles-Arch#171). The repo with no root check at all: it leaned on the lib's
  default of `sudo` through `_blib_priv`, an underscore-private symbol, which is the shape the
  fleet's `HAVE_*` and owned-block legs exist to catch in zsh and nothing caught in bash.
  `blib_resolve_su` now pins the escalator up front, the five calls go through the lib's public
  `blib_priv`, the keepalive pair spans the go builds, and `blib_note_fail` records the
  per-package misses, the go installs and the Flathub remote where `PROVISION_FAILED` held one
  kind of miss and `|| true` swallowed the rest. Arch's exit-1-on-any-miss contract is kept
  around `blib_failures_report`. The ledger lines in `scripts/audit/40-fleet-registers.sh` add
  `dotfiles-Arch` and the header figures move to 6/9; the two repos left are Offense (exempt
  from the keepalive) and MacBook. (`scripts/audit/40-fleet-registers.sh`, `V8-PROPOSAL.md`)

- **Alpine adopted the four `bootstrap-lib` helpers — the §5f rows read 5/9** (#973;
  dotgibson/dotfiles-Alpine#191). The repo #879 was written for: its `bootstrap.sh` had kept a
  hand-rolled doas-first probe with a comment explaining that `blib_resolve_su` resolved sudo
  before doas and naming `--prefer` as the unblocker, and this is the adoption that comment
  promised. It is also the first repo in the ratchet that had **no failure ledger at all** —
  every best-effort install was `|| true` or an indented `echo`, and the script exited 0
  regardless — so `blib_note_fail` now records the apk per-package misses, the three
  upstream installers, seven musl cargo builds, the go installs and `op`, `blib_failures_report`
  prints the tally, and a new `--strict` turns it into exit 1 like Debian, Fedora and Gentoo.
  Its `test/check-root-probe.sh` gate, which extracted the root condition from `bootstrap.sh`
  and evaluated it with `id` stubbed, now extracts it from the vendored lib's
  `blib_resolve_su` instead — a Core sync that changed the rule changes what it evaluates —
  and pins that `bootstrap.sh` delegates doas-first. The ledger lines in
  `scripts/audit/40-fleet-registers.sh` add `dotfiles-Alpine` and the header figures move to
  5/9. (`scripts/audit/40-fleet-registers.sh`, `V8-PROPOSAL.md`)

- **openSUSE adopted the four `bootstrap-lib` helpers — the §5f rows read 4/9** (#973;
  dotgibson/dotfiles-openSUSE#183). The third repo in the ratchet, and the first whose ledger
  had its own contract to keep: `_report_failures` exits **2** (documented in `--help` and the
  README as "completed but optional tools failed") and honours `--tolerate-failures`, so it
  now _wraps_ `blib_failures_report` instead of being replaced by it — the lib's return
  decides whether there is anything to report, the repo decides what that costs. Its old
  `_priv_preflight` was the fleet's clearest case for `blib_sudo_keepalive_start`: a one-shot
  `sudo -v 2>/dev/null || true` that primed the cache once and let it expire mid-cargo-build,
  the invisible-prompt hang the helper exists to prevent. `_note_fail` was silent until the
  closing tally; as a shim over `blib_note_fail` it now warns at the moment of the miss as
  well. The ledger lines in `scripts/audit/40-fleet-registers.sh` add `dotfiles-openSUSE` and
  the header figures move to 4/9. (`scripts/audit/40-fleet-registers.sh`, `V8-PROPOSAL.md`)

- **Debian and Fedora adopted the four `bootstrap-lib` helpers the §5f ledger had reported at
  1/9 since #748** (#867, #973; dotgibson/dotfiles-Debian#75, dotgibson/dotfiles-Fedora#178).
  #867 closed as completed on 2026-09-06 when #879 (`blib_resolve_su --prefer`) merged — but
  #879 was the unblocker, not the adoption, and measured on every sibling's `origin/main` a
  week later all four rows still read Gentoo only. `V8-PROPOSAL.md` §4.2(1) names the ratchet
  as "the whole of the change that is ready"; the two lowest-friction repos took it first: both
  carried the same hand-rolled root/sudo/doas probe, a `note_fail`/`FAILED_STEPS` ledger and a
  private sudo-keepalive loop with its own `EXIT` trap. Each `bootstrap.sh` now calls
  `blib_resolve_su` (`--require` only on the provisioning path, so `--dry-run` needs no
  escalator), `blib_sudo_keepalive_start`/`_stop` with `provision()` owning the trap, a
  one-line `note_fail() { blib_note_fail "$@"; }` shim over the untouched call sites, and
  `blib_failures_report` for the closing tally — which also surfaces the failures the shared
  lib records _itself_ (the tpm clone, `blib_install_system_file`) that both scripts used to
  drop. Output and `--strict` semantics are unchanged. The four `_ha_ledger` lines in
  §5f (`scripts/audit/40-fleet-registers.sh` since #970) now read
  `dotfiles-Debian dotfiles-Fedora dotfiles-Gentoo` and the header's measured figures say 3/9; landing order was sibling-first, ledger-second, because
  `_core_helper_verdict` fails `regressed` the other way round and `sync-fanout.yml` is where
  §5f meets real siblings. #973 tracks the remaining five repos with each one's measured
  friction (openSUSE exits 2, Alpine needs `--prefer doas`, Arch calls the underscore-private
  `_blib_priv`, Offense hardcodes `sudo`, MacBook has a `warn_note` channel and exits 3); #975
  (`check-links.sh` vendored with zero callers across all nine repos, §10 Q3) and #976 (the
  per-repo hook, §4.2(3)) carry the rest of what the proposal still owed, none of which was
  tracked anywhere — the split (§5) was filed as #974 the same afternoon #970 shipped it, and
  closed as superseded. (`scripts/audit/40-fleet-registers.sh`, `V8-PROPOSAL.md`)
- **The audit is 48 named sections in `scripts/audit/`, not one 3,064-line file (#970).** The
  gate got the #699 treatment, for the reasons #699 gave. ShellCheck's cost is superlinear
  in file length: linting this one file cost **2.50 s of CPU / 3.1–3.4 s wall** on every CI
  leg for any PR touching any shell file; the dispatcher plus sixteen fragments, linted the
  way §5 lints them — one process per file — cost **1.47 s / 1.65 s**, the same lines and
  the same rule set. About 2×, and stated as measured rather than as the 3.4× the proposal
  estimated from four equal parts without process startup. The sections now live in
  **`scripts/audit/NN-name.sh`**, one numbered fragment per subject, and `audit-core.sh` is
  a 579-line dispatcher that globs them in `NN` order and **sources** them into its own
  shell — one set of PASS/SKIP/FAIL counters, one summary, one exit code, one EXIT trap.
  `--quiet`, `--json`, `--scope`, `--changed`, `--strict`, `--require-siblings`, the exit
  codes, the `audit-core` pre-commit hook, `make audit` and every script that calls the
  path (`sync-core.sh`, `tag-release.sh`, `release.sh`, `setup.sh`) are untouched.

  **A move, not a rewrite.** The fragments rejoin to the old file's lines 399–2912 **byte
  for byte** — the whole cut is two hunks, the renamed banner and one case arm — and the
  251 pass/skip/fail label strings come back identical in text and order, with only the
  shape gate's seventeen added at the head. The comments travel with their sections: the
  file was 48% comment and that prose carries the issue numbers, the measurements and the
  "why it blocks vs reports" policy that exists nowhere else, so none of it was summarised
  away. Section 10 — the wait on the behavioral suite the dispatcher backgrounds at the
  top — stays in the dispatcher, because it is the collect half of that launch and the
  EXIT trap that reaps it, and because "last" has to be structural rather than a matter of
  `NN`.

  **The `§`-ids are the stable part and did not move.** The proposal said the `NN-` prefix
  would _replace_ the letters; it carries run order instead, and `§5c` is still `§5c`.
  Some 330 prose references in 67 files cite gates by id — `CLAUDE.md`, `CONTRIBUTING.md`,
  `VENDORING.md`, `PORTABILITY.md`, `lint-call.yml`, `common.sh`, the doc-audit routine —
  and two of those files are vendored to nine repos (`core.vendor`'s comments and the
  generated `CHANGELOG.recent.md` header), so renaming would have been a fleet-wide churn
  for no gate value. The ids had drifted because letters are addition order within a
  family and were never meant to sort: `1b` ran fifth, `5k` between `5e` and `5f`, `9c`
  before `9b`, and the file's own header indexed 23 of the 48. Filenames fix the ordering
  by construction. **One id had to change:** `1c` named two unrelated gates — the
  `core.vendor` existence check (#676) and the unreferenced-`.claude/`-files scanner (#700,
  #905) — and the second is now **`§1f`**, the next free letter in its family. The shipped
  release notes for #700 and #905 still say `§1c`; they are history and were left alone,
  which is why this sentence exists.

  **`scripts/audit/05-shape.sh` keeps it from recurring.** It runs first and fails the run
  if any two fragments share a banner id, if a `*.sh` lands there without the `NN-` prefix
  (the glob would skip it in silence while the audit reported OK), if a fragment is
  executable, untracked, or carries no section banner at all. The empty-glob refusal —
  `exit 2` rather than an `audit OK` over zero gates — is **driven** rather than believed,
  from the new `scripts/test/23-audit-shape.sh`, because the audit has no sandbox of its
  own to stage a tree in and a fragment must never install a second EXIT trap. That test
  also asserts the suite's own view of the audit resolved: `scripts/test-core.sh` now
  assembles `_audit_src` — the dispatcher plus every fragment — once, and the fifteen
  static assertions that used to grep one file (`36-bootstrap-lib.sh`, `20-scanners.sh`,
  `21-guards.sh`, `42-gen-hero-tape.sh`, `56-fleet-vocabulary.sh`,
  `58-fleet-release-triggers.sh`, `90-policy-gates.sh`) grep that set through
  `_audit_grep` / `_audit_cat` / `_audit_frag`. Widening them is not cosmetic: the
  `_tool_skips` binding's sharpest assertion is a must-NOT-match, and a narrow file list
  passes it by looking away. Three of those tests needed design rather than a rename. The
  `--json` guard in `36-bootstrap-lib.sh` scans a **line range** between the `5f.` and `5i.`
  banners, so §5f–§5i are kept contiguous in `40-fleet-registers.sh` and the guard now
  fails, naming both files, if they ever separate. `22-ci-classify.sh`'s enumeration
  tripwire held `audit-core.sh:11:5` exactly; it now holds the dispatcher at `0:1` and the
  fragments as a **globbed sum** of `11:4` — a per-fragment table would be a second
  registry that never counts a new fragment and reds on a pure move, while a sum keeps the
  exactness the rule defends and is invariant to regrouping. And `90-policy-gates.sh`'s
  gitleaks self-check, which looped over a hand-named file list, would have gone green
  over files that no longer call gitleaks; it sweeps the audit's source set and now also
  asserts the set _contains_ an invocation.

  §2 learns that `scripts/audit/*.sh` are sourced libraries (`100644`), the same arm
  `scripts/test/*.sh` got in #699. `scripts/` was already a `META_PREFIXES` entry, so the
  new directory needed no allowlist edit; `META_ALLOWLIST` itself stays in the dispatcher
  because five citations, two in vendored files, name it there. `scripts/lib/common.sh` did
  not move — it is in `core.vendor` and `dotfiles-MacBook` sources it directly. Nothing
  outside this repo changes: `audit-core.sh` is in neither `core.manifest` nor
  `core.vendor` and ships to no machine, which is why this is a minor and why
  `V8-PROPOSAL.md` §5 carries a status note rather than a breaking bullet. Four stale
  references found on the way are fixed in the same change: `CONTRIBUTING.md` cited
  `audit-core.sh:583` for a sentence at `:907`, `gen-theme.sh` cited `audit-core.sh:80`
  for a note at `:101`, the audit's own note cited "line 48" for a `cd` on line 74, and
  `.gitattributes` credited the changelog-digest gate to `§9c` (it is `§9e`).
  (`scripts/audit-core.sh`, `scripts/audit/`, `scripts/test-core.sh`, `scripts/test/`,
  `scripts/lib/common.sh`, `CLAUDE.md`, `ARCHITECTURE.md`, `CONTRIBUTING.md`,
  `V8-PROPOSAL.md`, `.gitattributes`, `scripts/gen-theme.sh`)

- **`V8-PROPOSAL.md` is decided, and no major comes out of it.** The document was written
  two days ago as the content of a major that had none to find, resting on three changes.
  Change 1 — the three advisory lint legs flip — shipped as minors in #960 and #961 once
  the fleet measured clean, which the proposal's own §3 status note already recorded.
  That left one open decision carrying the whole bump class: §4.4, whether the
  `bootstrap.sh` consolidation's per-repo hook becomes a **declared overlay** that
  `blib_link_os_layer` symlinks into `$ZDOTDIR` (MAJOR — every host relinks) or stays a
  **repo-internal function** Core's driver calls (MINOR — nothing on a host changes
  meaning). **Decided: the hook.** No consumer for a second overlay emerged; nothing but
  `bootstrap.sh` reads provisioning facts, and a symlink only its author reads is a file
  in a different directory, not a contract. If one ever does, extending `os.capabilities`
  — already KEY=value, read-never-sourced, linked and validated — is cheaper than a second
  overlay. The symlink contract itself is `blib_link_core` / `blib_link_os_layer` /
  `blib_link_role_layer`, already in Core and already called by every repo; consolidation
  moves provisioning, which no host sees — the proposal's §2 had already shown that the
  roadmap's _"changes the symlink contract"_ claim did not follow.

  So the status header goes from _PROPOSED — awaiting a verdict_ to _DECIDED — no major
  comes out of this proposal_. No section writes a breaking bullet, `tag-release.sh` never
  mints a `v8` alias from this content, and what remains — the §4.2 ratchet of four
  helpers still at 1/9 (re-measured 2026-09-13: unchanged; MacBook still 1,604 lines with
  19 `fail_note`/`print_ledger` references; openSUSE grew 667 → 716; Debian, omitted from
  the original table, is 1,003), the §5 audit split (now 3,064 lines and 49 banners, `1c`
  still defined twice), and §10 question 3 — ships as minors needing no coordinated
  event. The next major's content is the one §10 already names: the non-mutable host.
  §6's five ride-alongs each carry their outcome (three landed within a day of being
  written down, in #957 and #960; two land here), §7–§9's rollout costs are kept for
  whichever major does come, §8's clean-up step is marked already done fleet-wide, and a
  fourth open question is added — `dotfiles-MacBook` adopting the `lint-call.yml` caller,
  no longer a canary problem but still the only way its repo-owned zsh gets the same three
  checks the other eight repos get.

  `V5-PROPOSAL.md` closes in the same pass. Its header still said #690 and #694 were
  _"still open"_; both landed in `v7.0.0` (`PORTABILITY.md` §5 is the `HAVE_*` surface
  #694 declared), so it is now _SHIPPED — a closed record_. Its §10 question 1 —
  _`CHANGELOG.md`: dropped or promoted?_ — is struck as **promoted**: #680 shipped
  `core whatsnew`, `CHANGELOG.recent.md` is in `core.vendor` as its backing store, and
  the full file stays repo-meta. Its question 4, the `core.vendor` consumer list, is
  marked carried forward to the v8 record, where it is still open. Two proposals, both
  now records; the next one starts from a roadmap theme, not from an empty backlog.
  (`V8-PROPOSAL.md`, `V5-PROPOSAL.md`)

- **`test-core.sh`'s owned-block fleet sweep reds a dirty sibling instead of skipping it,
  and reads the population the lint leg reads (#966).** It had skipped as _"fan-out
  pending"_ since #449 — right while the fan-out was pending, and a coverage-shaped silence
  once #961 flipped `lint-call.yml`'s leg to blocking. The sweep now enumerates
  `git ls-files '*.zsh' zsh/zshenv zsh/zshrc zsh/zprofile ':!:core/**'` per sibling instead
  of globbing `os/*.zsh` — the set the fleet is actually gated on, which the old glob
  undercounted: **13** repo-owned zsh files across the nine siblings, not 9;
  `dotfiles-Alpine`'s `zsh/zshenv.zsh`, the Defense/Offense role files and
  `dotfiles-MacBook`'s three entry files were invisible — and the pass line counts files, so
  a one-file sweep of a two-file repo shows. A red names the repo, lists every hit as
  `repo/file:line:rule` under the ✗, and says to pull first: a clone behind its fan-out PR
  is indistinguishable from a regression until it is pulled, and the verdict is red either
  way. A sibling that is a directory but not a clone, or absent, is still not-checked-out;
  a box without `git` skips by name; and CI — which checks Core out alone — still skips.

  The first run found one. `dotfiles-MacBook` is in `os-repos.txt`, so this sweep reads
  it, but it calls no `lint-call.yml`, so #961's _all eight callers clean_ never measured
  it: `os/macos.zsh` still carried the direnv/gh/uv/ty block, both arms, **8 hits** — every
  one of which Core `v7.3.0`, the tag MacBook vendors, already provides from
  `zsh/00-tools.zsh`. dotfiles-MacBook#244 deleted it before this landed, so the flip reds
  nobody. (`scripts/test/20-scanners.sh`, #966)

- **nvim plugin pins move forward for six plugins.** `crates.nvim`, `friendly-snippets`,
  `nvim-dap`, `nvim-lspconfig`, `nvim-treesitter` and `schemastore.nvim` advance to upstream
  HEAD — the set a 2026-09-12 re-run of the fleet health board's signals (#794) found stale,
  three days after #949 rolled the previous one. The other three signals were green on the
  same run: every repo, Windows included, on Core `v7.3.0`; all nine vendored `core/` trees
  pristine; all eight zsh plugin pins current.

  Every new SHA is a strict fast-forward of the one it replaces (`status=ahead`,
  `behind_by=0` in all six), and each range was read before promotion:

  - **`crates.nvim`** `b8281be` → `7039bc1`, 1 commit: a CI workflow tweak. No Lua touched.
  - **`friendly-snippets`** `6290e13` → `b4d01b0`, 3 commits: C# MSTest snippets and a
    snippet-definition validator under `debug/`. Core loads it only as blink.cmp's snippet
    source.
  - **`nvim-dap`** `c9a0738` → `cfa2d58`, 2 commits: child-session lookup when handling
    source buffers, and a `winfixbuf` guard when `switchbuf` contains `uselast`. Internal to
    `_cmds.lua`/`session.lua`; every entry point Core binds (`continue`, `step_*`,
    `toggle_breakpoint`, `set_breakpoint`, `run_last`, `terminate`, `repl.toggle`/`close`,
    `ui.widgets`) keeps its signature.
  - **`nvim-lspconfig`** `84b6b6c` → `ac9d2f7`, 3 commits: a new `jetls` server config and
    its generated docs. Core does not configure it.
  - **`nvim-treesitter`** `5cb0114` → `9a168f6`, 3 commits: the `kdl` parser and queries
    updated (marked `feat!` upstream — a query rewrite for that one language), query
    maintainers dropped from `parsers.lua`, and a parser-revision bot bump. Core's
    `ensure_installed` does not include `kdl`, and Core reads nothing from the parser
    metadata table; `setup()` and `get_installed()`, the two calls it makes, live in files the
    range does not touch.
  - **`schemastore.nvim`** `10c76a6` → `05e938c`, 4 commits: catalog refreshes, data only.

  Nothing renames or removes an API Core calls. (`nvim/lazy-lock.json`, #794)

- **Two of `lint-call.yml`'s three advisory legs now block, and the third cannot yet — the
  difference is measured rather than assumed.** The undeclared-`HAVE_*`-reads leg (#892) and
  the missing-`os.capabilities` leg (#663/#667) shipped warning-only because callers pin
  `@vN`, a MOVING tag: a leg that lands blocking is red-on-arrival for every repo the moment
  `auto-tag` advances the alias, before a maintainer could act. Both flips were gated on the
  fleet being clean, and both fleets are.

  All **eight** `lint-call.yml` callers were scanned with the legs' own helpers rather than
  by eye. `HAVE_*`: the only flag any repo reads is `HAVE_ATUIN`, which is the single row
  `zsh/have-api.txt` declares — **0 of 8** would fail. `os.capabilities`: every caller with
  an `os/` band carries a declaration, and the two carrying none (`dotfiles-Defense`,
  `dotfiles-Offense`) have no `os/` band either, which the leg's `[ ! -d os ]` arm already
  exempts — **0 of 8** would fail. `dotfiles-Debian` was measured through the GitHub API
  rather than skipped for not being checked out locally; a partial sweep omits exactly the
  case that would have made this wrong.

  **The owned-block leg stays advisory, and the measurement is why.** It is the one that is
  genuinely red-on-arrival: `_core_owned_block_hits` finds **6 of 8** callers still
  hand-rolling the WSL predicate Core took over in #449 — `dotfiles-Alpine`, `-Arch`,
  `-Debian`, `-Fedora`, `-Gentoo` and `-openSUSE` each carry a local `_IS_WSL` plus the
  `/proc/version` read that `core/zsh/00-tools.zsh :: _core_is_wsl` already provides. Its
  stated precondition — _"once fleet-drift shows all nine clean"_ — is unmet, so flipping it
  would red six repos on the next alias move. Six OS-repo PRs deleting the duplicate are the
  work that unblocks it, not a change here.

  **This narrows `V8-PROPOSAL.md`'s argument, and the correction belongs on the record.**
  That document reasons that three advisory legs each need a MAJOR, because a frozen
  outgoing alias is the only mechanism that turns one simultaneous fleet-wide break into
  nine independent opt-ins. That holds for the owned-block leg and for it alone: the other
  two break nobody today, so they need no major and take none. The proposal's mechanism is
  right; its count was three and is one.

  The `os.capabilities` warning text expired too and is corrected in the same change: it
  said Core _"is running its built-in fallback rows here"_. Since #763 there are none — an
  undeclared box does not get a quiet default, `up` refuses and names `--links-only` — so an
  absent declaration is a hard break rather than a degradation. The markdown leg's own
  comment still read _"ADVISORY IN THIS RELEASE, BLOCKING IN THE NEXT"_ having blocked since
  #592; its measurement is kept but relabelled as the pre-flip state it describes.

- **`lint-call.yml`'s last advisory leg blocks: the Core-owned-block scan now fails a caller
  that re-implements a block Core owns (#961).** #960 left it warning because its own
  measurement found **6 of 8** callers still hand-rolling the WSL predicate Core took over
  in #449. Those six repo PRs landed 2026-09-12 (Alpine#185, Arch#168, Debian#71, Fedora#171,
  Gentoo#177, openSUSE#179), and the flip was gated on a re-measurement rather than on the
  issue states: all **eight** callers — nine repo-owned zsh files, `dotfiles-Alpine`'s two
  and one each elsewhere — scanned with `_core_owned_block_hits` through the GitHub API,
  **0 hits, 0 download failures**. `dotfiles-MacBook` and `-Windows` call no `lint-call.yml`,
  so eight is the whole denominator.

  Two corrections to the sweep #961 was filed from. It called `dotfiles-Gentoo`'s predicate
  dead code; it gated `open`/`xdg-open`/`cdwin` exactly as Debian's did, so the fix there
  was a swap to `_core_is_wsl`, not a deletion. And it undercounted: it printed two hits per
  file, the WSL lines filled both, and `dotfiles-Fedora`'s direnv/gh/uv/ty init block — the
  other half of #449 — went unlisted until Fedora#176 removed it (closed 2026-09-13).

  Not a MAJOR, for the reason #960 gave: no caller is in the failing state, so nothing a
  consumer relies on changes meaning, and `tag-release.sh` would force `X.0.0` on a
  breaking-change bullet — the wrong number for a gate that reds nobody. `V8-PROPOSAL.md`'s
  count of advisory legs needing the frozen-alias mechanism went three → one in #960 and is
  now **zero**; §3 carries a status note and Change 1 drops out of the v8 case. Stale prose
  fixed alongside: `PORTABILITY.md` §5 still said the caller-side `HAVE_*` leg _"does not
  yet run"_ (running since #892, blocking since #960); the `scripts/test/20-scanners.sh`
  comment and the Makefile header `new-os-repo.sh` scaffolds both still called this leg
  advisory; and the `os.capabilities` step kept an _"ADVISORY, not blocking"_ comment above
  the `exit 1` #960 gave it.

- **The README hero ceiling drops from 2 MiB to 1.5 MiB (#698).** §9k's number was sized in
  #698 around a ~1.8 MB clip that no longer exists — the shortened template plus the
  gifsicle pass took the hero to about half of it. A ceiling at twice the size of the thing
  it guards is not a gate, it is a formality, and `assets/hero-repos.txt` now registers
  **ten** heroes rather than one, which is the difference between a preference and a policy.

  **The binding case is not this repo**, which is the correction that matters here.
  Measured across all ten registered heroes: Debian 0.80 · Fedora 0.89 · Gentoo 0.94 ·
  Arch 0.97 · Alpine 1.01 · core 1.02 · Defense 1.06 · openSUSE 1.12 · MacBook 1.18 ·
  **Offense 1.34** MiB. Offense sets the floor under any tighter number — its tour ends on
  the provenance panel with a role layer stacked over an OS layer, so there are more
  distinct frames to redraw — and 1.5 MiB leaves it ~161 KiB. Core's own gif, at 1.02 MiB,
  would have supported a far tighter ceiling and is the wrong thing to size against.

  **Two of the ten skip on a local run, and one of them is the binding case.**
  `--check-size --fleet` reports `dotfiles-Debian` and `dotfiles-Offense` as not checked
  out (Offense's clone carries its pre-rename directory name), so a green local sweep
  weighs eight gifs and silently omits the tightest. Both were measured out-of-band against
  the GitHub API before this number was chosen rather than inferred from the eight that did
  run — an environment SKIP that reads as coverage is exactly what the fleet gates warn
  about elsewhere.

  1 MiB was considered and rejected on cost, and the reasoning is recorded beside the
  constant: the two free levers are spent (`Set Framerate 24` against VHS's default 50, and
  gifsicle `--colors 64`), and everything left degrades what a reader sees — narrowing
  Width wraps `glog` subjects past 90 characters, shortening Height truncates the `bat` and
  `core status` panels, and dropping a tour step removes a marquee moment. It would also
  put Offense under the line by shaving exactly what its gif exists to show.

  Found on `gerrrt/hero-ceiling-1-5-mib`, pushed 2026-09-04 and never opened as a PR. Its
  number was right and its arithmetic was not: it cited a 1.31 MiB re-render and ~200 KB of
  headroom, both measured against Core's gif five days before the nine sibling heroes were
  filmed (#948). Re-authored against what the fleet actually weighs today.

- **`--scope none` gates the cross-cutting tooling fragments, and is 86% faster (#467).**
  The scope vocabulary has three axes — `shell`, `nvim`, `atuin` — and the bash-tooling
  fragments belong to none of them, so they were gated by **nothing**: five of them
  (`56-fleet-vocabulary` 141.8s, `40-gen-theme-aliases` 75.0s, `41-gen-matrix-parity` 38.0s,
  `35-new-os-repo` 35.5s, `32-sync-core` 21.5s) were **311.9s of the 375.3s** that the
  scope documented as _"the cheapest"_ actually cost. They now honour `SCOPE_TOOLING`.

  **It is DERIVED from the three axes, deliberately not a fourth token** — on for ANY area,
  off only for the explicit minimal run. A token would have to be threaded through
  `ci-classify.sh`'s output, whose exact three-line format `scripts/test/22-ci-classify.sh`
  pins, and through three separate scope assemblies in `ci.yml`: a five-file coordinated
  change whose failure mode is a silently narrowed CI run. Derived, the two fail-safe arms
  carry it for free — an unknown token and an empty scope already force all three axes on,
  so they force this on too.

  **CI coverage does not move**, and that is the property the rule was chosen for:
  `ci-classify.sh`'s `scripts/*` arm sets `shell=true`, so every diff that can reach this
  tooling still selects an area and still runs it. The one case that changes is a docs-only
  diff, where the classifier yields no area and `ci.yml` passes `none` — there the five
  fragments now skip. What they test is generator _behaviour_; the generators' **output**
  is held by `audit-core.sh` §9d/§9g/§9h/§9i/§9j, static sections outside the scope system
  entirely, so a markdown edit is still covered by the gates that can actually see it.

  Measured, same box: the full suite **1,125s → 856s** and `--scope none` **733s → 155s**.
  Against `v7.3.0` before any of this work, that is **1,536s → 856s (−44%)** and
  **1,119s → 155s (−86%)**. The remaining real self-run in
  `scripts/test/52-atuin-autostart.sh` invokes `--scope none`, so it got cheap as a side
  effect — which was the point.

- **`_set_scope` has a test now, and it is the one function whose bugs were invisible by
  construction.** Nothing exercised the scope parser, and getting it wrong makes the suite
  _smaller_ — a smaller suite still reports green, which is the exact failure the dispatcher
  refuses an empty glob to prevent. `scripts/test/06-scope-contract.sh` pins the truth table
  for all four flags, both fail-safe arms (widen to everything **and** say so on stderr, so a
  typo'd scope is not silently honoured), that `none` beside a real area does not cancel it
  — CI builds its list by appending — and that the cases, which run in subshells, did not
  re-scope the live run they are part of.

  `scripts/lib/common.sh` is vendored (`core.vendor`), so this reaches the nine repos on the
  next sync. Purely additive: one new variable, no change to what any existing caller reads.

- **The `--json` contract fixture ran the whole suite twice; it now runs it once, and the
  suite is 27% faster (#467).** `scripts/test/52-atuin-autostart.sh` proves two things
  about `--json`: that stdout carries exactly one parseable object, and that the mode does
  not change the VERDICT (#511). Each was checked by re-running the real suite at
  `--scope none`, on the belief written into the fixture that this is _"the cheapest scope,
  a few seconds"_. It is not, and the arithmetic is the tell: measured at `7.3.0` on macOS,
  a `--scope none` run is **1,119s** of which **743.7s is this one fragment** — because a
  nested run IS a base run (375.3s base, 371.9s per nested run). The fixture **tripled**
  every `--scope none` invocation, `audit-core.sh`'s scoped runs included, and made one
  fragment **61.5% of a 1,536s full run**.

  The verdict property is about the MODE, not about the real fixtures, so it no longer
  needs the real suite: it now runs against a staged throwaway suite of one fragment —
  `05-suite-shape.sh`'s pattern, two fragments up — in ~60ms. **The first run stays real,
  deliberately.** Failure shape 1 in that section's own header, _"a fixture leaking to
  STDOUT"_ (last seen as a no-op `git commit` printing "nothing to commit"), is only
  observable when the actual fixtures run; staging both would have left the gate asserting
  against its own fixture and deleted the coverage it exists for.

  It also checks MORE than before. A staged suite can be made to fail on purpose, so
  agreement is now asserted for **both** verdicts; the old comparison only ever exercised
  `ok`, because the real suite is green whenever anyone runs it — the `failed` half of a
  gate about verdicts had never once been executed.

  Measured, same box, before → after: the full suite **1,536s → 1,125s** and `--scope none`
  **1,119s → 733s**, both green, with one assertion more than before.

  **This also corrects the record on #467**, closed `not_planned` as _"`test-core.sh` hangs
  on macOS"_. It does not hang — it completes, `pass 2074 fail 0`. Both nested runs
  captured their output, so the parent printed nothing for 15.8 minutes, and that silence
  is what every report of a hang has been looking at. What remains open there is the other
  half: `--scope none` gates `shell`/`nvim`/`atuin` and nothing else, so five un-gated
  fragments (`56-fleet-vocabulary` 141.8s, `40-gen-theme-aliases` 75.0s,
  `41-gen-matrix-parity` 38.0s, `35-new-os-repo` 35.5s, `32-sync-core` 21.5s) are **83%** of
  its 375.3s base. Making the cheapest scope actually cheap would make the one remaining
  real self-run nearly free as a side effect.

## [v7.3.0] - 2026-09-09

### Added

- **The vocabulary register reads `dotfiles-Windows` — the same seven verbs, spelled
  `.\task.ps1 <verb>` (#855, a #691 follow-up).** #691's promise is that a contributor
  moving between repos re-learns nothing, and the one repo still outside it was the
  fleet's most-tested: no Makefile, no runner, bare scripts, in exactly the place where
  "reproduce the CI gate locally" has the most to offer. Windows is deliberately absent
  from `scripts/os-repos.txt` (that list drives the fan-out, and Windows vendors no
  `core/`), so the register now names it the way `fleet-drift.sh` does — **an outlier row
  read by name**, last in the table, with `task.ps1` beside the repo so the `make <verb>`
  headers stay the contract's names — and `os-repos.txt` stays Windows-free, which the
  suite pins. `make` is not a given on a Windows host and `just` would be a new dependency,
  so the shim is PowerShell: a dispatcher over the repo's existing entry points, landing in
  `dotfiles-Windows` as `task.ps1`.
  The read is **static**, like the Makefile read: a verb is a quoted key of `Get-TaskVerbs`
  alone at the start of its line — a key on a comment line or inside a string declares
  nothing — and `test` is credited only when its entry names the suite runner under the
  populated `tests/` by path (either separator), else **no-op**; a Windows clone without the
  shim renders **no task.ps1** across its row, the way a fleet repo without a Makefile
  renders **no Makefile**. The test-floor column is the same reader as everywhere else,
  which already credited a `shell: pwsh` step running `./tests/Invoke-Tests.ps1`. The
  per-verb cell logic that was inline in the fleet loop is one function shared by both row
  kinds, so a label cannot drift between them.

- **The CI floor now bans blanket `permissions:` grants — `banned_permission_values`.** Rule 5
  requires every workflow to declare a `permissions:` block but never looked at its value, so
  `permissions: write-all` — the maximal token grant, strictly worse than omitting the block —
  satisfied a rule named for least privilege. A new dimension (5b) in `scripts/check-modern.sh`
  reads the value: at any indent, so the job-level form is caught too (a job grant that widens
  to everything narrows nothing); bare or quoted; and with a trailing `# comment` tolerated, so
  a rationale beside the grant is not the way past the gate. It is anchored to the key and the
  line end, which is why it is its own dimension rather than a `banned_patterns` entry: that
  list is a blind `grep -F`, under which the word could never appear in a workflow comment at
  all — not even to explain why a grant is narrow. `read-all` is deliberately not banned; it is
  not a token-abuse vector, and banning it buys noise.

  Like rule 8, this is not deprecation-driven, and the baseline says so plainly. The fleet is at
  zero occurrences, so it is adopted at zero fix-first cost — and Core owns the `*-call.yml@vN`
  reusable workflows the OS repos actually execute. Both directions are covered by fixtures in
  the hermetic `check-modern` harness: the workflow-level, job-level and quoted-with-comment
  forms are each caught, while the word in a comment, `read-all`, and a named-scope `write`
  are not. (#816)

### Fixed

- **starship drew a dragon emoji on Kali** (#948, the Offense and Defense heroes, which film on
  Kali). `[os.symbols]` had no `Kali` entry, so starship fell through to its own default — the
  same gap openSUSE had until #950, with the same tofu wherever no colour-emoji font is
  installed. `Kali` now gets the Nerd Font Kali glyph.

- **`up -n`'s spinner painted a healthy dry run red** (found filming the nine OS/role README
  heroes, #948). The spinner reports the exit of `_pkgup_list_to`, which is the COUNT VERB's —
  and most archives overload it: `dnf check-update` exits 100 when updates _exist_,
  `checkupdates` exits 2 when there are _none_. The list path was documented to ignore that
  status (a partial list is still a better preview than none) but the spinner was not, so
  every OS repo's signature moment read `x checking pacman for upgradable packages (exit 2)`
  over a green "nothing to upgrade". The helper now answers 0 unless the archive declared its
  exit meaningful (`PKG_COUNT_EXIT_TRUSTED`, Gentoo's case), where it still propagates.
  Pinned both ways in `scripts/test/70-detection.sh`.

- **starship drew a lizard emoji on openSUSE** (same hunt, #948). starship names SLES `SUSE`
  and Leap/Tumbleweed `openSUSE`; `[os.symbols]` declared only the first, so an openSUSE
  prompt fell through to starship's own default for the second — 🦎, which renders as tofu
  wherever no colour-emoji font is installed, which is every terminal this palette targets.
  `openSUSE` now gets the same Nerd Font glyph as `SUSE`.

- **Every prompt on Debian 13 died with "maximum nested function level reached"** (found
  filming dotfiles-Debian's README hero, #948). zsh-vi-mode's default is a lazy init from the
  first precmd — after every rc file, so after the transient prompt has registered
  `zle-line-finish` — at which point zvm wraps that widget, and `zvm_reset_prompt` reads the
  wrapper's dynamically-scoped `$rawfunc` and calls the widget straight back into itself.
  `45-plugins.zsh` now sets `ZVM_INIT_MODE=sourcing` before loading zvm, so the load order
  means what its comments always said: zvm first, the transient prompt last, and last wins
  `zle-line-finish`. Late `bindkey`s (50+, OS, role layers) now also land after zvm's reset
  instead of under it. Pinned in `scripts/test/60-loader.sh`.

- **Rule 2 of the CI floor now sees the `runs-on:` mapping form.** The matcher required the
  banned label on the same line as `runs-on:` or `os:`, so `runs-on:` alone on its line with
  the label on a nested `labels:` child — the runner-group syntax — walked straight through
  the ban. The alternation gains `labels:`; no baseline change, and a fixture pins the shape.
  Latent rather than live — the fleet uses no runner groups or self-hosted labels — and a
  matrix key named anything other than `os:` still escapes, deliberately: catching it means
  dropping the key prefix, which would then fire on every comment in the tree that names a
  label. (#816)
- **The atuin daemon guard probes the `/tmp` socket the 18.21.0 client gained (#941).**
  Upstream PR atuinsh/atuin#4036 (merged 2026-08-31, in 18.21.0) makes the client try
  `$TMPDIR/atuin-$UID/atuin.sock` and _then_ `/tmp/atuin-$UID/atuin.sock` even when `$TMPDIR`
  is set, because the daemon and the shell need not agree on `$TMPDIR`: a systemd user unit
  starts without one and binds `/tmp`, while a shell that exports one — a `99-local`, a tmux
  server started under a different environment, a unit with `PrivateTmp=` — resolved only its
  own. `_core_atuin_daemon_guard` probed that path, found nothing, exported
  `ATUIN_DAEMON__ENABLED=false` at the first precmd and unhooked for the life of the shell with
  **no warning**, because `_CORE_ATUIN_DAEMON_WAS_UP` is never set on that path — one candidate
  short of where atuin's own client would have connected. The candidate list now appends the
  `/tmp` path whenever `$TMPDIR` is set and is not `/tmp`, in upstream's order, still by
  parameter expansion alone; the common case pays one connect as before. The suite gained the
  case, which skips rather than clobbers when a real daemon already owns that inode on the box
  running it. The finding came from the 2026-09-01 `/tool-scout` run, whose report was lost to
  a filing error (#932). Both `VERIFIED_AGAINST` anchors in `zsh/00-tools.zsh` move from
  `18.19.0` to `18.21.0` in the same change — a claim of re-measurement, not a version bump:
  `atuin-guard-verify` was dispatched three times on 2026-09-03 against upstream's then-latest
  and reported `holds` on both premises.
- **The weekly routines no longer file a stub as the report when their subagent outlives the
  main turn (#932).** Headless `claude -p` prints only the final turn, and it waits for
  background work for a bounded 600 s before killing it and emitting whatever text it has.
  `/tool-scout` delegates its research to a subagent; on 2026-09-08 that delegate was still
  researching when the main turn ended, the ceiling fired, and `file-routine-issue.sh` filed
  the "I'll relay its proposal when it lands" preamble as the scan — a report that reads as
  "nothing found" to anyone who does not open the run log. `claude-routines.yml` now sets
  `CLAUDE_CODE_PRINT_BG_WAIT_CEILING_MS=0` for every job, so each job's `timeout-minutes` is
  the only ceiling and overrunning it is a red job that `notify-failure` reports, not a green
  one with a hollow issue. The two delegating routines (`/tool-scout`, `/doc-audit`) also now
  say to wait for the delegate in the foreground, so the fix does not rest on one env var.
  `/tool-scout` additionally learns how to check for an open `atuin-guard-verify:` verdict
  without `Bash` — WebFetch the issue search — instead of reporting `gh` as unavailable every
  week, which it always will be in that job.
- **`gen-theme.sh --check` passed green over a sibling that was checked out but missing
  its registered file (#933).** The sibling arm decided "can I reach this row?" on the
  **directory**, so when `dotfiles-MacBook/` existed without `sketchybar/colors.sh` — the
  sibling has not landed the palette yet, the zebar path moved, someone deleted it — no
  `SKIPPED` line was printed, `preflight` and the render loop each took their partial-tree
  `continue`, and §9d recorded a pass over a file nobody opened: coverage loss reading as
  health, in the gate whose own comment says it exists to prevent exactly that. Both CI
  legs that clone the fleet reliably have the directory, so that was the shape the failure
  would have taken there. The row is now tested on the **file**; a present-but-incomplete
  sibling is reported on its own `SKIPPED —` line, by file, and exits 3 like an absent one
  (Core-relative rows keep the documented partial-tree `continue` — a different fact). §9d
  collects its skip label from every `SKIPPED —` line rather than stripping at the first
  phrase, and the suite gained the case the old one lacked: repo present, file absent.
- **`Alt+C` could not reach hidden directories, and was a second, weaker copy of `fcd`
  (#933).** `_fzf_cd_dir` re-implemented `fd | fzf` inline without `--hidden`, so the
  widget skipped `.config`, `.github`, `.claude` and `.ssh` — the interesting directories
  in a dotfiles tree, which `fcd` reached — and refused outright without fd where `fcd`
  falls back to `find`. Its `--exclude .git` was dead config too: without `--hidden`, fd
  already skips `.git` for being hidden, while the comment above it claimed the flag kept
  the object store out of the list. The widget now **delegates to `fcd`**, which carries
  the prompt and preview the widget used to have alone, so "cd into a subdirectory" has
  one definition on both entry points. The widget's guard needs only fzf now.
- **`Alt+C`'s collision with vi's change operator is stated (#933).** In viins `^[` is
  `vi-cmd-mode` and `c` is `vi-change`, and a terminal sends Alt+C as exactly those two
  bytes. The binding is kept — Core loads zsh-vi-mode, whose NEX engine disambiguates Esc
  with `ZVM_ESCAPE_KEYTIMEOUT` (30 ms, not the 0.4 s `ZVM_KEYTIMEOUT`), which a terminal's
  chord lands inside and a human's `Esc` `cw` almost never does; and the parity row that
  justifies the key has no such problem, since PSReadLine is not in vi mode. The widget's
  comment now owns that tradeoff instead of omitting it.
- **`freshness.yml`'s apply step could not take the exit 3 the updater grew for it (#933).**
  `update-fleet-versions.sh` exits 3 so an absent fleet stops reading as a defect (#917),
  but its only caller ran it bare under `set -euo pipefail`, where 3 reds the step exactly
  as 2 did — the check-mode step forty lines above already branched on the code, which
  made the omission visible by contrast. The apply step now branches too: 3 is a summary
  line and exit 0. The fleet-clone loop above it is tolerant as well: one repo that cannot
  be cloned anonymously is warned by name and skipped, rather than aborting the loop
  before either graceful path downstream could run.
- **`render_fleet_versions` ran TSV data through `printf '%b'` (#933).** Rows were
  accumulated with a literal `\t` and emitted with `%b`, which reinterprets escapes in the
  fields as well as the separators — a backslash in any field would have been rewritten,
  and a `\c` would have truncated the rest of the table silently. It now joins with the
  `$TAB` the script already defines and emits with `%s`, removing the class.
- Suite: the "an unterminated `/*` is not treated as a marker" case renders the fixture
  before appending the line, so its `!= 2` assertion can actually fail — on an unrendered
  stub `--check` was already 1, and the case passed whatever the parser did. Also dropped a
  duplicated 12-line comment paragraph in §9d (#933).
- **`/doc-audit`'s 2026-09-01 fleet sweep (#811) — the Core-side drift that survived the
  v7 cut.** The sweep was filed against 6.0.0 and most of its findings were overtaken by the
  v6→v7 release work (the `refs/tags/v5` vendoring commands, the Fedora `sudo dnf
  check-update` and Gentoo `gentoo-pkg-pending` cells, the tree-sitter-cli orphaning hedge and
  the Offense repo-status row were all already right). What was not: `CLAUDE.md` and
  `RELEASE-RUNBOOK.md` still named `@v5` as the fleet's _current_ caller alias while every
  caller is `@v7`; `PORTING-MATRIX.md` said `dotfiles-Gentoo` cargo-installs `ouch` in two
  places while its own table cell, footnote ¹² and the repo's `bootstrap.sh` all say
  `guru_extras_install app-arch/ouch` (dotgibson/dotfiles-Gentoo#133); `ARCHITECTURE.md` and
  the matrix's Offense paragraph still described `dotfiles-Offense` as carrying its own apt OS
  layer (it ships no `os/` at all — band 80 comes from `dotfiles-Debian`, which accepts
  `ID=kali`), and the paragraph quoted the pre-v4 loader chain (`… os offensive local`) for
  what is now `80-os → 85-offensive → 99-local`.
- **`core.vendor`'s line-number citations rotted a second time in a week, so the cross-repo
  ones are gone.** The same-repo `zsh/30-functions.zsh` cite for the `PORTING-MATRIX.md` hint
  string had moved 1224 → 1382 (the sweep found it stale at 765 a week earlier), and 27 of
  the 43 cross-repo `file:line` cites — every one of the seven into `dotfiles-MacBook`'s
  `ci.yml`, all seven `check-capabilities.sh` Makefile lines — pointed at the wrong line.
  Those files move independently of Core, so the numbers can never stay right; the
  annotations now name the consumer file and keep the exact line only for cites into this
  repo, which is what `audit-core.sh` §1e can hold to reality. (#811)

- **The README hero is re-rendered from the current tape, and the render-date check is wired
  in as `audit-core.sh` §9l (#877 items 1 and 2, the last of #698's original defect).**
  `assets/demo.gif` on `main` was still the blob committed on 2026-07-06: a `dotfiles-MacBook`
  tree walked through `z dotfiles` and `core help`, two months before #862 rewrote the tape to
  film a `dotfiles-core` checkout, and two releases after #870 landed `--check-render` red and
  deliberately un-wired. The front page showed the very thing #698 was filed about the whole
  time. The gif is now the current tape's tour — `ll`, `cat README.md`, `glog -8`,
  `core status`, `core-version` — filmed on a Core host over a clean `main` checkout, then put
  through the `gifsicle -O3 --lossy=80 --colors 64` pass `assets/README.md` documents.
  **§9k's ceiling was never tested against this tape until now**: `assets/hero.tape.in`'s own
  comment records the first shortened cut at 2.46 MB, so the byte count is in the PR, not in
  prose. `make check-hero-render` flips green on the uncommitted gif and stays green once the
  gif and this entry land in the same commit, which is the only order §9l accepts.
  **§9l is the one block #870's entry promised.** It mirrors §9k's shape — exit 1 is a stale or
  missing gif with the script's own per-row remedy carried through `fail_detail`, exit 2 is
  "could not run", and exit 3 (no usable history: shallow, not a checkout, unrelated
  histories) is an **environment skip** in §9h's posture, never a pass, which is #821's lesson.
  Always on and not scope-guarded, for §9j's reason: a `.tape` and a `.gif` are both inert to
  `ci-classify.sh`. `scripts/test/42-gen-hero-tape.sh` pins the third leg as wired, exactly
  as it pins the first two. Item 3 — the nine sibling heroes — stays open on #877: the tapes
  are written by `make gen-hero-tape-fleet` today, but `@@HOSTGUARD@@` requires each to be
  filmed on the distro its row is about, so that is nine boxes, not one.

- **The hero render can no longer be hijacked by the OS layer's tmux auto-attach (#877).**
  The tape's hidden setup sources `~/.config/zsh/.zshrc` from inside vhs — an interactive TTY —
  and every OS layer attaches (or creates) a `main` tmux session for one. The `source` then
  never returns: the rest of the tour is typed into the pane, the `cd` never lands, and the gif
  films a tmux status bar over the wrong directory, which is exactly how the first #877 render
  came out. The fleet already had an opt-out, spelled two ways — `DOTFILES_NO_AUTOTMUX` on
  MacBook, openSUSE and Gentoo, `DEBIAN_NO_TMUX` on Debian — and nothing at all on Alpine, Arch
  and Fedora. **`DOTFILES_NO_AUTOTMUX` is now the one name**: the template exports it before the
  source, the four repos that did not read it gain the guard (Debian keeps its own name working
  alongside), and `gen-hero-tape.sh` **refuses to render a row whose shell layer auto-attaches
  without honouring it** — exit 2, the cannot-run leg, scanning that repo's own `os/` and
  `zsh/` (never the vendored `core/`) with comment lines dropped in both directions, so
  Alpine's prose about an inline attach it does not do is not an attach, and a knob that is only
  mentioned guards nothing. The `.` row scans Core's own `zsh/`, so the check is never vacuous.
  Deliberately **not** an in-tape `[[ -z $TMUX ]] || exit 1` after the source: on an unguarded
  host that line would be typed into the attached pane and `exit 1` a shell in a real session.
  The tape changed, so the gif is re-rendered in the same commit — the only order §9l accepts.

### Changed

- **nvim plugin pins move forward for three plugins.** `friendly-snippets`, `gitsigns.nvim` and
  `nvim-lspconfig` advance to upstream HEAD — the set a re-run of the fleet health board's
  signals (#794) found stale on 2026-09-09, the day after #938 and the freshness bot's Monday
  refresh (#946) had rolled the previous set.

  Every new SHA is a strict fast-forward of the one it replaces (`status=ahead`, `behind_by=0`
  in all three), and each range was read before promotion:

  - **`friendly-snippets`** `30bfd47` → `6290e13`, 6 commits: snippet data only — React
    `className`, Python async, Kubernetes kustomization/helm/namespace and Unity
    `SerializeField`/`RequireComponent` snippets, a Perl tabstop fix, and one `package.json`
    line mapping `typescriptreact` onto the HTML snippets. Core loads it only as blink.cmp's
    snippet source; no Lua API is involved.
  - **`gitsigns.nvim`** `5be654f` → `f2421c5`, 6 commits: a new repository diff panel (an
    additive `diff` action with its own `actions/diff.lua`, `git/diff.lua` and
    `git/commit.lua`), a `diffthis` cleanup that ignores already-closed source windows, a
    `show` fix that reads the requested revision's path, and an attach guard for a buffer
    wiped while `on_attach_pre` yields. Core sets `on_attach`, not `on_attach_pre`, and the
    actions its keymaps call (`nav_hunk`, `stage_hunk`, `reset_hunk`, `stage_buffer`,
    `preview_hunk`, `blame_line`, `diffthis`, `select_hunk` via `:Gitsigns`) keep their
    signatures — the only new signature is the internal `create_revision_buf` helper.
  - **`nvim-lspconfig`** `19576de` → `84b6b6c`, 2 commits: a new `laravel_lsp` server config
    and its docs. Core does not configure it; nothing under Core's `servers/` tree is affected.

  Nothing renames or removes an API Core calls. (`nvim/lazy-lock.json`, #794)

- **The README hero tour's wait after its signature command is a registry column** (#948,
  the nine sibling heroes): `assets/hero-repos.txt` gains an optional seventh field, `sigwait`,
  a vhs duration that lands after `Sleep` on the signature line, 4s when absent (it was a
  fixed 2.2 s). `dnf --refresh check-update` re-validates every enabled repo's metadata before
  it answers — ~3 s on a warm cache — and at 2.2 s the first Fedora render typed the proof line
  into the spinner and cut before the answer; Portage resolves `emerge --pretend` in ~10 s, so
  Gentoo's row says `15s` and nobody else's says anything. `gen-hero-tape.sh` validates the
  field (a duration vhs can parse; an empty seventh column is refused) and the suite pins it.
  Every tape and this repo's own gif are re-rendered. Eight of the nine sibling heroes are now
  filmed and committed in their repos — Fedora, Alpine, Arch, Debian, Gentoo, openSUSE, Offense
  and Defense, each on a rootless chroot of its distro; `assets/README.md` records the recipe
  and the five traps; MacBook's was filmed on a Mac, which closes the set.

- **nvim plugin pins move forward for five plugins.** `friendly-snippets`, `nvim-lspconfig`,
  `nvim-tree.lua`, `nvim-treesitter` and `schemastore.nvim` advance to upstream HEAD — the set
  the 2026-09-07 fleet health board (#794) reported as stale, one day after the freshness bot's
  Monday refresh (#916) had rolled the previous set.

  Every new SHA is a strict fast-forward of the one it replaces (`status=ahead`, `behind_by=0`
  in all five), and each range was read before promotion:

  - **`friendly-snippets`** `6cd7280` → `30bfd47`, 16 commits: snippet-data fixes and additions
    (markdown todo variants, django template tags, a Java class fix, zig 0.15 `buildExe`) plus a
    repo-wide Prettier/StyLua reformat that accounts for most of the 76 touched files. Core loads
    it only as blink.cmp's snippet source; no Lua API is involved.
  - **`nvim-lspconfig`** `615d7b2` → `19576de`, 6 commits: fixes to `robotcode`, `powershell_es`
    and `phpantom_lsp` — none of which Core configures — and a `plugin/lspconfig.lua` refactor
    that moves legacy-only code below its version check. Nothing under Core's `servers/` tree is
    affected.
  - **`nvim-tree.lua`** `b2aadda` → `882c54f`, 1 commit: an "invalid 'line'" renderer fix for an
    empty tree with `hidden_display` set. Core calls `setup()` and `api.tree.open()`, both public
    and unchanged.
  - **`nvim-treesitter`** `32dbd2e` → `5cb0114`, 1 commit: type-annotation tightening in
    `async.lua`; the three `install.lua` lines it touches are `---@type` comments, so the
    `install()` Core calls has the same signature.
  - **`schemastore.nvim`** `4a0e1b7` → `2224119`, 2 commits: catalog refreshes only.

  Nothing renames or removes an API Core calls. (`nvim/lazy-lock.json`, #794)
- **Bumped two pins in `scripts/tool-versions.env` on the weekly freshness review; held the
  third (#813).** This is the class no bot covers — the CLI gate pins sit between
  `/freshness-triage`'s plugin locks and Renovate's manifests — so the routine re-audited all
  ten against upstream and found seven still current:

  | Pin | Was | Now | |
  | --- | --- | --- | --- |
  | `NVIM_VERSION` | 0.12.4 | **0.12.5** | one patch on the 0.12 line |
  | `CLAUDE_CODE_VERSION` | 2.1.222 | **2.1.265** | the routine bots' own CLI |
  | `SHFMT_VERSION` | 3.13.1 | 3.13.1 | **held** — 3.14.x changes formatting output, see below |

  nvim 0.12.5 is fixes-plus-features on a line whose breaking changes (diagnostic sign config,
  `vim.diagnostic.disable()`, `vim.diff` → `vim.text.diff`, the `'shelltemp'` default) all
  landed at 0.12.0 and were absorbed by the 0.12.4 pin; nothing new to adapt to.
  `NVIM_SHA256` recomputed with `make update-tool-checksums` and **cross-checked against the
  `digest` GitHub reports for the release asset** rather than trusted from our own download —
  the four unbumped hashes re-derived byte-identical, which is its own integrity signal.

  **shfmt stays at 3.13.1 deliberately.** 3.14.0 changed _output_, not just behaviour — a space
  after `!` in arithmetic, nested closing parens spaced like the opening ones, no `;`-joined
  `then`/`do` when a heredoc is pending — and 3.14.1 followed a week later with heredoc
  indentation fixes. Core's own audit does not gate shfmt, so a green tick here proves nothing
  about it; the pin exists only so `setup-core-tools` installs one verified shfmt for MacBook
  and the distro/role lint workflows, where a bump can newly flag files that pass today with
  no diff in this repo to warn you. The consumer step is advisory (`::warning::`, not red), so
  it would not break them — but it would start nagging on every run until each repo reformats.
  Bump it alongside a reformat pass across the consumers, not on its own.
- **Every mint step passes `client-id`, not the deprecated `app-id`, and reads a new
  `FLEET_APP_CLIENT_ID` org variable (#831).** Our pinned `create-github-app-token` (v3.2.0)
  carries `deprecationMessage: "Use 'client-id' instead."` on `app-id`, and all five mints
  here — `notify-web.yml`, the reusable `notify-web-call.yml`, `sync-fanout.yml` and
  `freshness.yml`'s three — passed it.
  **It is not a one-line swap, which is why it needed its own change.** `FLEET_APP_ID` holds
  the App **ID**; the new input wants the App's **Client ID**, a different value on the same
  settings page (and a public one: `gh api /apps/dotgibson-fleet-sync --jq .client_id`). So the
  variable is a **new** one rather than a repurposed one — the two names never hold different
  meanings mid-rollout — and the `if:` guards move in the same commit as the input, because a
  guard still testing `vars.FLEET_APP_ID` against a step reading `FLEET_APP_CLIENT_ID` would
  keep gating on a variable the mint no longer uses.
  **Precondition, not a follow-up: the org variable must exist before this merges.** With it
  unset, every guard is false, `sync-fanout`'s preflight goes red (the loud half) and the
  `notify-web` dispatch degrades to a `::warning::` and skips (the quiet half) — the exact
  failure shape #831 was written to avoid.
  **`FLEET_APP_ID` is retired here but must not be deleted yet.** The nine OS-repo callers
  execute `notify-web-call.yml` at the `@v7` alias, which reads the old variable until the next
  release advances it; `htpx`'s fan-out and `dotfiles-Windows`' inline notifier still pass
  `app-id` and are tracked in their own repos. `GITHUB-APP-AUTH.md` carries the retirement
  note with the grep that derives the remaining readers, its _Re-creating or re-keying_ section
  now tells you to collect the Client ID, and the known-gaps callout shrinks to the one gap
  left (scope the verbs).
- **Rule 1's node20 rationale carries the final date.** The ban was already correct; the
  comment said "fall 2026". Node 20 leaves the runners on **2026-09-23** — the 2025-09-19
  deprecation changelog, its date fixed by an editor's note of 2026-08-25. No fix-first work:
  every external action in the tree (`actions/checkout`, `actions/cache`,
  `actions/create-github-app-token`) already resolves to `using: node24` at its pinned SHA.
  (#816)

## [v7.2.0] - 2026-09-08

### Added

- **The `core:theme:gen` marker grammar learns a second comment syntax, so the zebar palette
  — the last hand-authored copy of Core's colours — is generated too (#926, closing #857).**
  Every consumer up to #857 was `#`-commented (toml, yml, zsh, sh, conf), so the grammar was
  written for `#` and that looked like a property of the tool rather than an accident of which
  files happened to carry blocks. **CSS has no `#` comment** — `#` there begins an id selector
  — so `dotfiles-Windows`' `styles.css` could not carry a marker in any form.
  **The style is registered nowhere, which is the whole shape of the change.** `build_file`
  echoes both markers **verbatim** — it never writes them — so the generator never needs to
  know which syntax a file uses. Only the matchers do, and they simply accept either. The
  fourth registry column #926 first proposed would have stored a fact in two places, and the
  copy in the file is the one that decides.
  The pattern was restated in **three** greps; it is defined once now, which is how the
  `#`-only assumption survived unnoticed in the first place.
  **Two defects surfaced only by running it.** `*.css` was missing from the reverse scan's
  file set, so a stray CSS marker was invisible to the gate that exists to find exactly that.
  And the scan took the block id as the last whitespace-separated field — which on this syntax
  is the closing `*/`, so every CSS block would have reported as unregistered under a name no
  registry could ever carry.
  An unterminated `/*` is deliberately **not** a marker: a line opening a comment it never
  closes would swallow the generated block into it, leaving a file that still parses while
  rendering nothing.
  Nothing drifted — all eleven values already agreed, so this is pure gating, and a
  hand-edited hex in the bar now exits 1.

- **`Alt+C` — cd into a subdirectory — is real on both shells, after years of being advertised
  and bound by neither (#808).** `PARITY.md` listed it as `aligned` beside `Alt+Z`; #682
  established that **zsh had never bound `^[c`** and never sourced fzf's own key-bindings (the
  `FZF_ALT_C_*` exports that would have configured fzf's stock widget were deleted in v6.0.0 as
  dead config), and that `dotfiles-Windows` set only the provider and reverse-history chords.
  #682 deleted the claim rather than implementing it; this implements it.
  **It is not a second key for `Alt+Z`.** `Alt+Z` is a frecency jump to anywhere zoxide has
  seen; `Alt+C` is scoped below `$PWD` and finds directories zoxide has never visited. Different
  intents, and an operator arriving from stock fzf or PSFzf expects the latter here.
  `_fzf_cd_dir` follows the three sibling widgets exactly, including the guard: bound
  unconditionally, so it warns in Core's voice rather than piping an unset `$FD_BIN` into a
  missing fzf. `.git` is excluded for the file picker's reason — a repo's object store is
  thousands of directories nobody wants to cd into.
  **It gets its own `PARITY.md` row, not a widened `Dir jump`.** #808 predates #809, which made
  every row a single claim precisely so a row could not outgrow its needles; folding `Alt+C`
  back into `Dir jump` would recreate the shape that let `Alt+C` hide behind `Alt+Z`'s needle
  for years. The pwsh needle greps the **`Set-PsFzfOption` argument**, not the chord string:
  `Alt+c` also appears on the lazy-load stub's line, so a chord match would stay green if the
  real binding were deleted.
- **`core status --deep` — verify the COMMITTED `core/` against upstream, not just against
  HEAD (#797).** The existing Integrity row compares the **worktree** to HEAD: it catches the
  hazard operators actually hit (a hand-edit the next `make sync` clobbers) and is offline and
  instant, which is most of `core status`'s value. It cannot catch an edit that was
  **committed** — a bad `git subtree pull`, a hand-edit that got committed, a conflict resolved
  wrongly. `--deep` fetches the pinned `core_sha` and answers that half.
  **Tree OIDs, not a file-by-file diff.** `core-integrity.sh` already frames the question as
  _"the git tree object of `HEAD:core`"_, and git trees are content-addressed — so an OID
  computed in the fetched clone equals the local one exactly when the content does. No
  materialisation, no `checkout-index`, and no diff binary (#572).
  **The filter comes from the fetched commit, never from anything vendored.** #676 removed
  `core-vendor.sh` from the vendor set because a gate resolving trees in Core's object store
  cannot run in a repo that has none; reading it out of the commit just fetched sidesteps that,
  and a `core_sha` predating the allowlist carries no such file, so the comparison falls
  through to the whole tree and spans the migration with no flag day.
  **Opt-in, and never on the default path** — it is the only row that touches the network, and
  it carries a 20s ceiling. It **degrades, never errors**: offline, no git, a sha upstream will
  not serve → a stated `unverifiable` and exit 0. The one exception is a malformed `core.lock`,
  which is `broken`: a `core_sha` that is not 40 hex characters is a defect in the checkout,
  not a fact about the network, and reporting it as "could not check" would launder it.
  `--json` grows `.integrity.deep` as a **sibling** key with its own token set
  (`verified`/`differs`/`broken`/`na`/`unverifiable`), leaving `.integrity.status` untouched —
  the never-widen rule `_core_doctor_json` established. It is `null` when `--deep` was not
  asked for, so "we did not look" stays distinguishable from "we looked and it was fine".
- **`gen-theme.sh` reaches `dotfiles-MacBook`'s sketchybar palette, so the last hand-authored
  copy of the Tokyo Night values is generated (#857).** `theme/palette.toml` is meant to be the
  only place a hex is authored — the rule `CLAUDE.md` states and `audit-core.sh` §9d enforces.
  `sketchybar/colors.sh` sat outside it entirely: no `core:theme:gen` block, so §9d had never
  looked at it, held in step with Core by its own third line reading _"matched to
  core/starship + core/tmux"_. That is the construction #693 and #682 exist to end, and #679's
  own note (_"a comment is not a gate"_) was written about this very palette.
  **Nothing drifted.** All twelve values already agreed with the palette, verified before and
  after — this is pure gating, which is the good moment for it. A hand-edited hex in the bar
  now exits 1 where previously nothing anywhere read the file.
  The registry gained a third column naming the sibling repo a row's path is relative to
  (empty = Core, which is every pre-existing row), and `--fleet DIR` says where the siblings
  live — defaulting to Core's parent, the convention `gen-porting-matrix.sh` and
  `parity-check.sh` already use. `emit_sketchybar_colors` renders sketchybar's `0xAARRGGBB`
  form, with the alpha **per entry** rather than constant: the bar background is deliberately
  translucent (`0xee`) over the storm black.
  **An absent sibling is a reported skip, never a silent pass.** `--check` returns **3** and
  names the repo it could not open; §9d classifies that through `skip_env`, the way §9h and §9i
  already classify theirs, so `--strict` reads it as "clone the sibling" rather than "install a
  tool". Real drift outranks it — 3 is only returned when nothing else went wrong — and that
  precedence is pinned by a test, because a gate that reported the environment while a defect
  sat in the tree would be worse than one that reported neither.

### Changed

- **`dotfiles-Windows`' zebar palette is NOT covered by #857, and the reason is worth
  recording.** The marker grammar is `#`-comment-only —
  `^[[:space:]]*#[[:space:]]core:theme:gen …` — which every current consumer satisfies (toml,
  yml, zsh, sh, conf). CSS has no `#` comment, so `styles.css` cannot carry a marker at all.
  The issue's own scope note asked whether the **renderer** set covered both forms; the actual
  obstacle is one layer down, in the grammar that `marker_id`, `marker_indent`, preflight and
  #906's reverse scan all share. Split out rather than bolted on.

### Fixed

- **`PORTING-MATRIX.md`'s `fleet-versions` table was the one generated block that was not a
  prettier fixed point, so two gates disagreed about it (#836).** `gen-porting-matrix.sh`'s own
  header states the rule — markdown is emitted in prettier's **aligned** form because conform
  runs prettierd on save, _"so an unpadded table would be re-padded on the next save and read
  as drift"_ — and `_table` exists to do it. `render_fleet_versions` (#914) printed raw
  `printf '| %s | … |'` rows instead, bypassing it.
  The consequence was a loop, not a cosmetic wart: open `PORTING-MATRIX.md` in Core's own
  nvim, save, and prettierd re-pads the block; §9h then calls that drift; `make
  gen-porting-matrix` puts it back unpadded; prettierd re-pads it again. Each gate correct on
  its own terms. `prettier --check` now reports the file clean and `--check` is green on the
  same bytes.
  **This supersedes what #836 recorded.** That issue described "two pre-existing non-fixed-point
  spots in the hand-written prose … unrelated to the generated regions". Both prose spots are
  gone, and every remaining complaint was inside a generated block that did not exist when the
  issue was filed. Three of #836's five items had likewise been closed in passing — the
  openSUSE `uv` cell now carries its ²¹ mark, `_CORE_DOCTOR_OPTIN` is gated by §9p plus
  `test/65-functions.sh`, and `dotfiles-Debian`'s workflow no longer hard-codes a footnote
  number.
  The regression guard asserts alignment **without prettier**, which the suite cannot depend
  on: in an aligned table every row of a block renders to the same width, so one unpadded row
  shows up as a second distinct width. Counted in code points rather than bytes, because the
  packages table's superscripts would make a byte count call that table ragged the moment the
  helper is reused. Reverting the generator gives 5 distinct widths and reds.
  The fleet-versions row assertions also stop matching fixed strings: padding widths move
  whenever any value in a column changes length, so the test now asserts **cells**, which is
  what it always meant.

- **The freshness bot's `fleet-versions` job could never finish on a runner (#917).** #914 added
  a job that re-probes the recorded fleet package versions, writes
  `scripts/fleet-package-versions.tsv`, then regenerates `PORTING-MATRIX.md` from it. The
  regeneration reads the **sibling OS checkouts**, defaulting to this repo's parent directory —
  which on a CI runner is empty. Its first scheduled run probed all 16 rows successfully and
  then died:
  `gen-porting-matrix: not checked out under /home/runner/work/dotfiles-core: … !! regeneration failed`.
  The job now clones the fleet first, public/anonymous/shallow — the idiom `parity-check.yml`
  already uses — and the list comes from `scripts/os-repos.txt` rather than being spelled in the
  workflow, because that file is the one place fleet membership lives and a second copy in YAML
  is the kind that goes stale unnoticed. `update-fleet-versions.sh` gained `--fleet DIR` to pass
  it through.
  **Two smaller defects were underneath it.** The updater collapsed every non-zero exit from the
  generator into one message, discarding the split `gen-porting-matrix.sh` goes out of its way
  to make — exit **3** for "the fleet is not here" versus **2** for a structural fault — the same
  split `audit-core.sh` §9h relies on to record an absent fleet as an environment skip rather
  than a defect. And it wrote the TSV **before** regenerating, so a failed regeneration left the
  tree carrying a new TSV against a stale matrix: drift that reds §9h for the next person who
  runs it beside the fleet. The write is now staged behind a backup and rolled back if the
  matrix cannot follow it, so the two halves of one artifact move together or not at all.

## [v7.1.2] - 2026-09-07

### Fixed

- **v7.1.1 was staged and never published — this release carries its content.** The cut promoted an empty `[Unreleased]`, because #920's entries had been filed under `[v7.1.0]` by mistake and the section they should have landed in was bare. `tag-release.sh` refused to tag it: `release.yml` builds the Release body from that section, and an empty body on an immutable tag burns the version. No `v7.1.1` tag was ever created and no repo vendored it, so the number is simply skipped — the same outcome `RELEASE-RUNBOOK.md` records for v4.11.0. The two entries below are unchanged.

- **`maint-status` reported a clean listing on a box where nothing was installed (#918).** Its
  systemd arm ran `list-timers` (header + `0 timers listed` on **stdout**, exit 0) and
  `status` (`Unit … could not be found` on **stderr**, discarded by `2>/dev/null`). The one
  call that knew the unit was missing was the one whose output was thrown away, so the arm
  rendered output indistinguishable from a healthy box.
  Found on a live Proxmox node: `maint-install` had written nothing, both unit files were
  absent, `is-enabled` said `not-found`, there was no crontab entry — and `maint-status`
  looked fine. The operator reasonably believed the daily run was scheduled.
  **The bug is an asymmetry, not an oversight in one line.** `launchd` has carried
  `|| echo "not loaded"` and `cron` `|| echo "no cron entry"` all along; **systemd was the
  only arm of the three without an absence branch**, and it is the arm Debian, Fedora, Arch,
  openSUSE, Defense and Offense all take.
  It now reports **three** distinguishable states, because they fail independently and
  `list-timers` renders all of them as the same empty output: no `SCHEDULER_UNIT_DIR`
  declared (nowhere to write — #763's rule), declared but no unit file (not installed), and
  installed but not enabled (exists, will never fire). Naming only the second would have
  pointed at the wrong repair for the other two.
  The same failure family as #829, where `nvim --headless` exited 0 over a session in which
  nothing ran: a status command that cannot report absence turns an unanswered question into
  a wrong answer, and the next signal is noticing weeks later that nothing has updated.

- **A maint step whose output lacked a trailing newline swallowed the front of the next log
  record — including its `✗` (#919).** `log()` used `echo`, which emits a trailing newline
  but no **leading** one, so a record only began on a fresh line if whatever wrote last
  happened to end with one. `step()` pipes each command's raw output into `$LOG` — through
  `tee` on the tty arm, `>>` on the scheduled one — and neither can promise that. Observed
  on a live box as `Successfully updated 1 registry.2026-09-07 12:17:26  ✓ neovim: …`.
  Harmless for a `✓`. For a `✗` it moves the **only** record that anything failed out of
  column 0, where a timestamp-anchored scan and an operator's eye both miss it — and
  `step()` deliberately continues past failures with the process still exiting 0, so that
  log line is the entire error contract. **Not foreground-only**: the scheduled arm has the
  same shape, so an unattended 3am run corrupts its log with nobody watching.
  Fixed in `log()` rather than `step()`, because `step()` is not the only writer (the mise
  bump probe and the zsh-plugin loop also append) and `log()` is the one place every record
  passes through. The newline goes to the **file only** — the terminal's column is not
  knowable, and at the start of a run the log may end mid-line from a previous run while the
  terminal is fresh, so emitting to both would print a spurious blank line every time. The
  guard is conditional, asserted by a case that fails if consecutive records ever gain a
  blank line between them.

## [v7.1.0] - 2026-09-06

### Added

- **`scripts/fleet-vendor-guidance.sh` — the vendoring hint every repo prints was wrong in
  eight of nine, and one repo had been right the whole time.** When `core/` is missing or
  half-vendored, each OS repo prints a hint. Seven printed
  `git subtree add … main --squash` to create and `git subtree pull` to update. A branch is
  not the commit the fan-out pins, so `core-integrity` reports the fresh repo as **TAMPERED**
  before it has done anything wrong; `subtree pull` moves `core/` without `core.lock` and
  merges upstream's whole tree rather than the vendor set (#676). The hint fires precisely
  when someone is already repairing a broken clone, so it handed them the two commands that
  make it worse. `dotfiles-Defense` shipped the same text in a **weekly workflow** that files
  a drift issue, pointing at `git subtree pull` and a `make core-lock` target that repo does
  not define.
  **The finding is not that eight repos were wrong — it is that the fix existed and did not
  propagate.** `dotfiles-MacBook` has carried "take the RELEASED tag (never main, or
  core-integrity reports the fresh subtree as TAMPERED)" for years, and nothing read the
  other eight to notice they disagreed. Then MacBook's own hint went stale at
  `refs/tags/v4` against a v7 fleet, landing in the same TAMPERED state its warning exists to
  prevent: correct advice, defeated by a hardcoded number nothing checked.
  So the register asserts the guidance is **right** (a tag not a branch — `branch`; the
  moving major tag not a point tag — `non-major-tag`; `add` not `pull` — `subtree-pull`) and
  **current** (`stale-vN`, against a major **derived from `core.version` at run time**, so the
  day Core cuts v8 every stale `v7` hint in the fleet reports itself instead of waiting to be
  discovered). Each defect class gets its own label, because a register that says "wrong"
  without saying how is one nobody acts on.
  Two scoping decisions are load-bearing. It matches **`--prefix=core` only**: `git subtree`
  is not banned fleet-wide, and `dotfiles-Offense` vendors `offensive/companion` from
  `dotgibson/htpx`, which genuinely is a subtree whose `sync-companion.sh` runs `subtree pull`
  on purpose — flagging it would train people to ignore the gate. And it matches **commands,
  not prose**, since these repos discuss `git subtree pull` correctly and constantly; the
  discriminator is a `--prefix` naming `core`.
  Wired as `make fleet-vendor-guidance` and as an advisory §5h section of `audit-core.sh`,
  alongside the coverage, vocabulary and release-trigger registers — advisory for their
  reason, that a sibling can drift without Core changing. **Core counts its own row but not
  toward the sibling total**: it is the repo the script lives in, so it is always present, and
  a naive count would report "every hint is current" off `VENDORING.md` alone while reading no
  fleet at all — the green-because-absent result `skip_env` exists to avoid.
  Green on arrival across all ten repos, following the fleet sweep in
  dotgibson/dotfiles-Arch#158.

- **`audit-core.sh` §9p — `TOOLS_OPTIN` was the third copy of one set, and the only ungated
  one (#890, out of #836).** `PORTING-MATRIX.md`'s ²¹ marks are the human contract; Core's
  `_CORE_DOCTOR_OPTIN` is the **row-level** set, already re-derived and asserted by
  `test/65-functions.sh`; each OS repo's `TOOLS_OPTIN` carries the **cell-level** marks and
  was checked by nothing. **The miss already happened and was found by eye**: `uv` is in
  `_CORE_DOCTOR_WIRED`, `dotfiles-openSUSE` installs none and declared no `TOOLS_OPTIN`, so
  it fell back to Core's default — which does not list `uv` — and `core-doctor` rendered a
  false `✗` on every openSUSE box.
  The rule is exact, and the fleet already satisfies it: _a repo whose matrix column carries
  cell-level ²¹ must declare `TOOLS_OPTIN` as Core's row-level set **plus** those tools; a
  repo with no cell-level mark may omit it_. The "plus" is the whole set repeated, because a
  declared list **replaces** the default rather than adding to it — declaring only the delta
  would trade one false `✗` for nine, which is its own test case.
  **Blocking, unlike §9o**, and the difference is the fleet's state rather than a change of
  heart: every covered repo passes today, so it can red on a regression without reddening
  anything that exists.
  Two maps are **explicit because neither is derivable**, and both had a trap behind them.
  `Kali (apt)` and `Debian/Ubuntu` are two columns of **one repo**, so a header-to-directory
  guess would invent a `dotfiles-Kali` or drop Kali's marks. And a parenthetical in the Tool
  cell is not reliably a binary name — `jujutsu (jj)` is an alias, `op (1Password)` is a
  description — so an unknown one is **reported rather than guessed at**. The derivation also
  stops after the first table: footnote 21 carries a coverage table of its own whose first
  column is backticked tool names (`PORTING-MATRIX.md:653`), and a scan that stays armed
  sweeps `` `gping` `` in twice and invents a flag. Both traps are asserted, and both were
  live bugs in the first draft — caught by running it against the real fleet rather than
  against fixtures. Five repos, not nine: `dotfiles-MacBook`, `-Fedora`, `-Offense` and
  `-Defense` have no column, so the gate is **silent** about them rather than inventing a
  verdict for a repo the matrix cannot see.
- **`audit-core.sh` §9o — `core/` described as a `git subtree` is a checked fact now (#891,
  the gate #774 asked for).** #587 replaced the fan-out's `git subtree pull --squash` with a
  pinned fetch plus `git read-tree --prefix=core/`; #668 retired the framing from Core's docs;
  #774 swept the eight OS repos' `CLAUDE.md` by hand. This is what makes the next recurrence
  visible. The framing matters because it is what leads a reader to reach for
  `git subtree pull`, which moves `core/` but **not** `core.lock` and leaves `core-integrity`
  reporting `TAMPERED` — precisely what `VENDORING.md:154` forbids.
  **Running it once found twenty-one more sites.** #774 scoped itself to `CLAUDE.md`; the
  same stale claim is live in `README.md`, `CONTRIBUTING.md`, `SECURITY.md` and the PR
  templates across **all nine repos** — including one line in `dotfiles-Defense` that manages
  to say both, calling `core/` _"a vendored subtree, materialized by dotfiles-core's own"_.
  A hand sweep scoped to one filename missed them precisely because it was scoped to one
  filename, which is the whole argument for the gate.
  Those 21 landed as nine PRs in the same pass, so this ships **blocking** rather than
  advisory — and the flip was made against the **tree**, not the PR list: re-checked against
  every repo's `origin/main` (0 of 21 remaining, nine repos), because a repo can regain a line
  and an environment skip with no siblings cloned looks exactly like a pass. **Keyed on the claim, not the token**, and that is forced rather than fastidious: two
  `git subtree` mentions in `dotfiles-Offense` are correct — one of them a sentence arguing
  this gate's own position, the other the `offensive/companion` subtree, which genuinely is
  one — and a blanket scan would red both. Nine cases, every fixture **real text**: the
  positives lifted from the repos #774 corrected, the negatives from what replaced them.
  Stated limit, because a gate that overstates its reach is the defect it exists to prevent:
  the **prohibition** shape (`dotfiles-MacBook`'s old _"a manual `git subtree pull` is not
  supported"_) is invisible to it, since `core/` follows `subtree` there rather than being its
  subject — and separating that from a legitimately negative sentence needs semantics a line
  matcher does not have.
- **The `HAVE_*` contract is enforced caller-side now, so direction 2 is not advisory
  (#866).** `audit-core.sh` §5j direction 2 — _no OS or role repo reads a Core `HAVE_*` flag
  `PORTABILITY.md` §5 does not declare_ — **never fired in any CI**. Core's own CI checks out
  this repo alone, so it recorded an environment skip on every run (the right posture, the
  same one §5f and §5h take), which left it exercised only by a maintainer's local
  `make audit`. So an OS-repo PR could add `${HAVE_LNAV:-}` — a flag Core no longer sets —
  and merge green, with the break surfacing later as a shell function quietly not firing:
  exactly the failure #694 existed to prevent, one repo over.
  The blocker was transport. The rule has lived in `_core_have_read_hits` for a while, with
  thirteen fixtures; what a caller could not have was the **declared table**, since
  `PORTABILITY.md` is not vendored. Of the three routes #866 weighed, this takes the one it
  called the house idiom: **`scripts/gen-have-api.sh` renders §5's machine-readable half into
  `zsh/have-api.txt`**, which _is_ vendored. Vendoring the doc itself would have been a
  `core.vendor` allowlist change — which `V5-PROPOSAL.md` §4 treats as a major-version
  concern of its own — to ship 270 lines of prose the OS repos have never needed; declaring
  it in `common.sh` needed no generator but inverts _"the doc is the contract"_, which #860
  deliberately chose. So the doc stays authoritative and only the part a gate reads travels.
  **The new gate guards the twin, not the rule**: §5m fails when `have-api.txt` and §5's
  table drift, because two parsers for one table is the defect one level up from the one
  this closes — and a test asserts the generator's awk is **character-identical** to §5j's
  rather than merely equivalent, since equivalence holds right up until someone "clarifies"
  one copy. The refusal to render an **empty** contract is load-bearing in the opposite
  direction from §5j's: an empty twin would mark every downstream read undeclared and red
  nine repos at once, for a defect in Core.
  **The leg lands warning-first**, as #866's adoption note asks and as the block-duplication
  leg did: callers pin a moving major, so every OS repo sees it the moment auto-tag moves,
  including a repo with a branch in flight that predates the rule. Verified clean across all
  nine repos first — the only cross-repo read is `HAVE_ATUIN`, which §5 declares — and
  verified to fire on an injected `${HAVE_LNAV:-}`. A caller whose `core/` predates the file
  is told to sync rather than judged against an allowlist it never received.

- **`audit-core.sh` §9n — the fleet's caller pins are checked now, not remembered (#804).** The
  v5 → v6 caller sweep was **45 pins across 8 repos, done entirely by hand**, and nothing
  would have reported a repo that was missed. Two gates looked adjacent and neither covered
  it: §8a's `_core_workflow_ref_hits` is called as `. "$major"`, so its scope is **Core's own**
  `.github/workflows/`; `fleet-drift` reads each repo's recorded `core.lock` provenance, a
  different axis entirely. #736 predicted this and expected #672 to close it — #672 closed as
  _"done and now gated"_, but the gating it refers to is §8a. So the fleet half was never
  covered by anything.
  **A missed repo is worse than an ordinary stale pin**: it runs the _outgoing_ major's
  reusable workflows, and on a major that changes what `core-integrity` expects — #676 is
  exactly one — its CI reports `TAMPERED` against a tree nobody touched and its fan-out PR
  cannot merge. It is also self-healing in the **wrong** direction, staying quiet until the
  pinned workflow is deleted or diverges, so the failure surfaces long after the release that
  caused it.
  `_core_caller_pin_hits` is the third half of a check that had two: §8a reads `ref:` keys,
  §8b reads comment examples, and this reads the live `uses:` an OS repo actually executes.
  It shares the sibling matcher exactly — owner plus left boundary, so `notdotgibson/…` and
  `someone/not-dotfiles-core/…` are not judged — and **only `@v<digits>` is judged**:
  `dotfiles-MacBook` pins by SHA on purpose, and answering "which pinning style" is
  `check-modern.sh`'s job, not a second opinion here. Nine cases, and the sharpest drives all
  three helpers over one fixture to assert that a stale live caller is invisible to both
  siblings and visible only to this one — #804's gap stated as an assertion rather than as
  prose. `RELEASE-RUNBOOK.md` §2 now says the sweep is checked, and records that
  `dotfiles-Windows` stays a hand check **because** it is not in `scripts/os-repos.txt` —
  widening the gate past the fleet list would put the list and the gate in disagreement, and
  #805 is what that blind spot costs when nobody checks it.
- **`audit-core.sh` §9m — the fan-out count is a gate now, not a number five files got wrong
  (#770).** `scripts/os-repos.txt` is the canonical fleet list and its own header says so
  (_"THIS FILE IS THE ONLY EDIT"_), but nothing read it against the prose that states how many
  repos a Core change reaches. Five sites said **eight** against ~20 saying nine, and two of
  the five were Core files — so the wrong number was replicated nine ways on every sync. #668
  had found one of them a year earlier and _deliberately left it_, because correcting one of
  several inconsistent sites makes the tree no more correct. That is the argument for a gate.
  **Keyed on the CLAIM, not the number.** Three different numbers are correct here about three
  different sets — 9 Core-vendoring, 8 OS-native (including `dotfiles-Windows`, which vendors
  nothing), 11 for the whole system — so "eight" was never simply a stale nine: it is someone
  correctly counting OS repos and attaching it to the **fan-out**, which is a different set. A
  check on the bare number would red on `85-escalation.sh`'s _"eight repos rely on sudo-first"_
  (nine minus Alpine) and on #775's _"eleven defects across eight repos"_ (the lint-call
  callers) — noise, and noise is how a check teaches the fleet to ignore it. So
  `_core_fanout_count_hits` fires only where a **fan-out verb governs the count**. Measured
  against the tree: 23 such claims, and exactly the two genuine defects among them.
  **It carries one line of memory**, because that is how the `ci.yml` survivor hid — the verb
  on one comment line, `8 repos` on the next, so a line-based check read neither half as a
  claim while a hand-sweep looked straight at it. The finding is reported against the line
  holding the **number**, which is the line an author edits. `CHANGELOG*`/`V*-PROPOSAL.md` are
  excluded (a historical record is correct for when it was written), untracked files are not
  judged, and a per-line `# core:fanout-fixture` marker lets `test/90-policy-gates.sh` hold the
  wrong claims verbatim — the trap that once made `_core_make_gate_hits` report Core as the
  repo missing its own rule. Thirteen cases, and the negative ones carry as much weight as the
  positive: they are the legitimate other-set lines, copied out of the tree.

- **`blib_resolve_su --prefer TOOL` — the escalator order is not a universal fact (#867).**
  `blib_resolve_su` has resolved sudo-then-doas since it was written, which is right for eight
  repos and **wrong for `dotfiles-Alpine`**: its `os/alpine.capabilities` declares _"DOAS, NOT
  SUDO — the Alpine fact this file exists to declare"_, and says so explicitly for "the rare
  Alpine box that installs sudo as well". So adopting the helper there would have silently
  inverted a declared OS fact — and the repo kept its hand-rolled probe instead. That probe is
  `[[ "$(id -u)" -eq 0 ]]`, the arithmetic comparison an **empty** `id` output satisfies:
  demonstrated here concluding "we are root" while running as an unprivileged user, which on
  Alpine means every `apk add` runs unescalated. **A helper the fleet cannot adopt without a
  behaviour change is a helper the fleet does not adopt**, so this is the prerequisite for
  closing that gap rather than a convenience. `--prefer` puts a named tool at the front of the
  same `_blib_su_path` discipline as the defaults — absolute path, real executable, never a
  shell function — so `--prefer pkexec` works too, and a preference that is absent falls back
  rather than failing. The argument parse became a real loop in the process: it read only
  `$1`, so `--prefer doas --require` would have dropped the requirement, and an unknown flag
  now returns 2 instead of being ignored — a mistyped `--require` silently downgrading to a
  warning is the direction that hurts. Six cases in `test/85-escalation.sh`, including the
  default order itself, since eight repos depend on sudo-first and nothing else pinned it.
  `VENDORING.md`'s helper table records when to reach for it.
- **`_core_make_gate_hits` R5 — a local markdown gate must run the PINNED linter (#876).**
  The Makefile-gate guard already had four rules, and `lint-call.yml`'s `make-gates` leg
  already runs them against every caller — a skip that cannot skip, a check that cannot fail,
  a blocking CI leg with no local mirror, and a scope narrower than the gate. #873 walked
  straight past all four: six repos probed for a **global** `markdownlint-cli2` that nothing
  in their bootstrap installs, so on an ordinary box the guard fired every time and the
  target skipped — correctly, at exit 0, forever. R3 could not see it because the Makefile
  plainly spelled the tool; R1 could not, because the skip was honest. **A local mirror of a
  blocking gate that never runs is not a mirror**, and the four existing rules all judge a
  target that runs. R5 judges _which_ linter runs: an invocation must carry
  `markdownlint-cli2@` plus a version, because the gate installs `MARKDOWNLINT_VERSION` from
  the vendored `core/scripts/tool-versions.env` and a global binary is whatever npm last put
  there — so a rule that changes across a bump reds a required check against a green local
  run. Proven on the real thing in both directions: R5 fires on all six pre-#873 Makefiles,
  naming each repo's own target (`markdown`, `md`, `lint-md`), and is silent on all nine
  post-#873 plus Core — **green on arrival**. Two deliberate exclusions, both the
  prose-is-not-a-command rule `tool_runs` already applies fleet-wide: a comment naming the
  bare binary it replaced is not an invocation (every converged recipe carries one, and a
  gate that reds its own rationale gets turned off), and a _quoted_ invocation reads as prose
  — which under-checks `dotfiles-MacBook`, the one repo that writes its pin that way, and is
  pinned regardless. `test/90-policy-gates.sh` pins all of it, including the historically
  honest pair: the post-#38 Debian recipe is clean under R1–R4 **and** a finding under R5,
  which is exactly the eighteen months #873 spent invisible.

- **`audit-core.sh` §5k — the bash 3.2 floor is a gate now, not ten comments (#874).**
  `PORTABILITY.md` §1 has put the shell floor at bash 3.2 since it was written, because macOS
  ships 2007's bash and the audit matrix runs a `macos-latest` leg. **Ten** scripts here carry
  a comment saying so — `audit-core.sh`, `gen-theme.sh`, `gen-aliases.sh`, `parity-check.sh`,
  `check-modern.sh`, `nvim-reachability.sh`, `update-plugins.sh`, `lib/common.sh`,
  `lib/core-lock.sh`, `research/lib/atuin-db.sh`. Ten comments and zero checks, so the
  convention was enforced only by a CI leg that answers in seventeen minutes, on one platform
  of four, after the fact. #871 is what that costs: it added one `mapfile` call and **every**
  local gate stayed green — the line is valid syntax so §3's `bash -n` passes, ShellCheck does
  not model bash versions so §5 passes, the suite runs on bash 5 here so §10 passes — and the
  ubuntu, alpine and arch legs passed too. macOS alone failed, and took the whole behavioural
  section down with it (`pass 388 skip 17 fail 1`). §5k is four seconds and runs everywhere.
  It enforces `PORTABILITY.md` §1's banned table **entry for entry**, so the doc and the gate
  cannot disagree — the array-reading builtins, associative arrays, case-conversion expansion,
  `&>>`, `|&` and `wait -n` — and the finding names the construct, because they fail
  differently and two of them (`&>>`, which bash 3.2 parses as a control operator and so
  **backgrounds** the command, and `wait -n`, which silently waits for _all_ jobs) fail with
  no error at all. The judgment is one testable function, `_core_bash4_hits`
  (`scripts/lib/common.sh`), driven by `test/20-scanners.sh` in both directions across
  thirteen cases — the same split as the `_core_pipefail_hits` and `_core_return_trap_hits`
  scanners beside it. **Green on arrival**: 92 tracked shell files, zero findings, which is
  the property #748's ledger insists on. Three narrowings are deliberate and documented rather
  than quietly absent, because a gate that fires on working code is one someone turns off:
  comments are stripped (nine of those ten references are prose _about_ the rule, and a gate
  that reds its own documentation would not survive the week); `typeset -A` is out of scope
  because it is the **zsh** spelling and `test/65-functions.sh` alone embeds ten legitimate
  `typeset -gA` lines for a zsh child; and `|&` requires a following space, because the bare
  two-character sequence occurs five times in this tree inside awk regexes and bracket
  expressions. `PORTABILITY.md` §1 now says the table is a gate and names what it
  under-checks.

- **The README hero gif is dated against the tape that renders it (`--check-render`, #698).**
  #862 rewrote `assets/demo.tape` to film a `dotfiles-core` checkout — #698's first finding,
  that the keystone repo's hero was shot inside a `dotfiles-MacBook` tree — and the tape has
  been right ever since. **The gif was never re-rendered.** `assets/demo.gif` at HEAD is
  byte-for-byte the blob committed on 2026-07-06, two months before that rewrite: it still
  walks `~/code/dotfiles/dotfiles-MacBook` through `z dotfiles` and `core help`, commands the
  current tape does not contain. `README.md`'s `[product-screenshot]` points at that file, so
  the defect #698 was filed about is still on the front page.

  Both gates were green over it, and correctly so — §9j compares the tape to
  `assets/hero.tape.in`, §9k weighs the gif's bytes and checks it exists, and **nothing tied
  the gif to the tape**. A generated script whose OUTPUT nobody dates is generated in name
  only: the property `assets/README.md` advertises — "re-run the command after any prompt or
  tooling change and the hero updates" — was the one thing neither gate checked.
  `gen-hero-tape.sh --check-render` (`make check-hero-render`) now checks it, and names both
  ends: `assets/demo.gif is STALE — rendered 51b691b (2026-07-06), but assets/demo.tape was
  rewritten later 202d632 (2026-09-04)`.

  **Git history is the clock, not mtime** — mtime does not survive a clone, so on a fresh CI
  checkout every hero would date to the second it was written. The audit job already takes
  `fetch-depth: 0`, and a tree without usable history SKIPS LOUDLY (exit 3) instead of passing
  green because the evidence was absent, which is #821's standing lesson. The working tree
  outranks history in both directions: an uncommitted gif was just rendered here and passes,
  while a modified tape beside a clean gif is exactly the defect and fails.

  **Deliberately not wired into `audit-core.sh` yet.** The check is correct and red today, and
  greening it needs `vhs` on a host matching the row — so landing it as §9l is a one-block
  follow-up once `assets/demo.gif` is re-rendered, rather than blocking every unrelated
  `make sync` in the meantime.

### Changed

- **`PARITY.md` gives every claim its own row, so the coverage gate that was row-level is now
  claim-level (#809, out of #682/#807).** `parity-check.sh` proved that every `aligned` row
  had a needle. It did not prove that every claim _inside_ a row did — and a row whose cells
  named several triggers was not forced to carry several needles. **That is exactly how
  `Alt+C` survived**: `PARITY.md` claimed `Alt+Z` _and_ `Alt+C` while the needle tested only
  `Alt+Z`, and the gate ran green for years. #807 removed the false claim; the mechanism that
  let a row outgrow its needles was untouched.
  **Fixed by moving the table, not the gate.** Word nav becomes two rows, and each utility
  function and fuzzy-git verb becomes its own row — so row-level and claim-level coincide and
  the existing one-to-one gate reaches every claim with **no new machinery**. 20 aligned rows
  became 29; `CHECKS` row-keys move with them.
  **The rejected alternative is recorded, because it looks like the obvious one.** #809
  proposed declaring a claim **count** per row (`<!-- claims:2 -->`) and asserting it against
  the needle count, and called it the option that "catches the widening case exactly". It does
  not: the count only fires if whoever widens the cell also bumps it. Widen it and leave the
  number alone — which is precisely what the `Alt+C` author did with the needle — and the gate
  stays green. It gates count-vs-needles, not widening. Splitting rows instead makes the
  natural editing act, _add a row_, the act that is already gated.
  Still ungated, and now said plainly in both the file and the script instead of deferred to
  an issue: a cell that grows a second trigger **in place**. Nothing short of a
  machine-readable claim list catches that, and `PARITY.md` is written for people first — what
  changed is that there is no longer a multi-claim row there to imitate.
  Two rows keep several checks and are not multi-claim rows: **History search** and
  **Maintenance**, where _one_ claim needs several pieces of evidence. The distinction is now
  written down where the row-key convention is defined.
  `90-policy-gates.sh`'s parity fixtures re-anchor from `Word nav` (a row this change splits)
  onto `Autosuggest toggle`. A fixture whose anchor stops matching inserts nothing, leaves the
  gate green, and passes every negative case for the wrong reason — so the anchor deliberately
  sits on a row with no reason to move.

### Fixed

- **The maint runner's stdin-discipline claim counted one site and there were two, and three
  network steps had no ceiling at all (#899, out of #820 F1/F4).** `maint/dotfiles-maint.sh`
  is a file whose comments are its contract, and one of them said the `mise outdated` probe
  was "the one command in the run that inherits the caller's stdin". It never was: the
  zsh-plugin loop is not a `step()` call either, and its `git fetch`/`git pull` put **stdout
  and stderr into `$LOG`** — invisible _and_ blocking, which the file itself calls the worst
  shape available.
  **The repair is not another `</dev/null`.** git asks for credentials on `/dev/tty`, not
  stdin, so an EOF leaves the prompt exactly where it was. `export GIT_TERMINAL_PROMPT=0` is
  what actually answers it, and it is set for the whole runner rather than per call site
  because the git invocations are not all ours — TPM shells out to git for every plugin it
  clones. Left honest rather than half-fixed: an SSH remote whose key wants a passphrase
  prompts through **ssh**, which that variable does not reach; the new ceiling bounds it.
  **F4 is a risk, and it is treated as one.** `step()`'s tty arm pipes through `tee`, which
  returns only when _every_ writer closes the pipe — so a step leaving a background process
  on stdout blocks `maint-run` after its own work is done, in the very command the tty arm
  exists to stop looking wedged. Nobody has reproduced a specific step leaking the fd, so the
  fix is a ceiling rather than a redesign of the mirror: `_to` on `brew cleanup` and the two
  TPM steps (the likeliest to leave a tmux server holding the pipe), plus new
  `MAINT_GIT_TIMEOUT` and `MAINT_TPM_TIMEOUT` knobs.
  **The new test asserts an inventory in both directions, not three spot checks.** It derives
  the set of `step()` calls with no ceiling and compares it to the set allowed to have none —
  so a fourth unwrapped network step fails, and wrapping a listed one fails too. The four that
  stay unbounded are declared with reasons: byte-compilation is local CPU, and `system:
  refresh`/`upgrade`/`cleanup` are privileged package-manager **transactions**, where a
  ceiling would trade a slow run for a half-configured box. Neither finding is reproducible in
  the suite — F1's live case needs a remote demanding credentials, F4's needs a step that
  actually leaks the fd — so the assertions are textual, and say so.
- **`audit-core.sh` §1c walked other sessions' worktrees, so `make audit` reported 1002
  findings about files no commit here owns (#905).** `_core_claude_untracked_hits` answers
  "is a file sitting under `.claude/` that git will never ship" by walking the filesystem —
  it has to, because its whole subject is the file `git status` refuses to mention. Claude
  Code parks a full checkout at `.claude/worktrees/<name>/`, so the walk descended into
  every other session's tree and reported all of it: `pass 431 skip 1 fail 1004`, of which
  **1002 were other people's worktrees** and none were about the tree under test.
  **This reds only where it is required to be green.** CI checks out the repo alone and has
  no worktrees, so the gate passed on all four platforms while being unusable on a
  maintainer's machine — the one place `RELEASE-RUNBOOK.md` §1.1 step 0 demands a green
  `make audit` before a tag. The remedy each finding printed ("negate it in `.gitignore`")
  was wrong twice over: those files are already tracked at their real path, and nothing in
  this checkout can change a verdict about another one.
  `_core_nested_worktrees` asks **git**, not the filesystem — `git worktree list
  --porcelain` is the registry git maintains itself, so a vendored `core/` or a stray
  directory cannot be mistaken for a checkout — and §1c `-prune`s what it names. Pruning
  rather than filtering afterwards is the point: the walk spends a `git check-ignore` per
  file, so descending into a worktree bought a thousand subprocesses to produce a thousand
  wrong answers (3.1s → 0.02s on the real tree).
  **Not `_audit_ls`, which is how #906 fixed the same blind spot one function over.** That
  scan could switch to git-aware discovery because it hunts shippable consumers; this one
  cannot, because every git-derived listing returns nothing for an ignored file and would
  turn the gate green by seeing less. The two halves of #905 needed opposite fixes.
  The behavioral cases assert **both directions against the same tree**: a hidden file
  inside the nested worktree is not a finding, and the host's own hidden file still is —
  so the cheap wrong answer (stop walking `.claude/`) fails rather than passing quietly.

- **`gen-theme.sh`'s reverse scan walked the filesystem, so it audited other repositories
  (found while auditing #904, never filed).** `preflight()`'s reverse half — the one that
  catches a `core:theme:gen` marker the registry does not know about — discovered files with
  `grep -r . --include=…`, excluding only `.git/` and `scripts/`. A filesystem walk does not
  consult `.gitignore`, so it descended into `.claude/worktrees/`, where Claude Code parks a
  full checkout per session: **57 phantom failures against a tracked tree with no drift at
  all**, on any box with a worktree present.
  The failure mode is the reason this is a `fix` and not a tidy-up. `make audit` printed
  `gen-theme.sh --check could not run (exit 2) — the drift gate checked NOTHING this run`
  and `the real tree has drifted — run: make gen-theme` **together**, and the second is
  actively harmful advice: the tree had not drifted, and regenerating consumers from a scan
  polluted by unrelated checkouts is worse than the gate not running at all.
  The primitive was already here and the comment above the scan already **claimed** it —
  "_audit_ls-style discovery so an UNTRACKED consumer about to be committed is caught too".
  `_audit_ls` is `git ls-files` plus `git ls-files --others --exclude-standard`, which keeps
  exactly the untracked-consumer property that motivates the scan while inheriting git's
  exclusions (`.claude/*` is ignored). The code was imitating its own comment.
  Note what this is **not**: a switch to plain `git ls-files`, which lists only TRACKED files
  and would silently drop that property — trading a loud wrong answer for a quiet one. The
  new `_theme_scan_files` therefore keeps a filesystem fallback, and that fallback is **not**
  belt-and-braces: `scripts/test/40-gen-theme-aliases.sh` builds `$SANDBOX/themerepo` by hand
  with no `git init`, so git-only discovery would enumerate zero files there and report
  success — coverage loss reading as health, the exact failure this preflight exists to end.
  The git path is taken only when the work-tree root **is** the directory being scanned, so a
  fixture under a `$TMPDIR` that happens to sit inside another repo cannot inherit its list.
  `audit-core.sh:1602` is the only other recursive walk in the gate scripts and does **not**
  share the blind spot — it targets `$HERE/zsh`, a tracked subdirectory, not `.`.

- **Two openSUSE claims in `PORTING-MATRIX.md`'s footnotes, from the
  `/os-package-availability` routine (dotfiles-openSUSE#164).** Both are footnote prose, not
  matrix cells, so nothing generated moved and no `make gen-porting-matrix` run is implied.
  Both were re-verified against OBS's anonymous API before editing — it answers on **binary**
  package names, which is what `zypper in` matches, so it is the index that decides these:
  `.../_repository?binary=<name>`, returning a `<binary filename="…rpm" size="…"/>` on a hit
  and a zero-size stub on a miss.
  **Footnote ⁵ — the tree-sitter shared library is `libtree-sitter0_26`, not
  `tree-sitter0_26`.** `binary=tree-sitter0_26` resolves on **none** of the three openSUSE
  targets (Factory, and the Backports ∪ SLFO unions behind Leap 16.0 and 16.1);
  `binary=libtree-sitter0_26` resolves on all three, at 0.26.8. Nothing installs the library,
  so nothing was broken — but that footnote exists **precisely** to stop the next reader
  reaching for a wrong name, with the dotfiles-openSUSE#113 autopsy (`tree-sitter-cli`, the
  Arch/Alpine split name, cargo-built on every box for want of the right one) two sentences
  above it. A signpost that hands the reader the same class of wrong name it is warning about
  is worse than no signpost. The same word was wrong in `dotfiles-openSUSE`'s own
  `install/packages.txt` comment, fixed there in the same pass.
  **Footnote ¹⁰ — difftastic's `openSUSE` is Tumbleweed-only.** `binary=difftastic` resolves
  on `openSUSE:Factory` and on **none** of the four Leap 16 sources (Backports SLE-16.0 and
  SLE-16.1, SLFO 1.2 and 1.3), so on Leap the documented route is the footnote's own
  `cargo install difftastic`, not `zypper`. The **cell** is right as it stands — the column is
  Tumbleweed-named by the convention footnote ¹⁸ states — and the footnote is where the
  qualification belongs; its neighbour ²⁴ already does exactly this for lnav, which is
  Tumbleweed-only for the same reason and correctly labelled.

- **Two silent-failure shapes in the gate scripts, from #820's shell review (F2, F3).** Both
  reproduced before fixing, because a report is a claim until it is run.
  **F2 — `gen-theme.sh`'s PARITY.md style guard anchored at column 0.** CommonMark allows one
  to three leading spaces on a table row, so indenting PARITY.md's Theme row made
  `grep -qE '^\| (Theme|FZF palette) '` go false — and because the block only fires _"when
  PARITY.md exists AND names a style"_, the cross-repo style contract **stopped being checked
  with `gen-theme --check` still green**. Silent-disable, not a false alarm, which is the
  worse direction. It is exactly the bug #682 fixed in `parity-check.sh`'s own row parser, in
  a sibling that did not get the memo. Four cases now pin both directions: 0–3 spaces is a
  row, four is an indented code block and still ignored.
  **F3 — `parity-check.sh` parsed every pipe table in the file.** It took `cap = $2` and
  `status = $(NF - 1)` from any row and skipped only separators, so tabulating PARITY.md's
  status vocabulary — prose today, valid Markdown, passes markdownlint — would parse
  `aligned` as a capability. Reproduced: the old parser reported ``row `aligned` has status
  `the` ``, on a **blocking, deliberately un-scope-guarded** gate, with a message pointing
  nowhere near the cause. The header now **arms** the table rather than being skipped: a
  table whose first column is not `Capability` is not a contract table.
  Worth recording that the first fix for F3 **introduced a second bug of the same class** —
  making a 4-space line clear the table state dropped every row after it, silently reducing
  coverage. The existing case 7 caught it, which is the argument for pinning both directions
  of a bound rather than only the one you are fixing.

- **Five doc-consistency findings from #811's sweep, verified live before fixing.** The
  routine reported nine; four had already been closed by work since (#885 took the
  `tree-sitter-cli` hedge, the Gentoo `ouch` prose is past-tense and correct, and the
  generated package-manager table self-corrected once #686 made it render from
  `os/*.capabilities`). These five were still true:
  **D7** — `PORTING-MATRIX.md`'s footnote 35 said Fedora's refresh is `dnf check-update`
  while the **generated cell** two hundred lines above it and `fedora.capabilities` both say
  `sudo dnf check-update`. The two halves of one file disagreed, which is the shape that
  becomes possible once half a file is generated and half is not.
  **D8** — footnote 37 explains at length why Gentoo's `count-pending` is a real resolve
  rather than `eix -u`, and never says what the cell **is**: `gentoo-pkg-pending`, a wrapper
  `dotfiles-Gentoo` ships. It is the one row whose declared value is a script rather than an
  invocation, because the `-1` sentinel cannot be expressed as a pipeline.
  **D5** — `PORTING-MATRIX.md` called Offense _"the one repo that isn't stamped from
  Fedora"_ while two other sites in the same file correctly say Offense **and** macOS.
  **D4** — `ARCHITECTURE.md`'s repo table gave `dotfiles-Offense` an _"apt OS layer"_. It has
  no `os/` directory at all; it is a pure role layer taking its OS band from
  `dotfiles-Debian`.
  **D9** — `core.vendor`'s same-repo line citations had rotted. The report named two; there
  were **four** — `zsh/30-functions.zsh:765` (actually `:1224`), `zsh/02-capabilities.zsh:114`
  (`:126`), `zsh/55-maint.zsh:488,528` (`:462,503`) and `zsh/60-update.zsh:762` (`:526`). Paths
  are what `audit-core.sh` §1e enforces, and every path was right; the line numbers are
  checked by nobody, which is why they drift.

- **Minted tokens carried the installation's full grant set; every consumer scopes its verbs
  now (#830).** `repositories:` bounds **where** a token works and `permission-*` bounds
  **what** it may do there — independent axes, and only the first was ever set. So the
  `notify-web` dispatch held a token that could rewrite `dotfiles-web`'s workflows in order
  to `POST` one `repository_dispatch`. All five mint steps are narrowed to what their job
  actually calls:
  `notify-web-call.yml` and `notify-web.yml` take **`contents: write`** and nothing else —
  that is precisely what `POST /repos/…/dispatches` needs. `freshness.yml`'s two mints take
  **`contents` + `pull-requests`**: they push a bump branch and open its PR, and they set
  neither `owner:` nor `repositories:`, which already scopes them to this repository.
  `sync-fanout.yml` takes **`contents` + `pull-requests` + `workflows`**, and keeps its
  deliberately unbounded reach — the install list is the one place scope lives, and a second
  copy of `scripts/os-repos.txt` there would drift and 403 a newly-added repo.
  **`workflows: write` is the interesting one.** `sync-fanout` genuinely needs it: a sync
  branch can carry `.github/workflows/*` pin moves and GitHub refuses the _whole_ push
  without it. `freshness.yml` deliberately does **not** take it — a pin bump touches `zsh/`
  and `nvim/lazy-lock.json`, never workflows, so if that ever changes the push fails loudly
  rather than the token having quietly been able to rewrite CI all along. That asymmetry is
  the point of scoping rather than pasting one block everywhere.
  **Under-scoping fails loudly**, which is the failure mode to prefer here: a missing verb
  is a 403 at the call site, never a silent downgrade. `GITHUB-APP-AUTH.md`'s two
  known-gaps bullets said the opposite and are replaced by a per-consumer table; the
  new-consumer template already told newcomers to scope, so it needed no change — it was
  the existing consumers that had not caught up.

- **`PORTING-MATRIX.md`: the openSUSE `uv` cell asserted a name for a package the repo does not
  install, and the file was not a prettier fixed point (#836).** Two of the five findings that
  issue parked while wiring the generator.
  The `uv` row's openSUSE cell names `python3-uv` as an asserted literal in `PKG_ROWS`, but
  `dotfiles-openSUSE/install/packages.txt` carries no `uv` at all — Arch, Alpine and Gentoo do
  install theirs. So the cell now carries **²¹ ("available, not installed")**, which is the
  convention the matrix already has for exactly this, and footnote 30 says so rather than
  leaving the reader to infer it from a name that reads like an install. The derivation check
  in `test/65-functions.sh` still passes because ²¹ here is **cell-level**, not row-level, and
  a cell-level case belongs to the repo whose cell it is — the rule that array's own comment
  states.
  And the file is now a **prettier fixed point**, which it was not on `main`. That is not
  cosmetic: Core's nvim formats markdown with prettierd on save, so anyone who opened this file
  got a surprise 19-line reformat mixed into their diff — the mechanism that let the desktop
  `PARITY.md` pair drift 3.5 KB apart in #693. Two of the three spots were **multi-line code
  spans inside indented list items**, where prettier's de-indent silently changes what the span
  contains; both are rewritten to single-line spans, so the fix removes the ambiguity rather
  than accepting a reflow of the rendered text. The third was table padding around `✔`, now
  accepted. `gen-porting-matrix.sh --check` and `prettier --check` are both green, and the
  generator reproduces prettier's padding exactly — so the two cannot fight on the next
  regeneration.
- **`theme/palette.toml` said nobody consumes it; `dotfiles-Windows` has since 2026-08-31
  (#798).** The file's header and `audit-core.sh`'s `META_ALLOWLIST` comment both justified
  keeping it out of the shipped set with _"nothing symlinks it and no OS repo reads it out of
  `core/`"_. That premise no longer holds: dotgibson/dotfiles-Windows#229 vendors **this
  file** — `theme-sync.ps1` copies it beside a `theme/.core-ref` pinning the Core commit, CI
  hash-gates the pair (`tests/Assert-ThemeParity.ps1`), and its own `gen-theme.ps1` renders
  nine blocks across `powershell/core/` and `psmux/` from it. **Not** added to
  `core.manifest`, which is what the issue asked about and offered to be argued out of: the
  manifest is the set `sync-core.sh` materializes into each OS repo's `core/`, so a row there
  would ship a generation-time input into nine trees where nothing reads it, in order to
  describe a dependency held by the **one repo that has no `core/` at all**. That makes the
  manifest less true, not more. The dependency is recorded where it can be acted on instead —
  in the file's own header and the allowlist comment, both of which now say plainly that
  moving or renaming the path **breaks a downstream CI gate**, which is a fleet contract
  change and not a local refactor. `desktop/PARITY.shared.md` is the same shape and the
  precedent. (Checked while here: Windows' pin `a85622e` is current — `theme/palette.toml`
  has not moved since.)
- **`PARITY.md`'s accent `gap` was right but imprecise (#798).** pwsh is no longer missing the
  _primitive_: `Get-DotAccentSpec` (dotgibson/dotfiles-Windows#229) is generated from this
  same palette — truecolor tier keyed on `$COLORTERM` exactly as `zsh/05-ui.zsh` does, both
  raw-SGR and bare-spec forms mirroring Core's two rendering paths, and the 256-colour
  fallbacks carried verbatim including their deliberate SGR-vs-spec disagreement. **Nothing
  consumes it yet**, so the row stays a `gap` — this file's bar for `aligned` is that both
  shells actually _render_ with the capability, not that both could. Promoting it would mean
  a needle proving the function _exists_, which is the certifies-less-than-it-looks-like
  shape that section exists to stop. What closes the row is a pwsh consumer, not another
  assertion here; the note now says which.
- **`new-os-repo.sh`'s pin floor was v4.1.0 and should have been v4.15.1 — the scaffold and
  its own recipe disagreed (#851).** The floor existed for the `repos:` footer the recovery
  verdict reads, which arrived in v4.1.0. But the scaffold **materializes** `core/`
  (`core_vendor_materialize` — a plain tree with no subtree metadata), and releases v4.1.0
  through v4.15.0 sync with `git subtree pull --squash`, which on such a tree dies with
  `fatal: can't squash-merge: 'core' was never added` — **reproduced**, not inferred. So on
  every pin in that range the registration command the scaffold **itself prints** could never
  stamp `core.lock`. v4.15.1 is the first release whose `sync-core.sh` materializes
  (`_sync_materialize_core`, _"replaces `git subtree pull --squash`"_); v4.15.0 still pulls —
  confirmed by reading both tags. The constant is renamed `_footer_floor` → `_pin_floor`,
  since it now encodes two constraints and the newer one binds, and the refusal message names
  **the mechanism** rather than the footer: the old wording was true of v4.0.2 and false of
  v4.10.0, and a refusal that misdiagnoses itself sends the reader to fix the wrong thing.
  `v4.10.0` accordingly **moves sides** in `test/35-new-os-repo.sh`'s F7c lists, from accepted
  to refused, which is the regression the case now pins. The floor is restated in `--help`,
  the two stale in-script references, and the three recipe copies (`ARCHITECTURE.md`,
  `VENDORING.md`, `PORTING-MATRIX.md`). The v7.0.0 entry's "since v4.1.0" line is **left
  alone**: it was true when written, and the historical record is not the place to fix a
  floor.
- **Two generated claims in the scaffold overstated what they describe (#851).** The
  generated README said `test.yml` "runs on every push"; its filter is
  `branches: [main, master]`, so a feature-branch push with no PR open runs **nothing** — it
  now says default-branch pushes and pull requests, and names the filter. And the generated
  `test/check-links.sh` header said it "needs only bash", while its mise-seed assertion shells
  out to `git hash-object` and the body uses `find`, `ls`, `readlink`, `cksum`, `awk`, `sort`
  and `stat`. Both are true of any runner that could have cloned the repo, which is the point
  worth making — so the header now says that, instead of a portability claim that is not quite
  true.
- **`core help` understated `core-whatsnew`'s interface — one of its two flags (#806).**
  The verb takes `--full` **and** `--all` (`_core_usage` and `zsh/completions/_core-whatsnew`
  both say so), but the cheat sheet's row keyed it `core-whatsnew [--full]` and the front
  door's dispatch comment did the same. `aliases.md`'s row was the site the issue named, and
  it is already right — #834 made that table _generated_ from the `_core_help` call, which
  carries both flags — so the hand-written surfaces were the ones left behind, which is the
  argument for generating them in the first place. **The flags moved to the description, not
  into the key**, on purpose: `_core_help_render` sizes its key column to the widest key, so
  spelling both out there would have shifted every row on the sheet eight columns right to
  document one verb. The index already elides flags this way (`core-status`, whose real usage
  takes `[--json]`), and the description now names both — strictly more than the key said.
- **`PORTING-MATRIX.md` footnote 5: `tree-sitter-cli` is maintainer-needed on Gentoo, and the
  arch claim was narrower than the truth (#780).** The footnote closes with its own standing
  instruction — _"re-query this row on every stamp"_ — and this is that re-query, re-confirmed
  against the live `.json` endpoint on 2026-09-06. `dev-util/tree-sitter-cli`'s `metadata.xml`
  carries **no `<maintainer>` element at all**; availability is unchanged — 0.26.11 is still
  stable and still clears the ≥ 0.26.1 floor — but orphaning is what precedes a treeclean, and
  `dotfiles-Gentoo` already carries exactly this hedge on `w3m` and `lnav`. And "stable on
  amd64" understated it: the keyword line is
  `amd64 arm arm64 ~loong ~mips ppc ppc64 ~riscv ~s390 ~sparc x86`, so it reads as an
  amd64-only guarantee while `dotfiles-Gentoo` is tightening exactly what it claims per-arch.
  Two things added beyond the report: **0.26.12 exists but is `~`-keyworded on every arch**,
  so a future reader does not "update" the claim to a version nothing has stabilised; and the
  warning that `packages.gentoo.org`'s rendered arch table is unreliable — it reported
  `app-shells/starship` as having no stable amd64 keyword where the ebuild says
  `KEYWORDS="amd64 arm64"`. The `dotfiles-Gentoo` half is already done
  (dotfiles-Gentoo#145), and its `packages.txt` comment points **here** for this half,
  because `core/` is vendored read-only there and the same edit made in the OS repo is
  overwritten on the next `make sync`.
- **The recovery runbook's caller-discovery grep could not see Core's own caller (#832).**
  `GITHUB-APP-AUTH.md`'s Recovery section — the incident path — tells the operator to
  **derive** the caller list rather than trust a written one, and then handed them
  `grep -rn 'notify-web-call.yml@' ../dotfiles-*/.github/workflows/`, which matches only the
  **remote** `uses:` form. Core's own caller is **local**: `release.yml` reads
  `uses: ./.github/workflows/notify-web-call.yml`, no `@`. Step 6 then says to use step 5's
  derived list, so an operator following the procedure omitted Core's `release.yml` mapping
  and the release-path dispatch lost its restored fallback the moment step 7 disabled the
  App. **This was a defect in a fix**: the "derive it, do not freeze it" instruction was
  itself added to close an earlier review finding, so the derivation was made _authoritative_
  before it was made _correct_ — worse than the frozen list it replaced, because the next
  step instructs the operator to trust it. Both commands now anchor on `^\s*uses:` and match
  either form (which also skips the reusable's own documentation comment, not a caller), and
  the step-2 visibility grep is held to the same standard. **Both commands are plain POSIX
  BRE with two `-e` patterns, not one `-E` alternation**: the first draft used the
  alternation and it did not match under **busybox grep**, which the Alpine audit leg caught
  — and Alpine is a machine in this fleet, so it is a box someone could be running this
  recovery from. A recovery command that works on the maintainer's laptop and not on Alpine
  is the same class of defect as one that cannot see Core's own caller. **A derivation nothing exercises
  is a frozen list that looks live**, so `test/90-policy-gates.sh` now reads the patterns
  _out of the runbook_ and runs them against Core's own tree, asserting they find the caller
  that is actually there — with Core's local caller asserted separately, so the check cannot
  pass vacuously if that caller ever goes away. Verified: the old pattern fails it.
- **`GITHUB-APP-MIGRATION.md`'s permission-status pointer led to a section that did not hold
  it (#832).** The frozen record defers _"whether that is still true"_ about verb scope to
  _What the fleet runs today_ — a section covering **repository** scope only, while the live
  statement that consumers still inherit the installation's full grant set sat two sections
  away under _Adding a new consumer_. A reader following the deferral could not determine
  whether the historical limitation still applied, which is the one thing the deferral exists
  to let them do. Fixed at the target rather than the pointer: _What the fleet runs today_
  now carries **"Neither shape scopes verbs"** — the dimension the migration did not narrow,
  still true, still tracked as #830 — so the section that claims to describe today stops
  omitting it.
- **Word nav's pwsh half stops being a skip — the gate's last unasserted row (#849).**
  `scripts/parity-check.sh` carried two `-` sentinels, both on **Word nav**: pwsh got
  `Ctrl+←/→` from a PSReadLine **default**, so there was no string to grep and the check
  asserted Core's half and _reported_ pwsh's rather than inventing a needle that could not
  fail. dotgibson/dotfiles-Windows#238 binds the chords explicitly, so both halves are now
  real assertions — `count:2:-Key Ctrl+RightArrow -Function NextWord` and its `Ctrl+LeftArrow`
  / `BackwardWord` mirror. **`count:2` is the point**, not decoration: a bare `-Key` under
  `-EditMode Vi` binds the **Insert** table only, so a single binding would leave `vicmd`
  resting on the very default the upstream fix exists to stop depending on — the mirror of
  Core's own `bindkey -M viins` + `bindkey -M vicmd` pairs. pwsh binds `NextWord`, **not**
  `ForwardWord`, and that is not drift: PSReadLine's `ForwardWord` moves to the _end_ of the
  current word while `NextWord` moves to the _start_ of the next one, which is what zsh's
  `forward-word` does. The row stays honestly `aligned`; only the function _name_ differs.
  With its only user gone, **the sentinel machinery is retired with it** — the `pneedle == "-"`
  branch, the `UNASSERTED` counter and its qualified summary, `_core_parity_verdict`'s
  `ok-defaults` verdict and §9f's render arm for it. A verdict no run can return is a claim no
  test can hold to account. `skip_note` itself stays: the NOTE skip class has live callers in
  `gen-hero-tape.sh` and the bench gate, and `test/36-bootstrap-lib.sh`'s binding assertion
  now points at one of those instead of the §9f call site it used to guard. The Windows-present
  case in `test/90-policy-gates.sh` inverts accordingly: it now proves the run asserts **every**
  pwsh half and skips none, where it used to prove it refused to certify two.
- **The fleet's repo count contradicted itself — five sites said eight, the manifest says nine
  (#770).** `CODEOWNERS:1`, `audit-core.sh`, `.github/workflows/ci.yml` and
  `nvim/.../claudecode-nvim.lua` all described the fan-out set and were off by one
  (`sync-core.sh:293`, the fifth, had already been corrected). Two of them are Core files, so
  the wrong number reached nine repos on every sync. Fixed, and **the phrasing with them**:
  the fan-out claims now read _"the nine **Core-vendoring** repos"_ rather than _"nine OS
  repos"_, which is wrong in kind and not merely in count — two of the nine (`dotfiles-Offense`
  and `dotfiles-Defense`) are **Role** repos, and that ambiguity is exactly what made the drift
  self-renewing, since both numbers are right about something and the prose rarely said which.
  `PORTING-MATRIX.md` already modelled the phrasing; it is now the fleet's. §9m above keeps it.
- **`check-links.sh` verified `loader.zsh` and none of the modules it loads (#854).** The gate
  asserted seven Core-owned links, including `.config/zsh/loader.zsh`, and — since #853 —
  that each resolves to the _right_ file. But `blib_link_core` links the **whole** directory
  (`for f in "$dotfiles"/core/zsh/*.zsh`), and the loader then globs `NN-*.zsh` in the
  destination. So a bootstrap that wired `loader.zsh` and **none of the fragments** passed
  with the loader having nothing to load — a shell that starts clean and is configured with
  none of Core, certified as a healthy graph. `scripts/test-core.sh` already treats the
  complete flat set as load-bearing, so the contract existed; the gate just did not check it.
  **Derived, not listed**, and from the repo being checked rather than from Core's own tree:
  a hardcoded list drifts every time a module is added — the argument the loader's own glob
  and `test-core.sh`'s fragment glob already make — and the vendored `core/zsh` is right
  there, which is what `blib_link_core` itself reads. An **empty** derivation is a finding in
  its own right (exit 2, naming "nothing to load") rather than a quiet pass, because vacuous
  is the state this closes. Five cases, and the fake bootstrap in the suite was **itself an
  example of the incomplete graph** — it wired `loader.zsh` alone, and now runs
  `blib_link_core`'s loop verbatim so the stub cannot drift from the linker it stands in for.
  Verified against the fleet: `dotfiles-Fedora`, `-Offense` and `-Defense` each go from 7
  links checked to **21, fourteen of them derived fragments**, all green.

- **A linked-worktree OS repo was classified as "not cloned", and under `--strict` that skip
  was exit 1 (#850).** `sync-core.sh` asked "is this a clone?" with `-d "$path/.git"` at three
  sites — the staleness pre-flight, the parallel prefetch loop and the per-repo fan-out. A
  linked worktree (and a submodule checkout) has a `.git` **file**, not a directory, so a
  perfectly good target was skipped; once `--strict` (#848) turned a skip into a failure, a
  targeted sync over a worktree checkout did not merely under-report, it **refused**. The
  repository's established form is `-e`, and `resolve_repo_dir` — the helper every one of
  these call sites goes through first — already carries the comment explaining why. Swept the
  other three sites that ask the same question the same wrong way rather than fixing only the
  two the report named: `audit-core.sh`'s secret-scan policy adoption and its os.capabilities
  fleet coverage, and `scripts/fleet-coverage.sh`'s row loop, each of which would silently drop
  a worktree sibling out of a fleet count. There is now no `-d "$…/.git"` left in `scripts/`.
  `test/32-sync-core.sh` covers a real `git worktree add` target against `--strict`, asserting
  both that the run exits 0 and that "not cloned" never appears — verified red against the
  pre-fix script, which reports exactly the symptom in the report
  (`– dotfiles-Worktree (not cloned at …)`, `rc=1`).
- **The maint job's neovim step reported ✓ over a session in which nothing ran (#829).**
  `nvim --headless` exits **0** when a `-c` command fails — the error goes to stderr and the
  process still succeeds — so `step()` read a 0 and logged a green tick for a run that had
  updated no plugins, no parsers and no registry. `step()` was not at fault:
  `rc=${PIPESTATUS[0]}` is the right status to read; the problem was that the status carried
  no information about whether the commands ran. On an Ubuntu 24.04 box whose apt `nvim` was
  0.9.5, the config aborted at load on a 0.11+ option, `lazy.nvim` therefore never loaded,
  `:Lazy! sync` did not exist — and the step had been green for as long as the editor had been
  broken. It surfaced only because a stderr traceback happened to land in a terminal someone
  was reading; under the systemd timer, which is the designed mode, nothing would ever have
  shown it. **Every arm is now a `pcall` that records its failure, and a final `-c` turns a
  non-empty record into a real exit status with `:cq`** — the documented way to make nvim exit
  non-zero. The sentinel is fail-**closed**: an unset record means the setup `-c` itself never
  ran, which is the same false green in a smaller box, so that counts as a failure too.
  Reaches every OS repo that vendors Core, on every box, whatever the cause — a config error,
  a missing plugin, a renamed command all produced the identical false ✓.
- **`MasonUpdate` had never actually run in that step (#829).** mason.nvim is a _dependency_ of
  nvim-lspconfig / conform / nvim-lint, every one of which loads on a buffer event that never
  fires in a headless session — so `:MasonUpdate` did not exist there and `+silent! MasonUpdate`
  swallowed the `E492` on every single run since the step was written. Found while making the
  arms loud: with the failure recorded instead of silenced, the arm reds immediately. The step
  now `require("mason")` first, pulling the plugin in through lazy's require shim so the command
  exists; a live run confirms `Successfully updated 1 registry`. Same class as the `:TSUpdateSync`
  note already in that block — a `silent!` that outlived the command it was protecting.
  `test/73-maint-runner.sh` covers both directions against the **shipped** argv (extracted by
  sourcing the real step invocation with `nvim` stubbed, so a hand-written copy cannot drift):
  every arm runnable → 0, the `:Lazy` command absent → non-zero.

## [v7.0.0] - 2026-09-04

### Added

- **Helper adoption is a ratchet now, and `blib_user_bindirs_on_path` went 1/9 → 7/9 callers (#748).**
  `audit-core.sh` §5f has reported which OS repos are short of the `lib/bootstrap-lib.sh`
  contract since #516, as a bare fraction, deliberately advisory. `blib_user_bindirs_on_path
  1/9` sat in that report while the gap it names shipped a **live defect**: openSUSE's
  `bootstrap.sh` probed `command -v mise` for a mise that `mise.run` had written to
  `~/.local/bin` moments earlier — a directory only the **shell** layer prefixes, never the
  bash a bootstrap runs in — so both arms of its Go fallback missed, the `else` branch
  announced "needs a Go toolchain" on a box that had one, and the run exited 2 on **every**
  bootstrap. No gate could see it: a stubbed run installs nothing, so a check that a tool is
  present afterwards can never fail under a stub. `dotfiles-Alpine` carried the identical
  probe, harmless only because an apk-installed `go` won the first arm and the broken one was
  never reached. **A number nothing acts on is where a defect hides in plain sight.** So §5f
  now keeps a **ledger** of the `(repo, helper)` pairs that have adopted, and both movements
  block: a repo that **drops** a helper fails, and a repo that **adopts** one nobody recorded
  also fails until the ledger is edited — which is the only thing that ever tightens the
  ratchet. An unclaimed gap stays advisory, because most of the fleet is short today and a
  gate red on arrival is a gate someone turns off. Same shape as `gen-porting-matrix.sh`'s
  `PKG_ROWS`. The judgment is one testable function, `_core_helper_verdict`
  (`scripts/lib/common.sh`), driven directly by `test-core.sh` — replacing an assertion on
  the section's source text ("it contains no `fail`") that was green for the whole life of
  the bug it should have caught. **Adoption now means a call, not a mention**
  (`_core_helper_called`): the section read the fleet with a bare `grep`, which counted a
  _comment_ — so three rows were credited purely from prose (`dotfiles-MacBook` for
  `blib_note_fail` + `blib_failures_report`, `dotfiles-Fedora` for `blib_resolve_su`, now
  corrected to honest gaps), and since an adoption PR's shape is "add the call, explain why",
  deleting a call while leaving its paragraph would have kept the ledger green forever — the
  exact regression it exists to catch, invisible in the files it had just been taught to
  watch. Strings and **heredoc bodies** are excluded for the same reason, and the heredoc
  case is live rather than theoretical: `dotfiles-Arch`'s `usage()` heredoc documents
  `BLIB_DRY`, so its row would have gone on reading `ok` off help text alone if the two real
  references were ever dropped. The `--json` fleet-printf guard's hardcoded `NR>=860 &&
  NR<=1045` window is derived from the §5f→§5i banners now; it had drifted off the sections
  it was meant to cover and never reached §5g or §5h at all. `VENDORING.md` carries the
  contract. Six companion PRs adopt the helper — `dotfiles-Alpine` (the live twin),
  `-openSUSE` (retiring the local `_mise_bin` fork), `-Fedora`, `-Debian` and `-Offense`
  (retiring three hand-rolled `export PATH=` preludes) and `-Arch` — and the ledger records
  that state, so **land them before this one**. `dotfiles-Offense` also loses its exemption:
  the "role repos install no packages" reasoning was never true of a `--install` that does
  `pipx` and `go install` into `~/.local/bin`, which is exactly why it had hand-rolled the
  prelude. `dotfiles-MacBook` and `dotfiles-Defense` genuinely have no such probe and stay
  unadopted/exempt — which is why the headline reads **7/9 callers** rather than 8/9: seven
  repos call it, `dotfiles-Defense` is exempt (so 8/9 compliant), and `dotfiles-MacBook` is
  the one standing gap. §5f reports both numbers now, because collapsing them is what
  overstated the count in the first place.

- **The README hero is generated from one tape, and its bytes are capped (#698).** Ten public
  repos open with the same shields template and **no visual at all** — no `assets/`, no hero,
  no image — while the one repo that _has_ a hero is `dotfiles-core`, which nobody installs
  directly. Worse, that hero filmed the wrong tree: `assets/demo.tape` typed
  `cd ~/code/dotfiles/dotfiles-MacBook` from inside `dotfiles-core`. Nothing could catch it,
  because nothing derived the tape from anything — even though `assets/README.md` already
  asserted the property that makes the fix cheap ("re-run the command after any prompt or
  tooling change and the hero updates — no manual re-recording"). The tape is now **rendered**
  by **`scripts/gen-hero-tape.sh`** (`make gen-hero-tape`) from three sources:
  **`assets/hero.tape.in`** (the shared body — every command, every `Sleep`),
  **`assets/hero-repos.txt`** (the per-repo delta: the `cd` path and the one signature
  command) and **`theme/palette.toml`**. That last one closes a second defect in the same
  file: `Set Theme "TokyoNight"` was a **fourth place the theme was named by hand**, and the
  only one naming an upstream preset rather than the resolved table every other consumer is
  generated from — so the hero could stay "Tokyo Night" while Core's chrome moved. It is now a
  full `Set Theme { … }` block rendered from the palette, which means a palette edit reds the
  hero gate as well as §9d. `--check` is wired into **`audit-core.sh` §9j** with no
  environment SKIP: unlike §9h/§9i, the default scope is this repo's own files, so it can
  always answer.
- **A byte ceiling on the hero, because one heavy gif is a preference and ten is a policy
  (#698).** `assets/demo.gif` is 1.8 MB for a ~25-second clip, and `assets/README.md`
  documented the `gifsicle -O3 --lossy=80` remedy that nothing applied.
  **`audit-core.sh` §9k** (`make check-hero-size`) now weighs the file each tape's `Output`
  line names — following the tape, so a renamed output cannot slip past a hardcoded path —
  and fails over **2 MiB**. The template is shortened to the ~15 s its own header asks for:
  `CORE_NO_PAGER` and `GIT_PAGER=cat` in the hidden setup drop the four `q` keystrokes the
  old tour needed, which is most of the difference between ~27 s and ~13 s. **The committed
  `demo.gif` still predates the shortened tape** — re-render with `vhs assets/demo.tape` and
  optimize to bring it under the ceiling.
  The behavioral coverage moved with #699's split: it is now
  `scripts/test/42-gen-hero-tape.sh`, numbered beside the other generator suites (40 theme +
  aliases, 41 porting matrix + desktop parity). The tape captures at **24fps** rather than
  VHS's default 50, because the first shortened
  cut proved bytes track REDRAWS rather than seconds: at ~13 s against the old ~25 s it came
  out **bigger** (2.46 MB vs 1.84 MB), since GIF pays per changed pixel and this tour has
  four full-screen colour repaints where the old one had pager quits and a `clear`. The
  documented optimize pass gains `--colors 64`, which is visually free on a 20-colour
  palette.
- **The nine other heroes are registered, not yet rendered (#698).** `assets/hero-repos.txt`
  carries **ten rows** — this repo plus the nine Core-vendoring OS and role repos — and `make gen-hero-tape-fleet` writes the other nine tapes
  into their own checkouts. Their signature command is deliberately the _same three
  characters_ everywhere — `up -n` — because the point is what it **resolves** to: `dnf` on
  Fedora, `pacman` on Arch, `apk` on Alpine, `emerge` on Gentoo, and `zypper dup` (**not**
  `up`, the distinction that half-updates a box) on Tumbleweed. The trailing note is derived
  from each repo's own `os/*.capabilities` `PKG_UPGRADE`, so it can never claim a verb the
  repo does not declare. Rendering and committing those nine gifs, and adding the hero block
  to each README, is the **follow-up**, sequenced after `os.capabilities` (#667) exactly as
  #698 asks — nine heroes of the same Core verbs would be nine near-identical gifs.
  `dotfiles-Windows` is **deliberately not registered**, so those ten rows are not the ten
  repos #698 counted: its host layer is PowerShell and it vendors no `core/`, so the shared
  zsh body has nothing to say there. It stays the one public repo this change does nothing
  for, and a hero for it needs its own tape and recorder. The
  hidden `cd` carries `|| exit 1`: it runs inside `Hide`, so a checkout path that does not
  exist on the rendering box would otherwise print into unrecorded frames and film `$HOME` —
  the wrong-tree defect wearing a different hat, and invisible in the committed gif. Each OS
  row also types a **`proof`** line that prints the resolved verb, because neither of the two
  things that look like they show it actually do: the `# one verb → …` note is a _tape_
  comment VHS never renders, and `up -n` prints `via zypper` — the manager, not the verb —
  so neither can distinguish `up` from `dup`. The proof line reads `PKG_UPGRADE` and never
  applies it. Three further holes the review found are closed with it: a registry with no
  `.` row now exits 2 on both legs (deleting that row would otherwise leave every remaining
  row a sibling, every sibling out of scope, and both gates green over a tape nobody looked
  at), a **missing** `assets/demo.gif` now fails rather than skipping (`README.md`'s hero
  points at it; a sibling's stays a note skip), and the eight-line provenance banner is
  printed by bash rather than passed through `awk -v`, which the macOS one-true-awk rejects
  outright ("newline in string") while gawk and busybox awk accept. The registry is
  validated **whole, before anything is written**: a count-only check passed a row with an
  empty checkout (awk counts the empty span between two tabs), which rendered `cd  || exit 1`
  — and a _bare_ `cd` succeeds into `$HOME`, reintroducing the wrong-tree hero through the
  guard meant to prevent it; and a malformed row late in the file used to leave every tape
  above it already rewritten. Empty fields, duplicate repos and a bad `note:`/`caps:` prefix
  are all rejected up front, all findings at once — as are a `"` or a `>`/`<` in any field
  substituted into the template's `Type "…"` (a quote closes that VHS string; a redirection
  is real in the shell VHS drives), and a `.` row that films any **other** registered repo,
  which is #698's original defect restated as a machine check rather than a fixture. And
  substitution is literal (`index`/`substr`): awk's `gsub` expands `&` in the REPLACEMENT to
  the matched text, so a value like `check && report` rendered as
  `check @@SIGCMD@@@@SIGCMD@@ report` — `-v` protects a value on the way in, not on the way out.
- **Matching-host rendering is a checked precondition, not an assumption (#698).** Core reads
  the capability declaration **once, at shell startup**, from the _host's_ linked
  `~/.config/zsh/os.capabilities` (`zsh/02-capabilities.zsh`) — `cd`-ing into a repo does not
  switch it, and `up -n` probes `$PATH`. So an OS hero filmed on the wrong box records that
  box's package manager under a comment naming the row's: the Fedora tape rendered on a
  MacBook says `brew upgrade` while the tape says `dnf`, which is #698's wrong-tree defect
  moved from the filesystem to the environment. Every OS tape now opens, inside `Hide`, with
  `[[ $(_core_cap PKG_UPGRADE) == '<declared>' ]] || exit 1`, so a mismatched host **fails the
  render** rather than publishing a hero that contradicts itself. It costs the clip nothing,
  the guard and the visible note are derived from one declaration and asserted to agree, and
  a `note:` row gets a no-op. Both path columns are confined to their checkout too: write
  mode resolves the output as `$dir/$out` and atomically replaces it, so a row naming
  `../README.md` overwrote a file **outside** the target repo — an absolute path, a leading
  `~` and any `..` component are now refused, per path component so a legitimate
  `my..tape` still passes.
  `scripts/test-core.sh` covers the generator hermetically in **F11b**: the wrong-repo `cd`
  and the named-theme preset are both pinned as regressions, drift outranks an absent sibling
  (severity 2 > 1 > 3 > 0, which is not numeric order), a malformed registry row is exit 2
  rather than drift, the verdict survives a host with no working `diff`/`cmp` (#572), and
  both audit legs are asserted to actually be wired.

- **The desktop-bar parity pair is generated and gated, not asked nicely (#693).**
  `dotfiles-Windows/desktop/PARITY.md` and `dotfiles-MacBook/sketchybar/PARITY.md` were an
  admitted verbatim pair whose only mechanism was the sentence _"Edit both together"_. It did
  not hold — they sat **3.5 KB apart**. The split matters: ~4.4 KB of it was a one-sided
  Markdown reformat with no semantic content, and **947 bytes was a real Windows-only block**
  (the psmux battery-scale note) that had never been marked as a deliberate divergence. The
  shared contract is now authored once in **`desktop/PARITY.shared.md`** and rendered between
  the `<!-- desktop-parity:gen -->` and `<!-- desktop-parity:end -->` markers into both repos
  by **`scripts/gen-desktop-parity.sh`** (`make gen-desktop-parity`), the `gen-views.sh`
  idiom: everything outside the markers is hand-authored and untouched, which is where the
  psmux note now lives — labelled `deliberate` in the `aligned`/`deliberate`/`gap` vocabulary
  Core's own `PARITY.md` uses. `--check` is the drift gate, wired into **`audit-core.sh` §9i**
  and the weekly **`parity-check.yml`**, which now clones both desktop repos. An absent
  sibling is an environment SKIP (exit 3), never a green over an un-inspected copy. The source
  is deliberately a **prettier fixed-point**: Core's nvim maps `markdown = { "prettierd" }`,
  formatting one copy is the most likely way the pair drifted in the first place, and
  authoring the block in prettier's own output form makes that keystroke a no-op instead of
  drift. `desktop/README.md`'s "an identical copy sits in…" claim is corrected in the
  companion PR (dotgibson/dotfiles-Windows#242) — the two files are deliberately _not_
  identical. **Land the two companion PRs before this one:** they add the markers this gate
  reads, and until they do, a weekly run against fleet `main` would red on copies that have
  none. `scripts/test-core.sh` covers the generator hermetically — clean render,
  byte-identical blocks, preservation outside the markers, one-sided drift, absent and
  not-a-repo siblings, sticky severity, malformed markers, idempotence, a host with no working
  `diff`/`cmp`, an unwritable target, temp-file hygiene, the 0644 file mode an atomic rename
  would otherwise drop to 0600, an empty `--root`, and a box with no git — and pins the
  workflow's `--check`, without which the gate would rewrite the clones and pass forever. The
  verdict is `core_files_identical` (git-hash based), never `cmp`/`diff`: those ship in
  diffutils, which this fleet does not assume, and a missing binary exits non-zero exactly
  like "the files differ" (#572).

- **The hermetic `--links-only` gate is Core-owned now: `scripts/check-links.sh` (#852).**
  Four repos' `make check` ran the same block — make a throwaway HOME, run
  `bootstrap.sh --links-only` into it, assert the symlink graph Core's loader expects —
  and each of `dotfiles-Fedora`, `-Debian`, `-Gentoo` and `-openSUSE` carried its own copy
  (Arch, Alpine and the two Role repos run no links-only leg at all). They drifted the way
  copies do: the same defect turned up in **three of the four at once**. `HOME="$tmp"` alone is not hermetic,
  because `bootstrap.sh` resolves `CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"` and
  `lib/bootstrap-lib.sh` defaults `XDG_CONFIG_HOME`, `XDG_STATE_HOME`, `XDG_CACHE_HOME`,
  `XDG_DATA_HOME` and then `ZDOTDIR` the same way — and a `:-`/`:=` default applies **only
  when the variable is unset**. For anyone who exports `XDG_CONFIG_HOME`, the gate wired
  Core into their **live config tree** and then failed its own assertions, which look
  under the temp dir bootstrap never touched: it mutated the box it was only supposed to
  inspect, then blamed the tree. Reproduced on Fedora 44 — `zsh/`, `nvim`,
  `starship.toml`, `tmux`, `git`, `mise`, `lazygit`, `atuin`, `jj`, `sesh` and `tealdeer`
  all landed in the exported `XDG_CONFIG_HOME`. `dotfiles-openSUSE` had already found and
  fixed it locally and nothing could tell the others; the fix was then applied by hand
  three more times (dotgibson/dotfiles-Fedora#153, dotgibson/dotfiles-Debian#53,
  dotgibson/dotfiles-Gentoo#159). This is the last time it needs applying anywhere.
  One script, vendored through `core.vendor`, the same argument
  `scripts/check-capabilities.sh` makes for the capability schema. It scrubs the five
  variables the bootstrap path actually consults and passes the rest of the environment
  through (so `BLIB_SU=true core/scripts/check-links.sh` still works on a container
  without sudo), guards `mktemp -d` — unguarded, an empty `$tmp` makes the next line write
  `/.config/…` on the real filesystem — and cleans up through a trap, interrupts included.
  Core asserts only what `blib_link_core` wires everywhere; a repo's own additions are
  arguments (`--require .config/zsh/80-os.zsh` for an OS band-80 overlay,
  `--require .config/defense/templates` for a Role layer), because Core asserting a Role
  path is how the copies drifted in the first place. Three exit codes a caller can tell
  apart: 0 the graph is right, 1 it could not run (bootstrap's own output is printed), 2
  the graph is wrong. The suite drives it against a fake repo whose bootstrap is a stub
  that records the environment it was handed, and pins the scrub, that the scrub takes the
  five and nothing else, each failure mode's exit code, the trap, and the two `.zshrc`
  assertions — including the grep the old recipes shipped, which accepted a
  **commented-out** `source` line and matched `loaderXzsh` besides. It also asserts two things
  the copied recipes never did: that EVERY link resolves, not just `loader.zsh` — a
  renamed Core file behind any other link used to read as a healthy graph — and that each
  Core-owned link resolves to the **right** file, since a graph with `starship.toml` wired
  to `tmux.conf` is complete, resolvable and wrong. Caller-supplied `--require` paths keep
  existence-only semantics: Core has no business asserting what a Role layer's paths point
  at.
  **The four repos switch over on the next sync**, not now: they can only call
  `core/scripts/check-links.sh` once a release has vendored it, so the script ships first
  and the Makefiles follow. Until then their inlined copies (now all fixed) keep running,
  and the four repos without a links-only leg may adopt the gate or not.

- **A scaffolded OS repo is born meeting the `make` vocabulary and the test floor
  (#691).** `scripts/new-os-repo.sh` is the other way a repo enters the fleet (the first is
  `cp -r dotfiles-Fedora`), and it stamped no `Makefile` and no `test/` — so a greenfield
  repo was **missing** across its whole row of the vocabulary register the day it joined
  `scripts/os-repos.txt`, and nothing inside it would ever notice. It now writes, beside the
  entry files and the capability declaration it already stamps for the same reason: a
  `Makefile` defining all seven canonical verbs (`lint` runs the reusable gate's blocking
  legs — shellcheck, `bash -n`, `zsh -n`, RETURN-trap discipline, the capability
  schema, markdownlint, actionlint, gitleaks and the Makefile-gate check — reading the
  vendored `core/scripts/lib/common.sh` scanners, Core's `gitleaks.toml` and a scaffolded
  `.markdownlint.jsonc` carrying Core's rule choices, since the gate lints against the
  caller's own; every tool leg, shellcheck included, says so and skips when its tool is
  absent, never silently, and the capability leg skips when the vendored validator
  predates v4.19.0, as the gate's own leg does; the gate — pinned tool versions, plus its
  advisory legs — stays the verdict; `check` =
  lint + the hermetic links run; `dry-run`;
  `core-verify` in Arch's `core-integrity.sh --self` shape; `packages-check` as the
  contract's stub until the repo has a package list; `test`), with every guard on the same
  recipe line as its tool so it clears the #775 make-gate rule from birth; a **real**
  `test/check-links.sh` — `--dry-run` writes nothing, a run links every repo-owned file
  (and every Core-provided one — each zsh module, both tmux files, starship, nvim, git —
  when `core/` carries it), a second run changes nothing —
  rather than an `exit 0` stub, because a floor met by a script that asserts nothing is not
  a floor; and a `.github/workflows/test.yml` that runs `make test`, the floor's "CI runs
  it" rung. The scaffolded `bootstrap.sh` grows `--dry-run`, `--links-only` and `--help` so
  those verbs are honest, and its mise seed is guarded on the source existing. The
  scaffold is born on `main` whatever the author's `init.defaultBranch` says, so the
  workflows' fleet-standard `[main, master]` push filter cannot miss the repo's own pushes
  (a repo born on `trunk` would otherwise have had no push-triggered CI at all).
  `test-core.sh` F7b pins all of it — as generated
  with `--no-vendor` (no `core/`) the suite must fail loudly and name the missing
  `core/`, and against a `core/` seeded from Core's own tree it must assert every Core
  link — and judges the scaffold with `fleet-vocabulary.sh --check` itself
  against a fake fleet root — the same verdict the nine repos are held to — plus the proof
  the suite can fail (a bootstrap that re-links on every run goes red). Dev tooling only —
  the OS repos receive nothing from this entry.
- **One Makefile vocabulary for the fleet, and a test floor — declared once in Core,
  reported by the audit (#691).** Nine repos had nine `make` dialects: "dry run" was
  `dry-run` in four repos and `bootstrap-dry` in four, "verify core" had five spellings,
  "check packages" two, and only `help` was common to every Makefile — a contributor
  re-learned the verbs in each repo and no gate noticed. `scripts/make-vocabulary.txt`
  declares the seven canonical verbs (`help`, `lint`, `check`, `dry-run`, `packages-check`,
  `core-verify`, `test`); `scripts/fleet-vocabulary.sh` (`make fleet-vocabulary`) reads
  each sibling's Makefile and renders a verb × repo register, and `audit-core.sh` §5h
  reports it beside the gate × repo register with the same advisory posture and the same
  absent-sibling environment skip. The requirement is that the canonical NAME resolves in
  every repo — a repo keeps its historical spelling as a two-line alias, and a verb it
  genuinely lacks is a two-line stub target that says so and exits 0, never declared
  away. The register's last column is the test floor, with no waiver line: a
  `test/` (or `tests/`) directory with content, run from a `run:` step in a workflow GitHub
  loads — `make test`, the directory by path, or a `make` target whose recipe runs it, so
  `make test-repo` counts and a path filter or comment does not. Five of nine repos are
  under it today, `dotfiles-Fedora` — the template every Linux repo is copied from — among
  them; the first run reports 32 missing verb cells, which is the migration each OS repo
  now owes (aliases, not renames, so nothing calling the old targets breaks). The suite
  drives the script against a fake fleet root and pins that an alias alone does not fill a
  cell, that a stub target does, each rung of the floor, and
  that an unreadable vocabulary is a loud exit 2 rather than an empty register. Review of
  the same PR found `scripts/fleet-coverage.sh`'s report mode exiting 1 whenever there were
  no footnotes to print (its last command was a `[[ -n notes ]] && printf`); fixed and
  pinned alongside. Dev tooling
  only — the OS repos receive nothing from this entry until they adopt the verbs.

### Removed

- **BREAKING: `notify-web-call.yml` stops declaring `WEBHOOK_SECRET`, the removal this
  major was the window for.** The credential itself was deleted when G2 finished (#683) and
  nothing has read the input since; what kept it **declared** was the published
  `workflow_call` contract — removing an accepted secret fails workflow validation for any
  caller still passing it, before that caller's own code runs. `GITHUB-APP-AUTH.md` recorded
  it as a live constraint waiting on a MAJOR, and this is that MAJOR.

  **Two conditions had to hold, and both were checked rather than assumed.** No caller was
  still passing it — the nine OS-repo callers stopped at #819, re-verified here across all
  eleven fleet repos plus `htpx`. And a MAJOR does not push the change onto existing
  callers: per `RELEASE-RUNBOOK.md` §1.1 it mints `vN+1` and leaves the outgoing alias
  **frozen**, so `@v6` callers keep the contract they were published against and meet the
  removal only when they explicitly adopt `@v7`. On a PATCH or MINOR the alias advances in
  place and every tracker would have taken it with no adoption step — the case this waited
  to avoid. `GITHUB-APP-AUTH.md`'s section is rewritten from a standing constraint to a
  discharged one, keeping the reasoning because the re-provisioning recovery depends on it
  (its step 4 is now the live branch, not a no-op). `GITHUB-APP-MIGRATION.md` is unchanged
  by design — it is a dated record that deliberately does not track whether this happened.

- **Core's built-in capability fallbacks are deleted; the declaration is the only source
  (#763).** #667 stamped `os.capabilities` across the fleet but deliberately left three
  blocks in Core marked _"DELETE THIS BLOCK"_, because a declaration only reaches a box once
  `bootstrap.sh` has **linked** it — a separate event from the Core fan-out that delivers the
  file, and deleting the fallbacks in the same change would have broken `up` on every box
  that had pulled and not yet re-run `./bootstrap.sh --links-only`. This is the second event.
  Gone — the three marked blocks, and a fourth that carried no marker but existed for the
  same reason:

  - `zsh/60-update.zsh`'s `_CORE_CAP_FALLBACK` table and `_pkgup_fallback` — seven archives'
    upgrade/count/cleanup verbs, the `checkupdates` probe, the `_pkgup_emerge_pending`
    Portage resolve, and the **`grep -qi tumbleweed /etc/os-release`** that chose
    `zypper dup` over `zypper up`. That probe was the single most-cited example of OS
    knowledge in Core, and it is what `os.capabilities` existed to retire.
    `_pkgup_verb` loses its second arm and now reads `_core_cap` only.
  - `zsh/55-maint.zsh`'s `_maint_unit_dir_default` — **the last OS-absolute path in Core**.
    `_maint_unit_file` reads the declared `SCHEDULER_UNIT_DIR` and nothing else.
  - `zsh/30-functions.zsh`'s `_core_install_prefix` `case` — the doctor and the
    command-not-found handler read `PKG_INSTALL` only. Both call sites drop their
    `$+functions[_pkgup_mgr]` guard, which existed solely to feed the mapping a manager
    token.
  - `maint/dotfiles-maint.sh` — a **fourth** block, which #763 did not enumerate but which
    exists for the same reason and would have left the demolition half-done. The scheduled
    runner kept a seven-arm `have brew / checkupdates / pacman / dnf / zypper / apt-get /
    apk` count ladder behind its `cap_declared` test, a four-arm `sudo -n` apply ladder, and
    the guards in front of them: an **`/etc/os-release` read** for the Kali refusal — the
    last one in Core — and `have pacman || have emerge` standing in for "is this a rolling
    distro", which is a probe for a BINARY asserting a claim about a DISTRO and is true on
    any box with pacman installed for other reasons. Kali, Arch and Gentoo already decline
    by declaring no `MAINT_UNATTENDED_UPGRADE`, so the guards were duplicating a claim the
    repos now make about themselves. `_pkgcount` went with its only callers, leaving
    `_pkgcount_decl` as the single counter. An undeclared box logs `count UNAVAILABLE (no
    os.capabilities linked — run ./bootstrap.sh --links-only)` and skips the apply with a
    log line naming the same fix.

  **`audit-core.sh` §5c's per-file exception retires with them**, so every manifested Core
  file is now scanned for OS-absolute paths with no carve-out at all — `ARCHITECTURE.md`'s
  "deliberate exceptions" section reaches **zero**, and `PORTABILITY.md`'s says so too.

  **What an undeclared box does now is degrade visibly, at each caller's own message**,
  which is the point of removing a silent substitution: `up` says no upgrade verb is
  declared and names `--links-only` as the fix, `maint-install` refuses on systemd/launchd
  rather than writing a unit to a directory Core guessed at, `core-doctor` prints no install
  line, and `core-status`'s OS row says the declaration is not linked (it used to say
  "built-in defaults", a note about which source answered — now it carries the remedy).
  `02-capabilities.zsh`'s warning **stays opt-in** (`CORE_CAP_LOUD=1`) for the reason #715
  established: two lines of stderr on every interactive shell and every tmux split is how an
  operator learns to ignore stderr, and that warning can only say a table is empty where
  each consumer can name what actually broke.

  **`up` refuses in every mode, including the read-only ones**, and that is a fix this
  change needed rather than a consequence of it. The `PKG_UPGRADE` guard used to sit at the
  dispatch, after `-n` and `-i` had already returned — so on an undeclared box `up -n`
  resolved no `PKG_COUNT_PENDING`, read the empty list as an empty **answer**, and printed
  "nothing to upgrade": the box asserted up to date when nothing was measured, which is the
  0-vs-unknown confusion the `-1` sentinel exists to prevent in `_pkgup_count` arriving
  through a different door. The guard now runs immediately after manager detection, where it
  belongs — a missing REQUIRED verb is a fact about the box, not about the mode you asked
  for. `maint-install`'s two refusals name `--links-only` alongside the declare-it hint for
  the same reason: the likelier cause is a declaration that exists but was never linked.

  `scripts/check-capabilities.sh` keeps its schema unchanged — it is the validator, not a
  fallback — though its "absent means Core's built-in default applies" note is corrected:
  since this change an omitted optional key **is** the statement, and `TOOLS_OPTIN` is the
  one key that still falls back to a Core-side default. What changes for a consuming repo is
  that **`./bootstrap.sh --links-only` is required, not merely advisable**, in the three
  cases where the SYMLINK is what changes: adopting a declaration, a box that has never
  relinked since one was authored, and switching which file is selected (a Kali or Leap tier,
  say). _Editing_ an already-linked declaration needs nothing — the symlink points at the
  file in the repo, so a box reads the edit on its next shell. `VENDORING.md` says so where
  it used to say absence is not fatal. `scripts/test-core.sh` moves with the code: the
  per-manager count/list cases now seed the declaration each OS repo actually ships instead
  of leaning on Core's copy of it (which is the stronger test — it pins the values a real
  box runs), the maint cases declare `SCHEDULER_UNIT_DIR` alongside the scheduler they stub,
  and a new case pins the undeclared box reporting the `-1` sentinel rather than a guessed
  row.

- **BREAKING: fourteen `HAVE_*` globals no code reads, and the `HAVE_*` contract is declared
  and gated (#694).** `zsh/00-tools.zsh` set **42** `HAVE_<TOOL>` flags into every interactive
  shell. Fourteen of them — `HAVE_ASTGREP` · `HAVE_DELTA` · `HAVE_GRON` · `HAVE_GUM` ·
  `HAVE_HYPERFINE` · `HAVE_JNV` · `HAVE_JQ` · `HAVE_LNAV` · `HAVE_SD` · `HAVE_SESH` ·
  `HAVE_SHELLCHECK` · `HAVE_SHFMT` · `HAVE_WATCHEXEC` · `HAVE_YQ` — were read by
  **nothing**, in Core or in any
  of the thirteen repos. **Why this is breaking, and the only reason it is:** a gitignored
  host-local `99-local.zsh` could reference one, and that is unknowable from here. Nothing
  Core ships, and nothing any OS or role repo ships, is affected.
  **`core-doctor` is not affected either, which is the part worth reading before you worry:**
  the `_have <tool>` **call stays on every one of those lines**. It is what writes
  `_CORE_PROBED[<tool>]`, and the ledger — never a flag — is what `core-doctor`,
  `_core_doctor_stale` and `_core_doctor_unwired` read. Only the `&& HAVE_X=1` half is gone.
  Detection coverage is byte-for-byte what it was.

  **The flags are now a declared surface.** `PORTABILITY.md` gains **§5**: the naming rule
  (`HAVE_` + canonical tool name, `-` → `_`), that `_CORE_PROBED` is the authoritative ledger
  and `HAVE_*` the convenience alias, that a flag exists **only where band-00 detection ran**
  (so read `${HAVE_X:-}`, never bare), and a table of what downstream may use. The answer to
  the open question `V5-PROPOSAL.md` §5.2 posed is **supported, but enumerated**: the table
  holds `HAVE_ATUIN` and nothing else, because that is what the fleet actually reads
  (`dotfiles-Alpine`, `-Debian`, `-Fedora`, in `os/*.zsh`, to gate the atuin daemon exports).
  Starting there rather than at "all of them" is deliberate — widening a declared surface is a
  one-line PR and narrowing one is a breaking change. `VENDORING.md` carries the same fact
  from the OS-repo author's side; `core.manifest`'s charter line for `00-tools.zsh` now names
  it alongside `_cache_eval` and `_core_is_wsl`.

  **`audit-core.sh` §5j** is what stops this recurring, in three directions: **declared ⊆ set**
  (a doc row Core no longer sets is a stale promise — the exact wreckage a rename leaves);
  **fleet reads ⊆ declared** (an OS or role repo reading a Core flag it does not itself set is
  coupled to Core's internals); and **set ⇒ has a reader** (the direction the issue did not ask
  for, and the one that keeps fourteen dead flags from quietly reaccumulating). It matches a
  read by its **`$` sigil** rather than by the bare name, which is how it tells `${HAVE_ATUIN:-}`
  in code from `HAVE_ASTGREP` in a comment without needing a parser for five grammars — the
  trap `PORTABILITY.md` §3 documents. It subtracts each repo's own assignments first, so the
  ~20 flags `dotfiles-Offense` and `dotfiles-Defense` each define for themselves are ignored;
  the contract is only ever about reading a name you did not set. Whole-line comments are
  dropped on top of the sigil rule, on **both** sides — the assignment side matters more,
  since a `# HAVE_X=1` read as an assignment would mark the flag owned and silently
  **suppress** a real undeclared read of it. No `--exclude-dir` and no `-I` anywhere in it —
  both are GNU extensions busybox grep rejects, the trap that once made
  `_core_make_gate_hits` report Core as the repo missing its own rule — so the vendored
  `core/` subtree (which would otherwise answer for Core in every OS repo and make the fleet
  direction vacuous) is pruned with `find`. The fleet half takes §5f/§5h's `skip_env`
  posture: CI checks out this repo alone, and a gate that only passes on a laptop with the
  fleet beside it is a gate nobody trusts.

  **"Reader" means a zsh module, and that precision is what makes direction 3 worth having.**
  A `HAVE_*` flag is a shell parameter that is never exported, so only code **sourced into
  the same shell** can read one: `zsh/*.zsh` here, and the OS/role layers downstream.
  `bin/`, `scripts/`, `maint/` and `tmux/scripts/` run as child processes where the flag does
  not exist, and nvim's lua cannot see a zsh parameter at all — every `HAVE_*` mention in
  those trees is prose about Core, not a read of it. The first implementation scanned them
  anyway, which let `scripts/test-core.sh` count as a consumer and kept `HAVE_GRON` alive on
  the strength of one negative fixture; review caught it. A test is not a consumer, so the
  flag is pruned and that fixture asserts `_CORE_PROBED[gron] == 0` — which is what it
  always meant, and is strictly the stronger claim.

  **The issue's own numbers were wrong in three places, and `V5-PROPOSAL.md` §5.1 now records
  why** rather than quietly correcting them, because the shape of the error is the argument for
  the sigil match. It said 43 globals (42), nine dead (fourteen — its nine included
  `HAVE_DIRENV`, which has never existed, and `HAVE_MISE`, which `00-tools.zsh` reads at its own
  `mise activate` line), and five genuine downstream consumers (**one**: of the other four,
  `HAVE_ASTGREP`/`HAVE_JNV`/`HAVE_SHELLCHECK` appear in a single `dotfiles-Offense` **comment**,
  and `dotfiles-Defense` **sets** `HAVE_JQ` itself). Every one of those came from grepping bare
  names and reading prose as code. The flags were also never `export`ed — they are shell
  parameters, so they never reached a child process.

  `scripts/test-core.sh` pins the parts a static gate cannot: that **every bare `_have` probe
  still writes its ledger row** (derived from the source, floored at 14 — the regression here is
  a _reading_ one, where the next person sees a probe whose result is discarded and deletes the
  line, silently blinding the doctor on fourteen tools); that the fourteen flag names stay unset;
  and that `HAVE_ATUIN` is set with atuin present and unset — with the ledger reading `0`, not a
  missing row — when it is absent, hermetically, in both directions.

  The gate's own matcher is tested too, rather than only hand-verified: the fleet scan is
  extracted as **`scripts/lib/common.sh :: _core_have_read_hits`** and driven by sixteen
  fixture repos. Seven must FIRE: a plain read, the braceless `$HAVE_X` form, a `.sh` outside
  `os/`, zsh's existence form `${+HAVE_X}`, a parenthesised expansion flag `${(t)HAVE_X}`,
  and the **no-sigil arithmetic** form `(( HAVE_X ))` — inside `(( ))` a shell resolves a
  bare name as a parameter, and this tree gates on booleans exactly that way
  (`((UPDATE_CHECK_ENABLED))`, `((CORE_CNF_ENABLED))`), so an OS layer writing it is
  following house style — plus a **double-quoted** read, the commonest real form in the
  fleet, which guards the rule below. Nine must stay SILENT: a read inside a vendored `core/` (pruned), a flag
  the repo sets itself, ownership spread across two files, a bare name in a comment, a
  **sigil** form in a comment, and two shapes that must not confer **ownership** — a
  commented-out `# HAVE_X=1`, and one written as data by a fragment generator
  (`printf 'HAVE_X=1\n'`). Both are the same false-negative: a bogus "this repo owns the
  flag" silently suppresses a real undeclared read of it. Its mirror is there too — a **read**
  written as data by a generator (`printf '${HAVE_X:-}\n'`), which would be a false _finding_
  and red a clean repo. Plus a repo with no shell files.

  Those last two are one character of lookbehind each, and the asymmetry between them is the
  interesting part: an assignment is rejected next to **any** quote, a read only next to a
  **single** one. A single quote suppresses expansion so the text is literal; a double quote
  does not, and `[[ -n "${HAVE_ATUIN:-}" ]]` is the commonest real read in the fleet —
  rejecting on any quote would have made it invisible. The helper states where this floor
  sits rather than implying there is none: a quoted heredoc, `echo "note: HAVE_X=1"`, and a
  quoted arithmetic literal all still fool it, and separating those needs the shell grammar —
  the trap §3 of `PORTABILITY.md` documents at length. Every fixture carries a vendored `core/` that both sets and
  reads the whole flag set, so if the prune ever breaks, all sixteen go silent at once. The silent directions are the ones worth pinning: an over-reporting scanner
  reds a clean fleet and gets turned off, but an under-reporting one passes forever while the
  contract rots. Three of those silent misses were review findings against earlier drafts,
  and all three are now fixtures: zsh's **existence form** `(( ${+HAVE_X} ))` and its
  **parenthesised expansion flags** `${(t)HAVE_X}` — both perfectly ordinary ways to gate on
  or inspect a flag, both used by this tree itself (`(( ${+_CORE_PROBED} ))` in
  `30-functions.zsh`, `${(t)GIT_EXEC_PATH}` in `00-tools.zsh`), and both walked straight past
  by a matcher demanding `HAVE_` immediately after the brace; and a **commented-out
  assignment** conferring ownership, which would have suppressed a real undeclared read of
  the same flag.

  The fleet scan deliberately reads `*.sh` as well as `*.zsh`, even though §5j's scan of
  Core's own modules is `.zsh`-only. The two directions **err in opposite directions on
  purpose**: direction 3 asks "does anything read this flag?", where counting a non-reader
  keeps a dead flag alive, so it is strict; direction 2 asks "does this repo read a flag it
  should not?", where missing a reader lets an undeclared coupling through silently, so it is
  broad. **Direction 2 is, today, advisory** — Core's CI checks out this repo alone so it
  records a skip on every run, and the reusable `lint` workflow the OS repos call does not
  run it, so an OS-repo PR adding an undeclared read can still merge green. Closing that
  needs a caller-side leg in `lint-call.yml` and the declared table reachable from a vendored
  checkout, which `PORTABILITY.md` is not — an allowlist change with its own nine-repo blast
  radius, filed as #866 rather than smuggled in here. Directions 1 and 3 block on every run. A downstream `.sh` may be sourced from a zsh fragment, and where it is a plain child
  process a `$HAVE_X` in it is a read that can only ever be empty — its own defect, worth
  surfacing. Each direction is tuned to find problems rather than to be symmetrical.

  §5j also **fails closed when it parses no declaration at all.** Rename or delete §5's
  heading and the declared set comes back empty — direction 1 goes vacuous, direction 2 skips
  on every CI runner (no fleet beside it), and direction 3 still passes because `HAVE_ATUIN`
  has an internal reader in `00-tools.zsh` too. The section would have reported green over no
  declared surface whatsoever, which is exactly the shape #682 named: a drift gate that
  checked nothing must never report green.

  Two shape-parsing tests needed teaching, not weakening. `#447`'s doctor-vs-flag agreement
  check pairs on the assignment by design (a tool with no flag has nothing to compare), so its
  floor moves 30 → 24. `"every core-doctor row has detection behind it"` parsed two line
  shapes and this change introduced a third, dropping fourteen tools out of its set and
  tripping its floor at 29 — it learns the bare `_have` shape instead, because a bare probe
  **is** detection in the sense that test means: it writes the ledger row the doctor keys on.
  Lowering that floor would have let fourteen doctor rows read as undetected while detection
  was untouched.

  `PORTING-MATRIX.md`'s footnotes for every affected tool are corrected in the same change,
  as are the three stale in-code references review turned up — `zsh/05-ui.zsh` advertised
  `HAVE_GUM` as the flag it deliberately does not use, and `scripts/bench-core.sh` named
  `HAVE_HYPERFINE` twice, once in a user-facing skip message.

### Changed

- **A `scripts/` change no longer drags the atuin harness onto every CI leg (#699 leftover).**
  `scripts/ci-classify.sh` forced the **full** run — shell, nvim _and_ atuin — for anything
  under `scripts/`, on the reasoning that the premise detector lives there and infra is
  cross-cutting. True of the detector; false of the forty-odd scripts beside it. The atuin
  gate is the hermetic self-test of `scripts/research/verify-atuin-guard.sh`, **197s of a
  286s behavioral suite — 68% of it, and the largest single cost on the CI critical path**,
  and **every one of the last seven merges to `main` touched `scripts/`**, so every one paid
  it on all four legs for a gate the change could not reach. #687 archived that apparatus as
  on-demand research; its _test_ stayed on the push path of unrelated work.
  What can move the self-test is checkable rather than a judgement call, **because the test
  is hermetic**: it stubs `atuin` and doctors a _sandbox_ copy of `zsh/00-tools.zsh`, so the
  real tree is not an input. Its reachable set is exactly `scripts/research/` (the script
  under test and its lib), `scripts/lib/` (`common.sh`), `scripts/test/` + `test-core.sh`
  (the harness), and `ci-classify.sh` itself, which decides the scope — those still force the
  full run. Everything else under `scripts/`, plus `.github/`, `.claude/` and the repo-meta
  config, now forces **shell and nvim but not atuin**; they remain genuinely cross-cutting for
  the shipped modules. `zsh/00-tools.zsh` and `atuin/` are untouched and still gate it.
  **`scripts/gen-theme.sh` is the case that makes this real rather than pedantic:** it writes
  a generated block _into_ `zsh/00-tools.zsh` (`gen-theme.sh:210`), the module carrying
  `_core_atuin_daemon_guard` — so it reaches the guard, and still cannot reach the guard's
  test. It forces shell and nvim, not atuin.
  The new arm is **derived, not hand-kept**: `scripts/test/22-ci-classify.sh` reads the two
  atuin fragments, extracts every `$HERE/scripts/…` path they actually reach for, and fails
  naming any that no longer classifies as `atuin=true` — so adding a dependency reds the gate
  at the moment the arm needed widening. A hand-kept exception list inside a fail-closed gate
  is what `CONTRIBUTING.md` records being deleted from audit §5c, for exactly this reason.

- **The behavioral suite is 36 named fragments, not one 18,700-line file (#699).**
  `scripts/test-core.sh` had grown to **18,747 lines**, and ShellCheck's cost is superlinear
  in file length: that one file was **42.6s of the audit's 65.9s** of ShellCheck — **65% of
  the lint surface in one file** — re-linted in full on all four CI legs by any PR touching
  any shell file, with `audit (macos-latest)` setting the wall clock for the whole PR. The
  suite now lives in **`scripts/test/NN-name.sh`**, one numbered fragment per subject, and
  `test-core.sh` is a thin dispatcher that globs them in `NN` order and **sources** them into
  its own shell. The suite's own share of the sweep goes from **42.6s to 9.7s**, taking the
  whole gate from **65.9s to 31.7s — a 34.2s saving on every leg, 52% of it.** It is a move,
  not a rewrite: the fragments rejoin to the old file's lines 190–18740 **byte for byte** (bar
  the trailing blank lines `end-of-file-fixer` trims at each cut), and **all 1,772 assertions
  the suite already had come back identical in text and order**, verified line-by-line against
  a pre-split run. Five are added — see `05-suite-shape.sh` below — and three labels are
  reworded (the two self-reference guards, and one that cited a section ID the split
  removed); nothing else in the stream differs. `--quiet`, `--json`, `--scope` and the
  exit-code contract `audit-core.sh` reads are untouched. The second win is
  organisational: the sections were lettered **A–L**, and the letters had drifted into **two
  different "E"s** and an `A` that ran after `J`, while the file's own header still described
  it as _"Two sections"_ — names fix that by construction. Adding a section is adding a file;
  the glob has no registry to forget, and an empty glob is a **hard exit 2** rather than a
  green run that asserted nothing. Two guards that scanned only `scripts/test-core.sh` for
  their own fixtures — the RETURN-trap and conflict-marker self-reference checks — now sweep
  the dispatcher **and** every fragment, so they cannot go vacuous as fixtures move; and the
  bare-box ending, which was a verbatim copy of the normal one, is now one
  `_core_test_finish`. `audit-core.sh`'s exec-bit gate learns that `scripts/test/*.sh` are
  sourced libraries (`100644`), the same arm as `scripts/lib/`. The glob buys "no registry"
  at the price of one new way to write assertions that never run — an unnumbered file beside
  the others is skipped in silence — so **`scripts/test/05-suite-shape.sh`** asserts the
  layout instead of assuming it: every fragment carries the `NN-` prefix, none is executable,
  all are tracked, and the empty-glob refusal is **driven** against a staged tree rather than
  believed. Those five are the only assertions the split adds — **+5 and no pre-existing one
  changed**, stated as a delta rather than a pair of totals because `main` keeps adding
  assertions underneath this branch (it was `1772 → 1777` when measured, `1788 → 1793` after
  merging #863 and #864), and a total pinned here would be wrong by the time it shipped.

- **The startup budget is ratcheted from 120 ms to a committed 48 ms — 2× the measured
  baseline — and CI reads it from `scripts/bench-baseline.env` (#688).** The `bench` job's
  `CORE_BENCH_BUDGET_MS=120` existed only in `ci.yml`, beside a comment guessing "~25 ms";
  194 runs of that job (2026-08-26 → 09-03, ubuntu-latest, 50 warmed runs each) actually
  measured 11.8–31.9 ms (bimodal by runner host; ordinary hosts ~24 ms, two runs above
  30 ms, none above 36), so 120 was 5× the baseline and 3.8× the worst run ever seen, and a regression the size of
  the biggest win on record — re-sourcing the gh/uv/ty completions per shell, +35 ms —
  passed green. Three fixes. (1) `scripts/bench-baseline.env` commits
  `CORE_BENCH_BASELINE_MS=24` and `CORE_BENCH_BUDGET_MS=48` next to the script they govern,
  with the calibration, the 2× policy and the re-baseline recipe in its header; `ci.yml`
  carries no budget literal any more, and `scripts/test-core.sh` pins that, pins
  `BUDGET == 2 × BASELINE` (so widening the budget to green a run is a red audit), and
  proves the gate through a stub hyperfine: a 100 ms mean exits 1, a 20 ms mean passes,
  the env override wins and is labelled, report mode never fails. A budget nobody has seen
  fail is not known to work; this one fails in the suite on every audit. (2)
  `bench-core.sh --gate` (`make bench-gate`, what CI runs) reads the file FAIL-CLOSED — a
  missing or malformed file, a budget that does not exceed the baseline, or a missing
  zsh/hyperfine/python3 is exit 1, never a skip — and on a breach prints the per-module
  `--profile` breakdown so the red log names the module, not just the aggregate (single-
  sample module timings stay informational; a per-module ceiling would gate noise). That
  profile now runs its zsh child with `NO_RCS`: since the v4 sandbox, `--profile` had let
  the child source the sandbox `.zshrc` — and so the whole chain — before timing anything,
  so it measured a warm re-source and could name the wrong module; it now times a cold
  first sourcing, and it covers `02-capabilities`, which the loader globs but the module
  list omitted. It is a gross-regression gate, not an additive threshold: runner hosts are
  bimodal, so the +35 ms that fails from an ordinary host's 24 ms can pass from a fast
  host's 12, and the re-baseline recipe therefore samples ~20 jobs and takes the
  ordinary-host mode, never one run. The
  mean is still the gated statistic (every recorded measurement is a mean); the median
  prints beside it, and a breach whose median is within budget is labelled as a skewed or
  intermittent slowdown, not diagnosed as noise. (3) The report and gate modes — plain `make bench` included — now print the mean against
  the committed baseline (`CI baseline 24 ms, −1%`), so a local run shows the trend —
  though the number that gates is CI's: a laptop or WSL2 box measures 1–3× ubuntu-latest,
  so compare before/after locally rather than reading a local `make bench-gate` red as a
  verdict. The trigger is unchanged: the issue asked to add `starship/` and `nvim/`, but
  `starship/` and `tmux/` already sit in the classifier's `shell` bucket and bench today,
  and nothing on the zsh startup chain reads `nvim/`. Dev tooling only — the OS repos
  receive nothing from this entry.

### Fixed

- **`pr-link-check` gates `feat(…)` too — the scope that let #852 sit open (#852).**
  The rule "a fix closes an issue or says why not" was `fix`-titled PRs only, and
  `scripts/ci-pr-link.sh` argues for that strictness at length — but the argument is
  entirely about `fixup:` versus `fix:` and says nothing about `feat:`. The omission had
  a cost, in the exact shape the gate exists to prevent. **#852**
  (`fix(fleet): make check is not hermetic…`) was resolved by **#853**, titled
  `feat(check): one Core-owned hermetic links gate`, plus three consumer PRs in Fedora,
  Gentoo and openSUSE. Every part merged on 2026-09-03/04. Nothing closed the issue, and
  it sat OPEN looking like a live defect — reached through the resolving PR's _title_
  rather than its body, which no amount of care about `Closes #N` would have caught. An
  issue does not know how the PR that resolves it will be typed. Measured over the 100
  PRs merged since the gate landed on 2026-08-17: **29 gated, 71 not, and 41 of those 71
  cited an issue in the body and closed none.** The set now stops at `fix|feat`, on the
  same reasoning that keeps `fixup:` out: `chore(core): sync Core → vX.Y.Z` and
  `docs(changelog): release vX.Y.Z` are mechanical and close nothing by design, so gating
  them would teach `No-Issue:` as a reflex — and an escape hatch taken by habit is a gate
  that has stopped working. The suite covers all four `feat` shapes (scoped, unscoped,
  breaking, breaking-scoped), the `No-Issue:` exemption on a `feat`, `feature:` and
  `featuring` staying out on the delimiter rule, and the four mechanical types staying
  ungated. One existing case flipped rather than broke: the "out of scope whatever the
  probe did" assertion used `feat(x): y` as its example and now uses `chore(deps):`.

- **Two CLI help texts now match the code they describe (#693 follow-up).**
  `gen-desktop-parity.sh --help` listed `--check`/`--root`/`--strict` but not `--quiet`,
  `--color WHEN` or `-h`/`--help` — all of which its own parser accepts, and `parity-check.yml`
  already passes `--color never`. `--quiet` is also described accurately now: it silences the
  header and every success line, the final summary included, not just the per-target ones. And
  `audit-core.sh --require-siblings` enumerated the fleet-wide gates it reds on, and the list
  had drifted — it named four of the eight that declare an absent sibling through `skip_env`.
  Rather than extend a list that must be hand-updated whenever a gate is added, the flag now
  describes the class and points at the run summary, which names every environment skip the
  run actually recorded. Documentation only; no behaviour change.
- **OS-repo tags fired only on Core syncs — native work was released by coincidence, and
  nothing had ever bumped past patch (#696).** Every consumer's `auto-tag.yml` triggered on
  `paths: ['core/**']`, the vendored subtree and nothing else, so the repo's own `vX.Y.Z`
  advanced when **Core** moved and at no other time. Measured on `dotfiles-Fedora`: its
  last seven releases were its last seven Core syncs, one for one, while **six native
  commits cut nothing** — including dotgibson/dotfiles-Fedora#122, which wired a
  package-name gate that had never run on any PR, and dotgibson/dotfiles-Fedora#116, which
  removed a tracked file. Both sat unreleased until an
  unrelated fan-out swept them up hours later and attributed them to a tag whose whole
  meaning was "Core moved". So `v1.3.68` meant "68 Core syncs received", which `core.lock`
  already answers precisely and offline. The release **notes** were never wrong —
  `auto-tag.sh --notes-file` groups Conventional Commits over the entire range since the
  last tag, so those two are both in `v1.3.68`'s body — the trigger and the
  granularity were. Had Core paused releases for a month, every OS repo's releases would
  have paused with it regardless of what those repos did. **Core's own caller example was
  the source**: `auto-tag-call.yml` documented the core-only shape, and two repos had
  already diverged from it and written down why (`dotfiles-MacBook`, where eight merged
  PRs of install-path work produced zero tags; `dotfiles-openSUSE`, where a 971-line
  `bootstrap.sh` rewrite produced zero) — one of them carrying a standing
  _"please don't restore the upstream shape on a future sync"_ note. That correction is now
  the documented shape: a **denylist** over the installable surface (`**` minus docs, CI,
  and author-time config), because an allowlist fails the same way — add a new installable
  directory, forget to list it, releases silently stop — while a denylist's failure mode is
  a spurious patch tag, noisy rather than wrong.

- **The `bump` input existed from day one and no caller had ever passed it (#696).**
  `auto-tag-call.yml` has always accepted `bump: patch|minor|major`; every `bump` string in
  all nine repos was a **comment describing the default**. A tag that can only ever patch
  is a build counter in a SemVer costume, and it showed: the v5 rollout gave every OS repo
  a new file, a new symlink and a mandatory re-bootstrap, and produced nothing but
  `1.3.x`. The documented caller now carries a `workflow_dispatch` with a `bump` choice
  and passes `bump: ${{ inputs.bump || 'patch' }}` — empty on a push, chosen on a
  dispatch, one caller for both flows — so a deliberate minor/major is Actions → Run
  workflow rather than a workflow edit. `RELEASE-RUNBOOK.md` §2 has the flow, including
  the ordering constraint that idempotency implies: dispatch and fan-out merge cannot both
  tag the same commit, so run the dispatch on one the automatic patch has not already
  claimed.

- **The reusable normalises an empty `bump` to its documented default (#696).** The
  fleet's callers pass the dispatch input falling back to the literal `patch`, so one caller
  serves both a push (where the `inputs` context is empty) and a `workflow_dispatch`. Had
  that fallback ever resolved to `""` rather than `patch`, the runtime allowlist would have
  failed **every push-triggered tag run in every consumer repo at once** — loudly, but
  fleet-wide, and only after merge. An unsupplied optional input means its documented
  default, so `auto-tag-call.yml` says so before the allowlist rather than resting the whole
  fan-out on an expression detail. Not a hole in it: `""` is not a misspelling of a
  component, and a hostile value still fails. The suite also pins that **no `${{ }}` appears
  inside that step's `run:` body** — a block scalar is interpolated before the shell sees
  it, so an expression written there, even in a comment, is the caller-input splice the
  step's own `env:` indirection exists to prevent.

- **`scripts/fleet-release-triggers.sh` — the release-trigger register (#696).**
  `fleet-coverage.sh` already tracked `auto-tag-call` and reported `reusable` for all nine
  repos: green, while six of them released only on Core syncs. Right answer, wrong
  question — calling a gate is not the same as the gate releasing anything the repo owns.
  The new register asks the second question, reading each sibling's `auto-tag.yml` for two
  columns: whether its filter watches anything outside `core/`, and whether a non-patch
  bump is reachable without editing the file. Wired into `audit-core.sh` §5h and
  `make fleet-release-triggers`, **advisory** like the coverage and vocabulary registers
  (this is fleet drift, not a regression in the commit under test) and an environment SKIP
  when no sibling is checked out. It refuses to bluff: a file whose `on:` block its
  deliberately crude reader cannot parse is reported `unparsed`, never given a verdict.
  Its one stated blind spot is a **second** vendored subtree — `dotfiles-Offense` also
  carries `offensive/companion/` from htpx, whose paths Core cannot derive — so the
  `core-only` column is a floor that catches the shape Core itself shipped, not a proof.

- **The register's own reader had three false-green shapes, found in review (#696).**
  A register that certifies the wiring it exists to detect is worse than none, so: (1) the
  path parser was not scoped to `on.push` and read `paths-ignore` entries as watched
  paths, which **inverts** the verdict — `push.paths-ignore: ['core/**']` runs on
  everything _except_ the vendored subtree, the own-layer shape, and was reported
  `core-only`; a `pull_request` filter could likewise decide a push verdict. It now reads
  the `push` mapping alone, gives `paths-ignore` its denylist meaning, reports a workflow
  with no push trigger as `dispatch-only`, and abstains (`unparsed`) on the
  paths-plus-paths-ignore combination GitHub itself rejects. (2) The `bump` column grepped
  for a `workflow_dispatch:` and a bare `bump:` anywhere in the file, which passes on both
  shapes that cannot cut a non-patch — an input declared for the chooser that the job
  never forwards, and a forwarded **constant** (`with: {bump: patch}`). It now requires
  the forwarded value to reference the dispatch input. (3) Sibling detection used `-d
  "$dir/.git"`, so a linked worktree or submodule checkout — where `.git` is a **file** —
  was skipped, and a fleet of worktrees reported "no sibling repo checked out", which is a
  green; `-e` now, matching `scripts/lib/common.sh` and `fleet-vocabulary.sh`. Also: the
  no-sibling guard ran only under `--check`, so the default render and `make
  fleet-release-triggers` printed a headers-only table indistinguishable from a healthy
  fleet, and `--help` read a fixed line range of the file header that had already
  truncated once when the banner grew — a heredoc `usage()` now, per `check-links.sh` and
  `sync-core.sh`. Every one of these has a regression fixture.

- **Three more, one of them reachable only on macOS (#696).** (1) The comment stripper
  used `[[:space:]]\+` — a **GNU BRE extension** that BSD `sed` reads as a literal plus, so
  on the macOS audit leg trailing comments survived and a constant
  `bump: patch  # dispatches pass inputs.bump` read as dispatch-capable. A false green on
  one platform only, which is the kind that survives review; `PORTABILITY.md` names the
  class. POSIX `[[:space:]][[:space:]]*` now. (2) A **multi-line flow sequence** —
  `paths: [` with its values on following lines — matched the flow branch, found no
  closing bracket, emitted no path records, and left `has_paths` false, so a core-only
  workflow reported `unfiltered`. The guard keys on the path **key** now, not on whether
  values came back. (3) A **bare `workflow_dispatch:`** with no inputs, plus a job
  forwarding `inputs.bump`, satisfied the two-fact check while rendering no chooser at
  all — every dispatch resolved to the empty input and patched silently. The `bump` input
  must now be _declared_ under `workflow_dispatch.inputs`, read with event scope rather
  than grepped for globally (`bump:` also appears on the forwarding line). Each has a
  fixture, and one asserts no `sed` invocation carries a GNU-only BRE — the defect is
  invisible on a Linux runner, so a Linux-only test would not have caught it.

- **Two more false greens in the reader, and `auto-tag.sh`'s own docs (#696).** An
  **inline** event mapping — `push: { branches: [main], paths: ["core/**"] }`, valid YAML
  the fleet does not currently use — carries its filter after the colon, where the
  block-form rules never look. The reader discarded it, `_trigger` saw no path key, and
  the verdict was `unfiltered`: a green for a workflow still releasing only on Core. It now
  detects a non-empty `push:` value and abstains. Separately, `scripts/auto-tag.sh`'s
  header and its public `--help` still said it tags "after a Core fan-out" / "for an OS
  repo whose vendored `core/` just advanced" — the obsolete contract, shown to anyone
  running the shared implementation by hand. The script never cared what triggered it; that
  is the caller's business, and it now says so. Also: a `\s` in one new assertion, which is
  not portable ERE — this suite runs on macOS, where BSD `grep` would have failed it even
  with `usage()` present. `[[:space:]]`, per the rest of the suite.

- **`RELEASE-RUNBOOK.md` §2 documented an ordering for the deliberate bump that cannot
  work (#696).** It claimed either order was fine — dispatch before the fan-out merge and
  the merge no-ops, or dispatch after. Neither: a `workflow_dispatch` runs against a
  **ref**, so dispatching pre-merge tags the _pre-merge_ HEAD and the merge then cuts its
  own patch on top (`v1.4.0` on the commit before the change, `v1.4.1` on the change),
  while dispatching post-merge finds HEAD already tagged and no-ops. The corrected recipe
  uses the denylist this same change introduces: a docs-only commit cuts no tag, so
  landing the release note leaves the untagged HEAD a dispatch needs — merge, let the
  patch settle, land the note, dispatch there. The minor marks the note rather than the
  code commit, the same shape `dotfiles-Windows` §3b already has, and the doc now says so
  instead of implying the tag lands somewhere it does not.

- **A scaffolded OS repo was born with no `auto-tag.yml` at all (#696).**
  `new-os-repo.sh` stamped `lint.yml` and `test.yml` and no release caller, so a new repo
  never cut a single tag of its own — the collapsed version line in its most complete
  form. It now stamps the corrected caller, pinned to `core.version`'s major the same way
  the lint caller is (audit §8a-ter), with the denylist and the `bump` dispatch. The suite
  asserts the scaffold passes the register itself rather than grepping for the paths — a
  grep would go green on a file the register still calls `core-only`.

- **`RELEASE-STRATEGY.md` claimed the OS repos are "not independently versioned" while
  §3 documented the tags they cut (#696).** §1 also defended the design on the grounds
  that "the OS layer is a thin shim over package manager, clipboard, and paths". That was
  true when written and stopped being true at #663/#667, when the OS repo took ownership
  of `os.capabilities` — the dispatch table deciding how `up`, `clip`, `maint-*` and
  `core-doctor` behave on that box. A wrong entry there is a host-visible defect Core
  cannot cause and Core's version cannot describe. §1 now says what each of the two
  version lines actually answers, and keeps the part of the old rationale that survives:
  Core is still the only thing released on a **planned cadence**, and `core.lock` still
  beats any repo tag at "what Core am I on?". This is not a move to full independent
  SemVer across nine repos. `RELEASE-RUNBOOK.md`'s header table carried the same stale
  "not versioned" claim and is corrected with it.

- **`sync-core.sh --strict` — a failed target becomes the exit status.** By default a
  per-repo failure is a summary line and exit 0, and that default stays: the fan-out
  runs the script bare inside a `bash -e` step and then does per-repo push and PR work,
  so a default non-zero exit would abort that step for every repo when one fails. A
  single-target caller wants the opposite — a status it can chain on — and a matching
  `core.lock` line is no proof either, since the lock can be written before a later pin,
  commit or verification step fails. `--strict` returns 1 whenever a targeted repo
  failed **or was skipped** (not cloned, or no `core/` yet — a wrong name or
  `REPOS_ROOT` must not read as success). The scaffold's `--no-vendor` recovery command
  and the first-vendor recipe in `ARCHITECTURE.md`, `VENDORING.md` and
  `PORTING-MATRIX.md` cannot use it: they run the **released** script from a worktree at
  the pinned tag, which may predate the flag, so they read the released script's own
  summary line instead and count only `updated 1   skipped 0   failed 0`. `test-core.sh`
  F6 pins the default and strict contracts on the same dirty, missing and core-less
  targets. Dev tooling only — the OS repos receive nothing from this entry.
  The recovery command is also **resumable**: its one-time `git subtree add` is skipped
  once `HEAD` already carries `core/` (`cat-file -e HEAD:core`), so rerunning the exact
  command after a failed sync goes straight back to the sync instead of stopping at
  "prefix 'core' already exists"; and a `--dry-run` target that does not exist yet is
  embedded anchored to the invocation directory, because the chain `cd`s into the Core
  checkout, where a relative `REPOS_ROOT` would make the sync skip the very repo the hint
  was written for. Both are fixture-driven in `test-core.sh` (a second run of the
  materialize half, and a dry run of a relative, not-yet-existing target). And because
  that verdict reads the `repos:` footer, which exists since v4.1.0 (v4.0.2 and older
  print a per-check count a successful single-target sync would fail against), the
  scaffold now refuses a `CORE_BRANCH` naming an older release before it writes anything,
  and the three recipes state the same floor.
- **A greenfield OS repo no longer vendors a retired Core by default, and the
  first-vendor pin is now held to `core.version`'s major (#691 follow-up).**
  `scripts/new-os-repo.sh` defaulted `CORE_BRANCH` to `refs/tags/v5` — and its `--help`,
  `sync-core.sh`'s header and usage, and the copyable first-vendor recipe in
  `ARCHITECTURE.md`, `VENDORING.md` and `PORTING-MATRIX.md` all still said `v5` — two
  releases after the fleet moved to v6, so a repo scaffolded in that window carried a
  retired major and the docs told a human to do the same. This is the same rot the v4 → v5
  cut fixed by hand in three separate entries, which is the reason it is now a gate rather
  than a fourth: `scripts/lib/common.sh :: _core_vendor_pin_hits` reads the three recipe
  shapes (`refs/tags/vN`, `git checkout vN`, `vN^{commit}`) plus the scaffold default out
  of the root docs and `scripts/`, and **§8a-ter** of `audit-core.sh` holds every one to
  `core.version`'s major — the treatment §8a gives the `ref:` keys and §8a-bis the caller
  examples, one recipe over. The docs keep a **concrete, copyable** major rather than
  "the current alias", the decision the last cut recorded (a ref the reader pastes is not
  a claim they read); the gate is what makes that safe to promise. Exemptions are the true
  sentences a blunter scan would red on: CHANGELOG history, `test-core.sh`'s fixture tags,
  an exact `vN.M.P` freeze, and another repository's tag behind an API path. Fixture-tested
  both directions in `test-core.sh`, including the inverse on this tree and the proof that
  at the next major the scaffold default itself is what surfaces. While correcting that
  recipe, the same four passages (`ARCHITECTURE.md`, `VENDORING.md`, `PORTING-MATRIX.md`,
  the scaffold's own header and `--help`) stopped claiming the scaffold runs
  `git subtree add`: it has materialized the filtered vendor set since #676, and the
  subtree add is the manual fallback that copies the whole tree. Dev tooling only — the
  OS repos receive nothing from this entry.
- **`optoken` no longer leaves a live TOTP in a tmux paste buffer; `clip` grows a
  `--sensitive` mode (`CLIP_SENSITIVE=1`) that it uses (#690).** On a box with no real
  clipboard backend — the headless-over-ssh shelf that is the documented norm for part of
  the fleet — `clip` falls through to OSC 52, and under tmux with Core's own
  `set-clipboard on` that path left the code in a tmux paste buffer, readable by anything on
  the socket via `tmux show-buffer`, for as long as the buffer lived; the only warning was a
  source comment, and the user saw `TOTP sent to the clipboard`. The plain OSC 52 write is
  the leak, not just the `load-buffer` arm: with `set-clipboard on` tmux does not merely
  forward a pane's OSC 52, it also `paste_add`s the payload as an unnamed buffer — so the
  issue's "write the escape straight to the tty" idea would have left the secret exactly
  where the flag promises it will not be. `--sensitive` under tmux therefore never writes a
  plain OSC 52 to the pane: when the pane's `allow-passthrough` is `on`/`all` it wraps the
  sequence in a DCS passthrough, which tmux hands to the outer terminal without parsing, so
  no buffer ever exists; otherwise it loads a **named** buffer with `-w` and deletes that
  buffer in the same breath — a signal landing in that instant deletes it too, by trap — and
  says so on stderr at the moment it matters (with the `allow-passthrough on` line that
  closes the remaining instant). A transient buffer that survives `delete-buffer` is exit 1
  naming the buffer to delete, never a "sent". Outside
  tmux the flag is a no-op on the wire, the real backends (clip.exe/pbcopy/wl-copy/xclip/xsel)
  ignore it, and the default path — nvim's provider, tmux copy-pipe, `pbcopy` — is
  byte-for-byte what it was; `scripts/test-core.sh` §C asserts each of those on the wire
  format, including that the default pane path under tmux (a writable tty) still never
  invokes tmux — the copy-pipe shape with no controlling terminal keeps its `load-buffer -w`
  arm, as before. One limit stays: under nested tmux the outer tmux parses whatever the
  inner one forwards, so the outer server can still hold a buffer. `clip` now
  refuses an unknown argument (exit 2) rather than hanging on stdin; nothing in Core passes
  one. `clip-paste` and `opsecret` are untouched: the first has no OSC 52 read path by
  design, the second prints via `op read` and never touches `clip`. Not tagged BREAKING:
  #690 assumed the default tmux path would change, and it does not — no host adapts.

## [v6.1.0] - 2026-09-02

### Changed

- **The atuin daemon-guard research apparatus is archived under `scripts/research/`, and its
  weekly workflow is dispatch-only (#687).** `verify-atuin-guard.sh` (1,845 lines),
  `bench-atuin-daemon.sh` (1,225) and their shared `lib/atuin-db.sh` measured the premises
  `_core_atuin_daemon_guard` rests on and the daemon's write-latency claim — for a feature
  that ships OFF on every box. They answered those questions once, and the answers are
  recorded in `atuin/config.toml` and `zsh/00-tools.zsh`; what remained was
  `atuin-guard-verify.yml` re-asking a settled question every Tuesday at the cost of five
  repo checkouts, one of five scheduled sweeps firing inside four hours each week. The
  three files move to a clearly-marked `scripts/research/` (with a README stating the
  rules: never vendored, never scheduled, re-measured on purpose), the workflow drops its
  cron and keeps `workflow_dispatch` — the checksum-verified, tokenless live-upstream
  measurement stays one `gh workflow run atuin-guard-verify` away — and its schedule-only
  `notify-failure` job goes with the schedule. The four `make` targets stay as the manual
  invocations. No OS repo gains or loses a file: #676 had already left all three out of
  `core.vendor`, so what a sync carries from this change is the comment and prose repoints
  in `zsh/00-tools.zsh`, `atuin/config.toml` and `PORTING-MATRIX.md` — no behaviour — and
  the one fleet reference (`dotfiles-Alpine/bootstrap.sh` naming `verify-atuin-guard.sh`'s
  `ver_cmp`) is a comment, not a call. `examples/atuin-daemon.service`
  — counted in the issue's 3,730 lines — is deliberately untouched: it is shipped, and two
  bootstraps install it. The runtime guard in `zsh/00-tools.zsh` is untouched too; that is
  the part with a job. The hermetic self-test still drives the archived detector —
  `test-core.sh` §J3-J4 behind the `atuin` scope, and the cheap §J2 bench-harness checks
  unconditionally, as before — and `audit-core.sh` §2 now asserts
  `scripts/research/lib/*.sh` as a sourced lib (mode 100644) like `scripts/lib/`.

- **`bootstrap-test.yml`'s resolve job prints the resolver's own error under each
  unresolved name.** The probe ran with its output discarded, so a red run said only
  which names failed — and a name fails to resolve for reasons only the resolver can tell
  apart: renamed or dropped upstream, a dependency missing from a half-synced mirror, or a
  container snapshot the repo no longer agrees with. dotfiles-openSUSE#149 sat through
  four runs with three names and no reason. The last eight lines of the probe's output now
  follow each `UNRESOLVED:` line; pass/fail is unchanged. Reaches the OS repos at the next
  `@v6` tag.
- **`GITHUB-APP-AUTH.md` split into a live reference and a frozen record (#683).** The
  file mixed three concerns — how the auth works now, the G2 migration that produced it,
  and how to recover when the App is not working — and they drifted apart. That is the
  defect #683 opened on: the top said both PATs were deleted while a paragraph 157 lines
  down said one was "still present", and the recovery procedure was buried _underneath_
  that sentence, inside a heading reading "Step 5 — migrate the consumers". An operator
  reaching for recovery mid-incident had to read a migration runbook to find it, and what
  they found was a migration-era leftover that no longer worked. `GITHUB-APP-AUTH.md`
  keeps its name — every inbound reference stays valid — and now holds only what must
  stay true: what runs today, the permissions the App must hold, where it is installed,
  how to add a consumer, and **Recovery** promoted to a top-level section.
  `GITHUB-APP-MIGRATION.md` takes the history, marked frozen and explicitly not a
  template, since the patterns it prescribes name secrets that no longer exist.
  Two structural fixes came with it: the recovery procedure is now **self-contained**
  rather than pointing at a historical section for the fallback pattern it restores — that
  coupling is what let a live instruction rot when the history around it changed — and the
  numbered `Step N` headings are gone in favour of named sections, because the one inbound
  cross-reference in `sync-fanout.yml` pointed at "Step 1" and would have silently aimed
  at the wrong place. The still-open constraint on `notify-web-call.yml`'s declared
  `WEBHOOK_SECRET` input lives in the **reference**, not the record: it is a current rule
  about a future change, and keeping it in a file marked frozen would be the same drift
  the split removes. The App's registration and private-key handling moved to the reference
  too rather than the record — key rotation is an operational task, not history. The
  recovery procedure also gained an exit: it used to end with broad PATs live and no way
  back, which is the state G2 removed, and worse than pre-G2 because `token-health` — the
  probe that watched those PATs for silent expiry — was retired because nothing depends on
  a minted token surviving (each run mints a fresh one, so there is no expiry date to miss;
  they do expire, in about an hour). Nothing watches a re-provisioned PAT, so it now says so
  and prescribes reversing all seven steps, deleting the PATs, and verifying it.

### Added

- **`PORTING-MATRIX.md`'s two data tables are generated from the OS repos (#686).** The
  package-manager table restated the seven `PKG_*` verbs every `os/<os>.capabilities`
  already declares (and `check-capabilities.sh` already gates), and the package-name
  table restated `install/packages.txt` — including the `# min:` floors that
  `dotfiles-Debian` and `dotfiles-Gentoo` enforce in CI — as a copy nothing checked.
  `scripts/gen-porting-matrix.sh` now renders both into
  `<!-- core:porting-matrix:gen … -->` marker pairs, the way `gen-aliases.sh` renders the
  cheat sheet: verbs verbatim from the declarations (openSUSE's Leap/Tumbleweed pair
  rendered as both, labelled), package names from the lines the repo's own reader would
  install — Debian's list read through its `scripts/pkg-filter.sh` tiers so `only:kali`
  and `skip:kali` land in the right column — with a floor shown as `≥ X.Y.Z`. The table
  was never a plain transposition, and the generator says so rather than pretending: a
  cell the repo installs is _derived_; the footnote-²¹ "available, not installed" names
  and the `asset`/`cargo`/`AUR`/`GURU` routes only `bootstrap.sh` knows are _asserted_ in
  the script's `PKG_ROWS` registry, and a repo that starts installing an asserted one
  through `packages.txt` is exit 2 naming the cell — the one transition on that half the
  generator can see; a changed out-of-band route stays the footnotes' job. The ~1,100 footnote
  lines are untouched. `make audit` gains §9h; because the inputs are sibling clones, an
  absent one is exit 3 → an environment SKIP naming the repos (the §9c posture), never a
  gate that only passes on one laptop, and `--require-siblings` reds it. `Makefile` gains
  `gen-porting-matrix` / `check-porting-matrix`; `--list` prints every cell's provenance;
  `--fleet DIR` points a worktree at the real fleet. Visible cell changes: the four
  floored cells, and the commands table now shows the declared verbs exactly (`-y` /
  `--noconfirm` on install/remove, `sudo dnf check-update`, `gentoo-pkg-pending`).
- **The `core` front door reaches every first-party family: `core maint
  <install|run|log|status|uninstall>`, `core sync` and `core update check` (#684).**
  Core ships two hyphen-namespaced families — `core-help`/`core-doctor`/`core-version`
  and `maint-install`/`maint-run`/`maint-log`/`maint-status`/`maint-uninstall` — and
  only one was wired to the front door, which was the single most visible incoherence
  in the verb surface. The dispatcher's own header gives the reason the namespace
  exists (it keeps the generic-sounding verbs reachable under a form that won't be
  mistaken for some other tool); the same argument covered `maint-*`, `update-check`
  and `gsync`, which were simply never added. Additive only: every bare name keeps
  working exactly as before, and `core update -y` still belongs to `up` — only the
  literal word `check` in first position is intercepted. Retiring the bare names was
  decided against in #692.

  Each new arm carries the same availability guard as `core update`: `maint-*` is
  band 55 and `up`/`update-check` band 60, both after this file, and `gsync` is a
  band-20 function a trimmed `$ZSH_CFG` can drop — so when the twin is not loaded the
  arm NAMES THE FRAGMENT (`55-maint.zsh`, `60-update.zsh`, `20-aliases.zsh`) instead of
  reaching a missing function. A bare `core maint` (or `-h`/`--help`) prints the
  family's usage on stdout and returns 0, the way a bare `core` is the cheat sheet; an
  unknown sub-verb gets its own did-you-mean (`core maint stauts` → `status`) over
  the new `$_CORE_MAINT_SUBCMDS`, the second single source beside `$_CORE_SUBCMDS`.

  `_core` completes the new verbs and delegates to each twin's own completion
  (`_maint-install`'s times, `_maint-log`'s `-f`, `_up`'s flags plus `check`), shifting
  `words`/`CURRENT` so the twin sees itself at `words[1]` — without that, `core maint
  install <tab>` offered nothing. And a new gate in `scripts/test-core.sh` asserts
  `_core`'s describe arrays mirror the two dispatcher lists, because the header comment
  that asked for it was the only thing keeping them in step. `PARITY.md` records
  **Update check** and **Maintenance** as `aligned` rows with `parity-check.sh` needles
  on both shells (dotgibson/dotfiles-Windows#236 adds the pwsh arms and lands first),
  and **Upstream sync** as `deliberate` — Windows replicates Core rather than vendoring
  `core/`, so there is no subtree to push.

- **`aliases.md`'s tables are generated from the zsh sources and gated by `make audit`
  (§9g, #685).** ~200 of the cheat sheet's lines were a hand-copy of data the shell
  already held — the `alias` lines in `zsh/20-aliases.zsh` and `zsh/25-git.zsh`, the
  `hash -d` named directories, the `_core_help` one-liners in `zsh/30-functions.zsh` — and
  the doc said its function descriptions "are the same one-liners those surfaces print".
  One already wasn't: `mkcd` was described three ways in three places. A sentence is not a
  gate, so this is `theme/palette.toml` → `gen-theme.sh` applied to the cheat sheet.
  `scripts/gen-aliases.sh` renders every table between a `<!-- core:aliases:gen … -->`
  marker pair straight from the sources: _Expands To_ is the alias value **verbatim**
  (`$BAT_BIN --paging=never`, `git checkout "$(git_main_branch)"` — what the shell holds,
  not a paraphrase), _Requires_ is the `HAVE_*` flag guarding it, _Note_ is the alias
  line's trailing comment, and _Does_ is the `_core_help` description — so the
  `core-status` / `core-whatsnew` rows shrink to the one-liner `--help` prints, which is
  what makes the doc's claim true. Which alias sits in which table is the one decision
  left to a human and lives in the script's `BLOCKS` registry; coverage is bidirectional
  in the `parity-check.sh` manner, so an alias added to a source and listed nowhere fails
  the audit by name (exit 2, rendered apart from drift's exit 1), as does a listed name
  nothing defines. `--root` drives it against a hermetic fixture (test-core.sh F10b: clean
  render, own-output `--check`, drift inside a block, an edit outside the markers that
  survives regeneration, an unclaimed alias, a deleted end marker, idempotence, and
  `--check` writing nothing). The prose — the `web`/`$BROWSER` explanation, the cdup-vs-up
  footgun, the confirmation note — stays hand-written outside the markers. `core help` is
  deliberately **not** folded into this: it is a curated 40-row index with shorter blurbs,
  a different product for a different moment, and the README no longer calls it "the
  complete one" — for git aliases it lists 14 of 62. Its `mkcd` row did regain "(and
  parents)". A dozen alias lines gained a trailing comment so the rendered Note column
  keeps the glosses the hand-written doc had (`# previous directory`, `# interactive`, …).

- **`make audit` gates the reusable workflows' documented caller examples (§8a-bis, #821).**
  §8a proves the `ref:` keys name the right major. It does not read comments — so at
  v5 → v6 every ref moved correctly while 25 `@v5` references survived in the prose
  describing them, including the copyable `uses:` examples six `*-call.yml` headers hand
  to OS-repo maintainers. Nothing failed, because nothing was wrong in the code; anyone
  standing up a caller from one simply pinned a retired major. Same silent shape §8a
  exists to end, one level up, so it gets the same answer: `_core_workflow_example_hits`
  compares every documented example against `core.version` and fails the audit on a
  mismatch. Scoped to a full `dotfiles-core/.github/workflows/<file>@vN` path, which is
  always a copyable reference and never narrative — a blanket `@vN` scan would be **worse
  than no gate**, because it reds on the true historical sentences (`claude-routines-call.yml`
  narrating the v4→v5 cut; `lint-call.yml` naming the release the os.capabilities schema
  landed in) and would train the next person to falsify them. Bare prose like "pinned to
  v5" is deliberately not judged: indistinguishable from that history without a marker
  convention this does not earn. The match carries the owner and a left boundary so a
  lookalike repository (`someone/not-dotfiles-core/…`) is not attributed to Core and
  cannot red this always-on gate. Driven against the real regression, not only fixtures:
  the suite rebuilds `v6.0.0` and `v6.0.1` — both of which SHIPPED with seven documented
  examples on `@v5` while every `ref:` read v6 — and requires a red on each.
  **The audit job now checks out with `fetch-depth: 0`**, which is what makes that real:
  on the default shallow checkout the tags are absent, so those assertions SKIPPED in CI
  and the suite passed on synthetic fixtures while claiming otherwise. That was already
  true of the sibling guard's v4.0.0 / v5.0.2 cases, which have never once run in CI —
  so this switches on coverage the repo believed it already had.

### Fixed

- **`atuin-guard-verify` reports a verdict past the anchor instead of dying (#826).** The
  first measurement against an atuin newer than the anchored 18.19.0 — the 1 Sep run, on
  18.21.0 — exited 3 with no output and filed "the workflow itself is broken". Two defects,
  one per layer. In the workflow, GitHub's default `bash -e {0}` aborted the measure step on
  the verifier's non-zero exit before the step's own `case` could classify rc 1/3 as
  reports; both measure steps now `set +e`, since that case statement is the error handling.
  In the verifier, `--premise autostart` still waited on the pre-18.20 data-dir socket while
  the sandbox pins `TMPDIR` — so a healthy 18.20+ daemon (which binds under
  `$TMPDIR/atuin-$UID/atuin.sock` since upstream atuinsh/atuin#3910) never "answered" and the
  run was `unmeasurable` by apparatus limit. `SOCK` now follows the measured version, the
  hermetic stub binds where a real daemon of the version it claims binds, and a new
  `test-core.sh` §J4 case (a healing stub claiming 18.20.0) pins it. The runtime guard in
  `zsh/00-tools.zsh` already probed the new path first; only the research apparatus was behind —
  and `PORTING-MATRIX.md`'s socket-path footnote, which still said the move had shipped in no
  release, now says 18.20.0 and records the `0700` rule.
- **`maint-install <tab>` (and now `core maint install <tab>`) no longer throws a parse
  error (#684).** The completion's `_arguments` spec described the operand as
  `(HH:MM, 24h)` with a bare colon, which `_arguments` reads as the message/action
  separator — so every tab threw `parse error near ')'` and offered nothing. Found while
  routing the front door through it; the colon is now escaped.

- **The reusable workflows' caller examples pinned `@v5`, a major behind the tree (#821).**
  Core is v6 and the fleet's callers are on `@v6`, but 25 `@v5` references survived across
  six `*-call.yml` files — including the copyable `uses:` examples in their headers, so
  anyone standing up a new caller from one landed on a retired major. Every actual `ref:` was
  already `v6`; only the prose describing it had drifted, which is why nothing failed.
  `audit-core.sh` §8a validates `ref:` lines against `core.version` and does not read
  comments, so the gate that exists for precisely this class of error could not see it.
  The sharpest illustration is `claude-routines-call.yml`, where the comment warning that
  this line "has now gone stale twice" sat directly above a correct `ref: v6` while itself
  saying `@v5` — the same drift, one level up, inside its own warning. One `@v5` is
  deliberately kept: the sentence narrating the v4→v5 cut, which would be falsified by
  bumping it.

- **The "no dispatch token" warning names the missing credential, not the App's behaviour (#823).**
  Both dispatchers warned `the fleet App minted no token here` when `TOKEN` was empty. The
  mint cannot do that: it is gated on `vars.FLEET_APP_ID != '' && env.HAS_APP_KEY == 'true'`,
  and a mint that is ATTEMPTED and fails errors inside `create-github-app-token`, failing the
  job before the warning branch is reachable. An empty token has exactly one cause — the step
  was **skipped** — so the message now names that: a missing `FLEET_APP_ID` variable or
  `FLEET_APP_PRIVATE_KEY` secret. The reusable's wording differs deliberately, because a
  reusable workflow sees only the secrets its caller hands it, so there the key may simply
  never have been passed — and nine repos execute that copy. This matters more since #683
  removed the fallbacks: with no PAT behind it, this warning is the ONLY signal that a repo
  has silently stopped refreshing the showcase, and pointing an operator at the App's
  installation sent them to the wrong place. `sync-fanout.yml`'s preflight comment carried
  the same loose phrasing and is corrected too. `GITHUB-APP-AUTH.md`'s rollback section had
  the old warning pasted in verbatim and would have gone stale on merge; rather than paste
  the new one, it now **describes** the degradation, since a copied message is exactly the
  kind of duplicated fact this changelog entry exists to stop repeating.

- **The fleet PAT retirement is finished in Core, and the docs now agree about it (#683).**
  `GITHUB-APP-AUTH.md` said "both PATs are deleted" on line 9 and "still present until the
  retire step" on line 166, and three workflows plus two `RELEASE-RUNBOOK.md` sites sided
  with "still present". Exactly one could be true and both readings were bad: either the
  documented rollback was a dead path, or long-lived credentials were live in the fleet
  with the probe that watched their expiry deliberately retired. **Checked against the
  live state (2026-09-01): the PATs really are gone** — `FLEET_SYNC_TOKEN` and
  `WEBHOOK_SECRET` are absent from all twelve fleet repos at repo _and_ org scope, leaving
  `FLEET_APP_PRIVATE_KEY` (org secret) and `FLEET_APP_ID` (org variable) as the only fleet
  auth. So `token-health`'s retirement was justified after all and no expiry check needs
  restoring; what was wrong was the rollback, and every `|| secrets.…` fallback, which had
  been dead code resolving to the empty string. Removed the fallbacks from `sync-fanout.yml`
  (3 sites), `notify-web.yml` and `notify-web-call.yml`, stopped `release.yml` passing
  `WEBHOOK_SECRET`, and
  rewrote the rollback as what it actually is — a deliberate re-provisioning (mint a PAT,
  add the secret, restore the expressions, re-add each caller's `secrets:` mapping, _then_
  unset `FLEET_APP_ID`), not a toggle. The last two steps are not optional: a reusable
  workflow does not inherit its caller's secrets, so with `release.yml` now passing only the
  App key the restored expression in `notify-web-call.yml` would read an empty
  `WEBHOOK_SECRET`; and `app_token || secrets.…` prefers the left side whenever it is
  non-empty, so a still-minting App keeps winning even when its token is too narrow to push,
  while an App that fails to mint fails the step before the fallback is ever evaluated. The verification
  command is recorded in `GITHUB-APP-AUTH.md` so the next reader re-checks rather than
  re-argues. `sync-fanout.yml` now also states that the App's **Workflows: write** grant is
  load-bearing with no safety net: a permission edit awaiting installation approval still
  mints on the old set, failing every fan-out until accepted. **Not** removed:
  `notify-web-call.yml`'s declared `WEBHOOK_SECRET` input, which nothing reads. At the time
  of this entry the nine OS-repo callers still passed it; they have since been bumped
  (#819). Dropping the declaration is a caller-visible break either way — it changes the
  `workflow_call` contract — so it is marked deprecated-and-ignored and comes out on the
  next MAJOR.

## [v6.0.1] - 2026-09-01

### Added

- **`make audit` runs the cross-shell parity contract (§9f, #682).** `parity-check.sh`
  ran only on `make parity-check` and a weekly cron, so a false or unenforced `PARITY.md`
  row merged clean and sat until Monday — which is how the contract promised an `Alt+C`
  dir-jump binding for years with the gate green the whole time. Its most valuable
  assertion is Core-only (the coverage half reads `PARITY.md` and the `CHECKS` array,
  both in this repo), so it belongs on the blocking path; the cross-repo half self-skips
  without a sibling `dotfiles-Windows`, exactly like §9c, and the pass line says which
  half actually ran rather than claiming "zsh + pwsh" on a box that opened no pwsh file.
  Not scope-guarded, for §9d's reason: `PARITY.md` is a `*.md` file and inert to
  `ci-classify.sh`, so the very push that adds an unenforced row arrives as `--scope none`.
  The unassertable half is reported through a new `skip_note` class (`scripts/lib/common.sh`):
  a plain `skip` counts as a missing TOOL, so `--strict` would have failed a
  fully-provisioned box purely because the contract was being honest about a PSReadLine
  default — and would have disagreed with `parity-check.sh --strict`, which accepts the same
  reported default. A gate punished for reporting honestly teaches the next author to stop
  reporting.

### Fixed

- **`scripts/parity-check.sh` proves its one-to-one claim instead of asserting it (#682).**
  The script's own comment said it "mirrors PARITY.md's `aligned` rows one-to-one — every
  aligned row has a check here", and `PARITY.md`'s Enforcement section repeated it. Both
  were false: **21 aligned rows, 18 checks.** Three rows had no check at all
  (**History search**, **Word nav**, and one row covering five functions) and two were only
  half-checked, which is worse than none because the row renders green while half of it is
  fiction — **Dir jump** claimed `Alt+Z` _and_ `Alt+C` while the needle tested only
  `Alt+Z`, and **Fuzzy git** claimed `gaf`/`grf`/`grsf` while the needle tested only
  `gaf`. Honest coverage was **16 of 21**. (#682 reported 17 checks, four unchecked rows
  and 15 of 21 — one release stale: #679 had just added **Theme**'s check. The shape of
  the defect was identical either way.) Every check now carries the row-key of the table
  row it enforces, and the script parses `PARITY.md` to assert the mapping in both
  directions: an `aligned` row with no needle fails, and so does a needle whose row was
  renamed or deleted. (Reclassifying a row does _not_ orphan its check — every status
  populates the known set, and `deliberate`/`gap` rows may keep one, as `cheat` now does.)
  A slug collision fails too, since one row's check would otherwise silently certify
  another's. Several checks may share a row-key, which is what lets the five utility
  functions, the three fuzzy-git verbs and the two word-nav directions each get a needle
  instead of one standing in for the set. Coverage is row-level, not claim-level — a row
  that grows a second trigger is still not forced to grow a second needle, and
  `parity-check.sh` says so rather than overclaiming a second time. Verified the only way
  a gate can be — negatively, in `test-core.sh`: an uncovered row, an orphaned row-key, a
  slug collision, a misspelled status and a reclassified-but-still-checked row each produce
  the right verdict and exit code. The status check matters more than it looks: a typo like
  `aligend` left the row in the known set (so its check was not orphaned) while dropping it
  out of the required set, retiring a contract row from enforcement with the gate green.
  So does the parser's column anchoring: a Markdown-legal row indented one space parsed as
  nothing at all, so a new `aligned` row could sit there unenforced while the gate reported
  full coverage. Up to three leading spaces is now a row (CommonMark's limit); four or more
  is still an indented code block, and both directions are pinned.

  Two needles also proved less than their rows claimed. `Ctrl+R` on pwsh is bound **twice**
  on purpose — PSFzf's lazy stub, then a re-assertion after atuin's init seizes the chord —
  and the two lines are identical but for whitespace, so a presence needle was satisfied by
  either and deleting the re-assertion left the row green while atuin kept `Ctrl+R`. Needles
  may now demand a minimum match count (`count:2:`), which is the only thing that separates
  those two. And key-anchoring the **Session picker** row had dropped its pwsh _behaviour_
  needle, so `Ctrl+G` bound to anything satisfied it; the chord and the target now get a
  needle each under the shared row-key, rather than one replacing the other.

  Two needles proved less than their rows claimed in a subtler way still. `count:2:` shows
  both `Ctrl+R` bindings exist but says nothing about **where**, and the re-assertion only
  means anything _below_ `atuin init` — atuin ignores `ATUIN_NOBIND` on pwsh and seizes the
  chord on init. Hoisting both bindings above the anchor satisfied the count while breaking
  the advertised behaviour at runtime, so needles may now also demand position
  (`after:atuin init:`), which is the one property a count cannot express. And the word-nav
  needles matched the `vicmd` bindings four lines below the `viins` ones, so deleting the
  contractual insert-mode binding left the row green; every keybinding needle now pins its
  keymap (`-M viins '…'`) rather than matching whichever copy survives.

  Two more needles matched something adjacent to their claim rather than the claim.
  `Invoke-DotfilesSessionizer` appears in `10-tools.ps1`'s `provides:` header and its own
  function definition as well as in the `Ctrl+G` handler, so the Session picker's target
  needle proved the function _existed_ and never that the chord invoked it — deleting the
  handler body left both its checks green. It now needles the insertion expression. And pwsh
  restores `Ctrl+R` on **two** runtime paths after atuin — the lazy path re-binds the
  `-Chord` stub, the already-loaded path calls `Set-PsFzfOption` — so deleting the
  already-loaded branch left the `-Chord` count at two and the position check passing while
  atuin kept `Ctrl+R` on that path. Both paths are needled now, each for existence _and_
  position — the already-loaded branch only means anything below `atuin init` too, so
  hoisting it keeps the count at two and still fails.

- **Three `aligned` rows in `PARITY.md` were claiming more than they could show (#682).**
  Found by doing the work above, since a contract nothing checks is a contract nothing
  corrects. The three fail differently: one capability did not exist, one existed on both
  shells but did different things, and one exists on pwsh only as a framework default.
  **`Alt+C` never existed on either side** — the issue assumed pwsh had it via
  PSFzf and zsh had drifted, but zsh never binds `^[c` and never sources fzf's own
  key-bindings (there is no `eval "$(fzf --zsh)"` anywhere in `zsh/` or `lib/`), and
  `dotfiles-Windows` sets only PSFzf's `-PSReadlineChordProvider` and
  `-PSReadlineChordReverseHistory` — `-PSReadlineChordSetLocation` is opt-in and appears
  nowhere in that repo. Not a divergence and not a `gap`; the claim is simply gone, and
  the surviving `Alt+Z` needle is now key-anchored (`'^[z' _fzf_zoxide_jump`) like the
  Ctrl+T row, because the bare widget name it used before passed even if the key moved —
  as does **Session picker**'s, which had the same shape and was missed in the first pass.
  **`cheat` is `deliberate`, not `aligned`** — zsh's is `alias cheat='core-help'`, Core's
  own command index, while pwsh's queries cht.sh; same trigger, different source, and the
  `alias cheat=` needle passed regardless of target. **Word nav** stays `aligned` but is
  explicit that its pwsh half is a PSReadLine _default_, not configuration: nothing in
  `dotfiles-Windows` binds Ctrl+Arrow, so that half reports as a skip carrying the reason
  rather than a needle that cannot fail.

- **`maint-run` no longer looks wedged while a step is working.** `step()` sent every
  command's stdout and stderr to `$LOG` alone, while `log()` teed the `▶`/`✓`/`✗` lines to
  the terminal. A foreground `maint-run` therefore printed `▶ mise upgrade` and then showed
  **nothing at all** until the step ended. That is survivable when a step takes seconds; it
  is not on musl, where mise's `all_compile` default (every prebuilt runtime being
  glibc-linked) means `mise upgrade` COMPILES node/python/ruby from source — tens of minutes
  of dead terminal, against a `MAINT_MISE_TIMEOUT` ceiling of 45 of them **per step**, three
  mise steps deep. Nothing on screen separates "compiling V8" from "hung", so the operator
  interrupts it; mise discards the partial build, nothing is installed, and the next run
  starts the identical compile over. dotfiles-Alpine sat in that loop, rebuilding node
  24.20.0 from scratch daily and never finishing it.

  `step()` now MIRRORS the step to the terminal when stdout is a tty (`tee -a "$LOG"`), and
  keeps the exact log-only path when it is not — so **the scheduled run is unchanged** and
  only the interactive one gains output. Three properties are preserved deliberately:
  `</dev/null` still hands every step an EOF (the guard the comment above `step()` explains);
  the reported rc is `${PIPESTATUS[0]}`, the command's own status, not `tee`'s, because
  `pipefail` would otherwise blame the step for a `tee` that died on a full disk; and stdout
  is a pipe in the new arm and a file in the old — never a terminal — so a step that
  colourizes on `isatty` still sees false and `$LOG` keeps the same clean text.

- **The `mise outdated --bump` probe can no longer block on an invisible prompt.** It is the
  one command in the run that is not a `step()` call, so it alone inherited the caller's
  stdin — a terminal, under `maint-run` — while its stderr went to `/dev/null`. A mise that
  decided to prompt there (an untrusted config path, a credential) asked a question nobody
  could see and blocked until `MAINT_MISE_TIMEOUT` expired. It now takes `</dev/null` like
  every other command in the file, which turns that into the fast non-zero rc the
  "bump check UNAVAILABLE" gate directly below it already knows how to report.

## [v6.0.0] - 2026-08-31

### Changed

- **`V4-PROPOSAL.md` is deleted, and three duplicated doc sections with it (#678).** The
  v4 design record shipped in `v4.0.0` and had been carrying a status block, a reading
  guide, and file-path citations to modules its own rename retired (`zsh/maint.zsh`,
  `zsh/tools.zsh`, `zsh/options.zsh`, …). It was repo-meta, never in `core.manifest` and
  never vendored since #676, so **no OS repo and no host is affected** — the git history
  and the `v4.0.0` tag keep it losslessly. Its two surviving rationale paragraphs moved to
  `ARCHITECTURE.md` § "Load order is load-bearing" first: why bands are a convention rather
  than a partition, and why byte-compiled `.zwc` wordcode stays beside its fragment while
  every other mutable file moved to XDG. The third — why `CORE_PROFILE` did not gate
  bootstrap — died with the profile itself in #677.

  **Three duplicates removed, each of which was the wrong copy:**

  1. `RELEASE-STRATEGY.md` §5 "Checklists" duplicated `RELEASE-RUNBOOK.md` §1.1 while
     **omitting the `git checkout -b release/vX.Y.Z` step** the runbook calls mandatory —
     following it reproduced the tag-before-merge situation that burned `v4.11.0`. The
     runbook is now the only copy; §5's one unique paragraph (a rollback is an ordinary
     sync at an older pin and needs no un-merging) folded into §"Safe deployment".
  2. `RELEASE-STRATEGY.md` §3 "Repository architecture" put architecture in a release-policy
     doc, and its load-order chain **had been missing the `role`/85 band since v4.13**. The
     two designs it rejected (`case "$OS"` branches; a `common/` + `os/<name>/` monorepo)
     moved to `ARCHITECTURE.md` § "The problem this solves".
  3. `PARITY.md` § "Resolved decisions" was a narrative of four shipped keybinding decisions
     — CHANGELOG content living in a contract doc.

  **Two contradictions closed.** `ARCHITECTURE.md` is now the single home of the three-layer
  model; `CONTRIBUTING.md` said _"run the README's test"_ while `README.md` linked back to
  `CONTRIBUTING.md`, and that loop is gone (`CONTRIBUTING.md`'s own table stays — it is the
  _action_ framing). And the fan-out repo count is nine, sourced from `scripts/os-repos.txt`
  rather than restated: `RELEASE-STRATEGY.md` had said "nine" in three places and "eight-OS"
  in four, and `sync-core.sh` said "8 repos" beside its own "nine".

  Also trimmed: `PARITY.md:49` claimed per-shell extras were "noted as gaps below" in a file
  with zero `gap` rows; `README.md`'s Roadmap section was four checkboxes cargo-culted from
  Best-README-Template, two of them meta; and `RELEASE-STRATEGY.md`'s SemVer bullets
  collapsed to the one-sentence policy plus a pointer at `RELEASE-RUNBOOK.md` §1.0, which
  carries the better table and the three tiebreakers. Section citations across the fleet are
  now by **name** (`§"Safe deployment"`) rather than by number, so the next renumber cannot
  silently break them.

- **BREAKING — `CORE_PROFILE` is deleted (#677).** The `minimal`/`standard`/`full` knob
  shipped as one of v4.0.0's three headline features and never acquired a single adopter.
  Nothing in this repo or any of the nine OS repos ever wrote the `$ZSH_CFG/profile` file
  the loader read; no OS repo mentioned the variable at all; and `bootstrap-test.yml`
  asserted that a managed `~/.zshrc` must _not_ set it. Every host has always run `full`.

  `zsh/loader.zsh` now globs `NN-*.zsh`, sorts, byte-compiles and sources — with **no
  ceiling and no filter**. Three consequences, in the order they are likely to bite:

  1. **The loader no longer sets `CORE_PROFILE` in your shell.** It used to leave the
     resolved value behind deliberately. A host-local `99-local.zsh` that branches on
     `$CORE_PROFILE` now silently takes the empty branch — this is the one breakage that
     cannot be detected from here, and the reason this is a major.
  2. **`$ZSH_CFG/profile` is inert.** It is no longer read, and a host that hand-wrote one
     gets no warning that it stopped mattering. Delete it.
  3. **`core update` no longer names a profile** when the updater is missing; it names
     `60-update.zsh`, which is the fact you can act on.

  **It also closes the band-squatting footgun `VENDORING.md` documented but could not
  enforce.** The loader has no owner metadata — everything is flattened into one
  `$ZSH_CFG` — so the ceiling gated by _number_, not authorship: an OS repo filing
  `22-foo.zsh` in a Core band gap was treated as Core and _silently vanished_ under
  `CORE_PROFILE=minimal`. With nothing skipping fragments, a squatted number is merely
  unconventional. Bands remain a reservation convention worth respecting for the reason
  that outlives the gate: a flat directory holds exactly one `22-foo.zsh`, so a number an
  OS repo takes is a number a later Core release cannot.

  The alternative was building the profile-aware discovery surface `V4-PROPOSAL.md` §9
  deferred and never delivered — `core-help`'s rows and `_core_suggest`'s candidates are
  static literals that advertise band-55/60 verbs which `minimal` and `standard` did not
  load. That is real work for a feature with no users.

  `scripts/test-core.sh`'s profile section is **repurposed, not deleted**: eleven of its
  twelve assertions were ceiling-specific, but the glob and the sort are now the loader's
  entire filtering contract, so the section became the loader glob/sort contract — keeping
  the same-NN lexical tiebreak and adding the malformed-prefix, self-exclusion and
  dangling-symlink coverage the loader documented but nothing had ever asserted.

- **`tag-release.sh` refuses a breaking change in a non-major release.** The one rule in
  `RELEASE-STRATEGY.md` that nothing enforced, and the one whose failure is silent and
  fleet-wide: `MAJOR` is derived from the version, so a `BREAKING` entry tagged `X.Y+1.0`
  both files the break as a minor **and** force-moves the `vN` alias onto it — pushing it
  to every caller still pinned `@vN`, which is the whole fleet. It now fails at tag time
  unless the version is `X.0.0`.

  It reads the section for the version being released, not `[Unreleased]`: `release.sh`
  has already promoted the entries under `## [vX.Y.Z]` by then, so scanning `[Unreleased]`
  would read the empty section that was just opened and pass every time.

  No bypass, unlike `TAG_SKIP_AUDIT`. If the check fires and the entry is not really
  breaking, the answer is to reword the entry — a bypass here would be exercised exactly
  once, on the release that needed it most.

- **BREAKING — a vendored `core/` is no longer a copy of this whole repo (#676).**
  `scripts/sync-core.sh` now materializes exactly `core.manifest` ∪ a new **`core.vendor`**
  and nothing else. A vendored tree goes from **285 files / 5.6 MB to 182 files / 1.2 MB**
  — about 39 MB reclaimed across the nine repos.

  `CONTRIBUTING.md` had asserted for years that repo-meta and dev tooling were "**not**
  vendored into OS repos". It was false. The allowlist in `scripts/audit-core.sh` only kept
  those files out of `core.manifest`, which governs **symlinking into `$HOME`** — the
  subtree copied them to disk regardless. `audit-core.sh` said so plainly at the time
  ("'not shipped' means 'not in the manifest', not 'not on disk'") and the two documents
  simply disagreed. The largest single item shipped to every machine was
  `assets/demo.gif` at 1.8 MB — bigger than the entire Core payload, replicated nine
  times, and displayed by no OS repo's README.

  **`core.vendor` is the second list**, in `core.manifest`'s format, and every entry names
  the consumer that reads it from `core/`: `scripts/tool-versions.env` (MacBook, Offense,
  Defense), `scripts/check-capabilities.sh` (seven repos), `gitleaks.toml` (six),
  `.github/actions/setup-core-tools`, `examples/atuin-daemon.service` (Fedora and Debian
  bootstraps), and a handful more. If you cannot name a consumer, it does not belong there.

  **Dropped:** `CHANGELOG.md` (687 KB), `assets/` (1.8 MB), `.claude/`, `.devcontainer/`,
  the root docs, and the authoring half of `scripts/` — release tooling, the fan-out
  itself, benchmarks and dashboards, none of which anything on a box or in an OS repo runs.

  **There is no flag day.** `core_lock_expected_tree()` derives which shape to expect from
  the **pinned commit**: one carrying `core.vendor` is compared against the filtered tree,
  one predating it against its whole tree. On the day this merged, all nine repos still
  pinned older Core, took the whole-tree branch, and stayed `pristine`. The switch flips
  per-repo, exactly when that repo's `core.lock` moves.

- **BREAKING — `dotfiles-Offense`'s `make core-sync` is retired (#676).** It was the one
  sanctioned second writer, and the sanction rested on it stamping `core.lock` from _what
  it actually pulled_. A `git subtree pull --squash` merges the **whole** upstream tree and
  has no way to apply `core.vendor`, so "what it pulled" is no longer what a vendored
  `core/` should contain — the first pull after its lock moved would land all 285 files against
  an expectation of the filtered subset and be reported `TAMPERED`, correctly and with no hand-edit
  anywhere. Offense now takes the fan-out like every other repo. There is one producer:
  `core_vendor_materialize`.

- **`scripts/new-os-repo.sh` no longer vendors with `git subtree add` (#676).** A subtree
  add copies the whole tree, so from the moment `core.vendor` existed it would have
  scaffolded a repo that was `TAMPERED` on its first `make core-integrity`, before anyone
  touched it. It goes through the shared producer, so a new repo is born agreeing with the
  fleet.

- **`core-integrity.sh`'s header stopped overstating itself (#676).** It promised "one
  rev-parse each side, O(1)" and "never writes to a repo". The filtered side now rebuilds
  the expected tree (tens of milliseconds), and does so by writing loose objects that are
  unreferenced and gc-prunable. It now says it never changes a repo's **tracked state**,
  which is the claim that is actually true and the one that matters.

- **`scripts/parity-check.sh` derives the fzf palette needle instead of pinning a hex,
  and `PARITY.md`'s Theme row finally has a check (#679, #682).** The row needled the
  literal `query:#c0caf5:regular` in both shells. Core's half is now generated, so a
  style change rewrites `zsh/35-fzf.zsh` and leaves the hand-maintained
  `dotfiles-Windows` untouched — and the pinned form then failed on **both** halves,
  including the zsh one that had just done exactly the right thing, naming no fix that
  could be made from this repo. The row now tests the property it always meant
  (_both shells set an explicit fzf palette_), and a separate value comparison reports
  the real divergence: _Core is on style=moon (query #c8d3f5); dotfiles-Windows still
  carries #c0caf5_.

  `PARITY.md:27`'s **Theme** row had been marked `aligned` since it was written with no
  check behind it at all — one of the four rows that made PARITY.md's "every `aligned`
  row has a corresponding check" claim false. It has one now, and PARITY.md records
  what that check does and does not prove: it shares its pwsh evidence with the FZF
  palette row, because the fzf `--color` block is the only place `dotfiles-Windows`
  carries tokyonight colours at all. The accent half stays a genuine `gap`.

  `make check-pins` gains a third leg, `gen-theme.sh --refresh --check`, so
  "has upstream restyled tokyonight?" is answered on the weekly report-only path where
  the plugin pins already live — never on a PR's blocking path.

- **Three shell colours now match what nvim actually renders (#679).** Core's shell
  config carried `#27a1b9`, `#16161e` and `#283457` for tokyonight's `border_highlight`,
  `black` and `bg_visual`. Against the pinned tokyonight commit the plugin resolves
  `#29a4bd`, `#1d202f` and `#2e3c64` — so nvim and the shell have been painting different
  colours, and the hand-copied values were simply stale. Visible in fzf's border,
  scrollbar and gutter, and in lazygit's inactive border and selected-line background.
  This is the drift the generator exists to prevent, found by building it.

### Added

- **`core status` — the box can finally answer "am I current?" (#681).** Core shipped two
  provenance reporters, `scripts/fleet-drift.sh` (staleness) and `scripts/core-integrity.sh`
  (tamper), and **both are fleet-side**: they run from a dotfiles-core checkout or CI, never
  from the shell they configure. Meanwhile `core.lock` has been written to the root of every
  OS repo since B1 and **nothing on a box has ever read it**. So a laptop you had not touched
  in a month could tell you whether `bat` was installed (`core-doctor`) and which Core it
  carried (`core-version`, one line), but not whether that Core was current, which layers were
  live, or whether anything under `core/` had been hand-edited.

  `core status` (and the standalone `core-status`) composes what was already on disk into one
  scannable panel — no new vendored file, no network, no second implementation of anything:

  ```text
  dotfiles-core 5.5.0   v5.5.0 · 6a81418e · synced 17 hours ago
  OS layer      fedora  dnf · systemd
  Role layer    none
  Tools         38/41 present · 7/9 wired          core-doctor -v
  Integrity     core/ matches its commit
  ```

  Version from `core.version`; tag, commit and sync age from `core.lock` and its own commit
  date; the OS and role layers from the `80-os.zsh` / `85-<role>.zsh` symlink targets; the
  package manager and scheduler from `os.capabilities` (#663) through `_core_cap`, which is
  what the v5 capability declaration was for and the first place it shows itself to a human.
  The tool counts come from a new `_core_doctor_tally` that walks `_CORE_DOCTOR_GROUPS` and
  `_CORE_DOCTOR_WIRED` through core-doctor's own predicates, so the summary and the report it
  points at cannot disagree — a parity assertion pins the two.

  **`--json`** emits the same facts as one object, for a statusline or a provisioning gate,
  alongside `core-doctor --json`.

  **Every row degrades rather than errors, and the verb returns 0 throughout.** No `core.lock`,
  no git, a tarball deploy, an OS repo that has not re-bootstrapped since the fan-out — each is
  a normal state, not a fault, and each renders a stated "unknown" naming what could not be
  read. A status panel that fails on the box it describes is useless precisely when you need it.

  **Two things it deliberately does not claim.** It does not say how many releases behind you
  are: that needs Core's tags, and a consumer's `core/` is a vendored tree carrying none of
  Core's history, so answering would need the network. It does not reproduce
  `core-integrity.sh`'s `pristine`/`TAMPERED` verdict either: that comparison resolves the
  expected tree inside a **dotfiles-core** object store, which a consumer does not have — and
  `scripts/` is in neither `core.manifest` nor `core.vendor`, so those scripts leave the box
  entirely once #676's filtered vendoring ships. The weaker claim a box **can** make is the one
  the Integrity row makes: whether anything under `core/` has been edited since it was
  committed. That is the hazard operators actually hit, since the next `make sync` clobbers a
  hand-edit silently.

- **`core whatsnew` — a box can finally read what changed in the Core it carries (#680).**
  The verb renders the release-note sections between the version this machine last looked
  at (a state file under `$XDG_STATE_HOME/dotfiles-core/`) and the `core.version` it runs
  now, paged through `_core_page` like `core-help` and `core-doctor -v`. `--full` swaps the
  bullet leads for the prose; `--all` ignores the read mark. A once-per-bump nudge in
  `60-update.zsh` announces `Core moved X → Y` so the verb is discoverable at the moment it
  becomes useful, then stays quiet until the next bump.

  **Its data source is a new generated file, `CHANGELOG.recent.md`** — the last **8**
  released sections, ~49 KB — rendered by `scripts/gen-changelog-recent.sh`, committed, and
  listed in `core.vendor` so it rides along in every OS repo's `core/`.

  **The full `CHANGELOG.md` stays repo-meta and is still not vendored.** #680 rested on it
  already being on every box, and warned that #676 must not land "on autopilot" while this
  issue sat open assuming the file was there — which is exactly what happened. #784 measured
  `CHANGELOG.md` at ~707 KB, **36 % of the entire vendored tree and larger than all of
  `zsh/`**, and dropped it, taking this feature's only data source with it. #680 also
  pre-rejected a truncated changelog because "the vendored file would differ from the
  authored one, which `core-integrity` would have to special-case". That objection was
  correct against the old whole-tree comparison and is **obsolete** against #784's: the
  expected tree is derived from the _pinned commit_, so a file Core generates and commits is
  an ordinary tree entry needing **zero** special-casing. The digest costs 3.7 % where the
  file cost 36 %, and answers entirely offline.

  `[Unreleased]` is deliberately **excluded** from the digest. A box runs a released
  `core.version`, so an `[Unreleased]` entry describes code it does not have — and including
  it would make the digest stale on every changelog bullet, reddening the new audit gate on
  nearly every PR. Excluding it means the file changes exactly once per release, with
  exactly one regeneration site.

  **Three things keep it honest.** `scripts/release.sh` regenerates the digest immediately
  after promoting `[Unreleased]` — that promotion _changes which eight releases are recent_,
  so a release would otherwise fan out a digest describing a different Core than it ships.
  `scripts/tag-release.sh` now commits it alongside `core.version` and `CHANGELOG.md`: its
  pathspec is explicit, so an unlisted third file is not deferred but **silently dropped**
  from the release commit, leaving the worktree audit green and nine repos vendoring a stale
  changelog. And `scripts/audit-core.sh` **§9e** re-renders the digest and compares it
  byte-for-byte, failing with the exact regeneration command — because nothing else could
  catch it: §1c proves only that the path exists, §1e never walks it (it is data, not an
  `# entry` root), and `core-integrity.sh` compares tree hashes, where a consistently-stale
  blob hashes consistently and reads as `pristine` in all nine repos.

- **`scripts/lib/core-vendor.sh` — one definition of the vendored set (#676).**
  `core_vendor_paths` / `core_vendor_keeps` / `core_vendor_tree` /
  `core_vendor_effective_tree` / `core_vendor_materialize`. Three callers needed the answer
  from different sides — `sync-core.sh` and `new-os-repo.sh` produce the tree,
  `core-integrity.sh` verifies it — and two implementations of one filter would have
  re-created #556 one layer down: a producer computing a different subset would pass its
  own post-fan-out assertion and be reported `TAMPERED` by an unrelated command later.

  The filter is read from `${sha}:core.manifest` / `${sha}:core.vendor` — **the commit,
  never a working tree**. That is what makes the producer building inside the consumer and
  the verifier rebuilding inside Core agree by construction.

  The tree is built **additively**, feeding only the kept paths into a temporary index via
  `update-index --index-info`. The subtractive shape ends in
  `xargs -0 … update-index --force-remove`, whose empty-input behaviour is not portable
  (GNU needs `-r`, BSD/macOS differs by release, `-r` is not portable) — and an empty
  keep-set is precisely what a mis-parsed allowlist produces. Additively it is a clean
  no-op. File modes come straight from `ls-tree`, so the exec bits §2 asserts survive.

- **Three audit sections for the second list (#676).** §1c fails a `core.vendor` entry
  naming a path that does not exist (a typo matches nothing and silently shrinks the
  vendored set). §1d fails a path claimed by both lists — a duplicate is harmless to the
  tree today, which is exactly why it would sit there until someone removed the manifest
  line and silently unshipped a Core file that "was still listed". §1e walks the
  **transitive closure** from `# entry` roots declared in `core.vendor` and fails when a
  vendored script reaches a file nobody vendors.

  §1e walks from declared entry points rather than sweeping every vendored script, and the
  distinction is load-bearing: a sweep's first two findings are `scripts/release.sh`
  reaching `CHANGELOG.md` and `gen-release-notes.sh` reaching `cliff.toml`, leaving only
  the choice between handing back 687 KB and starting a suppression list — and a gate whose
  first act is to demand a suppression is a gate someone turns off. `_core_vendor_ref_hits`
  in `common.sh` does the extraction and documents what it deliberately cannot see
  (computed paths, Lua `require`s, YAML); those four paths are hand-listed in `core.vendor`
  with their consumers named, the posture §1b already takes toward `.claude/`.

- **`theme/palette.toml` is the single source of truth for colour, and
  `scripts/gen-theme.sh` renders every consumer from it (#679).** Around ninety hex
  literals were previously kept in step **by comment** across thirteen files —
  `tmux/tmux.conf`, three `tmux/scripts/*.sh` helpers, `starship/starship.toml`,
  `lazygit/config.yml`, five `zsh/*.zsh` modules, `lib/ux.sh` and
  `examples/starship.showcase.toml`. Six of those comments said "kept in sync with
  starship.toml + tmux.conf `@tn_*`" in as many words, and nothing checked any of them:
  a hand-edit to one file was a valid, lintable, shippable change that fanned a
  half-recoloured stack out to nine repos.

  `nvim/` never had the problem — it holds zero hex literals and asks the plugin
  (`nvim/lua/gerrrt/utils/palette.lua`). This applies that argument to everything else.
  Consumers carry marked `# core:theme:gen <id>` regions; everything outside them stays
  hand-authored. `make gen-theme` renders, `make check-theme` reports drift, and
  `audit-core.sh` §9d makes it a blocking gate on every commit and every CI leg.

  The palette is **derived, not typed**: `--refresh` resolves it from the tokyonight
  commit pinned in `nvim/lazy-lock.json`, and refuses to run against an installed plugin
  that is off that pin or a `style` that disagrees with `palette.lua` — which finally
  makes that file's "keep the two in sync" comment a machine check. Style selection is
  **generation-time only**: there is no runtime `CORE_THEME` and none is planned, because
  the consumers are static files (starship and lazygit read fixed config paths) and
  regenerating on a live box would dirty the vendored `core/` tree that
  `scripts/core-integrity.sh` exists to keep pristine.

  `theme/palette.toml` is **not vendored** — it is a generation-time input, accounted for
  in `audit-core.sh`'s `META_ALLOWLIST`. Its outputs ship; it does not.

### Removed

- **Five dead `FZF_*` exports are deleted (#682).** `FZF_CTRL_T_COMMAND`,
  `FZF_ALT_C_COMMAND`, `FZF_CTRL_R_OPTS`, `FZF_CTRL_T_OPTS` and `FZF_ALT_C_OPTS` in
  `zsh/35-fzf.zsh` were read by exactly one thing: fzf's own stock key-binding widgets,
  which Core **never loads** — there is no `eval "$(fzf --zsh)"` anywhere in `zsh/` or
  `lib/`, and `zsh/00-tools.zsh` touches fzf only for `HAVE_FZF` detection. Core defines
  its own widgets, and they ignore every one of these: `_fzf_file_no_hidden` builds its
  own `fd … | fzf --preview "$_FZF_PREVIEW_CMD"` and `_fzf_history_clean` its own
  `--prompt`. Same class as config that looks load-bearing and is inert.

  Deleted here rather than in #682 proper because their values embed palette colours, and
  #679's theme generator would otherwise have carried dead config forward into the new
  mechanism. #682 remains open for its other two bugs (the unbound `Alt+C`, and
  `parity-check.sh`'s unproven one-to-one claim).

## Older releases

`v5.5.0` and every release before it are in
[`docs/archive/CHANGELOG-v5-and-older.md`](docs/archive/CHANGELOG-v5-and-older.md), moved out of
this file once it passed 16,000 lines. Nothing reads them; `CHANGELOG.recent.md` and the
release tooling use only the newest sections.
