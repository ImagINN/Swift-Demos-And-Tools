import UIKit
import MapKit

// 🔹 UITableViewController -> UIViewController
final class PlacesList: UIViewController {

    // Data
    private(set) var userLocation: CLLocation
    private(set) var places: [PlaceAnnotation]

    // UI
    private let searchField = SearchFieldView()
    private let tableView = UITableView(frame: .zero, style: .plain) // 🔹
    private let mainStack = UIStackView() // 🔹

    var onSearch: ((String) -> Void)?

    // Boş durum label'ı
    private lazy var emptyView: UILabel = {
        let lbl = UILabel()
        lbl.textAlignment = .center
        lbl.numberOfLines = 0
        lbl.font = .preferredFont(forTextStyle: .callout)
        lbl.textColor = .secondaryLabel
        return lbl
    }()

    // MARK: - Init
    init(userLocation: CLLocation, places: [PlaceAnnotation]) {
        self.userLocation = userLocation
        self.places = places
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        configuration() // 🔹
    }
}

// MARK: - Setup
private extension PlacesList {
    func configuration() {
        buildHierarchy()
        setupStyles()
        setupConstraints()
        wireSearchCallbacks()
    }

    private func buildHierarchy() {
        view.addSubview(mainStack) // 🔹
        mainStack.addArrangedSubview(searchField) // 🔹
        mainStack.addArrangedSubview(tableView)   // 🔹
    }

    private func setupStyles() {
        view.backgroundColor = .systemBackground

        // 🔹 Stack
        mainStack.axis = .vertical
        mainStack.spacing = 8
        mainStack.isLayoutMarginsRelativeArrangement = true
        mainStack.layoutMargins = .init(top: 16, left: 16, bottom: 8, right: 16)

        // 🔹 Table
        tableView.register(ListCell.self, forCellReuseIdentifier: ListCell.reuseID)
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 64
        tableView.dataSource = self
        tableView.delegate = self
        tableView.backgroundView = emptyView
    }

    private func setupConstraints() {
        mainStack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            mainStack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            mainStack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor),
            mainStack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor),
            mainStack.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    // MARK: - Search callbacks
    private func wireSearchCallbacks() {
        searchField.onSearch = { [weak self] q in
            self?.onSearch?(q)
        }
        searchField.onChange = { [weak self] text in
            if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                self?.onSearch?("")
            }
        }
        searchField.onCancel = { [weak self] in
            self?.onSearch?("")
        }
    }
}

// MARK: - Public API
extension PlacesList {
    func apply(places: [PlaceAnnotation], userLocation: CLLocation, query: String) {
        self.userLocation = userLocation
        self.places = places
        tableView.reloadData()
        updateEmptyState(query: query)
    }

    private func updateEmptyState(query: String) {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            tableView.backgroundView = nil
        } else if places.isEmpty {
            emptyView.text = "“\(trimmed)” için sonuç bulunamadı."
            tableView.backgroundView = emptyView
        } else {
            tableView.backgroundView = nil
        }
    }
}

// MARK: - UITableViewDataSource & Delegate
extension PlacesList: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { places.count }

    private func calculateDistance(from: CLLocation, to: CLLocation) -> CLLocationDistance { from.distance(from: to) }
    private func formatDistanceForDisplay(_ distance: CLLocationDistance) -> String {
        Measurement(value: distance, unit: UnitLength.meters).formatted()
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: ListCell.reuseID, for: indexPath) as! ListCell
        let place = places[indexPath.row]
        let placeLoc = CLLocation(latitude: place.coordinate.latitude, longitude: place.coordinate.longitude)
        let distance = calculateDistance(from: userLocation, to: placeLoc)
        cell.configure(title: place.title ?? "—",
                       subtitle: place.subtitle ?? "",
                       distance: formatDistanceForDisplay(distance))
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
    }
}
