import SwiftUI
import Capacitor

public struct CapacitorView: UIViewControllerRepresentable {
    public func makeUIViewController(context: Context) -> CAPBridgeViewController {
        AiCodedBridgeViewController()
    }

    public func updateUIViewController(_ vc: CAPBridgeViewController, context: Context) {}
}

/// Registers the AppleFeatures plugin with the Capacitor bridge as soon as
/// the web view loads. The plugin exposes widgets, Live Activities, Spotlight,
/// Handoff, haptics and local reminder notifications to the live website.
@objc(AiCodedBridgeViewController)
final class AiCodedBridgeViewController: CAPBridgeViewController {
    override func capacitorDidLoad() {
        super.capacitorDidLoad()
        // registerPluginInstance works when Capacitor auto-registers the bundled
        // npm plugins (registerPluginType returns early in that mode).
        bridge?.registerPluginInstance(AppleFeaturesPlugin())
    }
}
