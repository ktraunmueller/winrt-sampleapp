import WinUI

/// Creates a page title.
func makeTitle(_ text: String) -> TextBlock {
    makeText(text, style: "TitleTextBlockStyle")
}

/// Creates a heading within a page.
func makeSubtitle(_ text: String) -> TextBlock {
    makeText(text, style: "BodyStrongTextBlockStyle")
}

/// Creates a text label. The styles are described at https://learn.microsoft.com/windows/apps/design/style/typography
func makeText(_ text: String, style: String = "BodyTextBlockStyle") -> TextBlock {
    let textBlock = TextBlock()
    textBlock.style = Application.current.resources.lookup(style) as? Style
    textBlock.text = text
    textBlock.textWrapping = .wrap
    return textBlock
}
