import SampleCore
import UWP
import Win2D
import WindowsFoundation
import WinUI

/// Draws the progress of a `TaskList` with Win2D. `ProgressChart` calculates the layout, this page only draws it.
final class DrawingPage: StackPanel {

    private static let chartHeight = 360.0
    private static let spacing = 12.0

    private let taskList: TaskList
    private var observerID: TaskList.ObserverID?
    private var canvas: CanvasControl?
    private var lineWidth = 4.0

    init(taskList: TaskList) {
        self.taskList = taskList
        super.init()
        spacing = 12
        children.append(makeTitle("Drawing"))
        children.append(makeText("""
            One square per task, drawn with Win2D. Edit the list on the Tasks page to change the chart.
            """))
        children.append(makeLineWidthSlider())
        let canvas = CanvasControl()
        self.canvas = canvas
        children.append(canvas)
        canvas.height = Self.chartHeight
        // The canvas also calls this when it is resized.
        canvas.draw.addHandler { [weak self] canvas, args in
            guard let self, let canvas, let session = args?.drawingSession else {
                return
            }
            try draw(in: session, size: canvas.size)
        }
        actualThemeChanged.addHandler { [weak self] _, _ in
            self?.redraw()
        }
        observerID = taskList.addObserver { [weak self] in
            self?.redraw()
        }
    }

    /// Stops observing the task list and removes the canvas. Call this when the page is no longer needed. Once Win2D's canvas has been shown, it keeps
    /// the page alive, so neither would ever be released as long as the page also keeps the canvas.
    func releaseCanvas() {
        if let observerID {
            taskList.removeObserver(observerID)
        }
        observerID = nil
        children.clear()
        logErrors("release the canvas") {
            try canvas?.removeFromVisualTree()
        }
        canvas = nil
    }

    private func makeLineWidthSlider() -> Slider {
        let slider = Slider()
        slider.header = "Line width"
        slider.minimum = 1
        slider.maximum = 12
        slider.value = lineWidth
        slider.width = 240
        slider.horizontalAlignment = .left
        slider.valueChanged.addHandler { [weak self] _, args in
            guard let self, let args else {
                return
            }
            lineWidth = args.newValue
            redraw()
        }
        return slider
    }

    /// Asks the canvas to call its draw handler again.
    private func redraw() {
        logErrors("redraw the canvas") {
            try canvas?.invalidate()
        }
    }

    private func draw(in session: CanvasDrawingSession, size: Size) throws {
        // Lines are drawn centered on the edge of a square, so half their width is outside of it.
        let bounds = SampleCore.Rect(x: lineWidth / 2,
                                     y: lineWidth / 2,
                                     width: Double(size.width) - lineWidth,
                                     height: Double(size.height) - lineWidth)
        let chart = ProgressChart(tasks: taskList.tasks, bounds: bounds, spacing: Self.spacing + lineWidth)
        let isDark = actualTheme == .dark
        let accentColor = isDark ? Color(a: 255, r: 64, g: 196, b: 188) : Color(a: 255, r: 0, g: 128, b: 128)
        let checkmarkColor = isDark ? Color(a: 255, r: 0, g: 0, b: 0) : Color(a: 255, r: 255, g: 255, b: 255)
        let strokeStyle = CanvasStrokeStyle()
        strokeStyle.startCap = .round
        strokeStyle.endCap = .round
        for cell in chart.cells {
            let frame = WindowsFoundation.Rect(cell.frame)
            let radius = frame.width / 8
            try session.drawRoundedRectangle(frame, radius, radius, accentColor, Float(lineWidth))
            guard let checkmark = cell.checkmark else {
                continue
            }
            try session.fillRoundedRectangle(frame, radius, radius, accentColor)
            for (start, end) in zip(checkmark, checkmark.dropFirst()) {
                try session.drawLine(Vector2(start), Vector2(end), checkmarkColor, Float(lineWidth), strokeStyle)
            }
        }
    }
}
