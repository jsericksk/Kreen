#if DEMO
import Foundation

/// The settings screen, recorded on its own: `make_demo.sh settings`.
extension Demo {
    func settingsScene(_ model: AppModel) async {
        // Shows a short path instead of the demo's temporary folder.
        model.folder = AppModel.defaultFolder
        model.showPreview = true

        caption = "Settings are now a screen"
        await move(406, 53)
        await click()
        model.showingSettings = true
        await wait(1.8)

        caption = "Change the language in place"
        await move(220, 125)
        await click()
        model.language = .pt
        await wait(1.4)
        await move(87, 125)
        await click()
        model.language = .en
        await wait(0.8)

        caption = "Choose whether APKs are installed"
        await move(389, 403)
        await click()
        model.installAPKs = true
        await wait(1.6)

        caption = "Back to where you were"
        await move(34, 53)
        await click()
        model.showingSettings = false
        await wait(1.6)
    }
}
#endif
