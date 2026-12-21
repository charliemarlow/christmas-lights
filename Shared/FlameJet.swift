import AppKit

// The nozzle points down and left from the cursor. Rendering and melting share the same cone.
struct FlameJet {
    let origin:CGPoint
    let radius:CGFloat
    var reach:CGFloat { radius*3.2 }
    func center(_ t:CGFloat)->CGPoint {
        CGPoint(x:origin.x-t*reach,y:origin.y-t*radius*1.65)
    }
    func spread(_ t:CGFloat)->CGFloat { radius*(0.12+0.73*t) }
    func contains(_ point:CGPoint)->Bool {
        let t=(origin.x-point.x)/reach
        return t>=0 && t<=1 && abs(point.y-center(t).y)<=spread(t)
    }
    func draw(_ layers:[CAShapeLayer],time:Double) {
        let colors:[UInt32]=[0xFF430A,0xFF9515,0xFFF59A]
        for (i,layer) in layers.enumerated() {
            let path=CGMutablePath()
            let phase=time*2.6+Double(i)*0.31
            for j in 0..<32 {
                let t=(Double(j)/32+phase).truncatingRemainder(dividingBy:1)
                let f=t*(1-Double(i)*0.24)
                let p=center(f)
                let r=spread(f)*(1-Double(i)*0.26)
                let y=p.y+sin(Double(j)*9+time*11)*r*0.42
                let size=r*(0.57+0.15*cos(Double(j)*17))*min(1,(1-t)*8)
                path.addEllipse(in:CGRect(x:p.x-size,y:y-size,width:2*size,height:2*size))
            }
            layer.path=path
            layer.fillColor=Ink.rgb(colors[i],0.93)
        }
    }
}
