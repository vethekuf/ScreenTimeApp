import Foundation

/// "Neler Değişti" sayfasının içeriği.
struct ReleaseNote: Identifiable {
    let version: String
    let items: [String]

    var id: String { version }
}

enum ReleaseNotes {
    static let all: [ReleaseNote] = [
        ReleaseNote(version: "1.2", items: [
            "Ekransız etkinlikler artık kaydedilebilir: parkta oyun, kitap okuma, sofra kurma ve daha fazlası.",
            "Bir günü tek dokunuşla \"ekransız gün\" olarak işaretleyebilirsiniz.",
            "Yeni \"Aile\" sekmesi: cihaz rehberi ve aileye yönelik sayfalar burada.",
            "Akşam hatırlatması: o gün hiç kayıt yoksa ayarladığınız saatte bir kez nazikçe hatırlatır.",
            "Ortalamalar artık yalnızca kayıt girilen günlere göre hesaplanır.",
            "Bilgilerde yeni etiketler: ✅ Güçlü bilgi, 📘 Uzman önerisi, 🔎 Yeni bulgu.",
            "Yeni uygulama simgesi ve daha okunaklı ekranlar."
        ])
    ]

    /// Uygulamanın sürümü (Info.plist CFBundleShortVersionString)
    static var currentVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.2"
    }

    /// Derleme numarası (CFBundleVersion)
    static var currentBuild: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""
    }

    /// "Sürüm 1.2 (3)"
    static var versionText: String {
        let build = currentBuild
        return build.isEmpty ? "Sürüm " + currentVersion : "Sürüm " + currentVersion + " (" + build + ")"
    }

    static func note(for version: String) -> ReleaseNote? {
        all.first { $0.version == version }
    }

    /// Sürüm notu yalnızca daha önce başka bir sürümün notu görülmüşse (ya da hiç görülmemişse ve
    /// kullanıcı eski sürümden geliyorsa) ve bu sürüm için not varsa gösterilir.
    static func shouldShow(lastSeen: String?, current: String) -> Bool {
        guard note(for: current) != nil else { return false }
        return lastSeen != current
    }
}
