import CoreGraphics

/// Превращает щелчки колеса в фиксированное число строк, как в Windows.
///
/// macOS кладёт в событие уже ускоренную величину. Мы берём из неё только
/// направление: одно событие обычной мыши считается одним щелчком.
struct ScrollEngine {
    var linesPerNotch = 3
    /// В Windows ускорения колеса нет, поэтому по умолчанию выключено.
    var acceleration = false

    /// Щелчки реже этого интервала (с) не ускоряются.
    static let slowInterval = 0.10
    /// Щелчки чаще этого интервала (с) получают максимальный множитель.
    static let fastInterval = 0.02
    static let maxMultiplier = 4.0
    /// Стандартный для macOS размер строки в поле point delta.
    static let pointsPerLine: Int64 = 10

    private struct Axis {
        let line: CGEventField
        let fixed: CGEventField
        let point: CGEventField
        var lastTime = -Double.infinity
        var lastDirection: Int64 = 0
    }

    private var axes = [
        Axis(line: .scrollWheelEventDeltaAxis1,
             fixed: .scrollWheelEventFixedPtDeltaAxis1,
             point: .scrollWheelEventPointDeltaAxis1),
        Axis(line: .scrollWheelEventDeltaAxis2,
             fixed: .scrollWheelEventFixedPtDeltaAxis2,
             point: .scrollWheelEventPointDeltaAxis2),
    ]

    static func multiplier(interval: Double) -> Double {
        let t = (slowInterval - interval) / (slowInterval - fastInterval)
        return 1 + (maxMultiplier - 1) * min(max(t, 0), 1)
    }

    /// Меняет событие на месте. `now` — монотонное время в секундах.
    mutating func process(_ event: CGEvent, now: Double) {
        // Трекпад и Magic Mouse шлют непрерывную прокрутку, её не трогаем.
        guard event.getIntegerValueField(.scrollWheelEventIsContinuous) == 0 else { return }

        for i in axes.indices {
            let direction = Self.direction(of: event, axis: axes[i])
            guard direction != 0 else { continue }

            var lines = Double(linesPerNotch)
            if acceleration, direction == axes[i].lastDirection {
                lines *= Self.multiplier(interval: now - axes[i].lastTime)
            }
            axes[i].lastTime = now
            axes[i].lastDirection = direction

            let delta = direction * Int64(lines.rounded())
            // Порядок важен: запись строк пересчитывает два других поля.
            event.setIntegerValueField(axes[i].line, value: delta)
            event.setDoubleValueField(axes[i].fixed, value: Double(delta))
            event.setIntegerValueField(axes[i].point, value: delta * Self.pointsPerLine)
        }
    }

    /// При медленной прокрутке целое поле может быть нулём, а дробное — нет.
    private static func direction(of event: CGEvent, axis: Axis) -> Int64 {
        let line = event.getIntegerValueField(axis.line)
        if line != 0 { return line.signum() }
        let fixed = event.getDoubleValueField(axis.fixed)
        if fixed != 0 { return fixed > 0 ? 1 : -1 }
        return event.getIntegerValueField(axis.point).signum()
    }
}
