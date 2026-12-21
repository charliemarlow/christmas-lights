import AppKit

enum WinterArt {
    static let fox = animal(0xC95D2E, tail: true)
    static let rabbit = animal(0xF7EEE4, tail: false)
    static let shadow = Ink.bitmap(8, 15) { p in
        p.dot(4, 11, 3, p.rgb(0x40223C))
        p.rect(1, 0, 6, 9, p.rgb(0x40223C), 2)
    }
    static let puff = Ink.bitmap(30, 26) { p in p.glow(15, 13, 13, p.rgb(0xE3ECFC)) }
    static let beam = Ink.bitmap(92, 141) { p in
        p.poly([(0, 0), (34, 141), (58, 141), (92, 0)], p.rgb(0x75FBD6, 0.32))
        p.ellipse(46, 6, 44, 6, p.rgb(0xA1FFDD, 0.4))
    }
    static let squirrel = Ink.bitmap(28, 30) { p in
        let brown = p.rgb(0xA34521)
        p.line([(16, 6), (6, 13), (5, 24), (10, 25)], brown, 8)
        p.ellipse(17, 10, 7, 9, brown)
        p.dot(20, 20, 6, brown)
        p.dot(23, 21, 1.3, p.rgb(0x1A2332))
        p.dot(21, 8, 4, p.rgb(0xFFCA86))
    }
    static func animal(_ color: UInt32, tail: Bool) -> CGImage {
        Ink.bitmap(58, 40, scale: 3) { p in
            let fur = p.rgb(color)
            let dark = p.rgb(0x251E2D)
            let white = p.rgb(0xFFF4DF)
            p.ellipse(28, 15, 22, 10, fur)
            p.dot(44, 24, 9, fur)
            p.poly([(39, 30), (43, 38), (47, 29)], fur)
            p.dot(47, 26, 1.2, dark)
            if tail {
                p.line([(10, 16), (2, 25), (14, 22)], fur, 7)
                p.line([(2, 25), (7, 24)], white, 4)
            } else {
                p.dot(10, 18, 5, white)
                p.line([(39, 30), (40, 39)], fur, 4)
            }
            for x: CGFloat in [22, 36] { p.line([(x, 12), (x - 2, 4)], dark, 2.4) }
        }
    }
    static let birdArt = Ink.bitmap(28, 20, scale: 3) { p in
        p.poly([(1, 10), (12, 7), (14, 12), (17, 7), (27, 10), (17, 15), (13, 12), (10, 15)], p.rgb(0x263C56))
        p.dot(20, 12, 1, p.rgb(0xFFF4AE))
    }
    static let owlArt = Ink.bitmap(30, 37, scale: 3) { p in
        p.ellipse(15, 14, 11, 14, p.rgb(0x795C51))
        p.dot(15, 26, 10, p.rgb(0xA88A72))
        for x: CGFloat in [11, 19] {
            p.dot(x, 27, 3, p.rgb(0xFFF2BD))
            p.dot(x, 27, 1, p.rgb(0x182337))
        }
        p.poly([(13, 23), (17, 23), (15, 19)], p.rgb(0xE6A83F))
    }
    static let skaterArt = Ink.bitmap(25, 31, scale: 3) { p in
        p.line([(8, 4), (15, 4)], p.rgb(0xA9ECFF), 1)
        p.line([(12, 6), (15, 15), (8, 23)], p.rgb(0x26364A), 3)
        p.dot(8, 26, 5, p.rgb(0xF0C6A7))
        p.poly([(3, 28), (8, 34), (14, 28)], p.rgb(0xD53B52))
        p.line([(14, 16), (22, 12)], p.rgb(0xD53B52), 3)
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
    static let pondArt = Ink.bitmap(190, 54, scale: 2) { p in
        p.ellipse(95, 25, 90, 22, p.rgb(0x72C8E1, 0.48))
        p.ellipse(95, 27, 82, 17, p.rgb(0xC9F7FF, 0.58))
        p.line([(27, 27), (72, 35), (142, 29), (170, 34)], p.rgb(0xFFFFFF, 0.55), 2)
    }
    static let cabinArt = Ink.bitmap(108, 92, scale: 3) { p in
        p.rect(14, 8, 80, 48, p.rgb(0x74432F), 3)
        p.poly([(5, 55), (54, 88), (103, 55)], p.rgb(0x344052))
        p.line([(4, 56), (54, 89), (104, 56)], p.rgb(0xF7FDFF), 5)
        p.rect(43, 8, 22, 31, p.rgb(0x27313D), 2)
        for x: CGFloat in [27, 80] {
            p.rect(x - 8, 30, 16, 18, p.rgb(0xFFD36D), 2)
            p.line([(x, 30), (x, 48)], p.rgb(0x4B342E), 1.5)
        }
        p.rect(79, 72, 12, 13, p.rgb(0x754332))
        p.glow(86, 87, 16, p.rgb(0xDDE8EE, 0.55))
    }
    static let cabinGlow = Ink.bitmap(80, 60, scale: 2) { p in
        p.glow(20, 28, 22, p.rgb(0xFFB238, 0.66))
        p.glow(61, 28, 22, p.rgb(0xFFB238, 0.66))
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
    static let bellArt = Ink.bitmap(28, 42, scale: 3) { p in
        p.poly([(4, 10), (8, 31), (20, 31), (24, 10)], p.rgb(0xF1B735))
        p.line([(3, 10), (25, 10)], p.rgb(0xFFF2A2), 3)
        p.dot(14, 7, 4, p.rgb(0x8D5729))
        p.line([(14, 31), (14, 40)], p.rgb(0x7C4C28), 2)
    }
}
