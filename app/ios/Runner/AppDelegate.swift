import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    QrReaderApiSetup.setUp(
      binaryMessenger: engineBridge.applicationRegistrar.messenger(), api: QrReader())
    PrivateFolderApiSetup.setUp(
      binaryMessenger: engineBridge.applicationRegistrar.messenger(), api: PrivateFolder())
    PdfReaderApiSetup.setUp(
      binaryMessenger: engineBridge.applicationRegistrar.messenger(), api: PdfReader())
    PdfWriterApiSetup.setUp(
      binaryMessenger: engineBridge.applicationRegistrar.messenger(), api: PdfWriter())
    PhotoPickerApiSetup.setUp(
      binaryMessenger: engineBridge.applicationRegistrar.messenger(), api: PhotoPicker())
    PdfImageApiSetup.setUp(
      binaryMessenger: engineBridge.applicationRegistrar.messenger(), api: PdfImageBuilder())
    DocumentCameraApiSetup.setUp(
      binaryMessenger: engineBridge.applicationRegistrar.messenger(), api: ScannerCamera())
    AppSettingsApiSetup.setUp(
      binaryMessenger: engineBridge.applicationRegistrar.messenger(), api: ScannerSettings())
    ScanPageApiSetup.setUp(
      binaryMessenger: engineBridge.applicationRegistrar.messenger(), api: ScannerPages())
    ScanExportApiSetup.setUp(
      binaryMessenger: engineBridge.applicationRegistrar.messenger(), api: ScannerExporter())
    #if DEBUG
      ScannerPageTestApiSetup.setUp(
        binaryMessenger: engineBridge.applicationRegistrar.messenger(), api: ScannerPageTest())
    #endif
  }
}
