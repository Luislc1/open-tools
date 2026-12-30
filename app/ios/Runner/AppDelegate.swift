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
    PdfPhotoPickerApiSetup.setUp(
      binaryMessenger: engineBridge.applicationRegistrar.messenger(), api: PdfPhotoPicker())
    PdfImageApiSetup.setUp(
      binaryMessenger: engineBridge.applicationRegistrar.messenger(), api: PdfImageBuilder())
  }
}
