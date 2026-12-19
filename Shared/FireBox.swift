import AppKit

// A small Eulerian grid, in fireplace coordinates with +y up. A fixed time
// step advects heat and smoke velocity along the flow, adds buoyancy and
// diffusion, and loses heat to the brick edges. This is a visual model.
final class FireBox {
    static let width = 100, height = 60
    struct Spark {
        var x: Float, y: Float, vx: Float, vy: Float, life: Float
    }
    private var energy = [Float](repeating:0,count:width*height)
    private var next = [Float](repeating:0,count:width*height)
    private var vx = [Float](repeating:0,count:width*height)
    private var vy = [Float](repeating:0,count:width*height)
    private var nextVX = [Float](repeating:0,count:width*height)
    private var nextVY = [Float](repeating:0,count:width*height)
    private var noise = WinterRandom(2287)
    private var breath = [Float](repeating:0,count:width)
    private var gust = [Float](repeating:0,count:width)
    private var palette = [UInt32]()
    private var fuel: Float = 1, draft: Float = 1, lean: Float = 0, cooling: Float = 1
    private var sparkRate: Float = 8, pokePower: Float = 1
    private var pokerX: Float = 48
    private(set) var boost: Float = 0
    private(set) var luminance: Float = 0
    private(set) var steps = 0
    private(set) var sparks = [Spark]()
    private var remainder: Double = 0
    private var sparkCredit: Float = 0
    private var colorKey = ""

    init(_ look: Look) { configure(look) }

    func configure(_ look: Look) {
        fuel = Float(look.number("fireFuel"))
        draft = Float(look.number("fireDraft"))
        lean = Float(look.number("fireLean"))
        cooling = Float(look.number("fireCooling"))
        sparkRate = Float(look.number("fireSparks"))
        pokePower = Float(look.number("pokerPower"))
        let nextColor = look.string("fireColor")
        guard colorKey != nextColor || palette.isEmpty else { return }
        colorKey = nextColor
        let tint = look.color("fireColor",.systemOrange).usingColorSpace(.sRGB) ?? .orange
        // Alpha falls away in the cool fringe and the hottest region tends to white.
        let red = tint.redComponent, green = tint.greenComponent, blue = tint.blueComponent
        let ramp: [[CGFloat]] = [
            [0,0,0,0,0], [0.07,0.5*red,0.18*green,0.10*blue,0.05],
            [0.25,0.91*red,0.43*green,0.25*blue,0.63],
            [0.45,red,green,blue,0.97],
            [0.64,1,green+(1-green)*0.49,blue+(1-blue)*0.12,1],
            [0.87,1,0.92,0.56,1], [1,1,0.99,0.87,1]
        ]
        palette = (0...255).map { i in
            let t = CGFloat(i)/255
            let right = ramp.firstIndex { $0[0] >= t } ?? ramp.count-1
            let a = ramp[max(0,right-1)], b = ramp[right]
            let u = (t-a[0])/max(0.00001,b[0]-a[0])
            func mix(_ j:Int)->CGFloat { max(0,min(1,a[j]+u*(b[j]-a[j]))) }
            let alpha = mix(4)*255
            func channel(_ j:Int) -> UInt32 { UInt32(alpha*mix(j)) }
            return (channel(1) | channel(2)<<8 | channel(3)<<16 | UInt32(alpha)<<24).littleEndian
        }
    }

    func stoke(at fraction: CGFloat = 0.5, amount: Float = 1) {
        pokerX = Float(max(0.1,min(0.9,fraction))) * Float(Self.width)
        boost = min(1.45,boost + max(0,amount)*pokePower)
        if sparkRate > 0 { sparkCredit = min(28,sparkCredit + amount*min(14,sparkRate)) }
    }

    @inline(__always)
    private func sample(_ array:[Float], _ i:Int, _ u:Float, _ v:Float) -> Float {
        let a = array[i], b = array[i+1], c = array[i+Self.width], d = array[i+Self.width+1]
        return (a+(b-a)*u)*(1-v) + (c+(d-c)*u)*v
    }

