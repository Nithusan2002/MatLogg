import UIKit
import UniformTypeIdentifiers

/// Supplies encoded PNG bytes explicitly so the system does not choose JPEG for an image.
final class MealSharePNGItem: NSObject, UIActivityItemSource {
    let data: Data
    init(data: Data) { self.data = data }
    func activityViewControllerPlaceholderItem(_ activityViewController: UIActivityViewController) -> Any { data }
    func activityViewController(_ activityViewController: UIActivityViewController,
        itemForActivityType activityType: UIActivity.ActivityType?) -> Any? { data }
    func activityViewController(_ activityViewController: UIActivityViewController,
        dataTypeIdentifierForActivityType activityType: UIActivity.ActivityType?) -> String { UTType.png.identifier }
}
