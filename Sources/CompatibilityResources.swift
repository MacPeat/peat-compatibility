import Foundation

/// SwiftPM owns the bundle layout. Consumers only need the JSON locations.
public enum CompatibilityResources {
    public static var recipes: URL {
        get throws { try resource("recipes") }
    }

    public static var games: URL {
        get throws { try resource("games") }
    }

    private static func resource(_ name: String) throws -> URL {
        guard let url = Bundle.module.url(forResource: name, withExtension: nil) else {
            throw CocoaError(.fileNoSuchFile, userInfo: [NSFilePathErrorKey: name])
        }
        return url
    }
}
