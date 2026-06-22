import XCTest
@testable import Labo

final class AssistantTextFormatterTests: XCTestCase {
    func testRemovesMarkdownHeadingMarkers() {
        XCTAssertEqual(normalizeAssistantText("### 三、选购小贴士"), "三、选购小贴士")
    }

    func testRemovesHorizontalRuleLine() {
        XCTAssertEqual(normalizeAssistantText("---"), "")
    }

    func testConvertsAsteriskListToBullet() {
        XCTAssertEqual(
            normalizeAssistantText("* 适用人群：预算低、只需打字的用户"),
            "• 适用人群：预算低、只需打字的用户"
        )
    }

    func testPreservesInlineBoldMarkdown() {
        XCTAssertEqual(
            normalizeAssistantText("**静音红轴** 比普通红轴更安静"),
            "**静音红轴** 比普通红轴更安静"
        )
    }

    func testPreservesOrderedList() {
        XCTAssertEqual(
            normalizeAssistantText("1. 看结构：优先选择 Gasket 结构"),
            "1. 看结构：优先选择 Gasket 结构"
        )
    }
}
