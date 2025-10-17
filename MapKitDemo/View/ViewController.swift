import UIKit
import MapKit

final class PlaceAnnotation: NSObject, MKAnnotation {
    let coordinate: CLLocationCoordinate2D
    let title: String?
    let subtitle: String?
    let category: MKPointOfInterestCategory?

    init(item: MKMapItem) {
        self.coordinate = item.placemark.coordinate
        self.title = item.name
        self.subtitle = item.placemark.title
        self.category = item.pointOfInterestCategory
    }
}

private extension UISheetPresentationController.Detent.Identifier {
    static let searchPeek = UISheetPresentationController.Detent.Identifier("searchPeek")
}

final class ViewController: UIViewController {
    
    private var locationManager: CLLocationManager?
    
    private let mapView: MKMapView = {
        let map = MKMapView()
        map.showsUserLocation = true
        map.translatesAutoresizingMaskIntoConstraints = false
        return map
    }()
    
    private let findUserButton: UIButton = {
        let btn = UIButton(type: .system)
        var config = UIButton.Configuration.filled()
        config.image = UIImage(systemName: "location")
        config.baseBackgroundColor = .darkGray
        config.background.cornerRadius = 10
        config.baseForegroundColor = .white
        config.contentInsets = NSDirectionalEdgeInsets(
            top: 10, leading: 10, bottom: 10, trailing: 10
        )
        config.imagePadding = 6
        btn.configuration = config
        btn.translatesAutoresizingMaskIntoConstraints = false
        return btn
    }()

    private var chipInContainerConstraints: [NSLayoutConstraint] = []
    private var chipIsVisible = false // ✅ ADDED

    private lazy var wheaterChip: UIStackView = {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = 8
        stack.backgroundColor = UIColor.darkGray.withAlphaComponent(0.92) // 🔁 CHANGED
        stack.layer.cornerRadius = 10
        stack.isLayoutMarginsRelativeArrangement = true
        stack.layoutMargins = UIEdgeInsets(top: 6, left: 10, bottom: 6, right: 10)
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.alpha = 0                                   // ✅ ADDED (başta görünmesin)
        return stack
    }()
    
    private lazy var wheaterImage: UIImageView = {
        let img = UIImageView()
        img.image = UIImage(systemName: "cloud.drizzle.fill")
        img.translatesAutoresizingMaskIntoConstraints = false
        return img
    }()
    
    private lazy var degree: UILabel = {
       let lbl = UILabel()
        lbl.text = "19C"
        lbl.textColor = .white
        lbl.font = .systemFont(ofSize: 17)
        lbl.translatesAutoresizingMaskIntoConstraints = false
        return lbl
    }()
    
    private var placesSheetVC: PlacesList?

    override func viewDidLoad() {
        super.viewDidLoad()
        locationManager = CLLocationManager()
        locationManager?.delegate = self
        locationManager?.requestWhenInUseAuthorization()
        locationManager?.requestAlwaysAuthorization()
        locationManager?.requestLocation()
        setupUI()
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        presentPlacesSheetIfNeeded()
    }

