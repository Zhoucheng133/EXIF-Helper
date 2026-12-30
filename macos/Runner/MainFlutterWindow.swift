import Cocoa
import FlutterMacOS
import window_manager

class MainFlutterWindow: NSWindow {
  private var menuChannel: FlutterMethodChannel?

  @IBAction func openExifSettings(_ sender: Any?) {
    makeKeyAndOrderFront(nil)
    menuChannel?.invokeMethod("settings", arguments: nil)
  }

  @IBAction func openExifAbout(_ sender: Any?) {
    makeKeyAndOrderFront(nil)
    menuChannel?.invokeMethod("about", arguments: nil)
  }

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    self.backgroundColor = NSColor.clear
    flutterViewController.backgroundColor = NSColor.clear
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    menuChannel = FlutterMethodChannel(
      name: "exif_helper/menu", binaryMessenger: flutterViewController.engine.binaryMessenger)
    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }

  override public func order(_ place: NSWindow.OrderingMode, relativeTo otherWin: Int) {
    super.order(place, relativeTo: otherWin)
    hiddenWindowAtLaunch()
  }
}
