import Foundation

/// The places of the phone that the Browse tab knows by name.
enum PhoneFolder {
    static let root = "/sdcard"
    static let camera = root + "/DCIM/Camera"
    static let downloads = root + "/Download"
    static let pictures = root + "/Pictures"
    /// Not a real folder: every video of the phone. Android does not allow ":" in a name.
    static let videos = root + "/:videos"

    static let shortcuts = [camera, downloads, pictures, videos]

    /// The shortcuts keep their translated name once opened.
    static func title(of path: String) -> String {
        switch path {
        case root: tr("Internal storage", "Armazenamento interno", "Almacenamiento interno")
        case camera: tr("Camera", "Câmera", "Cámara")
        case pictures: tr("Pictures", "Imagens", "Imágenes")
        case videos: tr("Videos", "Vídeos", "Vídeos")
        default: (path as NSString).lastPathComponent
        }
    }

    /// What the title does not say by itself.
    static func subtitle(of path: String) -> String? {
        switch path {
        // Where /sdcard really is, as file managers on the phone show it.
        case root:
            return "/storage/emulated/0"
        case videos:
            return tr("From every folder of the phone", "De todas as pastas do celular",
                      "De todas las carpetas del teléfono")
        case pictures:
            return tr("Only the Pictures folder", "Só a pasta Pictures", "Solo la carpeta Pictures")
        default:
            // The path only says something new inside another folder.
            let relative = String(path.dropFirst(root.count + 1))
            return relative.contains("/") ? relative : nil
        }
    }

    static func parent(of path: String) -> String {
        (path as NSString).deletingLastPathComponent
    }
}
