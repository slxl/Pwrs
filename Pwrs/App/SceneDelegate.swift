//
//  SceneDelegate.swift
//  Pwrs
//

import UIKit

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }

        let window = UIWindow(windowScene: windowScene)

        if let dependencies = AppDependencies.make() {
            window.rootViewController = dependencies.rootViewController
        } else {
            window.rootViewController = makeBootstrapErrorViewController()
        }

        window.makeKeyAndVisible()
        self.window = window
    }

    private func makeBootstrapErrorViewController() -> UIViewController {
        let viewController = UIViewController()
        viewController.view.backgroundColor = .systemBackground

        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.numberOfLines = 0
        label.textAlignment = .center
        label.font = .preferredFont(forTextStyle: .body)
        label.textColor = .secondaryLabel
        label.text = "App initialization failed. Please relaunch the app."

        viewController.view.addSubview(label)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: viewController.view.layoutMarginsGuide.leadingAnchor),
            label.trailingAnchor.constraint(equalTo: viewController.view.layoutMarginsGuide.trailingAnchor),
            label.centerYAnchor.constraint(equalTo: viewController.view.centerYAnchor),
        ])

        return viewController
    }
}
