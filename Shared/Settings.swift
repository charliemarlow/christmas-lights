import Foundation
import CoreFoundation
import AppKit

typealias Object = [String: Any]

struct LightError: Error, CustomStringConvertible {
    let code: String
    let description: String
    let field: String?
    init(_ code: String, _ description: String, _ field: String? = nil) {
        self.code = code
        self.description = description
        self.field = field
    }
    var json: Object {
        var error: Object = ["code": code, "message": description]
        if let key = field { error["field"] = key }
        return ["ok": false, "error": error]
    }
}

func jsonData(_ value: Any, pretty: Bool = true) throws -> Data {
    let options: JSONSerialization.WritingOptions = pretty ? [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes, .fragmentsAllowed] : [.sortedKeys, .withoutEscapingSlashes, .fragmentsAllowed]
    return try JSONSerialization.data(withJSONObject: value, options: options)
}

func jsonString(_ value: Any, pretty: Bool = false) -> String {
    (try? String(decoding: jsonData(value, pretty: pretty), as: UTF8.self)) ?? "null"
}

func jsonNumber(_ value: Any?) -> Double? {
    guard let n = value as? NSNumber, CFGetTypeID(n) != CFBooleanGetTypeID(), n.doubleValue.isFinite else { return nil }
    return n.doubleValue
}

enum Kind {
    case toggle
    case number(Double, Double)
    case integer(Int, Int)
    case option([String])
    case color
    case palette
    case shape
}

struct Knob {
    let key: String
    let label: String
    let group: String
    let kind: Kind
    let initial: Any
    let hint: String
    let pack: Bool

    init(_ key: String, _ group: String, _ label: String, _ kind: Kind, _ value: Any, _ hint: String = "", pack: Bool = true) {
        self.key = key
        self.group = group
        self.label = label
        self.kind = kind
        initial = value
        self.hint = hint
        self.pack = pack
    }

    static let colorRule = "^#[0-9A-Fa-f]{6}$"
    var schema: Object {
        var s: Object = ["title": label, "default": initial, "x-group": group, "x-pack": pack]
        if !hint.isEmpty { s["description"] = hint }
        switch kind {
        case .toggle: s["type"] = "boolean"
        case let .number(a, b): s["type"] = "number"; s["minimum"] = a; s["maximum"] = b
        case let .integer(a, b): s["type"] = "integer"; s["minimum"] = a; s["maximum"] = b
        case .option(let values): s["type"] = "string"; s["enum"] = values
        case .color: s["type"] = "string"; s["pattern"] = "^(#[0-9A-Fa-f]{6})?$"
        case .palette:
            s["type"] = "array"; s["maxItems"] = 24
            s["items"] = ["type": "string", "pattern": Self.colorRule]
        case .shape:
            let coordinate: Object = ["type": "number", "minimum": -6, "maximum": 6]
            func segment(_ n: Int) -> Object {
                ["type": "array", "minItems": n, "maxItems": n, "items": coordinate]
            }
            s["type"] = "array"
            s["anyOf"] = [["maxItems": 0] as Object,
                          ["minItems": 3, "maxItems": 64, "prefixItems": [segment(2)],
                           "items": ["oneOf": [segment(2), segment(4), segment(6)]]] as Object]
        }
        return s
    }

    func check(_ value: Any) throws {
        func fail(_ expected: String) -> LightError {
            LightError("invalid_value", "\(key) needs \(expected).", key)
        }
        func validColor(_ s: String) -> Bool {
            s.utf8.count == 7 && s.first == "#" && s.dropFirst().allSatisfy { $0.isASCII && $0.isHexDigit }
        }
        switch kind {
        case .toggle:
            guard let n = value as? NSNumber, CFGetTypeID(n) == CFBooleanGetTypeID() else { throw fail("true or false") }
        case let .number(a, b):
            guard let n = jsonNumber(value), (a...b).contains(n) else { throw fail("a number between \(a) and \(b)") }
        case let .integer(a, b):
            guard let n = jsonNumber(value), n.rounded() == n, (Double(a)...Double(b)).contains(n) else {
                throw fail("an integer between \(a) and \(b)")
            }
        case .option(let options):
            guard let s = value as? String, options.contains(s) else { throw fail("one of \(options.joined(separator: ", "))") }
        case .color:
            guard let s = value as? String, s.isEmpty || validColor(s) else { throw fail("#RRGGBB or an empty string to follow the theme") }
        case .palette:
            guard let s = value as? [String], s.count <= 24, s.allSatisfy(validColor) else { throw fail("a list of up to 24 #RRGGBB colors") }
        case .shape:
            guard let parts = value as? [[Any]], parts.isEmpty || (3...64).contains(parts.count) else {
                throw fail("an empty list or 3–64 path segments")
            }
            for (i, part) in parts.enumerated() {
                guard (i == 0 ? [2] : [2,4,6]).contains(part.count),
                      part.allSatisfy({ if let n = jsonNumber($0) { return abs(n) <= 6 }; return false }) else {
                    throw fail("a starting [x,y] and 2, 4 or 6 numbers per segment in −6…6. Check segment \(i + 1)")
                }
            }
        }
    }

