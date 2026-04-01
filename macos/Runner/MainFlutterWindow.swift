import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()\n    \n    // Căn giữa cửa sổ trên màn hình chính\n    if let screen = NSScreen.main {\n      let screenFrame = screen.visibleFrame\n      let windowSize = NSSize(width: 1280, height: 720)\n      let windowOrigin = NSPoint(\n        x: screenFrame.midX - windowSize.width / 2,\n        y: screenFrame.midY - windowSize.height / 2\n      )\n      let centeredFrame = NSRect(origin: windowOrigin, size: windowSize)\n      self.setFrame(centeredFrame, display: true)\n    } else {\n      self.setFrame(self.frame, display: true)\n    }\n    \n    self.contentViewController = flutterViewController\n\n    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }
}
