import SwiftUI
import VisionKit

/// Permite pedir una foto a la cámara desde SwiftUI.
final class ScannerController: ObservableObject {
    weak var scanner: DataScannerViewController?
    func capture() async -> UIImage? { try? await scanner?.capturePhoto() }
}

/// Cámara que (1) lee códigos de barras sola y (2) puede tomar una foto normal.
struct CaptureScannerView: UIViewControllerRepresentable {
    let controller: ScannerController
    var onBarcode: (String) -> Void

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let vc = DataScannerViewController(
            recognizedDataTypes: [.barcode(symbologies: [.ean13, .ean8, .upce, .code128])],
            qualityLevel: .balanced,
            recognizesMultipleItems: false,
            isHighFrameRateTrackingEnabled: false,
            isHighlightingEnabled: true
        )
        vc.delegate = context.coordinator
        controller.scanner = vc
        DispatchQueue.main.async { try? vc.startScanning() }
        return vc
    }

    func updateUIViewController(_ uiViewController: DataScannerViewController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(onBarcode: onBarcode) }

    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        let onBarcode: (String) -> Void
        private var done = false
        init(onBarcode: @escaping (String) -> Void) { self.onBarcode = onBarcode }

        func dataScanner(_ dataScanner: DataScannerViewController,
                         didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            guard !done else { return }
            for item in addedItems {
                if case .barcode(let b) = item, let code = b.payloadStringValue {
                    done = true
                    dataScanner.stopScanning()
                    onBarcode(code)
                    break
                }
            }
        }
    }
}
