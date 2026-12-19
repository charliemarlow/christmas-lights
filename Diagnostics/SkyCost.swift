import Foundation
import AppKit

/// Elapsed time paid on a frame that actually rebuilds the aurora. This uses
/// the shared production painter. It does not measure presentation or fps.
@main enum SkyCost {
    static func main() throws {
        _ = NSApplication.shared
        NSApp.setActivationPolicy(.accessory)
        let cases:[(Int,Int,Int)]=[(604,266,2),(980,610,2),(3840,2160,2),(3840,2160,4)]
        var rows=[Object]()
        for (width,height,curtains) in cases {
            let config=Look(["aurora":true,"auroraCurtains":curtains,"auroraHeight":0.57,"auroraGlow":1.39])
            try Catalog.check(config.values)
            let brush=AuroraPainter()
            brush.configure(config)
            let bounds=CGSize(width:width,height:height)
            var durations=[Double]()
            var distinct=Set<String>()
            for i in 0..<64 {
                try autoreleasepool {
                    let start=DispatchTime.now().uptimeNanoseconds
                    guard let picture=brush.render(bounds,Double(i)*0.05) else { throw LightError("test","Missing frame.") }
                    let ms=Double(DispatchTime.now().uptimeNanoseconds-start)*1e-6
                    if i>=4 { durations.append(ms) }
                    // Force each image's bytes to be available, outside the timed region.
                    guard let data=picture.dataProvider?.data else { throw LightError("test","Missing image bytes.") }
                    distinct.insert(Documents.digest(data as Data))
                }
            }
            guard distinct.count==64 && brush.size.width<=1080 && brush.size.height<=390 else {
                throw LightError("test","Frame sequence or resolution changed.")
            }
            durations.sort()
            func ms(_ n:Int)->Double { (durations[n]*100).rounded()/100 }
            rows.append(["points":[width,height],"raster":[Int(brush.size.width),Int(brush.size.height)],
                         "curtains":curtains,"samples":durations.count,"distinct":distinct.count,
                         "medianMilliseconds":ms(30),"p95Milliseconds":ms(56),"maxMilliseconds":ms(59)] as Object)
        }
        print(jsonString(["aurora":rows,"metric":"wall time to compute one image, excluding display and capture"] as Object,pretty:true))
    }
}
