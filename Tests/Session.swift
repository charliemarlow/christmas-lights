import CoreGraphics

// Only print session and display flags. No screen contents or account details.
let flags=CGSessionCopyCurrentDictionary() as? [String:Any]
let asleep=CGDisplayIsAsleep(CGMainDisplayID()) != 0
let locked=flags?["CGSSessionScreenIsLocked"] as? Bool ?? false
print(flags == nil ? "unknown" : (asleep ? "asleep" : (locked ? "locked" : "unlocked")))
