import Foundation
import CoreLocation

/// GPS และเข็มทิศทำงานได้โดยไม่ต้องใช้อินเทอร์เน็ต
/// ตำแหน่งล่าสุดจะถูกบันทึกไว้ใช้เมื่อยังจับ GPS ไม่ได้
final class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var coordinate: CLLocationCoordinate2D?
    @Published var heading: Double = 0          // ทิศที่เครื่องหันไป (องศาจากเหนือจริง)
    @Published var headingAccuracy: Double = -1
    @Published var status: CLAuthorizationStatus = .notDetermined

    private let manager = CLLocationManager()

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer   // ละหมาดไม่ต้องแม่นมาก, ประหยัดแบต
        manager.headingFilter = 1
        let d = UserDefaults.standard
        if d.object(forKey: "lat") != nil {
            coordinate = .init(latitude: d.double(forKey: "lat"), longitude: d.double(forKey: "lng"))
        }
    }

    func start() {
        manager.requestWhenInUseAuthorization()
        manager.startUpdatingLocation()
        if CLLocationManager.headingAvailable() { manager.startUpdatingHeading() }
    }

    func locationManagerDidChangeAuthorization(_ m: CLLocationManager) {
        status = m.authorizationStatus
        if status == .authorizedWhenInUse || status == .authorizedAlways { m.startUpdatingLocation() }
    }

    func locationManager(_ m: CLLocationManager, didUpdateLocations locs: [CLLocation]) {
        guard let c = locs.last?.coordinate else { return }
        coordinate = c
        UserDefaults.standard.set(c.latitude, forKey: "lat")
        UserDefaults.standard.set(c.longitude, forKey: "lng")
    }

    func locationManager(_ m: CLLocationManager, didUpdateHeading h: CLHeading) {
        heading = h.trueHeading >= 0 ? h.trueHeading : h.magneticHeading
        headingAccuracy = h.headingAccuracy
    }

    func locationManager(_ m: CLLocationManager, didFailWithError error: Error) {}
}
