//
//  WeatherContentView.swift
//  Pwrs
//
//  Created by Slava Khlichkin on 30/03/2026.
//

import UIKit

final class WeatherContentView: UIView {
    var onRetryTap: (() -> Void)?

    private let backgroundGradient = CAGradientLayer()

    private let scrollView: UIScrollView = {
        let view = UIScrollView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.showsVerticalScrollIndicator = false
        view.alwaysBounceVertical = true
        return view
    }()

    private let contentStack: UIStackView = {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false
        return stack
    }()

    private let cityLabel = makeLabel(textStyle: .largeTitle, weight: .regular, alignment: .center)
    private let temperatureLabel = makeLabel(fontSize: 92, weight: .ultraLight, alignment: .center)
    private let feelsLikeLabel = makeLabel(textStyle: .title3, weight: .semibold, alignment: .center)
    private let highLowLabel = makeLabel(textStyle: .headline, weight: .semibold, alignment: .center)
    private let summaryLabel = makeLabel(textStyle: .body, weight: .regular, alignment: .center)
    private let metadataLabel = makeLabel(textStyle: .footnote, weight: .regular, alignment: .center)

    private let hourlyCard = BlurCardView()
    private let dailyCard = BlurCardView()

    private let hourlyDescriptionLabel = makeLabel(textStyle: .title2, weight: .semibold, alignment: .left)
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

    private let dailyHeaderLabel = makeLabel(textStyle: .title2, weight: .semibold, alignment: .left)
    private let dailyStack: UIStackView = {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 10
        return stack
    }()

    private let loadingIndicator: UIActivityIndicatorView = {
        let view = UIActivityIndicatorView(style: .large)
        view.color = .white
        view.hidesWhenStopped = true
        return view
    }()

    private let errorLabel = makeLabel(textStyle: .body, weight: .regular, alignment: .center)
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
        button.titleLabel?.font = UIFont.systemFont(ofSize: 20, weight: .semibold)
        button.backgroundColor = UIColor.white.withAlphaComponent(0.12)
        button.layer.cornerRadius = 18
        button.layer.cornerCurve = .continuous
        button.layer.borderWidth = 1
        button.layer.borderColor = UIColor.white.withAlphaComponent(0.28).cgColor
        button.clipsToBounds = true
        return button
    }()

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

    func render(_ state: WeatherScreenState) {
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
        setWeatherSectionsVisible(true)

        cityLabel.text = presentation.cityName
        temperatureLabel.text = presentation.temperatureText
        feelsLikeLabel.text = presentation.feelsLikeText
        highLowLabel.text = presentation.highLowText
        summaryLabel.text = presentation.summaryText
        metadataLabel.text = presentation.metadataText

        hourlyDescriptionLabel.text = "Weather by hour"
        rebuildHourly(presentation.hourlyItems)
        rebuildDaily(presentation.dailyItems)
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

    private func configure() {
        setupBackground()

        addSubview(scrollView)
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
        retryButton.widthAnchor.constraint(equalToConstant: 180).isActive = true

        render(.idle)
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

        NSLayoutConstraint.activate([
            hourlyScrollView.heightAnchor.constraint(equalToConstant: 84),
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
        lowHeader.widthAnchor.constraint(equalToConstant: 52).isActive = true

        let highHeader = WeatherContentView.makeLabel(textStyle: .caption1, weight: .semibold, alignment: .center)
        highHeader.text = "High"
        highHeader.textColor = UIColor.white.withAlphaComponent(0.62)
        highHeader.widthAnchor.constraint(equalToConstant: 52).isActive = true

        columnsHeader.addArrangedSubview(leftSpacer)
        columnsHeader.addArrangedSubview(lowHeader)
        columnsHeader.addArrangedSubview(highHeader)

        dailyCard.contentStack.addArrangedSubview(columnsHeader)
        dailyCard.contentStack.addArrangedSubview(makeDivider())
        dailyCard.contentStack.addArrangedSubview(dailyStack)
    }

    private func rebuildHourly(_ items: [WeatherHourlyItemPresentation]) {
        clearStack(hourlyContentStack)
        for item in items {
            let itemView = UIStackView()
            itemView.axis = .vertical
            itemView.spacing = 6
            itemView.alignment = .center
            itemView.translatesAutoresizingMaskIntoConstraints = false
            itemView.widthAnchor.constraint(equalToConstant: 56).isActive = true

            let time = WeatherContentView.makeLabel(textStyle: .footnote, weight: .semibold, alignment: .center)
            time.text = item.timeText

            let icon = UIImageView(image: UIImage(systemName: item.iconName))
            icon.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 18, weight: .semibold)
            icon.tintColor = .white

            let temp = WeatherContentView.makeLabel(textStyle: .headline, weight: .semibold, alignment: .center)
            temp.text = item.temperatureText

            itemView.addArrangedSubview(time)
            itemView.addArrangedSubview(icon)
            itemView.addArrangedSubview(temp)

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
            icon.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 17, weight: .semibold)
            icon.tintColor = .white
            icon.setContentHuggingPriority(.required, for: .horizontal)

            leftGroup.addArrangedSubview(day)
            leftGroup.addArrangedSubview(icon)

            let spacer = UIView()

            let low = WeatherContentView.makeLabel(textStyle: .title2, weight: .medium, alignment: .center)
            low.text = item.lowText
            low.textColor = UIColor.white.withAlphaComponent(0.72)
            low.widthAnchor.constraint(equalToConstant: 52).isActive = true

            let high = WeatherContentView.makeLabel(textStyle: .title2, weight: .semibold, alignment: .center)
            high.text = item.highText
            high.widthAnchor.constraint(equalToConstant: 52).isActive = true

            row.addArrangedSubview(leftGroup)
            row.addArrangedSubview(spacer)
            row.addArrangedSubview(low)
            row.addArrangedSubview(high)

            dailyStack.addArrangedSubview(row)

            if index != items.count - 1 {
                dailyStack.addArrangedSubview(makeDivider())
            }
        }
    }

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

    private static func makeLabel(textStyle: UIFont.TextStyle, weight: UIFont.Weight, alignment: NSTextAlignment) -> UILabel {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: UIFont.preferredFont(forTextStyle: textStyle).pointSize, weight: weight)
        label.textColor = .white
        label.textAlignment = alignment
        label.numberOfLines = 0
        return label
    }

    private static func makeLabel(fontSize: CGFloat, weight: UIFont.Weight, alignment: NSTextAlignment) -> UILabel {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: fontSize, weight: weight)
        label.textColor = .white
        label.textAlignment = alignment
        label.numberOfLines = 1
        return label
    }
}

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
