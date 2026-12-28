import AppKit
import Foundation

var failures = 0
func check<T: Equatable>(_ name: String, _ got: T, _ want: T) {
    if got == want { print("ok   \(name)") } else { failures += 1; print("FAIL \(name): \(got), ожидалось \(want)") }
}
func wheel(_ y: Int32, _ x: Int32 = 0, unit: CGScrollEventUnit = .line) -> CGEvent {
    CGEvent(scrollWheelEvent2Source: nil, units: unit, wheelCount: 2, wheel1: y, wheel2: x, wheel3: 0)!
}
func values(_ e: CGEvent) -> [Double] {
    [Double(e.getIntegerValueField(.scrollWheelEventDeltaAxis1)),
     e.getDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1),
     Double(e.getIntegerValueField(.scrollWheelEventPointDeltaAxis1))]
}

var engine = ScrollEngine()
for (i, raw) in [Int32(1), 7, 40, -1, -25].enumerated() {
    let e = wheel(raw)
    engine.process(e, now: Double(i) * 0.005)
    let s: Double = raw > 0 ? 1 : -1
    check("дельта \(raw) -> 3 строки", values(e), [3 * s, 3 * s, 30 * s])
}

let slow = wheel(0)
slow.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1, value: -0.1)
engine.process(slow, now: 1)
check("дробная дельта -0.1", values(slow), [-3, -3, -30])

let side = wheel(0, 5)
engine.process(side, now: 2)
check("горизонталь", side.getIntegerValueField(.scrollWheelEventDeltaAxis2), 3)
check("вертикаль при этом 0", values(side), [0, 0, 0])

let pad = wheel(17, unit: .pixel)
pad.setIntegerValueField(.scrollWheelEventIsContinuous, value: 1)
let before = values(pad)
engine.process(pad, now: 3)
check("трекпад не изменён", values(pad), before)

engine.linesPerNotch = 5
let five = wheel(1)
engine.process(five, now: 4)
check("5 строк за щелчок", values(five), [5, 5, 50])

engine = ScrollEngine()
engine.acceleration = true
func line(_ raw: Int32, at t: Double) -> Double { let e = wheel(raw); engine.process(e, now: t); return values(e)[0] }
check("ускорение: первый щелчок", line(1, at: 10), 3)
check("ускорение: медленно", line(1, at: 10.5), 3)
check("ускорение: быстро", line(1, at: 10.51), 12)
check("ускорение: смена направления", line(-1, at: 10.52), -3)

check("вложенный .app -> внешний",
      Exclusions.outermostApp(URL(fileURLWithPath: "/Applications/Foo.app/Contents/Helpers/Bar.app"))?.path,
      "/Applications/Foo.app")
check("не приложение", Exclusions.outermostApp(URL(fileURLWithPath: "/usr/bin/true")), nil)

if let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first {
    let pid = finder.processIdentifier
    var list = Exclusions()
    check("пустой список", list.contains(pid: pid), false)
    list.bundleIDs = ["com.apple.finder"]
    check("Finder исключён", list.contains(pid: pid), true)
    let e = wheel(1)
    e.setIntegerValueField(.eventTargetUnixProcessID, value: Int64(pid))
    check("исключение по событию", list.contains(e), true)
    list.bundleIDs = ["com.example.other"]
    check("Finder не исключён", list.contains(e), false)
    check("несуществующий pid", list.contains(pid: 999_999), false)
} else {
    print("skip проверки с Finder: он не запущен")
}

print(failures == 0 ? "Все тесты пройдены" : "Ошибок: \(failures)")
exit(failures == 0 ? 0 : 1)
