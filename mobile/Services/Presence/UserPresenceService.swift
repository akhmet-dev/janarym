import Foundation
import CoreLocation
import UIKit

/// Member жағы: локация + батарея + соңғы фото → Firestore-ке жіберіп тұрады
final class UserPresenceService: NSObject {

    static let shared = UserPresenceService()

    private let locationManager = CLLocationManager()
    private var timer: Timer?
    private var photoTimer: Timer?
    private(set) var lastLocation: CLLocation?
    private var userId: String?
    private var lastUploadedPhotoURL: String?
    private var lastUploadedPhotoBase64: String?

    /// AssistantCoordinator арқылы CameraService-ке қол жеткізу
    var capturePhoto: (() -> Data?)? = nil

    private override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        locationManager.distanceFilter = 30
        UIDevice.current.isBatteryMonitoringEnabled = true
    }

    // MARK: - Public

    func start(userId: String) {
        self.userId = userId
        lastUploadedPhotoURL = nil
        lastUploadedPhotoBase64 = nil
        locationManager.requestWhenInUseAuthorization()
        locationManager.startUpdatingLocation()

        // 30 секунд сайын presence жаңарту
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            self?.uploadPresence(photoURL: nil)
        }
        uploadPresence(photoURL: nil)

        // 5 минут сайын соңғы камера кадрын Storage-ке жүктеу
        photoTimer?.invalidate()
        photoTimer = Timer.scheduledTimer(withTimeInterval: 300, repeats: true) { [weak self] _ in
            guard let data = self?.capturePhoto?() else { return }
            self?.uploadPhotoAndPresence(jpegData: data)
        }

        // Push one frame shortly after startup so the parent can see a photo
        // without waiting for the 5-minute timer or the first PTT cycle.
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
            guard let self,
                  self.userId == userId,
                  let data = self.capturePhoto?() else { return }
            self.uploadPhotoAndPresence(jpegData: data)
        }
    }

    func stop() {
        locationManager.stopUpdatingLocation()
        timer?.invalidate()
        timer = nil
        photoTimer?.invalidate()
        photoTimer = nil
        lastUploadedPhotoURL = nil
        lastUploadedPhotoBase64 = nil
    }

    /// Камера кадрын жүктеп, presence-ті жаңарту
    func uploadPhotoAndPresence(jpegData: Data) {
        guard let uid = userId else { return }
        Task {
            let photoBase64 = jpegData.base64EncodedString()
            let url = await StorageService.shared.uploadLastPhoto(data: jpegData, userId: uid)
            self.lastUploadedPhotoBase64 = photoBase64
            if let url {
                self.lastUploadedPhotoURL = url
                let location = self.lastLocation?.coordinate
                let battery = await MainActor.run { max(0.0, Double(UIDevice.current.batteryLevel)) }
                await FirestoreService.shared.updateLastPhoto(
                    userId: uid,
                    photoURL: url,
                    photoBase64: photoBase64,
                    lat: location?.latitude,
                    lng: location?.longitude,
                    battery: location == nil ? nil : battery
                )
            } else {
                await FirestoreService.shared.updateLastPhoto(
                    userId: uid,
                    photoURL: nil,
                    photoBase64: photoBase64
                )
            }
            uploadPresence(photoURL: url, photoBase64: photoBase64)
        }
    }

    // MARK: - Private

    private func uploadPresence(photoURL: String?, photoBase64: String? = nil) {
        guard let uid = userId, let loc = lastLocation else { return }
        let resolvedPhotoURL = photoURL ?? lastUploadedPhotoURL
        let resolvedPhotoBase64 = photoBase64 ?? lastUploadedPhotoBase64
        Task {
            let battery = await MainActor.run { max(0.0, Double(UIDevice.current.batteryLevel)) }
            await FirestoreService.shared.updatePresence(
                userId: uid,
                lat: loc.coordinate.latitude,
                lng: loc.coordinate.longitude,
                battery: battery,
                photoURL: resolvedPhotoURL,
                photoBase64: resolvedPhotoBase64
            )
        }
    }
}

extension UserPresenceService: CLLocationManagerDelegate {
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        lastLocation = locations.last
    }
}
