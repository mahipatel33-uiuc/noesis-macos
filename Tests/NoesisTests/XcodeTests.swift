#if canImport(XCTest)
import XCTest
@testable import Noesis
final class NoesisXcodeTests:XCTestCase {
    func testPendingGrade() throws {
        let policy = Policy(categories:[Category(marks:[Mark(earned:80),Mark()])])
        XCTAssertEqual(try XCTUnwrap(policy.required()),100,accuracy:0.0001)
    }
    func testEmptyLibraryAndPrivacy() {
        XCTAssertTrue(Library().queue(at:Date()).isEmpty)
        XCTAssertFalse(Reservation(budget:0,used:0,price:1).permitted)
    }
}
#endif
