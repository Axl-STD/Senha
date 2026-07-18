import UIKit
import Flutter

@main
@objc class AppDelegate: FlutterAppDelegate {

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {

    GeneratedPluginRegistrant.register(with: self)

    // Bloquear capturas de pantalla en iOS
    blockScreenCapture()

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  private func blockScreenCapture() {
    // Coloca un campo de texto seguro invisible como overlay.
    // Este es el método más confiable en iOS — no requiere librerías externas.
    guard let window = UIApplication.shared.windows.first else { return }

    let field = UITextField()
    field.isSecureTextEntry = true
    field.isUserInteractionEnabled = false
    field.alpha = 0

    window.addSubview(field)
    field.translatesAutoresizingMaskIntoConstraints = false
    NSLayoutConstraint.activate([
      field.centerXAnchor.constraint(equalTo: window.centerXAnchor),
      field.centerYAnchor.constraint(equalTo: window.centerYAnchor),
    ])

    // Vincula la capa del window al layer del campo seguro
    window.layer.superlayer?.addSublayer(field.layer)
    field.layer.sublayers?.first.map { window.layer.addSublayer($0) }
  }
}
