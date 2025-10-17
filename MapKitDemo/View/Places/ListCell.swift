//
//  ListCell.swift
//  MapKitDemo
//
//  Created by Gokhan on 17.10.2025.
//

import UIKit

// MARK: - Custom Cell
final class ListCell: UITableViewCell {
    static let reuseID = "ListCell"
    
    private let stack = UIStackView()
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let distanceLabel = UILabel()
    
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier ?? ListCell.reuseID)
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupUI() {
        contentView.addSubview(stack)
        stack.axis = .vertical
        stack.spacing = 4
        stack.translatesAutoresizingMaskIntoConstraints = false
        
        [titleLabel, subtitleLabel, distanceLabel].forEach(stack.addArrangedSubview(_:))
        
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
        titleLabel.text = nil
        subtitleLabel.text = nil
        distanceLabel.text = nil
    }
}
