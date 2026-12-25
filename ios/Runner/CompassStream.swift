import CoreLocation
import CoreMotion
import Flutter
import UIKit

/// بوصلة القبلة في iOS، تقابل CompassStream.kt في أندرويد وترسل القيم نفسها.
/// الاتجاه من CoreMotion (المغناطيسية + التسارع + الجيروسكوب) نسبةً إلى الشمال
/// المغناطيسي، والانحراف إلى الشمال الحقيقي من CoreLocation (يحتاج إذن الموقع).
class CompassStream: NSObject, FlutterStreamHandler, CLLocationManagerDelegate {
  private let motion = CMMotionManager()
  private var location: CLLocationManager?
  private var sink: FlutterEventSink?
  private var declination = 0.0
  private var accuracy = -1.0

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink)
    -> FlutterError?
  {
    guard motion.isDeviceMotionAvailable,
      CMMotionManager.availableAttitudeReferenceFrames().contains(.xMagneticNorthZVertical)
    else {
      // يُرسل عبر التيار: الخطأ المُعاد من هنا لا يصل إلى مستمعه في Dart.
      events(
        FlutterError(
          code: "no_sensor", message: "لا يوجد حساس بوصلة في هذا الجهاز", details: nil))
      return nil
    }
    sink = events

    let manager = CLLocationManager()
    manager.delegate = self
    manager.desiredAccuracy = kCLLocationAccuracyThreeKilometers
    location = manager
    // الشمال الحقيقي لا يُحسب إلا بعد معرفة الموقع؛ ولا نطلب الإذن هنا من جديد.
    if [.authorizedWhenInUse, .authorizedAlways].contains(manager.authorizationStatus) {
      manager.startUpdatingLocation()
    }
    manager.startUpdatingHeading()

    motion.deviceMotionUpdateInterval = 1.0 / 30
    motion.startDeviceMotionUpdates(using: .xMagneticNorthZVertical, to: .main) {
      [weak self] m, _ in
      if let m = m { self?.send(m) }
    }
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    motion.stopDeviceMotionUpdates()
    location?.stopUpdatingHeading()
    location?.stopUpdatingLocation()
    location?.delegate = nil
    location = nil
    sink = nil
    return nil
  }

  private func send(_ m: CMDeviceMotion) {
    // صفوف المصفوفة هي محاور الجوال في إطار: x شمال، y غرب، z أعلى.
    let r = m.attitude.rotationMatrix
    let upright = abs(r.m33) < 0.5
    let north: Double
    let west: Double
    if upright {
      // الجوال قائم (شبه عمودي): نأخذ اتجاه ظهر الجوال بدل أعلاه.
      (north, west) = (-r.m31, -r.m32)
    } else {
      switch orientation() {
      case .landscapeRight: (north, west) = (r.m11, r.m12)
      case .landscapeLeft: (north, west) = (-r.m11, -r.m12)
      case .portraitUpsideDown: (north, west) = (-r.m21, -r.m22)
      default: (north, west) = (r.m21, r.m22)
      }
    }
    var heading = atan2(-west, north) * 180 / .pi + declination
    heading = (heading.truncatingRemainder(dividingBy: 360) + 360)
      .truncatingRemainder(dividingBy: 360)
    // ‎-١ غير معاير … ٢ عالية، فتصير ٠ … ٣ كما في أندرويد.
    let status = Int(m.magneticField.accuracy.rawValue) + 1
    sink?([
      "heading": heading,
      "accuracy": accuracy,
      "status": status,
      "declination": declination,
      "upright": upright,
    ])
  }

  private func orientation() -> UIInterfaceOrientation {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    return scenes.first?.interfaceOrientation ?? .portrait
  }

  func locationManager(_ manager: CLLocationManager, didUpdateHeading h: CLHeading) {
    accuracy = h.headingAccuracy
    guard h.trueHeading >= 0, h.headingAccuracy >= 0 else { return }
    var d = (h.trueHeading - h.magneticHeading).truncatingRemainder(dividingBy: 360)
    if d > 180 { d -= 360 }
    if d < -180 { d += 360 }
    declination = d
  }

  func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}

  /// يعرض iOS شاشة المعايرة بنفسه حين يحتاج الحساس إليها.
  func locationManagerShouldDisplayHeadingCalibration(_ manager: CLLocationManager) -> Bool { true }
}
