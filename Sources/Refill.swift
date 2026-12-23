import Foundation

struct Refill {
    static let duration = 3.0
    let previous: Int
    let stops: [Double]

    init?(from old: Limits?, to new: Limits) {
        guard let old, old.planType == new.planType,
              let before = old.windows.first, let after = new.windows.first,
              before.windowDurationMins == after.windowDurationMins,
              before.remaining < 100, after.remaining == 100 else { return nil }
        previous = before.remaining
        stops = [1.74, 2.16, 2.60].shuffled()
    }

    func visibility(at time: Double) -> Double {
        let x = max(0, min(1, time < 0.2 ? 1 - time / 0.19 : (time - 2.70) / 0.30))
        return x * x * (3 - 2 * x)
    }

    // Integrate a short acceleration, constant speed and a longer braking ramp.
    func reel(_ index: Int, at time: Double) -> (digit: String, next: String, offset: Double) {
        let length = stops[index] - 0.20
        let t = max(0, min(length, time - 0.20))
        let acceleration = 0.10
        let braking = 0.55 + (stops[index] - 1.74) * 0.42
        let travel = length - (acceleration + braking) / 2
        let count = Int((travel * [19.0, 21.0, 17.8][index]).rounded())
        let distance: Double
        if t < acceleration {
            distance = t * t / (2 * acceleration)
        } else if t < length - braking {
            distance = t - acceleration / 2
        } else {
            distance = travel - pow(length - t, 2) / (2 * braking)
        }
        let position = Double(count) * (distance / travel)
        let step = Int(position)
        let target = index == 0 ? 1 : 0
        let digit = (100 + target + step - count) % 10
        let initial = index == 2 ? String(previous % 10) :
            (index == 1 && previous >= 10 ? String(previous / 10) : "")
        return (step == 0 ? initial : String(digit), String((digit + 1) % 10), position - Double(step))
    }
}
