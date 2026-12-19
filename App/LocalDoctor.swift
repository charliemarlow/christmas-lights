import AppKit
import Security

// Local report for support and upgrades. No settings values, account names,
// paths, process arguments or screen contents appear in the result.
enum LocalDoctor {
    static func report(store: WorkshopStore, prefix: URL) -> Object {
        func bundle(_ path:String, _ expected:String) -> Object {
            let url = prefix.appendingPathComponent(path)
            guard FileManager.default.fileExists(atPath:url.path) else { return ["installed":false] }
            guard let info = Bundle(url:url), info.bundleIdentifier == expected else {
                return ["installed":true,"recognized":false]
            }
            var ref: SecStaticCode?
            let made = SecStaticCodeCreateWithPath(url as CFURL,[],&ref)
            let valid = made == errSecSuccess && ref.map { SecStaticCodeCheckValidity($0,[],nil)==errSecSuccess } == true
            var result: Object = ["installed":true,"recognized":true,"signatureIntact":valid,
                                  "version":info.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String ?? "?",
                                  "build":info.object(forInfoDictionaryKey:"CFBundleVersion") as? String ?? "?"]
            if expected == "local.jess.christmas-lights" {
                let live = NSRunningApplication.runningApplications(withBundleIdentifier:expected)
                let matching = live.filter {
                    !$0.isTerminated && $0.bundleURL?.resolvingSymlinksInPath().path == url.resolvingSymlinksInPath().path &&
                    $0.processIdentifier != ProcessInfo.processInfo.processIdentifier && $0.isFinishedLaunching && $0.activationPolicy == .accessory
                }
                result["runningMenuProcesses"] = matching.count
            }
            return result
        }
        var report:Object = ["ok":true,"version":CLI.version,"isolatedSettings":store.fixture,
                             "app":bundle("Applications/Christmas Lights.app","local.jess.christmas-lights"),
                             "saver":bundle("Library/Screen Savers/Christmas Lights.saver","local.jess.christmas-lights.saver"),
                             "cards":Album.entries.count,"settingsCount":Catalog.items.count]
        let alias = prefix.appendingPathComponent(".local/bin/lights")
        let intended = prefix.appendingPathComponent("Applications/Christmas Lights.app/Contents/MacOS/lights")
        report["shortcutMatches"] = FileManager.default.isExecutableFile(atPath:alias.path) &&
            alias.resolvingSymlinksInPath().path == intended.resolvingSymlinksInPath().path
        do {
            _ = try store.read()
            report["settingsValid"] = true
        } catch {
            report["ok"] = false
            report["settingsValid"] = false
            report["problem"] = (error as? LightError)?.code ?? "io"
        }
        do {
            let ids = try store.packIDs()
            let invalid = ids.filter { (try? store.pack($0)) == nil }.count
            report["packCount"] = ids.count
            report["invalidPackCount"] = invalid
            if invalid > 0 { report["ok"] = false }
        } catch {
            report["ok"] = false
            report["packProblem"] = (error as? LightError)?.code ?? "io"
        }
        return report
    }
}
