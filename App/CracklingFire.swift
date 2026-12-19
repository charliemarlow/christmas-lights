import Foundation
import AVFoundation

// Entirely synthesized sound, with no microphone, network or sample files.
// Nothing constructs an engine until explicit opt-in on the powered desktop.
final class CracklingFire {
    private let offline: Bool
    private let rate = 44100.0
    private var engine: AVAudioEngine?
    private var player: AVAudioPlayerNode?
    private var sample: AVAudioPCMBuffer?
    private(set) var lastError: String?
    private(set) var active = false
    private(set) var level: Float = 0
    private var failed = false

    init(offline:Bool = false) { self.offline = offline }

    private func sound(_ format: AVAudioFormat) throws -> AVAudioPCMBuffer {
        let frames = AVAudioFrameCount(rate*12)
        guard let buffer = AVAudioPCMBuffer(pcmFormat:format,frameCapacity:frames), let pcm = buffer.floatChannelData else {
            throw LightError("audio","Unable to allocate fireplace audio.")
        }
        buffer.frameLength = frames
        var rng = WinterRandom(1768)
        var hiss: Float = 0, warm: Float = 0, rumble: Float = 0
        var click: Float = 0, decay: Float = 0.994, wood: Float = 0
        var previous: Float = 0, pan: Float = 0.5
        for i in 0..<Int(frames) {
            let grain = Float(rng.range(-1,1))
            let hissNow = grain-previous
            previous = grain
            hiss += 0.29*(grain-hiss)
            warm += 0.046*(hiss-warm)
            rumble += 0.008*(warm-rumble)
            if rng.next() < 0.00027 {
                click = Float(rng.range(0.042,0.48))
                decay = Float(rng.range(0.981,0.998))
                pan = Float(rng.range(0.22,0.78))
            }
            click *= decay
            wood += (click*grain-wood)*0.42
            let pop = wood*1.4 + click*hissNow*0.12
            let base = 0.64*rumble + 0.20*warm + 0.016*hiss + 0.003*hissNow
            let fade = Float(min(1500,i,Int(frames)-1-i))/1500
            pcm[0][i] = min(0.78,max(-0.78,base+pop*pan))*fade
            pcm[1][i] = min(0.78,max(-0.78,base+pop*(1-pan)))*fade
        }
        return buffer
    }

    private func start() throws {
        guard let format = AVAudioFormat(standardFormatWithSampleRate:rate,channels:2) else {
            throw LightError("audio","Stereo audio is unavailable.")
        }
        let audio = AVAudioEngine()
        let source = AVAudioPlayerNode()
        let clip = try sound(format)
        audio.attach(source)
        audio.connect(source,to:audio.mainMixerNode,format:format)
        if offline { try audio.enableManualRenderingMode(.offline,format:format,maximumFrameCount:1024) }
        source.volume = 0
        source.scheduleBuffer(clip,at:nil,options:[.loops])
        audio.prepare()
        try audio.start()
        source.play()
        engine = audio
        player = source
        sample = clip
        active = true
    }

    func sync(_ look:Look,powered:Bool,stir:Float = 0) {
        let on = look.flag("fireSound") && look.flag("hearth") && powered && look.number("fireVolume") > 0
        guard on else {
            if active { stop() }
            failed = false
            lastError = nil
            return
        }
        if !active && !failed {
            do { try start() }
            catch {
                stop()
                failed = true
                lastError = "Couldn’t start the fire sound. Toggle it to try again."
                return
            }
        }
        guard active else { return }
        let heat = min(1,Float(look.number("fireFuel"))*0.65+max(0,stir)*0.4)
        let goal = Float(look.number("fireVolume"))*heat
        level += (goal-level)*0.20
        player?.volume = level
    }
    func stop() {
        player?.stop()
        engine?.stop()
        player = nil
        engine = nil
        sample = nil
        level = 0
        active = false
    }
    deinit { stop() }

    func measure(blocks:Int) throws -> (rms:Double,peak:Float) {
        guard offline, let engine, let output = AVAudioPCMBuffer(pcmFormat:engine.manualRenderingFormat,frameCapacity:1024) else {
            throw LightError("test","Offline audio was not started.")
        }
        var squares: Double = 0, peak: Float = 0, count = 0, retries = 0
        while count < blocks*1024 {
            let result = try engine.renderOffline(1024,to:output)
            if result == .cannotDoInCurrentContext && retries < 4 { retries += 1; continue }
            guard result == .success, output.frameLength == 1024, let pcm = output.floatChannelData else {
                throw LightError("test","Could not render the real audio graph.")
            }
            for i in 0..<1024 {
                let value = pcm[0][i]
                squares += Double(value*value)
                peak = max(peak,abs(value))
            }
            count += 1024
        }
        return (sqrt(squares/Double(count)),peak)
    }
}