    private func integrate() {
        let w = Self.width, h = Self.height
        let time = Float(steps) / 45
        let flicker = 0.95 + 0.06*sin(4.1*time) + 0.04*cos(7.3*time)
        let pull = 0.045*draft
        let fade = cooling*0.019
        var light: Float = 0
        for x in 1..<(w-1) {
            let f = Float(x)
            // Staggered hot pockets along a split log and a correlated gust field.
            let heat = sin(f*0.22+sin(2*time))+0.45*cos(f*0.39-3.4*time)+0.29*sin(1.7*time+f*0.11)
            breath[x] = 0.78*breath[x]+Float(noise.range(-0.19,0.19))
            gust[x] = 0.88*gust[x] + Float(noise.range(-0.16,0.16))
            let vent = 0.70 + 0.42*heat + breath[x]
            let dist = abs(pokerX-f)/18
            let stir = boost*max(0,1-dist)
            let edge = min(1,max(0,(44-abs(f-49.5))/13))
            let source = max(0,min(1.9,vent*fuel*flicker+1.3*stir))*edge
            energy[x] = source
            vy[x] = 0.45*draft+0.95*source
            vx[x] = gust[x]+0.4*lean + (f-pokerX)*stir*0.038
        }
        for y in 1..<(h-1) {
            let yf = Float(y)
            let swirl = 0.118*sin(0.314*yf-8.35*time) + 0.045*cos(0.18*yf+4.5*time)
            for x in 1..<(w-1) {
                let i = y*w+x
                let xf = Float(x)
                let fx = min(Float(w)-1.01,max(0,xf-vx[i]))
                let fy = max(0,yf-max(0.53,vy[i]))
                let j = Int(fy)*w+Int(fx)
                let u = fx-Float(Int(fx)), v = fy-Float(Int(fy))
                let temp = sample(energy,j,u,v)
                let near = 0.25*(energy[i-1]+energy[i+1]+energy[i-w]+energy[i+w])
                let diffused = temp + (near-temp)*0.18
                let t = max(0,diffused - fade*(0.94+0.22*diffused+0.0009*yf*yf))
                let wind = sample(vx,j,u,v)
                let lift = sample(vy,j,u,v)
                let vort = (energy[i+1]-energy[i-1])*0.019
                let drift = swirl + lean*0.062 + gust[x]*0.195 + (49.5-xf)*0.00046
                next[i] = min(2,t)
                nextVX[i] = max(-1.52,min(1.52,0.9*wind + vort + drift))
                nextVY[i] = max(0.51,min(2.9,0.93*lift + pull + 0.111*t*draft))
                light += t
            }
        }
        swap(&energy,&next)
        swap(&vx,&nextVX)
        swap(&vy,&nextVY)
        boost *= 0.984
        luminance += (min(1,light/1670)-luminance)*0.18
        steps += 1
        sparkCredit += sparkRate*min(1.6,0.6*fuel+boost)/45
        while sparkCredit >= 1 && sparks.count < 84 {
            sparkCredit -= 1
            let x = boost > 0.25 ? pokerX+Float(noise.range(-9,9)) : Float(noise.range(19,81))
            sparks.append(Spark(x:x,y:4,vx:Float(noise.range(-0.4,0.4)),vy:Float(noise.range(0.56,1.07))+boost*0.33,life:Float(noise.range(0.34,1.22))))
        }
        if sparks.count >= 84 { sparkCredit = 0 }
        for i in sparks.indices {
            var s = sparks[i]
            let j = max(0,min(w*h-1,Int(s.y)*w+Int(s.x)))
            s.vx = 0.91*s.vx + 0.13*vx[j] + Float(noise.range(-0.08,0.08))
            s.vy += 0.04*vy[j]-0.045
            s.x += s.vx
            s.y += s.vy
            s.life -= 1/45
            sparks[i] = s
        }
        sparks.removeAll { $0.life <= 0 || $0.y >= Float(h-1) || $0.y < 0 || $0.x <= 1 || $0.x >= Float(w-1) }
    }

    @discardableResult func advance(_ dt: Double) -> Bool {
        remainder += min(0.1,max(0,dt))
        let previous = steps
        while remainder >= 1/45.0 {
            integrate()
            remainder -= 1/45.0
        }
        return steps != previous
    }

    func image() -> CGImage {
        let w = Self.width, h = Self.height
        var rgba = [UInt32](repeating:0,count:w*h)
        for y in 0..<h {
            let row = (h-1-y)*w
            let screen = max(0,min(1,(Float(h-y)-1)/12))
            for x in 0..<w {
                let t = energy[y*w+x]*screen
                rgba[row+x] = palette[min(255,max(0,Int(t*228)))]
            }
        }
        for s in sparks {
            let i = (h-1-Int(s.y))*w+Int(s.x)
            rgba[i] = palette[s.life > 0.28 ? 240 : 131]
        }
        let data = rgba.withUnsafeBytes { Data($0) }
        return CGImage(width:w,height:h,bitsPerComponent:8,bitsPerPixel:32,bytesPerRow:w*4,
                       space:CGColorSpace(name:CGColorSpace.sRGB)!,
                       bitmapInfo:CGBitmapInfo(rawValue:CGImageAlphaInfo.premultipliedLast.rawValue),
                       provider:CGDataProvider(data:data as CFData)!,decode:nil,shouldInterpolate:true,intent:.defaultIntent)!
    }
}
