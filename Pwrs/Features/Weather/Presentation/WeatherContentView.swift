//
//  WeatherContentView.swift
//  Pwrs
//
//  Created by Slava Khlichkin on 30/03/2026.
//

import UIKit

final class WeatherContentView: UIView {
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .title2)
        label.textColor = .label
        label.numberOfLines = 1
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let statusLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .footnote)
        label.textColor = .secondaryLabel
        label.numberOfLines = 0
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        configure()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func render(_ state: WeatherScreenState) {
        switch state {
        case .idle:
            titleLabel.text = "Weather"
            statusLabel.text = "Ready"
        case .loading:
            titleLabel.text = "Weather"
            statusLabel.text = "Loading weather..."
        case .loaded(let presentation):
            titleLabel.text = presentation.title
            statusLabel.text = presentation.subtitle
        case .failed(let message):
            titleLabel.text = "Weather"
            statusLabel.text = message
        }
    }

    private func configure() {
        backgroundColor = .systemBackground
        addSubview(titleLabel)
        addSubview(statusLabel)

        NSLayoutConstraint.activate([
            titleLabel.leadingAnchor.constraint(equalTo: layoutMarginsGuide.leadingAnchor),
            titleLabel.trailingAnchor.constraint(equalTo: layoutMarginsGuide.trailingAnchor),
            titleLabel.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor, constant: 16),

            statusLabel.leadingAnchor.constraint(equalTo: layoutMarginsGuide.leadingAnchor),
            statusLabel.trailingAnchor.constraint(equalTo: layoutMarginsGuide.trailingAnchor),
            statusLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 12),
        ])
    }
}
