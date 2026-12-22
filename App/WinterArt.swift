import AppKit

enum WinterArt {
    static let sun = Ink.bitmap(108, 108, scale: 2) { p in
        let gold = p.rgb(0xFFBF43)
        p.glow(54, 54, 54, p.rgb(0xFFCE60, 0.48))
        for i in 0..<12 {
            let angle = CGFloat(i) * .pi / 6
            let x = cos(angle), y = sin(angle)
            p.line([(54 + x * 20, 54 + y * 20), (54 + x * 26, 54 + y * 26)], gold, 3)
        }
        p.dot(54, 54, 16, gold)
        p.dot(54, 55, 14, p.rgb(0xFFF293))
    }
    static let beam = Ink.bitmap(92, 141) { p in
        p.poly([(0, 0), (34, 141), (58, 141), (92, 0)], p.rgb(0x75FBD6, 0.32))
        p.ellipse(46, 6, 44, 6, p.rgb(0xA1FFDD, 0.4))
    }
    static let fox =
        Ink.bitmap(58, 40, scale: 3) { p in
            let fur = p.rgb(0xC95D2E)
            let dark = p.rgb(0x251E2D)
            let white = p.rgb(0xFFF4DF)
            p.ellipse(28, 15, 22, 10, fur)
            p.dot(44, 24, 9, fur)
            p.poly([(39, 30), (43, 38), (47, 29)], fur)
            p.dot(47, 26, 1.2, dark)
            p.line([(10, 16), (2, 25), (14, 22)], fur, 7)
            p.line([(2, 25), (7, 24)], white, 4)
            for x: CGFloat in [22, 36] { p.line([(x, 12), (x - 2, 4)], dark, 2.4) }
        }
    static let carrot = Ink.bitmap(19, 6) { p in p.poly([(0, 6), (19, 2), (0, 0)], p.rgb(0xE98727)) }
    static let spark = Ink.bitmap(14, 14) { p in p.star(7, 7, 7, p.rgb(0xFFDE5F)) }
    static let snowmanArt = snowman(true)
    static let noseless = snowman(false)
    static func snowman(_ nose: Bool) -> CGImage {
        Ink.bitmap(46, 67, scale: 3) { p in
            p.dot(23, 17, 17, p.rgb(0xF7FDFF))
            p.dot(23, 41, 13, p.rgb(0xF7FDFF))
            p.dot(19, 44, 1.3, p.rgb(0x182337))
            p.dot(27, 44, 1.3, p.rgb(0x182337))
            if nose { p.poly([(23, 42), (38, 39), (23, 38)], p.rgb(0xE98727)) }
            p.rect(11, 52, 24, 4, p.rgb(0x26364A), 2)
            p.rect(16, 52, 14, 11, p.rgb(0x26364A), 2)
            p.line([(10, 34), (1, 43)], p.rgb(0x67442E), 2)
            p.line([(36, 34), (45, 43)], p.rgb(0x67442E), 2)
        }
    }
    static let damagedSnowmanArt = Ink.bitmap(46, 67, scale: 3) { p in
        p.ellipse(22, 14, 20, 11, p.rgb(0xF7FDFF))
        p.dot(30, 29, 11, p.rgb(0xF7FDFF))
        p.poly([(31, 29), (44, 25), (31, 26)], p.rgb(0xE98727))
        p.line([(5, 17), (1, 31)], p.rgb(0x67442E), 2)
    }
    static let yetiArt = Ink.bitmap(70, 96, scale: 3) { p in
        p.ellipse(35, 35, 30, 34, p.rgb(0xDDF3FA))
        p.dot(35, 70, 22, p.rgb(0xF6FEFF))
        p.dot(27, 74, 2, p.rgb(0x17304B))
        p.dot(43, 74, 2, p.rgb(0x17304B))
        p.line([(25, 56), (7, 31)], p.rgb(0xC4E5EF), 10)
        p.line([(45, 56), (64, 31)], p.rgb(0xC4E5EF), 10)
    }
    static let ufoArt = Ink.bitmap(112, 54, scale: 3) { p in
        p.ellipse(56, 21, 50, 15, p.rgb(0x7ED9D0))
        p.ellipse(56, 29, 25, 17, p.rgb(0xBDF8FF, 0.75))
        p.glow(56, 5, 35, p.rgb(0x8CFFB8, 0.52))
        for x: CGFloat in [25, 42, 70, 87] { p.dot(x, 20, 3, p.rgb(0xFFD85E)) }
        p.ellipse(56, 2, 7, 3, p.rgb(0x895631))
        p.line([(51, 3), (47, 9)], p.rgb(0x704329), 2)
        p.line([(61, 3), (66, 9)], p.rgb(0x704329), 2)
    }
    static let penguinArt = Ink.bitmap(78, 70, scale: 3) { p in
        p.ellipse(39, 22, 28, 19, p.rgb(0x172538))
        p.ellipse(42, 28, 17, 25, p.rgb(0xF6FCFF))
        p.dot(42, 53, 17, p.rgb(0x172538))
        p.poly([(41, 50), (66, 44), (42, 42)], p.rgb(0xF19A2A))
        p.line([(20, 20), (3, 7)], p.rgb(0xF19A2A), 6)
        p.line([(55, 20), (73, 7)], p.rgb(0xF19A2A), 6)
    }
    static let lightningArt = Ink.bitmap(330, 250, scale: 2) { p in
        p.glow(165, 130, 120, p.rgb(0xDBF6FF, 0.48))
        p.poly([(178, 245), (116, 137), (160, 144), (129, 5), (217, 156), (174, 151)], p.rgb(0xF7FDFF, 0.95))
    }
    static let icicleArt = Ink.bitmap(10, 22, scale: 3) { p in
        p.poly([(1, 21), (9, 21), (5, 0)], p.rgb(0xC7F4FF, 0.86))
        p.line([(3, 19), (5, 4)], p.rgb(0xFFFFFF, 0.75), 1)
    }
    static let snowballArt = Ink.bitmap(10, 10, scale: 3) { p in
        p.dot(5, 5, 4.5, p.rgb(0xF8FEFF))
        p.dot(4, 6, 1.2, p.rgb(0xC5EAF6))
    }
}
