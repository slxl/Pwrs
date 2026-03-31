//
//  WeatherViewController.swift
//  Pwrs
//

import Combine
import UIKit

@MainActor
final class WeatherViewController: UIViewController {

    private let viewModel: WeatherViewModel
    private var cancellables = Set<AnyCancellable>()
    private let contentView = WeatherContentView()

    init(viewModel: WeatherViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func loadView() {
        view = contentView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        bindViewModel()
        viewModel.load()
    }

    private func bindViewModel() {
        viewModel.$state
            .receive(on: RunLoop.main)
            .sink { [weak self] state in
                self?.contentView.render(state)
            }
            .store(in: &cancellables)
    }
}