    private func setupUI() {
        view.addSubview(mapView)
        view.addSubview(findUserButton)
        mapView.bringSubviewToFront(findUserButton)
        wheaterChip.addArrangedSubview(wheaterImage)
        wheaterChip.addArrangedSubview(degree)
        
        mapView.delegate = self
        mapView.register(MKMarkerAnnotationView.self, forAnnotationViewWithReuseIdentifier: "PlaceMarker")
        mapView.register(MKMarkerAnnotationView.self, forAnnotationViewWithReuseIdentifier: "Cluster")
        
        NSLayoutConstraint.activate([
            mapView.topAnchor.constraint(equalTo: view.topAnchor),
            mapView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            mapView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            mapView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            
            findUserButton.topAnchor.constraint(equalTo: view.topAnchor, constant: 60),
            findUserButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -15),
        ])
    }
    
    private func presentPlacesSheetIfNeeded() {
            guard placesSheetVC == nil else { return }
            let userLoc = locationManager?.location ?? CLLocation(latitude: 0, longitude: 0)
            let vc = PlacesList(userLocation: userLoc, places: [])
            vc.onSearch = { [weak self] query in self?.performSearch(query: query) }
            vc.modalPresentationStyle = .pageSheet
            vc.isModalInPresentation = true

            if let sheet = vc.sheetPresentationController {
                sheet.prefersGrabberVisible = true
                let peek = UISheetPresentationController.Detent.custom(identifier: .searchPeek) { _ in 110 }
                sheet.detents = [peek, .medium(), .large()]
                sheet.selectedDetentIdentifier = .searchPeek
                sheet.prefersScrollingExpandsWhenScrolledToEdge = true
                sheet.largestUndimmedDetentIdentifier = .large
                sheet.delegate = self // ✅ ADDED (detent değişiminde chip’i gizlemek/göstermek için)
            }
            placesSheetVC = vc

            // ✅ ADDED: Sunulduktan sonra chip’i sheet container’a taşı ve sheet.top’a pinle
            present(vc, animated: true) { [weak self] in
                guard let self, let container = vc.presentationController?.containerView else { return }
                // Ana view’dan çıkar
                self.wheaterChip.removeFromSuperview()
                container.addSubview(self.wheaterChip)
                self.wheaterChip.translatesAutoresizingMaskIntoConstraints = false

                container.addSubview(self.wheaterChip)
                NSLayoutConstraint.deactivate(self.chipInContainerConstraints)
                self.chipInContainerConstraints = [
                    self.wheaterChip.trailingAnchor.constraint(equalTo: container.safeAreaLayoutGuide.trailingAnchor, constant: -16),
                    self.wheaterChip.bottomAnchor.constraint(equalTo: vc.view.topAnchor, constant: -8) // 🔑 sheet’in hemen üstünde
                ]
                NSLayoutConstraint.activate(self.chipInContainerConstraints)

                // Chip sheet’in üstünde kalsın
                container.bringSubviewToFront(self.wheaterChip)

                // Large ise gizle (orta/peek’te görünür)
                self.prepareChipForEntrance()
                let isLarge = (vc.sheetPresentationController?.selectedDetentIdentifier == .large)
                if !isLarge { self.showChip(animated: true) } else { self.hideChip(animated: false) }
            }
        
        
        }
    
    private func prepareChipForEntrance() {
            // sağdan hafif dışarıda başlasın
            self.wheaterChip.transform = CGAffineTransform(translationX: 40, y: 0)
            self.wheaterChip.alpha = 0
        }

        private func showChip(animated: Bool) {
            guard !chipIsVisible else { return }
            chipIsVisible = true
            let animations = {
                self.wheaterChip.alpha = 1
                self.wheaterChip.transform = .identity
            }
            if animated {
                UIView.animate(withDuration: 0.35,
                               delay: 0,
                               usingSpringWithDamping: 0.9,
                               initialSpringVelocity: 0.6,
                               options: [.curveEaseOut],
                               animations: animations)
            } else {
                animations()
            }
        }

        private func hideChip(animated: Bool) {
            guard chipIsVisible else { return }
            chipIsVisible = false
            let animations = {
                self.wheaterChip.alpha = 0
                self.wheaterChip.transform = CGAffineTransform(translationX: 40, y: 0)
            }
            if animated {
                UIView.animate(withDuration: 0.25, animations: animations)
            } else {
                animations()
            }
        }
    
    private func performSearch(query: String) {
        guard !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            let toRemove = mapView.annotations.filter { !($0 is MKUserLocation) }
            mapView.removeAnnotations(toRemove)
            if let loc = locationManager?.location {
                placesSheetVC?.apply(places: [], userLocation: loc, query: "")
            }
            return
        }
        
        let toRemove = mapView.annotations.filter { !($0 is MKUserLocation) }
        mapView.removeAnnotations(toRemove)

        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = query
        request.region = mapView.region

        MKLocalSearch(request: request).start { [weak self] response, error in
            guard let self else { return }
            guard let response, error == nil else {
                if let loc = self.locationManager?.location {
                    self.placesSheetVC?.apply(places: [], userLocation: loc, query: query)
                }
                return
            }
            let annotations = response.mapItems.compactMap { item -> PlaceAnnotation? in
                guard item.placemark.location != nil else { return nil }
                return PlaceAnnotation(item: item)
            }
            DispatchQueue.main.async {
                self.mapView.addAnnotations(annotations)
                self.mapView.showAnnotations(annotations, animated: true)
                if let loc = self.locationManager?.location {
                    self.placesSheetVC?.apply(places: annotations, userLocation: loc, query: query)
                }
            }
        }
    }
}

extension ViewController: CLLocationManagerDelegate {
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) { checkLocationAuthorization() }
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {}
    func locationManager(_ manager: CLLocationManager, didFailWithError error: any Error) { print(error) }
    private func checkLocationAuthorization() {
        guard let locationManager, let location = locationManager.location else { return }
        switch locationManager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            let region = MKCoordinateRegion(center: location.coordinate, latitudinalMeters: 750, longitudinalMeters: 750)
            mapView.setRegion(region, animated: true)
        default: break
        }
    }
}

extension ViewController: MKMapViewDelegate {
    func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
        if annotation is MKUserLocation { return nil }
        let view = mapView.dequeueReusableAnnotationView(withIdentifier: "PlaceMarker", for: annotation) as! MKMarkerAnnotationView
        view.canShowCallout = true
        view.clusteringIdentifier = "poi"
        if let place = annotation as? PlaceAnnotation {
            switch place.category {
            case .foodMarket: view.glyphImage = UIImage(systemName: "cart"); view.markerTintColor = .systemGreen
            case .hotel:      view.glyphImage = UIImage(systemName: "bed.double"); view.markerTintColor = .systemBlue
            case .restaurant: view.glyphImage = UIImage(systemName: "fork.knife"); view.markerTintColor = .systemRed
            case .cafe:       view.glyphImage = UIImage(systemName: "cup.and.saucer"); view.markerTintColor = .systemOrange
            case .pharmacy:   view.glyphImage = UIImage(systemName: "cross"); view.markerTintColor = .systemPink
            default:          view.glyphImage = UIImage(systemName: "mappin.circle"); view.markerTintColor = .systemGray
            }
        } else {
            view.glyphImage = UIImage(systemName: "mappin.circle"); view.markerTintColor = .systemGray
        }
        view.rightCalloutAccessoryView = UIButton(type: .detailDisclosure)
        return view
    }
    private func mapView(_ mapView: MKMapView, clusterAnnotationForMemberAnnotations memberAnnotations: [MKAnnotation]) -> MKAnnotation {
        MKClusterAnnotation(memberAnnotations: memberAnnotations)
    }
    func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer { MKOverlayRenderer(overlay: overlay) }
}

extension ViewController: UISheetPresentationControllerDelegate {
    func sheetPresentationControllerDidChangeSelectedDetentIdentifier(_ sheet: UISheetPresentationController) {
        if sheet.selectedDetentIdentifier == .large {
            hideChip(animated: true)
        } else {
            showChip(animated: true)
        }
    }
}
