import Domain
import Foundation
import Testing

@Suite struct PhotoSourceTests {
    private let request = UUID()

    /// Hands over all events, and answers where the owner is and what the phone was asked.
    private func after(_ events: PhotoSource.Event...) -> (page: PhotoSource.Page, asked: [PhotoSource.Effect]) {
        var source = PhotoSource()
        let asked = events.compactMap { source.handle($0) }
        return (source.page, asked)
    }

    @Test func offersBothAndAsksForNothingYet() {
        let start = after(.wanted(hasCamera: true))
        #expect(start.page == .offering)
        #expect(start.asked.isEmpty)
    }

    @Test func withoutACameraThePhotosOpenAtOnce() { #expect(after(.wanted(hasCamera: false)).page == .library) }

    @Test func thePhoneIsAskedOnlyAfterTheCameraWasChosen() {
        let first = after(.wanted(hasCamera: true), .camera(.notAsked, request: request))
        #expect(first.page == .asking(request))
        #expect(first.asked == [.ask(request: request)])
        #expect(after(.wanted(hasCamera: true), .library).asked.isEmpty)
        #expect(after(.wanted(hasCamera: true), .camera(.on, request: request)).asked.isEmpty)
        #expect(after(.wanted(hasCamera: true), .camera(.off, request: request)).asked.isEmpty)
    }

    @Test func theAnswerDecides() {
        func answered(_ permission: CameraPermission) -> PhotoSource.Page {
            after(.wanted(hasCamera: true), .camera(.notAsked, request: request), .answered(permission, request: request)).page
        }
        #expect(answered(.on) == .camera)
        #expect(answered(.off) == .refused(canAllow: true))
        #expect(answered(.blocked) == .refused(canAllow: false))
        #expect(answered(.notAsked) == .closed)
    }

    @Test func afterANoThePhotosAreStillThere() {
        let refused = PhotoSource.Event.camera(.off, request: request)
        #expect(after(.wanted(hasCamera: true), refused, .library).page == .library)
        #expect(after(.wanted(hasCamera: true), refused, .left(.refused(canAllow: true))).page == .closed)
    }

    @Test func aLateAnswerOpensNothing() {
        let asked = PhotoSource.Event.camera(.notAsked, request: request)
        #expect(after(.wanted(hasCamera: true), asked, .left(.asking(request)), .answered(.on, request: request)).page == .closed)
        #expect(after(.wanted(hasCamera: true), asked, .wanted(hasCamera: true), .answered(.on, request: request)).page == .offering)
        #expect(after(.wanted(hasCamera: true), asked, .answered(.on, request: UUID())).page == .asking(request))
    }

    /// The phone reports "the question has closed" and "this was tapped" in either order.
    @Test func bothOrdersLeadToTheSamePage() {
        for tapped in [PhotoSource.Event.library, .camera(.on, request: request), .camera(.notAsked, request: request), .camera(.off, request: request)] {
            #expect(after(.wanted(hasCamera: true), tapped, .left(.offering)).page == after(.wanted(hasCamera: true), .left(.offering), tapped).page)
        }
    }

    /// Whatever happened before, the button works again.
    @Test func theButtonIsNeverDead() {
        let all: [PhotoSource.Event] = [.wanted(hasCamera: true), .camera(.notAsked, request: request), .camera(.on, request: request), .camera(.off, request: request), .answered(.on, request: request), .library, .left(.offering), .left(.camera), .left(.library)]
        for first in all { for second in all { for third in all {
            #expect(after(first, second, third, .wanted(hasCamera: true)).page == .offering)
        } } }
    }
}
