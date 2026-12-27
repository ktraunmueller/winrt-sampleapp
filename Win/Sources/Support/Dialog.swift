import WindowsFoundation
import WinUI

/// Shows a modal dialog over the window that contains `element`.
/// - Parameter completion: called with `.primary` or `.none` when the user has closed the dialog.
func showDialog(title: String, message: String, primaryButton: String? = nil, closeButton: String,
                over element: FrameworkElement, completion: ((ContentDialogResult) -> Void)? = nil) {
    let dialog = ContentDialog()
    dialog.title = title
    dialog.content = message
    if let primaryButton {
        dialog.primaryButtonText = primaryButton
        dialog.defaultButton = .primary
    }
    dialog.closeButtonText = closeButton
    // A dialog isn't part of the window's element tree, so it needs to know its window and theme.
    dialog.xamlRoot = element.xamlRoot
    dialog.requestedTheme = element.actualTheme
    logErrors("show the dialog '\(title)'") {
        let operation = try dialog.showAsync()
        operation?.completed = { operation, status in
            guard status == .completed, let result = try? operation?.getResults() else {
                return
            }
            completion?(result)
        }
    }
}
