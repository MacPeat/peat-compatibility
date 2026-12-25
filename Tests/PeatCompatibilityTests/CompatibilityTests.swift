import Foundation
import PeatCompatibility
import XCTest

final class CompatibilityTests: XCTestCase {
    private func files(_ directory: URL) throws -> [URL] {
        let files = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "json" }
        XCTAssertFalse(files.isEmpty, directory.path)
        return files
    }

    private struct Game: Decodable {
        let id, title, status: String
        let steam_appid: Int?
        let lastVerified: String?
        let renderer: String?
        let verified: [String: String]?
        let knownIssues: [Issue]?
        struct Issue: Decodable {
            let symptom: String
            let fixedIn: String?
        }
    }

    private struct Recipe: Decodable {
        let schemaVersion: Int
        let id, kind: String
        let engine, gameRenderer: String?
        let steps: [Step]
        let previewRoute: Preview?
        struct Preview: Decodable {
            let renderer, gameRenderer: String?
            let steps: [Step]?
        }
        struct Step: Decodable {
            let type: String
            let package, url, sha256: String?
        }
    }

    private struct BlizzardRecipe: Decodable {
        let kind: String
        let engine, gameRenderer: String?
        let steps: [Step]
        struct Step: Decodable {
            let type: String
            let name, value: String?
            let pin: Pin?
            struct Pin: Decodable {
                let environment: [String: String]?
            }
        }
    }

    func testBattleNetWineSettingsAreScopedToTheLauncher() throws {
        let file = try CompatibilityResources.recipes.appending(path: "launchers/battle-net.json")
        let recipe = try JSONDecoder().decode(BlizzardRecipe.self, from: Data(contentsOf: file))
        let pin = try XCTUnwrap(recipe.steps.first { $0.type == "pin" }?.pin)
        for key in ["WINE_SIMULATE_WRITECOPY", "WINE_LARGE_ADDRESS_AWARE"] {
            XCTAssertEqual(pin.environment?[key], "1")
            XCTAssertFalse(recipe.steps.contains { $0.type == "environment" && $0.name == key })
        }
        XCTAssertNil(pin.environment?["HB_FIBER_MIRROR"])
        XCTAssertFalse(recipe.steps.contains { $0.type == "sync" })
        XCTAssertNil(recipe.engine)
    }

    func testDiabloIVUsesPerGameSettingsAndLeavesTheLauncherToBattleNet() throws {
        let file = try CompatibilityResources.recipes.appending(path: "games/diablo-iv.json")
        let recipe = try JSONDecoder().decode(BlizzardRecipe.self, from: Data(contentsOf: file))
        XCTAssertEqual(recipe.kind, "game")
        XCTAssertEqual(recipe.gameRenderer, "d3dmetal")
        XCTAssertTrue(recipe.steps.allSatisfy { $0.type == "environment" || $0.type == "note" })
        let vars = recipe.steps.filter { $0.type == "environment" }
        XCTAssertEqual(vars.count, 3)
        XCTAssertEqual(vars.first { $0.name == "HB_FIBER_MIRROR" }?.value, "0")
        XCTAssertEqual(vars.first { $0.name == "ROSETTA_ADVERTISE_AVX" }?.value, "1")
        XCTAssertEqual(vars.first { $0.name == "CX_APPLEGPTK_LIBD3DSHARED_PATH" }?.value,
                       "${renderers}/d3dmetal/external/libd3dshared.dylib")
    }

    func testBundleContent() throws {
        let root = try CompatibilityResources.games.deletingLastPathComponent()
        for excluded in ["reports", "derived", "Scripts", "site", "steam-art.json", "anticheat.json"] {
            XCTAssertFalse(FileManager.default.fileExists(atPath: root.appendingPathComponent(excluded).path))
        }
        var recipes: [String: Recipe] = [:]
        let decoder = JSONDecoder()
        for kind in ["game", "launcher", "tweak"] {
            for file in try files(CompatibilityResources.recipes.appendingPathComponent(kind + "s")) {
                let recipe = try decoder.decode(Recipe.self, from: Data(contentsOf: file))
                XCTAssertEqual(recipe.schemaVersion, 1, file.path)
                XCTAssertEqual(recipe.kind, kind, file.path)
                XCTAssertEqual(file.lastPathComponent, recipe.id + ".json")
                XCTAssertFalse(recipe.steps.isEmpty, recipe.id)
                var routes = [(recipe.gameRenderer, recipe.steps)]
                if let preview = recipe.previewRoute {
                    let inherited = preview.renderer == nil ? recipe.gameRenderer : nil
                    routes.append((preview.gameRenderer ?? inherited, try XCTUnwrap(preview.steps)))
                }
                for (choice, steps) in routes {
                    guard let mode = choice else { continue }
                    XCTAssertEqual(kind, "game", recipe.id)
                    XCTAssertFalse(steps.contains { $0.type == "renderer" }, recipe.id)
                    XCTAssertTrue(["dxmt", "d3dmetal", "dxvk", "vkd3d", "wined3d", "mullion", "winemetalgl"].contains(mode), recipe.id)
                    let row = try CompatibilityResources.games.appending(path: recipe.id + ".json")
                    XCTAssertEqual(try decoder.decode(Game.self, from: Data(contentsOf: row)).id, recipe.id)
                }
                XCTAssertNil(recipes.updateValue(recipe, forKey: recipe.id.lowercased()), recipe.id)
                for step in recipe.steps + (recipe.previewRoute?.steps ?? []) where step.type == "installer" {
                    XCTAssertFalse((step.package ?? "").isEmpty, recipe.id)
                    XCTAssertNil(step.url, recipe.id)
                    XCTAssertNil(step.sha256, recipe.id)
                }
            }
        }
        var appIDs = Set<Int>()
        for file in try files(CompatibilityResources.games) {
            let game = try decoder.decode(Game.self, from: Data(contentsOf: file))
            XCTAssertEqual(file.lastPathComponent, game.id + ".json")
            XCTAssertFalse(game.title.isEmpty)
            if let appID = game.steam_appid { XCTAssertTrue(appIDs.insert(appID).inserted, game.id) }
            if game.status == "verified-local" { XCTAssertNotNil(game.lastVerified, game.id) }
            if game.status.hasPrefix("blocked-") { XCTAssertNil(game.renderer, game.id) }
            for issue in game.knownIssues ?? [] {
                if let engine = issue.fixedIn { XCTAssertEqual(recipes[game.id]?.engine, engine, game.id) }
            }
        }
    }
}
