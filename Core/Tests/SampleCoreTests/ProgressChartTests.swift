import Testing

import SampleCore

struct ProgressChartTests {

    private func makeTasks(count: Int, completed: Set<Int> = []) -> [TaskItem] {
        let list = TaskList()
        for index in 0..<count {
            list.add(title: "Task \(index)")
        }
        for index in completed {
            list.setCompleted(true, taskID: list.tasks[index].id)
        }
        return list.tasks
    }

    @Test func noTasksMakeNoCells() {
        let chart = ProgressChart(tasks: [], bounds: Rect(x: 0, y: 0, width: 100, height: 100), spacing: 10)
        #expect(chart.cells.isEmpty)
    }

    @Test func singleTaskUsesTheShorterSide() {
        let chart = ProgressChart(tasks: makeTasks(count: 1), bounds: Rect(x: 5, y: 7, width: 200, height: 100), spacing: 10)
        #expect(chart.cells.map(\.frame) == [Rect(x: 5, y: 7, width: 100, height: 100)])
    }

    @Test func fourTasksFillASquare() {
        let chart = ProgressChart(tasks: makeTasks(count: 4), bounds: Rect(x: 0, y: 0, width: 110, height: 110), spacing: 10)
        #expect(chart.cells.map(\.frame) == [
            Rect(x: 0, y: 0, width: 50, height: 50), Rect(x: 60, y: 0, width: 50, height: 50),
            Rect(x: 0, y: 60, width: 50, height: 50), Rect(x: 60, y: 60, width: 50, height: 50)
        ])
    }

    @Test(arguments: [2, 3, 7, 25])
    func cellsStayInsideBounds(count: Int) {
        let bounds = Rect(x: 20, y: 30, width: 400, height: 150)
        let chart = ProgressChart(tasks: makeTasks(count: count), bounds: bounds, spacing: 8)
        #expect(chart.cells.count == count)
        for frame in chart.cells.map(\.frame) {
            #expect(frame.width > 0)
            #expect(frame.x >= bounds.x && frame.x + frame.width <= bounds.x + bounds.width + 1e-9)
            #expect(frame.y >= bounds.y && frame.y + frame.height <= bounds.y + bounds.height + 1e-9)
        }
    }

    @Test func onlyCompletedTasksHaveACheckmarkInsideTheirCell() throws {
        let tasks = makeTasks(count: 3, completed: [1])
        let chart = ProgressChart(tasks: tasks, bounds: Rect(x: 0, y: 0, width: 300, height: 100), spacing: 0)
        #expect(chart.cells.map { $0.checkmark != nil } == [false, true, false])
        let frame = chart.cells[1].frame
        for point in try #require(chart.cells[1].checkmark) {
            #expect(point.x > frame.x && point.x < frame.x + frame.width)
            #expect(point.y > frame.y && point.y < frame.y + frame.height)
        }
    }

    @Test(arguments: [0.0, 5.0])
    func tooSmallBoundsMakeNoCells(size: Double) {
        let bounds = Rect(x: 0, y: 0, width: size, height: size)
        #expect(ProgressChart(tasks: makeTasks(count: 4), bounds: bounds, spacing: 10).cells.isEmpty)
    }
}
