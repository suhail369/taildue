import DesignSystem
import Domain
import Observation
import SwiftUI

/// Carries out what `StickerMachine` decides.
@Observable final class StickerCutter {
    private(set) var state = StickerMachine()
    /// The page that is being cut. It takes a lot of memory, so it is here only as long as it is needed.
    private(set) var page: OpenPage?
    @ObservationIgnored private var part: StickerCut?
    @ObservationIgnored private var finished: (UUID) -> Void = { _ in }

    /// `finished` gets the new photo of the sticker.
    func open(_ page: UUID, for dose: UUID?, app: AppModel, finished: @escaping (UUID) -> Void) {
        guard state.work == .closed else { return }
        self.finished = finished
        send(.asked(page: page, dose: dose), app)
    }

    func cut(_ part: StickerCut, app: AppModel) {
        self.part = part
        send(.cut, app)
    }

    func send(_ event: StickerMachine.Event, _ app: AppModel) {
        for effect in state.handle(event, in: app.records, clock: app.clock) {
            switch effect {
            case .open(let id, let request):
                Task {
                    let opened = await app.photos.openPage(id, for: request)
                    if state.work == .opening(request) { page = opened }
                    send(opened == nil ? .notOpened(request: request) : .opened(request: request), app)
                }
            case .keep(let id):
                guard let page, let part else { return send(.notKept(id), app) }
                Task { send(await app.photos.keepSticker(from: page, part, as: id) ? .kept(id) : .notKept(id), app) }
            case .store(let changes, let id):
                Task { send((try? await app.save(changes)) == nil ? .notStored(id) : .stored(id), app) }
            case .remove(let id): Task { await app.photos.remove(id) }
            case .show(let id): finished(id)
            }
        }
        if state.work == .closed { (page, part) = (nil, nil) }
    }
}

extension View {
    /// Opens over the page as soon as `StickerCutter` has it.
    func cutsStickers(_ cutter: StickerCutter, app: AppModel) -> some View {
        cover(Binding { cutter.state.isOpen ? cutter.page : nil } set: { if $0 == nil { cutter.send(.closed, app) } }) { page in
            StickerFrame(page: page, cutter: cutter).holdsTheScreen().environment(app)
        }
        .alert("This photo could not be opened. Try it again.", isPresented: Binding { cutter.state.work == .closed && cutter.state.hasFailed } set: { if !$0 { cutter.send(.closed, app) } }) {}
    }
}
