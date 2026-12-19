import AppKit
import QuartzCore

// Each column samples a folded sheet of light. Rays brighten at a fold,
// diverge toward the top and fade into a second color above the lower edge.
// This bitmap has a fixed upper bound independent of the display scale.
final class AuroraPainter {
    private typealias Ray=SIMD4<Float>
    private var ramp=[Ray]()
    private var light=[Ray]()
    private(set) var size=CGSize.zero
    private(set) var draws=0
    private var seed=0.0, bright=0.0, altitude=0.0, height=0.0, fold=0.0, count=0
    func configure(_ look:Look) {
        seed=Double(look.int("auroraSeed"))*0.753719
        bright=look.number("auroraGlow")
        altitude=look.number("auroraAltitude")
        height=look.number("auroraHeight")
        fold=look.number("auroraFold")
        count=look.int("auroraCurtains")
        func tint(_ key:String,_ fallback:String)->Ray {
            let c=look.color(key,NSColor.holiday(fallback)!).usingColorSpace(.sRGB)!
            return Ray(Float(c.redComponent),Float(c.greenComponent),Float(c.blueComponent),1)
        }
        let green=tint("auroraLow","#49FFD0")
        let violet=tint("auroraHigh","#AB7BFF")
        ramp.removeAll(keepingCapacity:true)
        for i in 0...511 {
            let h=Double(i)/384.0-0.25
            let edge=0.33*exp(-pow((h-0.017)*23,2))
            let haze=0.085*exp(-pow(h*6,2))
            let glow=max(0,min(1,(h+0.008)*65))*exp(-max(0,h)*2.85)
            let top=0.19*exp(-pow((h-0.52)*3.6,2))
            let falloff=min(1,max(0,(1-h)*6))
            let t=Float(min(1,max(0,(h-0.07)*1.89)))
            let base=green*(1-t)+violet*t
            let lit=base*Float((glow*0.52+haze+edge)*falloff)
            ramp.append(lit+violet*Float(top*falloff))
        }
    }
    func render(_ bounds:CGSize,_ seconds:Double)->CGImage? {
        guard bounds.width>1,bounds.height>1,count>0,!ramp.isEmpty,bright>0 else { return nil }
        let w=max(24,min(1080,Int(ceil(bounds.width*1.45))))
        let h=max(24,min(390,Int(ceil(bounds.height*1.26))))
        guard let ctx=CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:w*4,
            space:CGColorSpace(name:CGColorSpace.sRGB)!,
            bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue|CGBitmapInfo.byteOrder32Big.rawValue),
            let bytes=ctx.data?.assumingMemoryBound(to:UInt8.self) else { return nil }
        if light.count != w*h { light=[Ray](repeating:.zero,count:w*h) }
        else { light.withUnsafeMutableBufferPointer { $0.update(repeating:.zero) } }
        size=CGSize(width:w,height:h)
        let wide=Double(w),t=seconds
        let aspect=min(3.2,max(0.8,Double(bounds.width/bounds.height)))
        let pad=Int(wide*0.34)+2
        var columns=[Ray](repeating:.zero,count:w+2*pad)
        for sheet in 0..<count {
            let j=Double(sheet)
            let angle=seed+j*2.87
            let drift=t*(0.23+0.09*j)
            let bias=(j-Double(count-1)*0.5)*0.105
            let offset=sin(angle*1.17)*0.09
            var first=h,last=0
            for x in -pad..<(w+pad) {
                let u=Double(x)/wide
                let p=(u-0.5)*aspect*3.8
                let swing=sin(p*0.81+angle+drift*0.75)
                let wave=p*1.82+angle*1.33+1.43*swing+drift
                let curl=sin(wave)+0.37*sin(wave*1.86+1.32+drift*0.57)
                let hem=altitude+bias+offset+0.045*swing+fold*(0.084*curl+0.017*sin(4*p-angle+drift))
                let length=height*(0.67+0.26*swing+0.18*cos(wave+drift*0.45)+0.125*sin(3.2*wave+angle))
                let a=sin(14*wave+7.1*p+angle+drift*2)
                let fine=0.5+0.5*sin(76.2*p+2.9*sin(p*5.3+drift)+angle)
                let line=0.75+0.13*a+0.38*fine*fine+0.08*sin(173.6*p-angle+drift)
                let lit=0.48+0.29*cos(p*1.29+angle-drift)+0.16*cos(4.16*p+angle+drift)
                let density=1+0.69*fold*pow(max(0,cos(wave+1.6)),3)
                let opacity=Float(bright*line*lit*density/(1+j*0.22))
                let extent=max(3,length*Double(h))
                let y0=hem*Double(h)
                first=min(first,max(0,Int(y0-0.25*extent)))
                last=max(last,min(h-1,Int(y0+extent)))
                columns[x+pad]=Ray(Float(y0),Float(384/extent),opacity,0)
            }
            guard first<=last else { continue }
            // Look through the fan of rays from each destination pixel.
            // Forward rounding leaves dotted gaps where adjacent rays diverge.
            let tilt=0.11*sin(angle+t*0.11)
            for y in first...last {
                let rise=Double(y)/Double(h)-altitude-bias
                let scale=1/(1+0.27*rise)
                let start=Float(wide*(0.5-(0.5+tilt*rise)*scale)+Double(pad))
                let step=Float(scale)
                let base=(h-1-y)*w
                for x in 0..<w {
                    let u=start+step*Float(x)
                    let i=max(0,min(columns.count-2,Int(u)))
                    let ray=columns[i]+(columns[i+1]-columns[i])*max(0,min(1,u-Float(i)))
                    let index=(Float(y)-ray.x)*ray.y+96
                    if index<0 || index>=511 { continue }
                    let lo=Int(index)
                    let color=ramp[lo]+(ramp[lo+1]-ramp[lo])*(index-Float(lo))
                    light[base+x]+=color*ray.z
                }
            }
        }
        for i in 0..<w*h where light[i].w>0 {
            let beam=light[i]
            let linear=beam*(255/(1+beam.w*0.59))
            bytes[i*4]=UInt8(clamping:Int(linear.x))
            bytes[i*4+1]=UInt8(clamping:Int(linear.y))
            bytes[i*4+2]=UInt8(clamping:Int(linear.z))
            bytes[i*4+3]=UInt8(clamping:Int(linear.w))
        }
        draws+=1
        return ctx.makeImage()
    }
}
