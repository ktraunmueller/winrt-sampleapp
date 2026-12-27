import Testing

import SampleCore

struct TaskListTests {

    private let list = TaskList()

    @Test func addAppendsOpenTasks() {
        #expect(list.add(title: "Milk"))
        #expect(list.add(title: "Bread"))
        #expect(list.tasks.map(\.title) == ["Milk", "Bread"])
        #expect(list.completedCount == 0)
    }

    @Test func addTrimsWhitespaceAroundTitle() {
        list.add(title: " \t Buy  milk \n")
        #expect(list.tasks.map(\.title) == ["Buy  milk"])
    }

    @Test(arguments: ["", " ", "\t\r\n"])
    func addRejectsEmptyTitle(title: String) {
        #expect(!list.add(title: title))
        #expect(list.tasks.isEmpty)
    }

    @Test func setCompletedChangesOnlyThatTask() {
        list.add(title: "Milk")
        list.add(title: "Bread")
        list.setCompleted(true, taskID: list.tasks[1].id)
        #expect(list.tasks.map(\.isCompleted) == [false, true])
        #expect(list.completedCount == 1)
        list.setCompleted(false, taskID: list.tasks[1].id)
        #expect(list.completedCount == 0)
    }

    @Test func filtersKeepOrder() {
        for title in ["A", "B", "C", "D"] {
            list.add(title: title)
        }
        list.setCompleted(true, taskID: list.tasks[1].id)
        list.setCompleted(true, taskID: list.tasks[3].id)
        #expect(list.tasks(matching: .all).map(\.title) == ["A", "B", "C", "D"])
        #expect(list.tasks(matching: .open).map(\.title) == ["A", "C"])
        #expect(list.tasks(matching: .completed).map(\.title) == ["B", "D"])
    }

    @Test func removedTaskIDIsNotReused() throws {
        list.add(title: "Milk")
        let removedID = try #require(list.tasks.first).id
        list.remove(taskID: removedID)
        #expect(list.tasks.isEmpty)
        list.add(title: "Bread")
        #expect(list.tasks.first?.id != removedID)
    }

    @Test func observersAreNotifiedOfChangesOnly() {
        var firstCount = 0
        var secondCount = 0
        list.addObserver { firstCount += 1 }
        list.addObserver { secondCount += 1 }
        list.add(title: "Milk")
        let id = list.tasks[0].id
        list.setCompleted(true, taskID: id)
        #expect(firstCount == 2)
        // None of these change anything.
        list.add(title: " ")
        list.setCompleted(true, taskID: id)
        list.setCompleted(true, taskID: id + 1)
        list.remove(taskID: id + 1)
        #expect(firstCount == 2)
        list.remove(taskID: id)
        #expect(firstCount == 3)
        #expect(secondCount == 3)
    }

    @Test func observerSeesTheChangedList() {
        var observedTitles: [String] = []
        list.addObserver { [weak list] in
            observedTitles = list?.tasks.map(\.title) ?? []
        }
        list.add(title: "Milk")
        #expect(observedTitles == ["Milk"])
    }

    @Test func removedObserverIsNotNotified() {
        var count = 0
        var otherCount = 0
        let id = list.addObserver { count += 1 }
        list.addObserver { otherCount += 1 }
        list.removeObserver(id)
        list.add(title: "Milk")
        #expect(count == 0)
        #expect(otherCount == 1)
    }
}
