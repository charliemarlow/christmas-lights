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
    case ornaments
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
        case .ornaments:
            s.merge(PaperOrnament.schema) { _, r in r }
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
        case .ornaments:
            _ = try PaperOrnament.decode(value)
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
        case .ornaments:
            let wrapped = Data(("{\"ornaments\":" + text + "}").utf8)
            let doc = try Documents.parse(wrapped)
            guard doc.count == 1, let field = doc["ornaments"] else {
                throw LightError("invalid_json","Enter one array of ornaments.",key)
            }
            result = field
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
        Knob("aurora", "Northern lights", "Northern lights", .toggle, false, "Turn on curtains of light behind the winter scene."),
        Knob("auroraLow", "Northern lights", "Lower light", .color, "#49FFD0", "Color along the bright lower border."),
        Knob("auroraHigh", "Northern lights", "Upper light", .color, "#AB7BFF", "Color at the tips of the rays."),
        Knob("auroraCurtains", "Northern lights", "Curtains", .integer(1,4), 2, "Overlapping ribbons of light."),
        Knob("auroraFold", "Northern lights", "Ripples", .number(0,1.5), 0.92, "Amount of folding along each arc."),
        Knob("auroraAltitude", "Northern lights", "Altitude", .number(0.12,0.86), 0.47, "Height of the lower edge as a share of the sky."),
        Knob("auroraHeight", "Northern lights", "Ray length", .number(0.08,0.85), 0.43, "Height of the rays relative to the screen."),
        Knob("auroraGlow", "Northern lights", "Glow", .number(0,1.6), 0.96, "Strength of the glow."),
        Knob("auroraSpeed", "Northern lights", "Aurora speed", .number(0,3), 0.75, "Set to zero for a still curtain."),
        Knob("auroraSeed", "Northern lights", "Sky seed", .integer(0,9999), 57, "Changes folds and meteor paths."),
        Knob("moon", "Northern lights", "Moon", .toggle, false, "Draw the moon and an amber halo."),
        Knob("moonPhase", "Northern lights", "Phase", .number(0,1), 0.18, "0 new, 0.25 first quarter, 0.5 full, 0.75 last quarter."),
        Knob("moonX", "Northern lights", "Position across", .number(0.05,0.95), 0.79, "Horizontal position measured from the left."),
        Knob("moonY", "Northern lights", "Height", .number(0.12,0.94), 0.72, "Position measured from the ground."),
        Knob("moonRadius", "Northern lights", "Moon radius", .number(5,100), 17, "Radius in points."),
        Knob("moonColor", "Northern lights", "Moonlight", .color, "#FFF1BC", "Color of the lit surface."),
        Knob("meteorRate", "Northern lights", "Meteors per minute", .integer(0,36), 0, "A shower comes in short bursts. Use zero to stop."),
        Knob("meteorSpeed", "Northern lights", "Meteor speed", .number(0.35,2.4), 1.0, "Speed along each shooting star’s path."),
        Knob("meteorColor", "Northern lights", "Shooting star", .color, "#FFEFB3", "Color of each meteor and its trail."),
        Knob("skyOverlay", "Northern lights", "Desktop sky opacity", .number(0,0.45), 0.0, "Opt in to a translucent moon, meteors and aurora on your desktop. Saver and previews use full strength.", pack: false),
        Knob("railway", "Railway", "Holiday railway", .toggle, false, "Run a train along the bottom of the scene."),
        Knob("trainSpeed", "Railway", "Cruising speed", .number(30,215), 105.0, "Points per second along the track."),
        Knob("trainCars", "Railway", "Cars", .integer(0,7), 3, "Number of cars behind the locomotive."),
        Knob("trainScale", "Railway", "Model scale", .number(0.48,1.7), 1.0, "Size of the train, station and bridge fittings."),
        Knob("trainDirection", "Railway", "Direction", .option(["Eastbound","Westbound","Alternate"]), "Alternate", "Alternate starts eastbound and reverses on each run."),
        Knob("trainCargo", "Railway", "Cargo", .option(["Mixed","Passengers","Parcels","Tree farm"]), "Mixed", "Choose coaches or loaded freight wagons."),
        Knob("trainPaint", "Railway", "Engine paint", .color, "#B12037", "Locomotive cab and coach paint."),
        Knob("trainTrim", "Railway", "Brass trim", .color, "#FFCA54", "Trim, connecting rod and wheel rims."),
        Knob("trainLights", "Railway", "Festoon lights", .toggle, true, "String the train and platform with lights from the active palette."),
        Knob("trainSteam", "Railway", "Steam", .number(0,1), 0.76, "Level of steam from the chimney. Zero disables it."),
        Knob("trainGlow", "Railway", "Headlamp", .number(0,1), 0.82, "Controls the cone of light ahead of the engine."),
        Knob("trainInterval", "Railway", "Time between runs", .number(0,90), 3.0, "Seconds from the last car leaving to the next engine."),
        Knob("railHeight", "Railway", "Track height", .number(7,144), 26.0, "Height of the track ends, in points."),
        Knob("railRise", "Railway", "Bridge arch", .number(-1,1), 0.56, "Raise or lower the center of the route."),
        Knob("railBridge", "Railway", "Stone viaduct", .toggle, true, "Switch off for light timber trestles."),
        Knob("trainStation", "Railway", "Snowy station", .toggle, true, "Add a clock, a signal and a platform stop."),
        Knob("stationPosition", "Railway", "Platform position", .number(0.18,0.82), 0.63, "Station center measured from the left."),
        Knob("stationWait", "Railway", "Boarding time", .number(0,25), 4.0, "Pause at the platform for this many seconds. Zero runs non-stop."),
        Knob("terrain", "Landscape", "Rolling hills", .toggle, false, "Seed the drift with powder hills. Requires snowfall and drift depth."),
        Knob("terrainSeed", "Landscape", "Hillside seed", .integer(0,9999), 81, "Changes ridges and tree positions."),
        Knob("hillHeight", "Landscape", "Hill scale", .number(0.08,1), 0.78, "Fraction of drift depth used by the tallest hill."),
        Knob("hillSpan", "Landscape", "Hill width", .number(85,620), 260.0, "Crest spacing in points."),
        Knob("forest", "Landscape", "Grow a forest", .toggle, false, "Conifers grow out of settled snow."),
        Knob("forestDensity", "Landscape", "Trees per 1,000 pt", .integer(3,68), 26),
        Knob("treeHeight", "Landscape", "Spruce height", .number(20,124), 75.0),
        Knob("treeColor", "Landscape", "Pine needles", .color, "#135752"),
        Knob("treeLights", "Landscape", "Decorate the trees", .toggle, true),
        Knob("riders", "Ski patrol", "Riders", .integer(0,8), 0, "Tiny skiers and sledders on settled drifts."),
        Knob("riderStyle", "Ski patrol", "Outing", .option(["Mixed","Skiers","Sledders"]), "Mixed"),
        Knob("riderScale", "Ski patrol", "Rider size", .number(0.6,2.0), 1.15),
        Knob("riderSpeed", "Ski patrol", "Pace", .number(0.2,2.4), 1.0),
        Knob("riderCarve", "Ski patrol", "Push powder ahead", .toggle, true, "Transport grains downhill to form moguls."),
        Knob("trailSeconds", "Ski patrol", "Trail lifetime", .number(0,12), 3.4, "Seconds before drifting snow fills tracks."),
        Knob("snowGravity", "Snow physics", "Gravity", .number(100,940), 420.0, "Acceleration of lifted grains in points per second squared."),
        Knob("snowDrag", "Snow physics", "Air resistance", .number(0,2.5), 0.24),
        Knob("snowGust", "Snow physics", "Gust strength", .number(0,110), 12.0, "A spatially varying crosswind in points per second."),

        Knob("branchSnow", "Winter weather", "Catch snow on trees", .toggle, false, "Snowfall and a forest are needed. The blower shakes branches and the heat lamp melts collected powder."),
        Knob("branchCapacity", "Winter weather", "Grains per bough", .integer(1,14), 6, "Full branches shed clumps into the drift."),
        Knob("branchCatch", "Winter weather", "Chance of catching a flake", .number(0,1), 0.82),
        Knob("branchShake", "Winter weather", "Wind release threshold", .number(12,210), 76.0, "Wind in points per second that can shake loose powder."),
        Knob("branchRecoil", "Winter weather", "Branch rebound", .number(0,2), 1.0, "Flex under gusts, then spring back when snow drops."),
        Knob("spindrift", "Winter weather", "Blow powder off ridges", .number(0,1), 0.0, "Lift loose grains from high ground in strong wind."),
        Knob("snowStreaks", "Winter weather", "Wind streak length", .number(0,1), 0.0, "Trace a short line behind windblown snow."),
        Knob("snowCrystal", "Winter weather", "Crystal flakes", .number(0,1), 0.0, "Choose the fraction of close flakes that grow six arms."),
        Knob("crystalScale", "Winter weather", "Crystal size", .number(0.65,1.85), 1.0),
        Knob("snowFlutter", "Snow physics", "Flutter", .number(0,45), 17.0),
        Knob("snowCohesion", "Snow physics", "Cohesion", .integer(1,5), 2, "Stable separation in snow cells. Lower for dry powder."),
        Knob("snowRestitution", "Snow physics", "Bounce", .number(0,0.7), 0.16, "Fraction of impact velocity retained after a hard landing."),
        Knob("snowSettleRate", "Snow physics", "Settling rate", .number(0.1,2.5), 1.0),
        Knob("toolPower", "Tools", "Tool force", .number(0.25,2.2), 1.0),
        Knob("toolCursor", "Tools", "Show tool image", .toggle, true, "An attached desktop badge and a native Workshop cursor.", pack: false),
        Knob("toolScale", "Tools", "Tool image scale", .number(0.65,1.8), 1.0, pack: false),
        Knob("hearth", "Hearth", "Light the fire", .toggle, false, "Turn the fireplace on in one corner."),
        Knob("hearthSide", "Hearth", "Corner", .option(["Left","Right"]), "Right"),
        Knob("hearthWidth", "Hearth", "Width", .number(150,520), 288.0, "Width in points. Scales to fit the preview."),
        Knob("hearthInset", "Hearth", "Inset", .number(0,112), 18.0),
        Knob("hearthStone", "Hearth", "Brick color", .color, "#A24936"),
        Knob("hearthStockings", "Hearth", "Hand-knit stockings", .toggle, true),
        Knob("hearthLights", "Hearth", "Mantel lights", .toggle, true),
        Knob("hearthGarland", "Hearth", "Fir garland", .toggle, true),
        Knob("fireFuel", "Fire", "Burn rate", .number(0,1.6), 1.15, "At zero, the logs burn down to embers."),
        Knob("fireDraft", "Fire", "Chimney draft", .number(0.3,1.8), 1.13, "Controls rising hot air."),
        Knob("fireLean", "Fire", "Cross breeze", .number(-1,1), 0.0),
        Knob("fireCooling", "Fire", "Cooling", .number(0.6,1.8), 1.0),
        Knob("fireColor", "Fire", "Flame tint", .color, "#FF7228"),
        Knob("fireSparks", "Fire", "Sparks per second", .number(0,36), 10.0),
        Knob("fireGlow", "Fire", "Firelight", .number(0,1.75), 1.0),
        Knob("poker", "Fire", "Stoke with Shift", .toggle, true, "Hold Shift and stir the logs. In the workshop you can also use Stoke.", pack: false),
        Knob("pokerPower", "Fire", "Poker strength", .number(0.2,2), 1.0, pack: false),
        Knob("fireSound", "Sound", "Fire sounds", .toggle, false, "Opt in to quiet crackles on the desktop. All previews and the screen saver stay silent.", pack: false),
        Knob("fireVolume", "Sound", "Crackle volume", .number(0,1), 0.22, "Relative volume. No change to the Mac’s volume.", pack: false),
        Knob("village", "Village", "Village", .toggle, false, "Build a row of cottages on top of the snow."),
        Knob("villageSeed", "Village", "Street plan", .integer(1,999999), 1224),
        Knob("villageCount", "Village", "Cottages", .integer(1,24), 9, "On narrow screens some plots stay empty to leave walking space."),
        Knob("villageScale", "Village", "House size", .number(0.5,2.1), 1.05),
        Knob("villageCenter", "Village", "Street center", .number(0,1), 0.5, "Measured from the left edge."),
        Knob("villageSpan", "Village", "Street width", .number(0.15,1), 0.9),
        Knob("villageChapel", "Village", "Clock tower", .toggle, true),
        Knob("villageRoof", "Village", "Roof color", .color, "#273B58"),
        Knob("villageWalls", "Village", "Paint colors", .palette, ["#AE4541","#2E766F","#9D7250","#465176","#DA8F4C","#6C3F54"]),
        Knob("windowColor", "Village", "Candlelight", .color, "#FFBE62"),
        Knob("windowGlow", "Village", "Window glow", .number(0,1.8), 1.0),
        Knob("chimneySmoke", "Village", "Smoke", .number(0,1), 0.7, "Wisps follow the snow wind."),
        Knob("streetLamps", "Village", "Lanterns", .toggle, true),
        Knob("carolers", "Village", "Lantern walkers", .integer(0,8), 3),
        Knob("carolerPace", "Village", "Walking pace", .number(0.2,2), 1.0),
        Knob("footprints", "Village", "Boot prints", .toggle, true, "Each step leaves a shallow print until fresh snow covers it."),
        Knob("villageLights", "Village", "Roof lights", .toggle, true),
        Knob("santa", "Sleigh", "Santa flybys", .toggle, false),
        Knob("santaArrival", "Sleigh", "First flight", .number(0,600), 0.0, "Seconds after enabling. Zero picks a random wait."),
        Knob("santaInterval", "Sleigh", "Typical wait", .number(10,3600), 210.0, "Flights are spaced randomly from 55% to 145% of this delay."),
        Knob("santaDuration", "Sleigh", "Crossing time", .number(4,60), 16.0, "Seconds from first hoof to last runner."),
        Knob("santaDirection", "Sleigh", "Direction", .option(["Either","Left to right","Right to left"]), "Either"),
        Knob("santaAltitude", "Sleigh", "Flight height", .number(0.22,0.91), 0.7),
        Knob("santaScale", "Sleigh", "Sleigh size", .number(0.42,1.8), 1.0),
        Knob("santaTeam", "Sleigh", "Reindeer", .integer(1,6), 3),
        Knob("santaTrail", "Sleigh", "Starlight trail", .integer(0,90), 35),
        Knob("santaPaint", "Sleigh", "Sleigh lacquer", .color, "#B92438"),
        Knob("santaStars", "Sleigh", "Trail tint", .color, "#FFE493"),
        Knob("ornaments", "Paper theatre", "Animated cutouts", .ornaments, [Object](), "Use a paper/1 pack or paste a validated array. Use [] to clear."),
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
        settings.terrain = flag("terrain")
        settings.forest = flag("forest")
        settings.seed = int("terrainSeed")
        settings.span = number("hillSpan")
        settings.height = number("hillHeight")
        settings.riderCount = int("riders")
        settings.style = string("riderStyle")
        settings.speed = number("riderSpeed")
        settings.riderScale = number("riderScale")
        settings.carve = flag("riderCarve")
        settings.trailSeconds = number("trailSeconds")
        settings.cohesion = int("snowCohesion")
        settings.gravity = number("snowGravity")
        settings.drag = number("snowDrag")
        settings.gust = number("snowGust")
        settings.branchSnow = flag("branchSnow")
        settings.branchCapacity = int("branchCapacity")
        settings.branchCatch = number("branchCatch")
        settings.branchShake = number("branchShake")
        settings.branchRecoil = number("branchRecoil")
        settings.spindrift = number("spindrift")
        settings.streaks = number("snowStreaks")
        settings.crystals = number("snowCrystal")
        settings.crystalScale = number("crystalScale")
        settings.flutter = number("snowFlutter")
        settings.bounce = number("snowRestitution")
        settings.settling = number("snowSettleRate")
        settings.force = number("toolPower")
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
