# Peat Compatibility

Game and launcher recipes, compatibility results and play reports for [Peat](https://github.com/MacPeat/Peat) on Apple silicon. The initial data and tools come from [Highball's open compatibility database](https://github.com/gauthierpiarrette/highball-db). The original results retain their sources and testing context.

[Report a game or launcher](https://github.com/MacPeat/peat-compatibility/issues/new?template=report.yml) · [Browse games](db/games/) · [Browse recipes](recipes/)

| Directory | Contents |
| --- | --- |
| [recipes](recipes/) | Configuration steps for games, launchers and Windows dependencies |
| [db/games](db/games/) | One curated entry per title with evidence and known issues |
| [db/reports](db/reports/) | Individual play reports, stored as JSON Lines |
| [db/steam-art.json](db/steam-art.json) | Alternate Steam headers for games missing their standard image, maintained with [steam-art.py](Scripts/steam-art.py) |
| [db/derived](db/derived/) | Compatibility predictions derived from ProtonDB |
| [db/anticheat.json](db/anticheat.json) | Anti-cheat information with its [source notice](db/anticheat.LICENSE) |

## Contribute a recipe

Use the [Peat recipe v1 schema](https://github.com/MacPeat/Peat/blob/3717362a496b2584184c00af12eef78063e0178a/schemas/recipe-v1.schema.json). Start with **Settings → Recipes → … → Export Recipe…** or `peat recipe export <id>`. Keep `"schemaVersion": 1` and the existing game ID. Record what you tested. Validate the file with `peat recipe validate <file.json>` and review it in [Peat’s import flow](https://github.com/MacPeat/Peat/blob/3717362a496b2584184c00af12eef78063e0178a/docs/recipe.md) before submitting it.

The recipe’s `engine` and optional `previewRoute.engine` select profiles in [Peat’s local Swift package](https://github.com/MacPeat/Peat/tree/3717362a496b2584184c00af12eef78063e0178a/Packages/PeatCatalog). An installer step selects a [catalog package](https://github.com/MacPeat/Peat/blob/3717362a496b2584184c00af12eef78063e0178a/Packages/PeatCatalog/packages/installers.json) by ID. A simplified Steam step looks like this.

```json
{ "type": "installer", "package": "steam", "label": "SteamSetup", "arguments": ["/S"] }
```

The catalog owns download URLs and checksums. Peat resolves those references in memory when it loads a recipe. When importing a new upstream recipe, move any new installer sources to the catalog first. A report or a `lastVerified` entry can describe a custom runtime, even if Peat does not offer it for installation.

### Choose a graphics mode for one game

Set `gameRenderer` on a `"kind": "game"` recipe whose `id` matches the game record. Pick a mode the selected profile supports (`dxmt`, `d3dmetal`, `dxvk`, `vkd3d` or `wined3d`). A one-time launch choice takes precedence, followed by the player's **Mode for this game** setting, then the recipe. A game with `nativeVulkan` set to `true` ignores this field. Reapply the recipe without `gameRenderer` to clear its choice.

The top-level `renderer` suggests an environment default. A route with `gameRenderer` cannot also include a `renderer` step, which changes the whole environment. A preview route inherits `gameRenderer` unless it names its own renderer.

## Validate changes

The Swift package exposes `CompatibilityResources.games` and `CompatibilityResources.recipes` through the `PeatCompatibility` library. Its resource bundle contains the curated game rows and recipe directories. Raw reports, predictions, site output and management scripts stay outside it. Run the package tests on macOS 27 or later with Xcode 27. The package uses Swift 6 language mode with full concurrency checking.

```sh
swift test
```

Publish changes as semantic version tags. Peat pins the chosen version in Xcode's `Package.resolved`. To test unpublished changes, add this checkout to the app project as a local package override and run Peat's tests.

### Report maintenance

The independent contributor and report ingestion tools use Python 3. They run outside the app build.

```sh
python3 Scripts/validate-db.py
python3 Scripts/test-ingest.py
```

To check the schema and active references locally, check out Peat alongside this repository and run the following commands. CI pins the supported Peat commit in [ci.yml](.github/workflows/ci.yml). Update it when adopting a new catalog entry or schema.

```sh
npm exec --yes --ignore-scripts --package=ajv-cli@5.0.0 -- ajv validate --spec=draft2020 -s ../Peat/schemas/recipe-v1.schema.json -d "recipes/*/*.json"
python3 Scripts/validate-db.py --catalog ../Peat/Packages/PeatCatalog
```

Reports imported from Highball without a `repository` field refer to `gauthierpiarrette/highball-db`. New records include the repository, so the two projects can use the same issue number independently. Preserve the existing rows when updating a game.

## Data licenses

Curated game data, recipes and reports are [CC0-1.0](LICENSE). Predictions in [db/derived](db/derived/LICENSE) carry ODbL-1.0 terms and attribution. Anti-cheat data from [Are We Anti-Cheat Yet?](https://areweanticheatyet.com/) retains its [MIT notice](db/anticheat.LICENSE).
