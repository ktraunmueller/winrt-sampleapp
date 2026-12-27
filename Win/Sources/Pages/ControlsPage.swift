import WinUI

/// Shows how to create common controls and handle their events.
final class ControlsPage: StackPanel {

    private let clickCountLabel = makeText("Not clicked yet")
    private var clickCount = 0

    init(registry: UIRegistry) {
        super.init()
        spacing = 16
        children.append(makeTitle("Controls"))
        children.append(makeButtonExample(registry: registry))
        children.append(makeTextExample())
        children.append(makeToggleExample())
        children.append(makeSliderExample())
        children.append(makeComboBoxExample())
        children.append(makeDialogExample())
    }

    private func makeButtonExample(registry: UIRegistry) -> FrameworkElement {
        let button = Button()
        button.content = "Click me"
        button.click.addHandler { [weak self] _, _ in
            guard let self else {
                return
            }
            clickCount += 1
            clickCountLabel.text = clickCount == 1 ? "Clicked once" : "Clicked \(clickCount) times"
        }
        registry.register(button, for: .clickButton)
        registry.register(clickCountLabel, for: .clickCountLabel)
        return makeExample("Button", control: button, output: clickCountLabel)
    }

    private func makeTextExample() -> FrameworkElement {
        let output = makeText("")
        let textBox = TextBox()
        textBox.placeholderText = "Type something"
        textBox.width = 240
        textBox.textChanged.addHandler { sender, _ in
            guard let textBox = sender as? TextBox else {
                return
            }
            output.text = String(textBox.text.reversed())
        }
        textBox.header = "Text box"
        return makeRow(control: textBox, output: output)
    }

    private func makeToggleExample() -> FrameworkElement {
        let output = makeText("The switch is off")
        let toggle = ToggleSwitch()
        toggle.toggled.addHandler { sender, _ in
            guard let toggle = sender as? ToggleSwitch else {
                return
            }
            output.text = "The switch is \(toggle.isOn ? "on" : "off")"
        }
        toggle.header = "Toggle switch"
        return makeRow(control: toggle, output: output)
    }

    private func makeSliderExample() -> FrameworkElement {
        let output = makeText("0")
        let slider = Slider()
        slider.maximum = 100
        slider.width = 240
        slider.valueChanged.addHandler { _, args in
            output.text = "\(Int(args?.newValue ?? 0))"
        }
        slider.header = "Slider"
        return makeRow(control: slider, output: output)
    }

    private func makeComboBoxExample() -> FrameworkElement {
        let fruits = ["Apple", "Banana", "Cherry"]
        let output = makeText("Nothing selected")
        let comboBox = ComboBox()
        comboBox.placeholderText = "Choose a fruit"
        for fruit in fruits {
            comboBox.items.append(fruit)
        }
        comboBox.selectionChanged.addHandler { sender, _ in
            guard let comboBox = sender as? ComboBox else {
                return
            }
            let index = Int(comboBox.selectedIndex)
            output.text = fruits.indices.contains(index) ? "Selected: \(fruits[index])" : "Nothing selected"
        }
        comboBox.header = "Combo box"
        return makeRow(control: comboBox, output: output)
    }

    private func makeDialogExample() -> FrameworkElement {
        let output = makeText("")
        let button = Button()
        button.content = "Show dialog"
        button.click.addHandler { [weak self] _, _ in
            guard let self else {
                return
            }
            showDialog(title: "Continue?", message: "This is a ContentDialog.", primaryButton: "Continue",
                       closeButton: "Cancel", over: self) { result in
                output.text = result == .primary ? "You chose Continue" : "You chose Cancel"
            }
        }
        return makeExample("Dialog", control: button, output: output)
    }

    /// For controls without a `header`. If a control has one, set it to a string: screen readers read it as the
    /// control's name.
    private func makeExample(_ title: String, control: FrameworkElement, output: TextBlock) -> FrameworkElement {
        let example = StackPanel()
        example.spacing = 6
        example.children.append(makeText(title))
        example.children.append(makeRow(control: control, output: output))
        return example
    }

    private func makeRow(control: FrameworkElement, output: TextBlock) -> FrameworkElement {
        let row = StackPanel()
        row.orientation = .horizontal
        row.spacing = 16
        // Next to the control, not to its header.
        output.verticalAlignment = .bottom
        output.margin = Thickness(left: 0, top: 0, right: 0, bottom: 6)
        row.children.append(control)
        row.children.append(output)
        return row
    }
}
