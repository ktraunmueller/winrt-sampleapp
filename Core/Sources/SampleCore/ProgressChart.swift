/// The layout of a chart with one square per task and a checkmark in the squares of completed tasks.
///
/// This is only geometry, so that each platform can draw it with its own graphics library.
public struct ProgressChart: Equatable {

    public struct Cell: Equatable {
        public let frame: Rect
        /// The corners of the checkmark's line, or nil if the task is open.
        public let checkmark: [Point]?
    }

    public let cells: [Cell]

    /// Arranges the tasks in rows, in the largest squares that fit into `bounds`, with `spacing` between them.
    public init(tasks: [TaskItem], bounds: Rect, spacing: Double) {
        var columnCount = 0
        var cellSize = 0.0
        for columns in 1...max(tasks.count, 1) {
            let rows = (tasks.count + columns - 1) / columns
            let width = (bounds.width - Double(columns - 1) * spacing) / Double(columns)
            let height = (bounds.height - Double(rows - 1) * spacing) / Double(max(rows, 1))
            if min(width, height) > cellSize {
                cellSize = min(width, height)
                columnCount = columns
            }
        }
        // There is no room for the cells.
        guard columnCount > 0 else {
            cells = []
            return
        }
        cells = tasks.enumerated().map { index, task in
            let frame = Rect(x: bounds.x + Double(index % columnCount) * (cellSize + spacing),
                             y: bounds.y + Double(index / columnCount) * (cellSize + spacing),
                             width: cellSize,
                             height: cellSize)
            return Cell(frame: frame, checkmark: task.isCompleted ? Self.checkmark(in: frame) : nil)
        }
    }

    private static func checkmark(in frame: Rect) -> [Point] {
        [(0.27, 0.52), (0.43, 0.68), (0.73, 0.35)].map { x, y in
            Point(x: frame.x + x * frame.width, y: frame.y + y * frame.height)
        }
    }
}
