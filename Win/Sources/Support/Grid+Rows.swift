import WinUI

/// Stacks two elements vertically. `content` gets all the height that `top` doesn't need.
func makeColumn(top: FrameworkElement, content: FrameworkElement) -> Grid {
    let grid = Grid()
    for unitType in [GridUnitType.auto, .star] {
        let row = RowDefinition()
        row.height = GridLength(value: 1, gridUnitType: unitType)
        grid.rowDefinitions.append(row)
    }
    grid.children.append(top)
    grid.children.append(content)
    logErrors("arrange rows") {
        try Grid.setRow(content, 1)
    }
    return grid
}

/// Places two elements side by side. `element` gets all the width that `trailing` doesn't need.
func makeRow(stretching element: FrameworkElement, trailing: FrameworkElement) -> Grid {
    let grid = Grid()
    grid.columnSpacing = 8
    for unitType in [GridUnitType.star, .auto] {
        let column = ColumnDefinition()
        column.width = GridLength(value: 1, gridUnitType: unitType)
        grid.columnDefinitions.append(column)
    }
    grid.children.append(element)
    grid.children.append(trailing)
    logErrors("arrange columns") {
        try Grid.setColumn(trailing, 1)
    }
    return grid
}
