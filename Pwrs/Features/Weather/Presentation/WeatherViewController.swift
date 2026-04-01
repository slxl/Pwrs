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
    private var didBecomeActiveObserver: NSObjectProtocol?

    init(viewModel: WeatherViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    override func loadView() {
        view = contentView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        contentView.onRetryTap = { [weak self] in
            self?.viewModel.retry()
        }
        contentView.onPullToRefresh = { [weak self] in
            self?.viewModel.forceRefresh()
        }
        bindViewModel()
        viewModel.load()
        didBecomeActiveObserver = NotificationCenter.default.addObserver(
            forName: UIApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.viewModel.refreshIfLocationChangedSignificantly()
            }
        }
    }

    deinit {
        if let didBecomeActiveObserver {
            NotificationCenter.default.removeObserver(didBecomeActiveObserver)
        }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        viewModel.refreshIfLocationChangedSignificantly()
    }

    private func bindViewModel() {
        viewModel.$state
            .receive(on: RunLoop.main)
            .sink { [weak self] state in
                guard let self else { return }
                contentView.render(state)
                // End pull-to-refresh spinner once we leave the loading state.
                if case .loading = state { /* still loading */ } else {
                    contentView.endRefreshing()
                }
            }
            .store(in: &cancellables)
    }
}
