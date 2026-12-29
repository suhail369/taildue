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
        let first = after(.wanted(hasCamera: true), .camera(.photo, .notAsked, request: request))
        #expect(first.page == .asking(request, for: .photo))
        #expect(first.asked == [.ask(request: request)])
        #expect(after(.wanted(hasCamera: true), .library).asked.isEmpty)
        #expect(after(.wanted(hasCamera: true), .camera(.photo, .on, request: request)).asked.isEmpty)
        #expect(after(.wanted(hasCamera: true), .camera(.photo, .off, request: request)).asked.isEmpty)
    }

    @Test func theAnswerDecides() {
        func answered(_ permission: CameraPermission) -> PhotoSource.Page {
            after(.wanted(hasCamera: true), .camera(.photo, .notAsked, request: request), .answered(permission, request: request)).page
        }
        #expect(answered(.on) == .camera(.photo))
        #expect(answered(.off) == .refused(canAllow: true))
        #expect(answered(.blocked) == .refused(canAllow: false))
        #expect(answered(.notAsked) == .closed)
    }

    /// The question by the phone lies between the tap and the camera. What was tapped must not get lost there.
    @Test func whatWasTappedOpens() {
        for use in PhotoSource.Use.allCases {
            #expect(after(.wanted(hasCamera: true), .camera(use, .on, request: request)).page == .camera(use))
            #expect(after(.wanted(hasCamera: true), .camera(use, .notAsked, request: request), .answered(.on, request: request)).page == .camera(use))
            #expect(after(.wanted(hasCamera: true), .camera(use, .off, request: request)).page == .refused(canAllow: true))
        }
    }

    @Test func aFailedScanIsSaidAndLeadsOn() {
        let scanned: (PhotoSource.Event...) -> PhotoSource.Page = { more in
            var source = PhotoSource()
            for event in [.wanted(hasCamera: true), .camera(.scan, .on, request: self.request), .left(.camera(.scan)), .scanFailed] + more { _ = source.handle(event) }
            return source.page
        }
        #expect(scanned() == .scanFailed)
        #expect(scanned(.camera(.photo, .on, request: request)) == .camera(.photo))
        #expect(scanned(.library) == .library)
        #expect(scanned(.left(.scanFailed)) == .closed)
        #expect(scanned(.wanted(hasCamera: true), .scanFailed) == .offering)
    }

    @Test func afterANoThePhotosAreStillThere() {
        let refused = PhotoSource.Event.camera(.photo, .off, request: request)
        #expect(after(.wanted(hasCamera: true), refused, .library).page == .library)
        #expect(after(.wanted(hasCamera: true), refused, .left(.refused(canAllow: true))).page == .closed)
    }

    @Test func aLateAnswerOpensNothing() {
        let asked = PhotoSource.Event.camera(.photo, .notAsked, request: request)
        #expect(after(.wanted(hasCamera: true), asked, .left(.asking(request, for: .photo)), .answered(.on, request: request)).page == .closed)
        #expect(after(.wanted(hasCamera: true), asked, .wanted(hasCamera: true), .answered(.on, request: request)).page == .offering)
        #expect(after(.wanted(hasCamera: true), asked, .answered(.on, request: UUID())).page == .asking(request, for: .photo))
    }

    /// The phone reports "the question has closed" and "this was tapped" in either order.
    @Test func bothOrdersLeadToTheSamePage() {
        for tapped in [PhotoSource.Event.library, .camera(.photo, .on, request: request), .camera(.photo, .notAsked, request: request), .camera(.photo, .off, request: request)] {
            #expect(after(.wanted(hasCamera: true), tapped, .left(.offering)).page == after(.wanted(hasCamera: true), .left(.offering), tapped).page)
        }
    }

    /// Whatever happened before, the button works again.
    @Test func theButtonIsNeverDead() {
        let all: [PhotoSource.Event] = [.wanted(hasCamera: true), .camera(.photo, .notAsked, request: request), .camera(.photo, .on, request: request), .camera(.photo, .off, request: request), .answered(.on, request: request), .camera(.scan, .on, request: request), .library, .scanFailed, .left(.offering), .left(.camera(.photo)), .left(.library)]
        for first in all { for second in all { for third in all {
            #expect(after(first, second, third, .wanted(hasCamera: true)).page == .offering)
        } } }
    }
}