    func parse(_ text: String) throws -> Any {
        let result: Any
        switch kind {
        case .color, .option:
            if text.first == "\"", let s = try? JSONSerialization.jsonObject(with: Data(text.utf8), options: .fragmentsAllowed) as? String {
                result = s
            } else { result = text }
        default:
            guard text.utf8.count <= 65536,
                  let v = try? JSONSerialization.jsonObject(with: Data(text.utf8), options: .fragmentsAllowed) else {
                throw LightError("invalid_json", "Supply \(key) as a JSON value.", key)
            }
            result = v
        }
        try check(result)
        return result
    }
}

enum Catalog {
    static let items: [Knob] = [
        Knob("lightsPowered", "Lights", "Menu bar power", .toggle, true, "Raise or retract the desktop overlay.", pack: false),
        Knob("lightsEdgeMask", "Lights", "Edges", .integer(0,15), 15, "Add top 1, right 2, bottom 4 and left 8."),
        Knob("lightsTheme", "Lights", "Theme", .option(LightsTheme.allCases.map(\.rawValue)), "Classic"),
        Knob("bulbShape", "Lights", "Glass", .option(BulbShape.allCases.map(\.rawValue)), "Mini incandescent"),
        Knob("bulbSize", "Lights", "Bulb scale", .number(0.65,1.85), 1.0),
        Knob("bulbSpacing", "Lights", "Spacing", .number(14,120), 37.0, "Approximate distance in points."),
        Knob("bulbPalette", "Lights", "Custom colors", .palette, [String](), "Use [] for the theme colors."),
        Knob("bulbPath", "Lights", "Glass outline", .shape, [[Double]](), "A move followed by lines, quadratic or cubic curves in local points. Use [] for stock glass."),
        Knob("bulbBrightness", "Lights", "Brightness", .number(0,1.8), 1.0),
        Knob("glowRadius", "Lights", "Bloom radius", .number(2,32), 10.0, "Radius in local points before bulb scaling."),
        Knob("glowOpacity", "Lights", "Glow opacity", .number(0,1), 0.43),
        Knob("socketColor", "Lights", "Socket", .color, "#213624"),
        Knob("twinkleSpeed", "Animation", "Twinkle tempo", .number(0.25,2.5), 1.0),
        Knob("twinkleIntensity", "Animation", "Twinkle depth", .number(0,1), 1.0),
        Knob("steady", "Animation", "Keep lights steady", .toggle, false),
        Knob("twinkleMode", "Animation", "Pattern", .option(["Filament","Chase","Tide","Duet","Sparkle"]), "Filament"),
        Knob("filamentHeat", "Animation", "Heat time", .number(0.025,0.7), 0.075, "Filament warm-up time constant in seconds."),
        Knob("filamentCool", "Animation", "Cool time", .number(0.025,0.7), 0.14, "Filament cool-down time constant in seconds."),
        Knob("cordColor", "Cord", "Wire", .color, "", "Leave empty to use the current theme."),
        Knob("cordWidth", "Cord", "Wire width", .number(0,4), 1.0),
        Knob("cordSag", "Cord", "Drape", .number(0,16), 2.0, "Amplitude of the wave in points."),
        Knob("cordBounce", "Cord", "Spring strength", .number(0.3,2), 1.0),
        Knob("cordTension", "Cord", "Tension", .number(0,120), 38.0),
        Knob("eraserEnabled", "Cord", "Push cord away", .toggle, true, pack: false),
        Knob("eraserDelay", "Cord", "Return delay", .number(0,10), 3.0, "Seconds before springing back."),
        Knob("eraserRadius", "Cord", "Push radius", .number(24,200), 76.0),
        Knob("snowfall", "Snow", "Snowfall", .toggle, false),
        Knob("snowColor", "Snow", "Snow tint", .color, "", "Leave empty to follow the theme."),
        Knob("snowOpacity", "Snow", "Snow opacity", .number(0,1), 1.0),
        Knob("snowTool", "Tools", "Snow tool", .option(SnowTool.allCases.map(\.rawValue)), "Shovel", pack: false),
        Knob("snowHoldShift", "Tools", "Require Shift", .toggle, true, pack: false),
        Knob("skyTop", "Night sky", "Zenith", .color, "", "Saver and previews only."),
        Knob("skyBottom", "Night sky", "Horizon", .color, "", "Saver and previews only."),
        Knob("starCount", "Night sky", "Stars", .integer(0,450), 68),
        Knob("showCards", "Workshop", "New release cards", .toggle, true, pack: false),
        Knob("cardSeconds", "Workshop", "Card duration", .number(5,90), 32.0, "Dismiss after this many seconds.", pack: false)
    ] + SnowSettings.sliders.map { label, key, range, initial in
        Knob(key, key == "snowToolSize" ? "Tools" : "Snow", label, .number(range.lowerBound, range.upperBound), initial)
    }
    static let byKey = Dictionary(uniqueKeysWithValues: items.map { ($0.key, $0) })
    static let defaults: Object = Dictionary(uniqueKeysWithValues: items.map { ($0.key, $0.initial) })
    static func schema(pack: Bool = false) -> Object {
        let fields = items.filter { !pack || $0.pack }
        let knobs = Dictionary(uniqueKeysWithValues: fields.map { ($0.key, $0.schema) })
        var properties: Object = ["format": ["const": 1], "settings": ["type":"object", "properties":knobs, "additionalProperties":false] as Object]
        var required = ["format","settings"]
        if pack {
            properties["id"] = ["type":"string", "pattern": Pack.idPattern]
            properties["name"] = ["type":"string", "minLength":1,"maxLength":60] as Object
            properties["note"] = ["type":"string","maxLength":200] as Object
            required += ["id","name"]
        }
        return ["$schema":"https://json-schema.org/draft/2020-12/schema", "title":pack ? "Christmas Lights pack v1" : "Christmas Lights settings v1", "type":"object", "required":required, "additionalProperties":false, "properties":properties]
    }
    static func check(_ settings: Object, pack: Bool = false) throws {
        for key in settings.keys.sorted() {
            guard let spec = byKey[key] else { throw LightError("unknown_key", "Unknown setting \(key). Use lights schema.", key) }
            if pack && !spec.pack { throw LightError("restricted_setting", "Packs cannot change \(key).", key) }
            try spec.check(settings[key]!)
        }
    }
}

