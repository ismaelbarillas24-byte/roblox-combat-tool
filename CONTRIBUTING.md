# Contributing

Thanks for helping! Bug reports, fixes and new examples are all welcome.

## Reporting a bug

Open an issue with the **Bug report** form. The most useful things to include are your version (top of **CombatTool → Config**), R6 or R15, and any lines from the Output window that mention CombatTool.

## Changing the code

The source lives in `src/`. `CombatTool.rbxmx` is built from it, so never edit the `.rbxmx` by hand.

1. Edit the files in `src/`.
2. Test in Studio, either way:
   - **Rojo:** `rojo serve dev.project.json`, connect from the Rojo plugin, and the tool appears in StarterPack and updates live as you save.
   - **No tools:** run `python3 build_model.py`, then insert the new `CombatTool.rbxmx` into StarterPack.
3. Try it on both an R15 and an R6 dummy (Avatar tab → Rig Builder), and with **Test → Start** using 2 players if you changed anything about player-vs-player hits.
4. Run `python3 build_model.py` and commit the updated `CombatTool.rbxmx` with your change. CI checks that the two match.

## Guidelines

- The client asks, the server decides. Never trust a value the client sends.
- New behaviour goes behind a setting in `Config.luau` with a short comment, and its default shouldn't change how the tool plays today.
- Things only some games need (UI, stats, special moves) usually fit better as a file in `examples/` than in the tool itself.
- Add a line to `CHANGELOG.md`.

## Releasing (maintainers)

Bump the version at the top of `src/Config.luau` and in `CHANGELOG.md`, rebuild and commit. Then either:

- go to **Actions → Release → Run workflow**, type the version (e.g. `v1.1.0`) and click **Run workflow**, or
- push a tag: `git tag v1.1.0 && git push origin v1.1.0`

The Release workflow builds `CombatTool.rbxmx`, creates the tag and attaches the file to a new GitHub Release.
