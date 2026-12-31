import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    self.contentViewController = flutterViewController
    self.title = "Open Horn Designer"
    self.contentMinSize = NSSize(width: 840, height: 600)
    // Beim ersten Start so gross wie der Bildschirm erlaubt, danach merkt sich macOS Groesse und Ort
    let platz = NSScreen.main?.visibleFrame.size ?? NSSize(width: 1360, height: 880)
    self.setContentSize(NSSize(width: min(1360, platz.width), height: min(880, platz.height - 28)))
    self.center()
    self.setFrameAutosaveName("Hauptfenster")

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }
}