extension NSColor {
    static func holiday(_ value: String) -> NSColor? {
        guard value.hasPrefix("#"), value.count == 7, let rgb = UInt32(value.dropFirst(), radix:16) else { return nil }
        return NSColor(srgbRed: CGFloat(rgb >> 16)/255, green: CGFloat((rgb >> 8) & 255)/255, blue: CGFloat(rgb & 255)/255, alpha: 1)
    }
}

// A validated, fully resolved snapshot. UI, renderer and saver share one set of defaults.
struct Look {
    let values: Object
    init(_ overrides: Object = [:]) {
        values = Catalog.defaults.merging(overrides) { _, new in new }
    }
    func string(_ key: String) -> String { values[key] as! String }
    func flag(_ key: String) -> Bool { values[key] as! Bool }
    func number(_ key: String) -> Double { (values[key] as! NSNumber).doubleValue }
    func int(_ key: String) -> Int { (values[key] as! NSNumber).intValue }
    func color(_ key: String, _ fallback: NSColor) -> NSColor { NSColor.holiday(string(key)) ?? fallback }
    var theme: LightsTheme { LightsTheme(rawValue: string("lightsTheme")) ?? .classic }
    var shape: BulbShape { BulbShape(rawValue: string("bulbShape")) ?? .mini }
    var snow: SnowSettings {
        var settings = SnowSettings()
        settings.values = SnowSettings.sliders.map { number($0.1) }
        settings.tool = SnowTool(rawValue: string("snowTool")) ?? .off
        settings.holdShift = flag("snowHoldShift")
        return settings
    }
    var palette: [NSColor] {
        let custom = (values["bulbPalette"] as! [String]).compactMap(NSColor.holiday)
        return custom.isEmpty ? theme.palette : custom
    }
    var glass: CGPath {
        let parts = values["bulbPath"] as! [[Any]]
        if parts.isEmpty { return shape.path() }
        let path = CGMutablePath()
        for (i, part) in parts.enumerated() {
            let v = part.map { CGFloat(($0 as! NSNumber).doubleValue) }
            func pt(_ j: Int) -> CGPoint { CGPoint(x:v[j], y:v[j+1]) }
            if i == 0 { path.move(to:pt(0)) }
            else if v.count == 2 { path.addLine(to:pt(0)) }
            else if v.count == 4 { path.addQuadCurve(to:pt(2), control:pt(0)) }
            else { path.addCurve(to:pt(4), control1:pt(0), control2:pt(2)) }
        }
        path.closeSubpath()
        return path
    }
    var document: Object { ["format":1, "settings":values] }
}
