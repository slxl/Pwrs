//
//  WeatherViewController.swift
//  Pwrs
//

import UIKit

final class WeatherViewController: UIViewController {

    private let locationService: LocationProviding

    private let statusLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .footnote)
        label.textColor = .secondaryLabel
        label.numberOfLines = 0
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    init(locationService: LocationProviding) {
        self.locationService = locationService
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        view.addSubview(statusLabel)
        NSLayoutConstraint.activate([
            statusLabel.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            statusLabel.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor),
            statusLabel.bottomAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.bottomAnchor,
                constant: -16
            ),
        ])

        statusLabel.text = "Requesting location…"
        Task { await resolveLocation() }
    }

    private func resolveLocation() async {
        let result = await locationService.resolveCoordinate()
        let tag = result.usedFallback ? "Moscow (fallback)" : "GPS"
        statusLabel.text = String(
            format: "%.4f°, %.4f° — %@",
            result.latitude,
            result.longitude,
            tag
        )
    }
}
