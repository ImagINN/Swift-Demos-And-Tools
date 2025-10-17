//
//  SearchView.swift
//  MapKitDemo
//
//  Created by Gokhan on 17.10.2025.
//

import UIKit

final class SearchFieldView: UIView {
    
    private let contentStack = UIStackView()
    private let searchBar = UISearchBar()
    private var searchField = UITextField()
    private let profileCircleButton = UIButton(type: .system)
    private let cancelButton = UIButton(type: .system)
    private let trailingWrapper = UIView()
    
    public var onSearch: ((String) -> Void)?
    public var onChange: ((String) -> Void)?
    public var onCancel: (() -> Void)?
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        configuration()
        setupActions()
    }
    
    required init?(coder: NSCoder) { fatalError() }
}

extension SearchFieldView {
    func configuration() {
        buildHierarchy()
        setupStyles()
        setupConstraints()
    }
    
    private func buildHierarchy() {
        addSubview(contentStack)
        contentStack.addArrangedSubview(searchBar)
        contentStack.addArrangedSubview(trailingWrapper) // 🔹
        
        trailingWrapper.addSubview(profileCircleButton) // 🔹
        trailingWrapper.addSubview(cancelButton)        // 🔹
    }
    
    private func setupStyles() {
        backgroundColor = .clear
        contentStack.axis = .horizontal
        
        // 🔹 trailingWrapper minimum yer kaplasın
        trailingWrapper.setContentHuggingPriority(.required, for: .horizontal)
        trailingWrapper.setContentCompressionResistancePriority(.required, for: .horizontal)
        
        searchBar.placeholder = "Harita' da Arayın"
        searchBar.searchBarStyle = .minimal
        
        searchField = searchBar.searchTextField
        searchField.backgroundColor = .secondarySystemBackground
        searchField.layer.cornerRadius = 10
        searchField.clipsToBounds = true
        searchField.returnKeyType = .go
        
        let config = UIImage.SymbolConfiguration(pointSize: 22)
        let image = UIImage(systemName: "person.circle", withConfiguration: config)
        profileCircleButton.setImage(image, for: .normal)
        
        cancelButton.setTitle("Cancel", for: .normal)
                
        profileCircleButton.alpha = 1
        cancelButton.alpha = 0
        cancelButton.isUserInteractionEnabled = false
    }
    
    private func setupConstraints() {
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        profileCircleButton.translatesAutoresizingMaskIntoConstraints = false
        cancelButton.translatesAutoresizingMaskIntoConstraints = false
        trailingWrapper.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            contentStack.topAnchor.constraint(equalTo: topAnchor),
            contentStack.leadingAnchor.constraint(equalTo: leadingAnchor),
            contentStack.trailingAnchor.constraint(equalTo: trailingAnchor),
            contentStack.bottomAnchor.constraint(equalTo: bottomAnchor),
            
            profileCircleButton.topAnchor.constraint(equalTo: trailingWrapper.topAnchor),
            profileCircleButton.leadingAnchor.constraint(equalTo: trailingWrapper.leadingAnchor),
            profileCircleButton.trailingAnchor.constraint(equalTo: trailingWrapper.trailingAnchor),
            profileCircleButton.bottomAnchor.constraint(equalTo: trailingWrapper.bottomAnchor),
            profileCircleButton.widthAnchor.constraint(equalToConstant: 50),
            profileCircleButton.heightAnchor.constraint(equalToConstant: 50),
            
            cancelButton.topAnchor.constraint(equalTo: trailingWrapper.topAnchor),
            cancelButton.leadingAnchor.constraint(equalTo: trailingWrapper.leadingAnchor),
            cancelButton.trailingAnchor.constraint(equalTo: trailingWrapper.trailingAnchor),
            cancelButton.bottomAnchor.constraint(equalTo: trailingWrapper.bottomAnchor)
        ])
    }
    
    private func setupActions() {
        searchBar.delegate = self
        cancelButton.addTarget(self, action: #selector(cancelTapped), for: .touchUpInside)
    }
    
    @objc private func cancelTapped() {
        searchBar.text = ""
        searchBar.resignFirstResponder()
        toggleButtons(isSearching: false)
        onCancel?()
    }
    
    private func toggleButtons(isSearching: Bool) {
        let showCancel = isSearching
        let from = showCancel ? profileCircleButton : cancelButton
        let to   = showCancel ? cancelButton : profileCircleButton
        
        to.isUserInteractionEnabled = true
        
        UIView.transition(with: trailingWrapper, duration: 0.22, options: [.transitionCrossDissolve, .curveEaseInOut]) {
            from.alpha = 0
            from.isUserInteractionEnabled = false
            to.alpha = 1
            self.layoutIfNeeded()
        }
    }
}

extension SearchFieldView: UISearchBarDelegate {
    func searchBarTextDidBeginEditing(_ searchBar: UISearchBar) {
        toggleButtons(isSearching: true)
    }
    func searchBarTextDidEndEditing(_ searchBar: UISearchBar) {
        toggleButtons(isSearching: false)
    }
    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        let query = searchBar.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        onSearch?(query)
        searchBar.resignFirstResponder()
    }
    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        onChange?(searchText)
    }
}
