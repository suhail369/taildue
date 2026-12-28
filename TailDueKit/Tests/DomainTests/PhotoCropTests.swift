import Domain
import Foundation
import Testing

struct PhotoCropTests {
    struct Step: Decodable { let zoom: Double?, right: Double?, down: Double? }
    struct Example: Decodable { let why: String, width: Int, height: Int, steps: [Step], x: Double, y: Double, side: Double, closest: Double }

    @Test func examples() throws {
        for example in try SharedCases.read("photo-crops", as: Example.self) {
            var crop = PhotoCrop(width: example.width, height: example.height)
            for step in example.steps { if let zoom = step.zoom { crop.zoom(to: zoom) } else { crop.move(right: step.right ?? 0, down: step.down ?? 0) } }
            #expect(crop.closest == example.closest, "\(example.why)")
            for (found, wanted) in [(crop.x, example.x), (crop.y, example.y), (crop.side, example.side)] { #expect(abs(found - wanted) < 0.001, "\(example.why)") }
        }
    }

    /// Fingers do anything, in any order. An empty strip beside the photo must never get into the picture.
    @Test func neverOutsideThePhoto() {
        var random = Seeded(5)
        for _ in 0..<500 {
            var crop = PhotoCrop(width: .random(in: 1...8000, using: &random), height: .random(in: 1...8000, using: &random))
            for _ in 0..<20 {
                switch Int.random(in: 0...2, using: &random) {
                case 0: crop.zoom(to: .random(in: -1...20, using: &random))
                case 1: crop.move(right: .random(in: -3...3, using: &random), down: .random(in: -3...3, using: &random))
                default: crop.show(x: .random(in: -9000...9000, using: &random), y: .random(in: -9000...9000, using: &random), side: .random(in: -10...9000, using: &random))
                }
                #expect(crop.x >= 0 && crop.y >= 0 && crop.side > 0 && crop.x + crop.side <= crop.width + 0.001 && crop.y + crop.side <= crop.height + 0.001)
                #expect(crop.zoom >= 0.999 && crop.zoom <= crop.closest + 0.001)
            }
        }
    }

    // MARK: Choosing

    @Test func choosingAPhotoAndFramingIt() {
        let old = UUID(), new = UUID(), request = UUID()
        var draft = PhotoDraft(old)
        draft.handle(.chosen(request: request))
        draft.handle(.opened(request: request))
        #expect(draft.framing == request && draft.isAdding && draft.photo == old, "the old photo stays until the new one is kept")
        draft.handle(.framed(request: request))
        #expect(draft.framing == nil && draft.isAdding)
        draft.handle(.framed(request: request))
        draft.handle(.kept(photo: new, request: request))
        #expect(draft.photo == new && !draft.isAdding)
    }

    @Test func closingTheFrameChangesNothing() {
        let old = UUID(), request = UUID()
        var draft = PhotoDraft(old)
        draft.handle(.chosen(request: request))
        draft.handle(.opened(request: request))
        draft.handle(.closed(request: request))
        #expect(draft == PhotoDraft(old))
        draft.handle(.framed(request: request))
        draft.handle(.kept(photo: UUID(), request: request))
        #expect(draft == PhotoDraft(old), "late answers count for nothing")
    }

    /// The first photo is still in iCloud when the owner picks another one.
    @Test func onlyTheNewestChoiceIsFramed() {
        let slow = UUID(), quick = UUID()
        var draft = PhotoDraft()
        draft.handle(.chosen(request: slow))
        draft.handle(.chosen(request: quick))
        draft.handle(.opened(request: quick))
        for event in [PhotoDraft.Event.opened(request: slow), .framed(request: slow), .closed(request: slow), .notKept(request: slow)] { draft.handle(event) }
        #expect(draft.framing == quick)
    }
}
