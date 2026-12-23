import AppKit

final class Badge: NSView {
    var old = "", value = "—", fast = false
    private var low = false
    private var refill: Refill?
    private var start = 0.0
    private var timer: Timer?
    private let font = NSFont.monospacedDigitSystemFont(ofSize: NSFont.menuBarFont(ofSize: 0).pointSize, weight: .medium)
    private func width(_ s: String) -> CGFloat {
        (s as NSString).size(withAttributes:[.font:font]).width
    }
    var length: CGFloat { ceil(33 + width(value)) }
    override var isFlipped: Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
    override func viewDidChangeEffectiveAppearance() { super.viewDidChangeEffectiveAppearance(); needsDisplay = true }

    // Keep this separate from quota updates, which can arrive during launch.
    private var visibilityTimer: Timer?

    func appear() {
        guard !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return }
        alphaValue = 0
        transition(to: 1, duration: 0.32)
    }

    func disappear(completion: @escaping () -> Void) {
        transition(to: 0, duration: 0.18, completion: completion)
    }

    private func transition(to target: CGFloat, duration: TimeInterval,
                            completion: @escaping () -> Void = {}) {
        visibilityTimer?.invalidate()
        let initial = alphaValue
        let began = ProcessInfo.processInfo.systemUptime
        let animation = Timer(timeInterval: 1.0 / 60, repeats: true) { [weak self] timer in
            let elapsed = ProcessInfo.processInfo.systemUptime - began
            guard let self, elapsed < duration,
                  !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else {
                timer.invalidate()
                self?.alphaValue = target
                self?.needsDisplay = true
                completion()
                return
            }
            let t = elapsed / duration
            let eased = target == 1 ? 1 - pow(1 - t, 3) : t * t
            self.alphaValue = initial + (target - initial) * eased
            self.needsDisplay = true
        }
        visibilityTimer = animation
        RunLoop.main.add(animation, forMode: .common)
        // AppKit waits for the termination reply in a modal run loop.
        RunLoop.main.add(animation, forMode: .modalPanel)
    }

    private(set) var working = false
    private var reduced = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    func activity(_ active: Bool, reduce: Bool) {
        guard active != working || reduced != reduce else { return }
        working = active
        reduced = reduce
        if reduce { start = 0; refill = nil }
        schedule()
    }
    func update(_ next: String, fast: Bool, low: Bool, refill: Refill? = nil) {
        if self.low != low { self.low = low; needsDisplay = true }
        guard fast != self.fast || next != value else { return }
        if next == value, self.refill != nil {
            self.fast = fast
            needsDisplay = true
            return
        }
        self.refill = reduced ? nil : refill
        old = value
        value = next
        self.fast = fast
        start = old == "—" || next == "—" || reduced ? 0 : ProcessInfo.processInfo.systemUptime
        schedule()
    }
    private func schedule() {
        timer?.invalidate()
        needsDisplay = true
        guard !reduced && (working || progress < 1) else { return }
        let t = Timer(timeInterval:1.0 / (refill == nil ? 30 : 60), repeats:true) { [weak self] t in
            guard let self else { t.invalidate(); return }
            self.needsDisplay = true
            if self.refill != nil && self.progress >= 1 {
                self.refill = nil
                self.schedule()
            } else if !self.working && self.progress >= 1 { t.invalidate() }
        }
        timer = t
        RunLoop.main.add(t,forMode:.common)
    }
    private var progress: Double {
        let duration = refill == nil ? (fast ? 0.40 : 0.52) : Refill.duration
        return min(1, (ProcessInfo.processInfo.systemUptime - start) / duration)
    }

    static func digitProgress(_ t: Double, fast: Bool) -> Double {
        func smooth(_ x: Double) -> Double { x * x * (3 - 2 * x) }
        guard fast else { return smooth(t) }
        if t < 0.5 { return 1.15 * smooth(2 * t) }
        return 1 + 0.15 * (1 - smooth(2 * t - 1))
    }

    private static func outline() -> NSBezierPath {
        let cloud = NSBezierPath()
        cloud.move(to:.init(x:5,y:15))
        cloud.curve(to:.init(x:4,y:6),controlPoint1:.init(x:-0.5,y:15),controlPoint2:.init(x:-0.6,y:7.1))
        cloud.curve(to:.init(x:16,y:6),controlPoint1:.init(x:5.9,y:0.15),controlPoint2:.init(x:14.1,y:0.15))
        cloud.curve(to:.init(x:15,y:15),controlPoint1:.init(x:20.6,y:7.1),controlPoint2:.init(x:20.5,y:15))
        cloud.close()
        return cloud
    }
    private static let perimeter: CGFloat = {
        let path = outline()
        path.flatness = 0.01
        let flat = path.flattened
        var last = NSPoint.zero, first = NSPoint.zero, length: CGFloat = 0
        var points = [NSPoint](repeating:.zero,count:3)
        for i in 0..<flat.elementCount {
            let kind = flat.element(at:i,associatedPoints:&points)
            let p = kind == .closePath ? first : points[0]
            if kind == .moveTo { first = p }
            else { length += hypot(p.x-last.x,p.y-last.y) }
            last = p
        }
        return length
    }()
    override func draw(_ rect: NSRect) {
        let t = progress, ink = NSColor.labelColor
        let elapsed = t * Refill.duration
        let visibility = refill?.visibility(at: elapsed) ?? 1
        let pulse = refill == nil ? pow(sin(t * .pi), 2) : 0
        let warningActive = low || (elapsed < 0.2 && (refill?.previous ?? 100) <= 15)
        NSGraphicsContext.saveGraphicsState()
        let matrix = NSAffineTransform()
        matrix.translateX(by:4,yBy:(bounds.height-18)/2 - pulse*1.45)
        if let refill {
            NSGraphicsContext.current?.cgContext.setAlpha(visibility)
            let shift = elapsed < 0.2 ? width("100%") - width(String(refill.previous) + "%") : 0
            let pop = 0.065 * sin(.pi * min(1, max(0, (elapsed - 2.79) / 0.21)))
            matrix.translateX(by: 10 + shift, yBy: 9 + 2 * (1 - visibility))
            matrix.scale(by: 0.68 + 0.32 * visibility + pop)
            matrix.translateX(by: -10, yBy: -9)
        }
        if alphaValue < 1 {
            let hidden = 1 - alphaValue
            matrix.translateX(by: 10, yBy: 9 + 2 * hidden)
            matrix.scale(by: 1 - 0.22 * hidden)
            matrix.translateX(by: -10, yBy: -9)
        }
        matrix.concat()
        let dark = effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let orange = NSColor.systemOrange
        let warning = dark ? orange : (orange.blended(withFraction: 0.34, of: .black) ?? orange)
        let icon = warningActive ? warning : ink
        icon.setStroke()
        let cloud = Self.outline()
        cloud.lineWidth = 1.6
        cloud.lineJoinStyle = .round
        let phase = (ProcessInfo.processInfo.systemUptime / (fast ? 1.2 : 2.4)).truncatingRemainder(dividingBy:1)
        cloud.lineCapStyle = .round
        if working && reduced {
            cloud.setLineDash([2.7,2.6],count:2,phase:0)
        } else if working {
            icon.withAlphaComponent(warningActive ? 0.78 : 0.54).setStroke()
            cloud.stroke()
            icon.setStroke()
            let length = Self.perimeter
            let lit = length * (fast ? 0.16 : 0.29)
            cloud.setLineDash([lit,length / (fast ? 2 : 1) - lit],count:2,phase: -phase * length)
        }
        cloud.stroke()
        let mark = NSBezierPath()
        mark.lineCapStyle = .round
        mark.lineJoinStyle = .round
        if fast {
            let glow = dark ? NSColor.systemYellow : NSColor(red:0.62,green:0.34,blue:0,alpha:1)
            let breathing = working && !reduced ? 0.07 * sin(phase * 2 * .pi) : 0
            let scale = min(1.02,0.92 + breathing + pulse * 0.10)
            let bolt = working ? glow : (ink.blended(withFraction:pulse,of:glow) ?? ink)
            (warningActive ? icon : bolt).set()
            mark.lineWidth = 0.45
            for (i,p) in [(11.6,4.8),(6.8,10.0),(9.7,10.0),(8.6,13.5),(13.3,8.1),(10.5,8.1)].enumerated() {
                let point = NSPoint(x:10+(p.0-10)*scale,y:9+(p.1-9)*scale)
                if i == 0 { mark.move(to:point) } else { mark.line(to:point) }
            }
            mark.close()
            mark.fill()
        } else {
            mark.lineWidth = 1.6
            mark.move(to:.init(x:7,y:7))
            mark.line(to:.init(x:9.5,y:9.5))
            mark.line(to:.init(x:7,y:12))
            mark.move(to:.init(x:11,y:11))
            mark.line(to:.init(x:13.5,y:11))
        }
        mark.stroke()
        NSGraphicsContext.restoreGraphicsState()
        let attrs: [NSAttributedString.Key:Any] = [.font:font,.foregroundColor:ink]
        let height = ("0" as NSString).size(withAttributes:attrs).height
        var x: CGFloat = 29
        let y = round((bounds.height-height)/2)
        let prev = Array(old), next = Array(value)
        let change = Self.digitProgress(t, fast: fast)
        for (i,ch) in next.enumerated() {
            let s = String(ch), w = width(s), j = i+prev.count-next.count
            if i < 3, let refill {
                let reel = refill.reel(i, at: elapsed)
                NSGraphicsContext.saveGraphicsState()
                NSBezierPath(rect: NSRect(x: x, y: y, width: w, height: height)).addClip()
                for (digit, offset) in [(reel.digit, -reel.offset), (reel.next, 1 - reel.offset)] where abs(offset) < 1 {
                    NSGraphicsContext.saveGraphicsState()
                    let transform = NSAffineTransform()
                    transform.translateX(by: x, yBy: y + height * (0.5 + offset * 0.93))
                    transform.scaleX(by: 1, yBy: 1 - 0.38 * offset * offset)
                    transform.concat()
                    NSGraphicsContext.current?.cgContext.setAlpha(1 - 0.83 * offset * offset)
                    (digit as NSString).draw(at: .init(x: 0, y: -height / 2), withAttributes: attrs)
                    NSGraphicsContext.restoreGraphicsState()
                }
                NSGraphicsContext.restoreGraphicsState()
            } else if t < 1 && j >= 0 && ch.isNumber && prev[j].isNumber && prev[j] != ch {
                NSGraphicsContext.saveGraphicsState()
                let lift = max(0, change - 1) * height
                NSBezierPath(rect:NSRect(x:x,y:y-lift,width:w,height:height+lift)).addClip()
                (String(prev[j]) as NSString).draw(at:.init(x:x,y:y-change*height),withAttributes:attrs)
                (s as NSString).draw(at:.init(x:x,y:y+(1-change)*height),withAttributes:attrs)
                NSGraphicsContext.restoreGraphicsState()
            } else {
                (s as NSString).draw(at:.init(x:x,y:y),withAttributes:attrs)
            }
            x += w
        }
    }
}
