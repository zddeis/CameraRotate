# Plugin project rules (read before editing)

Stack: Rojo + Wally, Luau, React-Lua (`jsdotlua/react`, `jsdotlua/react-roblox`). Never use Roact.

## Architecture
- `src/init.server.luau` is a thin bootstrapper. Do not add feature logic there.
- `Core/` = Maid, Logger, Settings, Theme, Actions, Signal. `Plugin/` = Toolbar, Widget, Tool.
- `UI/` = React components, hooks, and `App.mount`. `Features/` = actual plugin logic (no UI library code).
- React/ReactRoblox are required only through `src/Deps.luau`.
- Modules receive `plugin` and dependencies explicitly or via the `context` table (plugin, config, maid, logger, settings, actions, widget, tool).

## Rules
1. Every DataModel change goes through `context.actions:Run(name, fn)`.
2. Every connection, instance or callback needing cleanup goes through a Maid (it cleans in reverse order).
3. Colors come from the Studio theme: `Theme.getColor` / `useTheme()`. No hardcoded colors.
4. Use `React.createElement` (alias `e`). No JSX, no Roact.
5. Persistent user preferences go through `Settings` / `useSetting`.
6. Core and Plugin modules use `--!strict`. Keep types accurate.
7. Do not add dependencies without asking the user.

## Workflow
- Rebuild everything (install → sourcemap → package types → format → lint → build → install): `./rebuild.sh`
  (`./rebuild.sh --no-install` to skip copying into Studio).
- `wally install` → `rojo sourcemap default.project.json -o sourcemap.json` → `wally-package-types --sourcemap sourcemap.json Packages/`
- Build: `./build.sh` (writes `<ProjectName>.rbxm`). Install into Studio: `./install.sh`.
  `rojo build --plugin` does **not** work on Linux/Wine, which is why these scripts exist.
  `install.sh` auto-detects the Vinegar/Wine plugins folder; override with
  `./install.sh /path/to/Plugins` or `ROBLOX_PLUGINS_DIR=/path/to/Plugins ./install.sh`.
- Format: `stylua src`. Lint: `selene src`.
- After changes, reload the plugin in Studio and check the Output window for warnings.
