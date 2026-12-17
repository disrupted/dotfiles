# dotfiles

Public repo; mirrors `$HOME` and is deployed by `mise dot apply` (see `.config/mise/config.toml`).

- Never add secrets, work or client-specific content. Work files go in the private `~/.dotfiles-private`, secrets in fnox.
- Edit files here, not their symlinks in `~`. New files must be `git add`ed before `mise dot apply` deploys them.
- OS-specific files go in `os/<os>/`, OS-specific mise config in `.config/mise/config.<os>.toml`.
- Homebrew is not installed. Install software natively in this order: a mise tool in `[tools]`, then `macos-app` for GUI apps (from an official cask via `cask = "…"`, or a declared download). Self-updating apps only need the first install. Use the `brew`/`brew-cask` bootstrap providers only as a fallback, and only for official formulae and casks. No third-party taps, since those need Ruby.
- For dev tooling prefer fast, natively compiled tools (Rust, Zig, Crystal, …). Avoid Node.js and other heavy runtimes. If a JS-based tool has no native alternative, run it on Bun.
- The global mise config only holds tools needed everywhere. Project tools, such as framework language servers, belong in the project's `mise.toml`.
- Write scripts in Nushell. POSIX shell only for tiny scripts where startup time matters.
- Comment only what wouldn't be understood six months from now. No section banners, no restating the code.
- Conventional Commits (`feat(scope): …`). Don't commit or push unless asked.
