//
//  WeatherContentView.swift
//  Pwrs
//
//  Created by Slava Khlichkin on 30/03/2026.
//

import UIKit

final class WeatherContentView: UIView {
    var onRetryTap: (() -> Void)?
    var onPullToRefresh: (() -> Void)?

    private let backgroundGradient = CAGradientLayer()
    private var currentMood: WeatherMood?
    private var lastRenderedState: WeatherScreenState?

    // MARK: - Scroll & Layout

    private let scrollView: UIScrollView = {
        let view = UIScrollView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.showsVerticalScrollIndicator = false
        view.alwaysBounceVertical = true
        return view
    }()

    private lazy var refreshControl: UIRefreshControl = {
        let control = UIRefreshControl()
        control.tintColor = .white
        control.addTarget(self, action: #selector(handlePullToRefresh), for: .valueChanged)
        return control
    }()

    private let contentStack: UIStackView = {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false
        return stack
    }()

    // MARK: - Header labels

    private let cityLabel = WeatherContentView.makeLabel(textStyle: .largeTitle, weight: .regular, alignment: .center)
    private let temperatureLabel = WeatherContentView.makeLabel(customSize: 92, textStyle: .largeTitle, weight: .ultraLight, alignment: .center)
    private let feelsLikeLabel = WeatherContentView.makeLabel(textStyle: .title3, weight: .semibold, alignment: .center)
    private let highLowLabel = WeatherContentView.makeLabel(textStyle: .headline, weight: .semibold, alignment: .center)
    private let summaryLabel = WeatherContentView.makeLabel(textStyle: .body, weight: .regular, alignment: .center)
    private let metadataLabel = WeatherContentView.makeLabel(textStyle: .footnote, weight: .regular, alignment: .center)

    // MARK: - Hourly

    private let hourlyCard = BlurCardView()
    private let hourlyDescriptionLabel = WeatherContentView.makeLabel(textStyle: .title2, weight: .semibold, alignment: .left)
    private let hourlyScrollView: UIScrollView = {
        let view = UIScrollView()
        view.showsHorizontalScrollIndicator = false
        view.showsVerticalScrollIndicator = false
        view.alwaysBounceHorizontal = true
        view.alwaysBounceVertical = false
        return view
    }()
    private let hourlyContentStack: UIStackView = {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = 16
        stack.alignment = .top
        return stack
    }()

    // MARK: - Daily

    private let dailyCard = BlurCardView()
    private let dailyHeaderLabel = WeatherContentView.makeLabel(textStyle: .title2, weight: .semibold, alignment: .left)
    private let dailyStack: UIStackView = {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 10
        return stack
    }()

    // MARK: - Loading & Error

    private let loadingIndicator: UIActivityIndicatorView = {
        let view = UIActivityIndicatorView(style: .large)
        view.color = .white
        view.hidesWhenStopped = true
        return view
    }()

    private let errorLabel = WeatherContentView.makeLabel(textStyle: .body, weight: .regular, alignment: .center)
    private let retryRowStack: UIStackView = {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.alignment = .center
        stack.translatesAutoresizingMaskIntoConstraints = false
        return stack
    }()
    private lazy var retryButton: UIButton = {
        var config = UIButton.Configuration.plain()
        config.title = "Retry"
        config.baseForegroundColor = .white
        config.contentInsets = NSDirectionalEdgeInsets(top: 11, leading: 24, bottom: 11, trailing: 24)
        let button = UIButton(configuration: config, primaryAction: UIAction { [weak self] _ in
            self?.onRetryTap?()
        })
        let baseFont = UIFont.systemFont(ofSize: 20, weight: .semibold)
        button.titleLabel?.font = UIFontMetrics(forTextStyle: .headline).scaledFont(for: baseFont)
        button.titleLabel?.adjustsFontForContentSizeCategory = true
        button.backgroundColor = UIColor.white.withAlphaComponent(0.12)
        button.layer.cornerRadius = 18
        button.layer.cornerCurve = .continuous
        button.layer.borderWidth = 1
        button.layer.borderColor = UIColor.white.withAlphaComponent(0.28).cgColor
        button.clipsToBounds = true
        button.accessibilityLabel = "Retry loading weather"
        button.accessibilityTraits = .button
        return button
    }()

    // MARK: - Init

    override init(frame: CGRect) {
        super.init(frame: frame)
        configure()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        backgroundGradient.frame = bounds
    }

    // MARK: - Pull-to-refresh

    @objc private func handlePullToRefresh() {
        onPullToRefresh?()
    }

    func endRefreshing() {
        refreshControl.endRefreshing()
    }

    // MARK: - Render

    func render(_ state: WeatherScreenState, animated: Bool = true) {
        let stateChanged = state != lastRenderedState
        let shouldAnimate = animated && stateChanged
        let previousState = lastRenderedState

        let updates: () -> Void = { [weak self] in
            guard let self else { return }
            self.renderState(state)
        }

        if shouldAnimate {
            UIView.transition(
                with: self,
                duration: 0.28,
                options: [.transitionCrossDissolve, .allowAnimatedContent, .beginFromCurrentState],
                animations: updates
            )
        } else {
            updates()
        }

        updateAccessibility(for: state, previousState: previousState)
        lastRenderedState = state
    }

    // MARK: - State renderers

    private func renderIdle() {
        loadingIndicator.stopAnimating()
        setErrorVisible(false)
        setWeatherSectionsVisible(false)

        cityLabel.text = "Weather"
        temperatureLabel.text = "--°"
        feelsLikeLabel.text = nil
        highLowLabel.text = nil
        summaryLabel.text = "Ready"
        metadataLabel.text = nil

        hourlyDescriptionLabel.text = nil
        dailyHeaderLabel.text = "3-Day Forecast"
        rebuildHourly([])
        rebuildDaily([])
    }

    private func renderLoading() {
        loadingIndicator.startAnimating()
        setErrorVisible(false)
        setWeatherSectionsVisible(false)

        cityLabel.text = "Weather"
        temperatureLabel.text = "--°"
        feelsLikeLabel.text = nil
        highLowLabel.text = nil
        summaryLabel.text = "Loading weather..."
        metadataLabel.text = nil

        hourlyDescriptionLabel.text = nil
        rebuildHourly([])
        rebuildDaily([])
    }

    private func renderLoaded(_ presentation: WeatherScreenPresentation) {
        loadingIndicator.stopAnimating()
        setErrorVisible(false)
        let validHourlyItems = presentation.hourlyItems.filter {
            !$0.timeText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
            !$0.temperatureText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        let validDailyItems = presentation.dailyItems.filter {
            !$0.dayText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
            !$0.lowText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
            !$0.highText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        let hasHourly = !validHourlyItems.isEmpty
        let hasDaily = !validDailyItems.isEmpty
        hourlyCard.isHidden = !hasHourly
        dailyCard.isHidden = !hasDaily

        cityLabel.text = presentation.cityName
        temperatureLabel.text = presentation.temperatureText
        feelsLikeLabel.text = presentation.feelsLikeText
        highLowLabel.text = presentation.highLowText
        summaryLabel.text = presentation.summaryText
        metadataLabel.text = presentation.metadataText

        hourlyDescriptionLabel.text = hasHourly ? "Weather by hour" : nil
        rebuildHourly(validHourlyItems)
        rebuildDaily(validDailyItems)
        applyGradient(for: presentation.mood)
    }

    private func renderFailed(_ message: String) {
        loadingIndicator.stopAnimating()
        setErrorVisible(true)
        setWeatherSectionsVisible(false)

        cityLabel.text = "Weather"
        temperatureLabel.text = "--°"
        feelsLikeLabel.text = nil
        highLowLabel.text = nil
        summaryLabel.text = nil
        metadataLabel.text = nil

        hourlyDescriptionLabel.text = nil
        rebuildHourly([])
        rebuildDaily([])
        errorLabel.text = message
    }

    // MARK: - Dynamic gradient

    private func applyGradient(for mood: WeatherMood) {
        guard mood != currentMood else { return }
        currentMood = mood

        let colors: [CGColor]
        switch mood {
        case .clear:
            colors = [
                UIColor(red: 0.30, green: 0.60, blue: 0.95, alpha: 1).cgColor,
                UIColor(red: 0.20, green: 0.50, blue: 0.90, alpha: 1).cgColor,
                UIColor(red: 0.15, green: 0.40, blue: 0.80, alpha: 1).cgColor,
            ]
        case .cloudy:
            colors = [
                UIColor(red: 0.35, green: 0.55, blue: 0.88, alpha: 1).cgColor,
                UIColor(red: 0.25, green: 0.44, blue: 0.76, alpha: 1).cgColor,
                UIColor(red: 0.18, green: 0.34, blue: 0.62, alpha: 1).cgColor,
            ]
        case .rainy:
            colors = [
                UIColor(red: 0.30, green: 0.40, blue: 0.55, alpha: 1).cgColor,
                UIColor(red: 0.22, green: 0.32, blue: 0.48, alpha: 1).cgColor,
                UIColor(red: 0.16, green: 0.24, blue: 0.38, alpha: 1).cgColor,
            ]
        case .snowy:
            colors = [
                UIColor(red: 0.55, green: 0.65, blue: 0.78, alpha: 1).cgColor,
                UIColor(red: 0.45, green: 0.55, blue: 0.70, alpha: 1).cgColor,
                UIColor(red: 0.38, green: 0.48, blue: 0.62, alpha: 1).cgColor,
            ]
        case .stormy:
            colors = [
                UIColor(red: 0.22, green: 0.25, blue: 0.35, alpha: 1).cgColor,
                UIColor(red: 0.16, green: 0.18, blue: 0.28, alpha: 1).cgColor,
                UIColor(red: 0.12, green: 0.14, blue: 0.22, alpha: 1).cgColor,
            ]
        case .foggy:
            colors = [
                UIColor(red: 0.48, green: 0.52, blue: 0.58, alpha: 1).cgColor,
                UIColor(red: 0.40, green: 0.44, blue: 0.52, alpha: 1).cgColor,
                UIColor(red: 0.34, green: 0.38, blue: 0.46, alpha: 1).cgColor,
            ]
        }

        let animation = CABasicAnimation(keyPath: "colors")
        animation.fromValue = backgroundGradient.colors
        animation.toValue = colors
        animation.duration = 0.6
        animation.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        backgroundGradient.colors = colors
        backgroundGradient.add(animation, forKey: "gradientTransition")
    }

    // MARK: - Accessibility

    private func updateAccessibility(for state: WeatherScreenState, previousState: WeatherScreenState?) {
        switch state {
        case .idle:
            accessibilityLabel = "Weather app ready"
        case .loading:
            accessibilityLabel = "Loading weather data"
            if previousState != state {
                UIAccessibility.post(notification: .announcement, argument: "Loading weather")
            }
        case .loaded(let p):
            let summary = "\(p.cityName), \(p.temperatureText), \(p.summaryText). Feels like \(p.feelsLikeText). \(p.highLowText)"
            accessibilityLabel = summary
            if previousState != state {
                UIAccessibility.post(notification: .screenChanged, argument: cityLabel)
            }
        case .failed(let message):
            accessibilityLabel = "Error: \(message)"
            if previousState != state {
                UIAccessibility.post(notification: .announcement, argument: message)
            }
        }

        hourlyScrollView.accessibilityLabel = "Hourly forecast"
        hourlyScrollView.accessibilityTraits = .none
        dailyStack.accessibilityLabel = "3-day forecast"
    }

    // MARK: - Configure

    private func configure() {
        setupBackground()

        addSubview(scrollView)
        scrollView.refreshControl = refreshControl
        scrollView.addSubview(contentStack)

        NSLayoutConstraint.activate([
            scrollView.leadingAnchor.constraint(equalTo: leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: trailingAnchor),
            scrollView.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor),
            scrollView.bottomAnchor.constraint(equalTo: bottomAnchor),

            contentStack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor, constant: 20),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor, constant: -20),
            contentStack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 26),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -20),
            contentStack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor, constant: -40),
        ])

        let topStack = UIStackView(arrangedSubviews: [
            cityLabel,
            temperatureLabel,
            feelsLikeLabel,
            highLowLabel,
            summaryLabel,
            metadataLabel,
        ])
        topStack.axis = .vertical
        topStack.spacing = 2

        contentStack.addArrangedSubview(topStack)

        setupHourlyCard()
        setupDailyCard()

        contentStack.addArrangedSubview(hourlyCard)
        contentStack.addArrangedSubview(dailyCard)
        contentStack.addArrangedSubview(loadingIndicator)
        contentStack.setCustomSpacing(24, after: topStack)

        errorLabel.textColor = .white
        contentStack.addArrangedSubview(errorLabel)
        let retryLeadingSpacer = UIView()
        let retryTrailingSpacer = UIView()
        retryLeadingSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        retryTrailingSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        retryRowStack.addArrangedSubview(retryLeadingSpacer)
        retryRowStack.addArrangedSubview(retryButton)
        retryRowStack.addArrangedSubview(retryTrailingSpacer)
        contentStack.addArrangedSubview(retryRowStack)
        retryButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 180).isActive = true

        render(.idle, animated: false)
    }

    private func setupBackground() {
        backgroundGradient.colors = [
            UIColor(red: 0.35, green: 0.55, blue: 0.88, alpha: 1).cgColor,
            UIColor(red: 0.25, green: 0.44, blue: 0.76, alpha: 1).cgColor,
            UIColor(red: 0.18, green: 0.34, blue: 0.62, alpha: 1).cgColor,
        ]
        backgroundGradient.startPoint = CGPoint(x: 0.5, y: 0.0)
        backgroundGradient.endPoint = CGPoint(x: 0.5, y: 1.0)
        layer.insertSublayer(backgroundGradient, at: 0)
    }

    private func setupHourlyCard() {
        hourlyCard.contentStack.addArrangedSubview(hourlyDescriptionLabel)
        hourlyDescriptionLabel.textColor = UIColor.white.withAlphaComponent(0.86)
        hourlyCard.contentStack.addArrangedSubview(makeDivider())

        hourlyScrollView.translatesAutoresizingMaskIntoConstraints = false
        hourlyContentStack.translatesAutoresizingMaskIntoConstraints = false
        hourlyCard.contentStack.addArrangedSubview(hourlyScrollView)
        hourlyScrollView.addSubview(hourlyContentStack)

        // Use greaterThanOrEqual so the scroll view grows with Dynamic Type.
        let heightConstraint = hourlyScrollView.heightAnchor.constraint(greaterThanOrEqualToConstant: 84)
        heightConstraint.priority = .defaultHigh

        NSLayoutConstraint.activate([
            heightConstraint,
            hourlyContentStack.leadingAnchor.constraint(equalTo: hourlyScrollView.contentLayoutGuide.leadingAnchor),
            hourlyContentStack.trailingAnchor.constraint(equalTo: hourlyScrollView.contentLayoutGuide.trailingAnchor),
            hourlyContentStack.topAnchor.constraint(equalTo: hourlyScrollView.contentLayoutGuide.topAnchor),
            hourlyContentStack.bottomAnchor.constraint(equalTo: hourlyScrollView.contentLayoutGuide.bottomAnchor),
            hourlyContentStack.heightAnchor.constraint(equalTo: hourlyScrollView.frameLayoutGuide.heightAnchor),
        ])
    }

    private func setupDailyCard() {
        dailyHeaderLabel.text = "3-Day Forecast"
        dailyHeaderLabel.textColor = UIColor.white.withAlphaComponent(0.90)
        dailyCard.contentStack.addArrangedSubview(dailyHeaderLabel)
        dailyCard.contentStack.addArrangedSubview(makeDivider())

        let columnsHeader = UIStackView()
        columnsHeader.axis = .horizontal
        columnsHeader.alignment = .center
        columnsHeader.spacing = 8

        let leftSpacer = UIView()

        let lowHeader = WeatherContentView.makeLabel(textStyle: .caption1, weight: .semibold, alignment: .center)
        lowHeader.text = "Low"
        lowHeader.textColor = UIColor.white.withAlphaComponent(0.62)
        lowHeader.widthAnchor.constraint(greaterThanOrEqualToConstant: 52).isActive = true

        let highHeader = WeatherContentView.makeLabel(textStyle: .caption1, weight: .semibold, alignment: .center)
        highHeader.text = "High"
        highHeader.textColor = UIColor.white.withAlphaComponent(0.62)
        highHeader.widthAnchor.constraint(greaterThanOrEqualToConstant: 52).isActive = true

        columnsHeader.addArrangedSubview(leftSpacer)
        columnsHeader.addArrangedSubview(lowHeader)
        columnsHeader.addArrangedSubview(highHeader)

        dailyCard.contentStack.addArrangedSubview(columnsHeader)
        dailyCard.contentStack.addArrangedSubview(makeDivider())
        dailyCard.contentStack.addArrangedSubview(dailyStack)
    }

    // MARK: - Rebuild data sections

    private func rebuildHourly(_ items: [WeatherHourlyItemPresentation]) {
        clearStack(hourlyContentStack)
        for item in items {
            let itemView = UIStackView()
            itemView.axis = .vertical
            itemView.spacing = 6
            itemView.alignment = .center
            itemView.translatesAutoresizingMaskIntoConstraints = false
            itemView.widthAnchor.constraint(greaterThanOrEqualToConstant: 56).isActive = true

            let time = WeatherContentView.makeLabel(textStyle: .footnote, weight: .semibold, alignment: .center)
            time.text = item.timeText

            let icon = UIImageView(image: UIImage(systemName: item.iconName))
            icon.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .body)
            icon.tintColor = .white
            icon.isAccessibilityElement = false

            let temp = WeatherContentView.makeLabel(textStyle: .headline, weight: .semibold, alignment: .center)
            temp.text = item.temperatureText

            itemView.addArrangedSubview(time)
            itemView.addArrangedSubview(icon)
            itemView.addArrangedSubview(temp)

            // Accessibility: each hourly item is a single element
            itemView.isAccessibilityElement = true
            itemView.accessibilityLabel = "\(item.timeText), \(item.temperatureText)"

            hourlyContentStack.addArrangedSubview(itemView)
        }
    }

    private func rebuildDaily(_ items: [WeatherDailyItemPresentation]) {
        clearStack(dailyStack)
        for (index, item) in items.enumerated() {
            let row = UIStackView()
            row.axis = .horizontal
            row.alignment = .center
            row.spacing = 8

            let leftGroup = UIStackView()
            leftGroup.axis = .horizontal
            leftGroup.alignment = .center
            leftGroup.spacing = 8

            let day = WeatherContentView.makeLabel(textStyle: .title2, weight: .semibold, alignment: .left)
            day.text = item.dayText

            let icon = UIImageView(image: UIImage(systemName: item.iconName))
            icon.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .title2)
            icon.tintColor = .white
            icon.setContentHuggingPriority(.required, for: .horizontal)
            icon.isAccessibilityElement = false

            leftGroup.addArrangedSubview(day)
            leftGroup.addArrangedSubview(icon)

            let spacer = UIView()

            let low = WeatherContentView.makeLabel(textStyle: .title2, weight: .medium, alignment: .center)
            low.text = item.lowText
            low.textColor = UIColor.white.withAlphaComponent(0.72)
            low.widthAnchor.constraint(greaterThanOrEqualToConstant: 52).isActive = true

            let high = WeatherContentView.makeLabel(textStyle: .title2, weight: .semibold, alignment: .center)
            high.text = item.highText
            high.widthAnchor.constraint(greaterThanOrEqualToConstant: 52).isActive = true

            row.addArrangedSubview(leftGroup)
            row.addArrangedSubview(spacer)
            row.addArrangedSubview(low)
            row.addArrangedSubview(high)

            // Accessibility: each daily row is a single element
            row.isAccessibilityElement = true
            row.accessibilityLabel = "\(item.dayText): low \(item.lowText), high \(item.highText)"

            dailyStack.addArrangedSubview(row)

            if index != items.count - 1 {
                dailyStack.addArrangedSubview(makeDivider())
            }
        }
    }

    // MARK: - Helpers

    private func setErrorVisible(_ visible: Bool) {
        errorLabel.isHidden = !visible
        retryRowStack.isHidden = !visible
    }

    private func setWeatherSectionsVisible(_ visible: Bool) {
        hourlyCard.isHidden = !visible
        dailyCard.isHidden = !visible
    }

    private func clearStack(_ stack: UIStackView) {
        stack.arrangedSubviews.forEach { view in
            stack.removeArrangedSubview(view)
            view.removeFromSuperview()
        }
    }

    private func makeDivider() -> UIView {
        let divider = UIView()
        divider.backgroundColor = UIColor.white.withAlphaComponent(0.16)
        divider.translatesAutoresizingMaskIntoConstraints = false
        divider.heightAnchor.constraint(equalToConstant: 0.5).isActive = true
        return divider
    }

    private func renderState(_ state: WeatherScreenState) {
        switch state {
        case .idle:
            renderIdle()
        case .loading:
            renderLoading()
        case .loaded(let presentation):
            renderLoaded(presentation)
        case .failed(let message):
            renderFailed(message)
        }
    }


    // MARK: - Label factories (Dynamic Type–aware)

    /// Creates a label that scales with Dynamic Type using `UIFontMetrics`.
    private static func makeLabel(textStyle: UIFont.TextStyle, weight: UIFont.Weight, alignment: NSTextAlignment) -> UILabel {
        let label = UILabel()
        let baseSize = UIFont.preferredFont(forTextStyle: textStyle).pointSize
        let descriptor = UIFont.systemFont(ofSize: baseSize, weight: weight)
        label.font = UIFontMetrics(forTextStyle: textStyle).scaledFont(for: descriptor)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .white
        label.textAlignment = alignment
        label.numberOfLines = 0
        return label
    }

    /// Creates a label with a custom base point size that still scales with Dynamic Type.
    private static func makeLabel(customSize: CGFloat, textStyle: UIFont.TextStyle, weight: UIFont.Weight, alignment: NSTextAlignment) -> UILabel {
        let label = UILabel()
        let descriptor = UIFont.systemFont(ofSize: customSize, weight: weight)
        label.font = UIFontMetrics(forTextStyle: textStyle).scaledFont(for: descriptor)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .white
        label.textAlignment = alignment
        label.numberOfLines = 1
        return label
    }
}

// MARK: - BlurCardView

private final class BlurCardView: UIView {
    let contentStack: UIStackView = {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        return stack
    }()

    private let blurView = UIVisualEffectView(effect: UIBlurEffect(style: .systemThinMaterialDark))

    override init(frame: CGRect) {
        super.init(frame: frame)
        layer.cornerRadius = 22
        layer.cornerCurve = .continuous
        clipsToBounds = true

        blurView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(blurView)
        blurView.contentView.addSubview(contentStack)

        NSLayoutConstraint.activate([
            blurView.leadingAnchor.constraint(equalTo: leadingAnchor),
            blurView.trailingAnchor.constraint(equalTo: trailingAnchor),
            blurView.topAnchor.constraint(equalTo: topAnchor),
            blurView.bottomAnchor.constraint(equalTo: bottomAnchor),

            contentStack.leadingAnchor.constraint(equalTo: blurView.contentView.leadingAnchor, constant: 16),
            contentStack.trailingAnchor.constraint(equalTo: blurView.contentView.trailingAnchor, constant: -16),
            contentStack.topAnchor.constraint(equalTo: blurView.contentView.topAnchor, constant: 14),
            contentStack.bottomAnchor.constraint(equalTo: blurView.contentView.bottomAnchor, constant: -14),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
