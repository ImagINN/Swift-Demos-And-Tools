// PlacesList.swift
import UIKit
import MapKit

final class PlacesList: UITableViewController {
    
    private(set) var userLocation: CLLocation
    private(set) var places: [PlaceAnnotation]
    var onSearch: ((String) -> Void)?
    
    private lazy var searchBar: UISearchBar = {
        let sb = UISearchBar(frame: .zero)
        sb.placeholder = "Yer ara"
        sb.searchBarStyle = .minimal
        sb.delegate = self
        let tf = sb.searchTextField
        tf.backgroundColor = .secondarySystemBackground
        tf.layer.cornerRadius = 10
        tf.clipsToBounds = true
        tf.returnKeyType = .search
        sb.translatesAutoresizingMaskIntoConstraints = false
        return sb
    }()
    
    private lazy var emptyView: UILabel = {
        let lbl = UILabel()
        lbl.textAlignment = .center
        lbl.numberOfLines = 0
        lbl.font = .preferredFont(forTextStyle: .callout)
        lbl.textColor = .secondaryLabel
        //lbl.text = "Sonuç yok.\nAramak için yukarıdaki alanı kullanın."
        return lbl
    }()
    
    private let headerContainer = UIView()
    
    init(userLocation: CLLocation, places: [PlaceAnnotation]) {
        self.userLocation = userLocation
        self.places = places
        super.init(nibName: nil, bundle: nil)
        
        tableView.register(ListCell.self, forCellReuseIdentifier: ListCell.reuseID)
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 64
        
        headerContainer.backgroundColor = .clear
        headerContainer.addSubview(searchBar)
        NSLayoutConstraint.activate([
            searchBar.topAnchor.constraint(equalTo: headerContainer.topAnchor, constant: 16),
            searchBar.leadingAnchor.constraint(equalTo: headerContainer.leadingAnchor, constant: 16),
            searchBar.trailingAnchor.constraint(equalTo: headerContainer.trailingAnchor, constant: -16),
            searchBar.bottomAnchor.constraint(equalTo: headerContainer.bottomAnchor, constant: -12)
        ])
        
        headerContainer.frame = CGRect(x: 0, y: 0, width: 0, height: 1)
        tableView.tableHeaderView = headerContainer
        updateTableHeaderHeight()
        
        tableView.backgroundView = emptyView
    }
    
    private func updateTableHeaderHeight() {
        guard let header = tableView.tableHeaderView else { return }
        header.setNeedsLayout()
        header.layoutIfNeeded()
        let size = header.systemLayoutSizeFitting(
            CGSize(width: tableView.bounds.width, height: UIView.layoutFittingCompressedSize.height)
        )
        if header.frame.height != size.height {
            header.frame.size.height = size.height
            tableView.tableHeaderView = header
        }
    }
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        updateTableHeaderHeight()
    }
    
    func apply(places: [PlaceAnnotation], userLocation: CLLocation, query: String) {
        self.userLocation = userLocation
        self.places = places
        tableView.reloadData()
        updateEmptyState(query: query)
    }
    
    private func updateEmptyState(query: String) {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            //emptyView.text = "Sonuç yok.\nAramak için yukarıdaki alanı kullanın."
            tableView.backgroundView = nil
        } else if places.isEmpty {
            emptyView.text = "“\(trimmed)” için sonuç bulunamadı."
            tableView.backgroundView = emptyView
        } else {
            tableView.backgroundView = nil
        }
    }
    
    // MARK: - Table
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { places.count }
    
    private func calculateDistance(from: CLLocation, to: CLLocation) -> CLLocationDistance { from.distance(from: to) }
    private func formatDistanceForDisplay(_ distance: CLLocationDistance) -> String {
        Measurement(value: distance, unit: UnitLength.meters).formatted()
    }
    
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: ListCell.reuseID, for: indexPath) as! ListCell
        let place = places[indexPath.row]
        let placeLoc = CLLocation(latitude: place.coordinate.latitude, longitude: place.coordinate.longitude)
        let distance = calculateDistance(from: userLocation, to: placeLoc)
        cell.configure(title: place.title ?? "—",
                       subtitle: place.subtitle ?? "",
                       distance: formatDistanceForDisplay(distance))
        return cell
    }
    
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}

// MARK: - UISearchBarDelegate
extension PlacesList: UISearchBarDelegate {
    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        let query = searchBar.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        onSearch?(query)
        searchBar.resignFirstResponder()
    }
    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        updateTableHeaderHeight()
        if searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            onSearch?("")
        }
    }
    func searchBarCancelButtonClicked(_ searchBar: UISearchBar) {
        searchBar.text = nil
        onSearch?("")
        searchBar.resignFirstResponder()
        updateTableHeaderHeight()
    }
}

// MARK: - Custom Cell (değişmedi)
final class ListCell: UITableViewCell {
    static let reuseID = "ListCell"
    private let stack = UIStackView()
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let distanceLabel = UILabel()
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier ?? ListCell.reuseID)
        contentView.addSubview(stack)
        [titleLabel, subtitleLabel, distanceLabel].forEach(stack.addArrangedSubview(_:))
        stack.axis = .vertical
        stack.spacing = 4
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 12),
            stack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            stack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -12)
        ])
        titleLabel.font = .preferredFont(forTextStyle: .headline)
        titleLabel.numberOfLines = 2
        subtitleLabel.font = .preferredFont(forTextStyle: .subheadline)
        subtitleLabel.textColor = .secondaryLabel
        subtitleLabel.numberOfLines = 2
        distanceLabel.font = .preferredFont(forTextStyle: .footnote)
        distanceLabel.textColor = .secondaryLabel
        distanceLabel.numberOfLines = 1
        accessoryType = .disclosureIndicator
    }
    func configure(title: String, subtitle: String, distance: String) {
        titleLabel.text = title
        subtitleLabel.text = subtitle
        distanceLabel.text = distance
    }
    override func prepareForReuse() {
        super.prepareForReuse()
        titleLabel.text = nil; subtitleLabel.text = nil; distanceLabel.text = nil
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}
