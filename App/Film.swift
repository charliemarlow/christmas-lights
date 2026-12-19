import AppKit
import ImageIO
import UniformTypeIdentifiers

struct Film {
    let width:Int
    let height:Int
    let duration:Int
    let fps:Int
    let start:Double
    var count:Int { duration*fps }
    var limit:Int { width*height*count }
    var info:Object { ["format":"apng","width":width,"height":height,"duration":duration,"fps":fps,
                       "frames":count,"time":start,"audio":false,"loop":true] }
    init(start:Double,duration:Int,fps:Int,width:Int,height:Int) throws {
        guard start.isFinite,(0...30).contains(start),(1...8).contains(duration),(6...30).contains(fps),
              (260...1024).contains(width),(160...624).contains(height) else {
            throw LightError("film_range","Choose a start from 0–30 s, 1–8 whole seconds, 6–30 fps and 260–1024 × 160–624 pixels.")
        }
        self.start=start
        self.duration=duration
        self.fps=fps
        self.width=width
        self.height=height
        guard count<=120,limit<=40_000_000 else {
            throw LightError("film_budget","Choose a shorter or smaller clip. Limit 120 frames and 40 million pixels total.")
        }
    }
    func render(look:Look) throws -> Data {
        let recording=Recording(look:look,width:width,height:height)
        recording.advance(start)
        let output=NSMutableData()
        guard let writer=CGImageDestinationCreateWithData(output,UTType.png.identifier as CFString,count,nil) else {
            throw LightError("film_encode","Cannot open the animated PNG encoder.")
        }
        let loop=[kCGImagePropertyPNGDictionary:[kCGImagePropertyAPNGLoopCount:0]] as CFDictionary
        CGImageDestinationSetProperties(writer,loop)
        let delay=1.0/Double(fps)
        // Image I/O writes integer millisecond fractions on this platform.
        // Distribute rounding across the whole sequence to keep its duration.
        for i in 0..<count {
            try autoreleasepool {
                let ms=Double(((i+1)*1000+fps/2)/fps-(i*1000+fps/2)/fps)
                let period=(ms+0.01)/1000
                let frameInfo=[kCGImagePropertyPNGDictionary:[kCGImagePropertyAPNGDelayTime:period,
                                                      kCGImagePropertyAPNGUnclampedDelayTime:period]] as CFDictionary
                if i>0 { recording.advance(delay) }
                let frame=try recording.image()
                CGImageDestinationAddImage(writer,frame,frameInfo)
            }
        }
        guard CGImageDestinationFinalize(writer),
              let source=CGImageSourceCreateWithData(output,nil), CGImageSourceGetCount(source)==count else {
            throw LightError("film_encode","Cannot finish all the frames of the animated PNG.")
        }
        return output as Data
    }
}

// A small, inspectable motion proof for clients that only show still images.
struct Filmstrip {
    let start:Double
    let duration:Int
    init(start:Double,duration:Int) throws {
        guard start.isFinite,(0...30).contains(start),(1...8).contains(duration) else {
            throw LightError("film_range","Choose a start from 0–30 s and 1–8 whole seconds.")
        }
        self.start=start
        self.duration=duration
    }
    var times:[Double] { [start,start+Double(duration)/2,start+Double(duration)] }
    func render(look:Look) throws -> Data {
        let recording=Recording(look:look,width:380,height:340)
        var frames=[CGImage]()
        for (i,_) in times.enumerated() {
            recording.advance(i==0 ? start : Double(duration)/2)
            frames.append(try recording.image())
        }
        return try Studio.bitmap(width:1208,height:532,scale:1) { c in
            let body=CGRect(x:0,y:0,width:1208,height:532)
            NSGradient(starting:NSColor.holiday("#0A1720")!,ending:NSColor.holiday("#222C32")!)?.draw(in:body,angle:80)
            c.setFillColor(Ink.rgb(0xE9D2A9))
            for x in stride(from:20,to:1190,by:46) {
                for y in [14,490] {
                    let hole=CGRect(x:x,y:y,width:18,height:28)
                    c.addPath(CGPath(roundedRect:hole,cornerWidth:4,cornerHeight:4,transform:nil))
                    c.fillPath()
                }
            }
            for (i,picture) in frames.enumerated() {
                let x=CGFloat(18+i*396)
                let area=CGRect(x:x,y:95,width:380,height:340)
                c.setStrokeColor(Ink.rgb(0xC49758,0.75))
                c.setLineWidth(1.5)
                c.stroke(area.insetBy(dx:-2,dy:-2))
                c.draw(picture,in:area)
                let attrs:[NSAttributedString.Key:Any]=[
                    .font:NSFont.monospacedSystemFont(ofSize:19,weight:.semibold),
                    .kern:1.8,.foregroundColor:NSColor.holiday("#F9CD83")!]
                let time=String(format:"%05.2f s",locale:Locale(identifier:"en_US_POSIX"),times[i])
                let mark=String(format:"%02d  ◆  CHRISTMAS LIGHTS",i+1)
                (mark as NSString).draw(at:CGPoint(x:x,y:448),withAttributes:attrs)
                (time as NSString).draw(at:CGPoint(x:x,y:55),withAttributes:attrs)
                c.setFillColor(Ink.rgb(0xF9CD83))
                for j in 0..<3 {
                    let offset=x+326+CGFloat(j*19)
                    if j==i { c.fillEllipse(in:CGRect(x:offset,y:60,width:10,height:10)) }
                    else { c.strokeEllipse(in:CGRect(x:offset,y:60,width:10,height:10)) }
                }
            }
        }
    }
}
