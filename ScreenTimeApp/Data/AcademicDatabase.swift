import Foundation

/// Raporlarda başvurulan, doğrulanmış bilimsel bulgular.
struct AcademicDatabase {
    static let allFindings: [AcademicFinding] = [
        AcademicFinding(
            title: "Akşam Ekran Işığı ve Uyku Hormonu",
            summary: "Okul öncesi çocuklar akşam ışığına çok duyarlıdır; yatmadan önceki parlak ışık uyku hormonu melatonini belirgin biçimde baskılar ve etki ışık kapandıktan sonra da bir süre devam eder.",
            citation: "Hartstein LE ve ark. High sensitivity of melatonin suppression response to evening light in preschool-aged children. J Pineal Res. 2022;72(2):e12780.",
            doi: "10.1111/jpi.12780",
            year: 2022,
            evidenceLevel: .moderate,
            relevantContentTypes: ContentCategory.allCases,
            keyTakeaway: "Yatmadan en az 1 saat önce ekranları kapatın.",
            applicableAgeRange: "3-5 yaş"
        ),
        AcademicFinding(
            title: "Düzenli Yatma Rutini ve Uyku",
            summary: "14 ülkeden 10 binden fazla çocukla yapılan çalışmada düzenli yatma rutini; daha erken yatma, daha hızlı uykuya dalma, daha az gece uyanması ve daha uzun uyku ile ilişkili bulundu.",
            citation: "Mindell JA ve ark. Bedtime routines for young children: a dose-dependent association with sleep outcomes. Sleep. 2015;38(5):717-722.",
            doi: "10.5665/sleep.4662",
            year: 2015,
            evidenceLevel: .moderate,
            relevantContentTypes: [.audiobooks, .tvCartoons],
            keyTakeaway: "Her gece aynı sırayla, kısa ve ekransız bir rutin uygulayın.",
            applicableAgeRange: "0-5 yaş"
        ),
        AcademicFinding(
            title: "Hızlı Tempolu İçerik ve Öz Denetim",
            summary: "9 dakikalık hızlı tempolu çizgi film izleyen 4 yaş çocuklarda, hemen sonrasında dikkat ve öz denetim performansı yavaş tempolu program izleyen veya resim yapan çocuklara göre düşük bulundu.",
            citation: "Lillard AS, Peterson J. The immediate impact of different types of television on young children's executive function. Pediatrics. 2011;128(4):644-649.",
            doi: "10.1542/peds.2010-1919",
            year: 2011,
            evidenceLevel: .strong,
            relevantContentTypes: [.freeYouTube, .controlledYouTubeKids, .tvCartoons],
            keyTakeaway: "Sakin tempolu, hikâyesi takip edilebilen içerik seçin.",
            applicableAgeRange: "4 yaş"
        ),
        AcademicFinding(
            title: "Videodan Öğrenme Açığı",
            summary: "6 yaş altındaki çocuklar yeni bilgiyi videodan, canlı bir kişiden öğrendikleri kadar iyi öğrenemez. Açık yaşla birlikte azalır.",
            citation: "Strouse GA, Samson JE. Learning from video: a meta-analysis of the video deficit in children ages 0 to 6 years. Child Dev. 2021;92(1):e20-e38.",
            doi: "10.1111/cdev.13429",
            year: 2021,
            evidenceLevel: .strong,
            relevantContentTypes: [.freeYouTube, .controlledYouTubeKids, .controlledNetflix, .tvCartoons, .educationalApps, .scienceVideos],
            keyTakeaway: "Ekranda öğrenileni birlikte konuşun ve gerçek hayatta tekrar edin.",
            applicableAgeRange: "0-6 yaş"
        ),
        AcademicFinding(
            title: "Birlikte İzleme ve Dil Gelişimi",
            summary: "42 çalışmanın meta-analizinde fazla ve erken ekran kullanımı daha zayıf dil becerileriyle; birlikte izleme ve eğitici içerik ise daha iyi dil becerileriyle ilişkili bulundu.",
            citation: "Madigan S ve ark. Associations between screen use and child language skills: a systematic review and meta-analysis. JAMA Pediatr. 2020;174(7):665-675.",
            doi: "10.1001/jamapediatrics.2020.0327",
            year: 2020,
            evidenceLevel: .strong,
            relevantContentTypes: ContentCategory.allCases,
            keyTakeaway: "Mümkün olduğunca birlikte izleyin ve izlenen hakkında konuşun.",
            applicableAgeRange: "0-12 yaş"
        ),
        AcademicFinding(
            title: "Cihazla Sakinleştirme ve Duygusal Tepkisellik",
            summary: "Çocuğu sakinleştirmek için sık sık mobil cihaz kullanılması, 3-5 yaş çocuklarda sonraki aylarda duygusal tepkiselliğin artmasıyla ilişkili bulundu; etki erkek çocuklarda ve tepkisel mizaçlı çocuklarda daha belirgindi.",
            citation: "Radesky JS ve ark. Longitudinal associations between use of mobile devices for calming and emotional reactivity and executive functioning in children aged 3 to 5 years. JAMA Pediatr. 2023;177(1):62-70.",
            doi: "10.1001/jamapediatrics.2022.4793",
            year: 2023,
            evidenceLevel: .moderate,
            relevantContentTypes: [.freeYouTube, .controlledYouTubeKids, .controlledNetflix, .tvCartoons, .educationalApps],
            keyTakeaway: "Zor anlarda önce birlikte sakinleşmeyi deneyin; ekranı sakinleştirme aracı olarak kullanmayın.",
            applicableAgeRange: "3-5 yaş"
        ),
        AcademicFinding(
            title: "Öfke Nöbetlerinin Yapısı",
            summary: "Küçük çocuklarda öfke nöbetlerinin büyük çoğunluğu birkaç dakika içinde kendiliğinden söner; öfke ve üzüntü nöbet boyunca farklı seyir izler.",
            citation: "Potegal M, Davidson RJ. Temper tantrums in young children: 1. Behavioral composition. J Dev Behav Pediatr. 2003;24(3):140-147.",
            doi: nil,
            year: 2003,
            evidenceLevel: .moderate,
            relevantContentTypes: [.freeYouTube, .controlledYouTubeKids, .tvCartoons],
            keyTakeaway: "Sakin ve tutarlı kalın; duyguyu adlandırın, sınırı koruyun.",
            applicableAgeRange: "1-5 yaş"
        ),
        AcademicFinding(
            title: "Elle Yazma ve Harf Öğrenme",
            summary: "Anaokulu çocuklarıyla yapılan çalışmada kalemle çalışan grup harf öğrenmede klavye grubundan daha başarılıydı; tablet kalemi grubu ile kâğıt-kalem grubu arasında belirgin fark bulunmadı.",
            citation: "Mayer C ve ark. Literacy training of kindergarten children with pencil, keyboard or tablet stylus. Front Psychol. 2020;10:3054.",
            doi: "10.3389/fpsyg.2019.03054",
            year: 2020,
            evidenceLevel: .moderate,
            relevantContentTypes: [.writingApps],
            keyTakeaway: "Harf çalışmasını kâğıt-kalemle de destekleyin.",
            applicableAgeRange: "5-6 yaş"
        ),
        AcademicFinding(
            title: "Zekâ Oyunlarında Aktarım",
            summary: "Satranç, müzik ve çalışma belleği eğitimlerinin genel zekâ ve okul başarısına aktarımı üzerine yapılan çalışmalar, güçlü bir etki göstermemektedir.",
            citation: "Sala G, Gobet F. Does far transfer exist? Negative evidence from chess, music, and working memory training. Curr Dir Psychol Sci. 2017;26(6):515-520.",
            doi: "10.1177/0963721417712760",
            year: 2017,
            evidenceLevel: .moderate,
            relevantContentTypes: [.chessApps, .educationalApps],
            keyTakeaway: "Bu oyunları keyif ve beceri için oynatın; “zekâ artırır” beklentisini gerçekçi tutun.",
            applicableAgeRange: "4+ yaş"
        ),
        AcademicFinding(
            title: "Medya Kullanımında Ebeveyn Rehberliği",
            summary: "Amerikan Pediatri Akademisi, 2-5 yaş için günlük ekran süresinin 1 saatle sınırlanmasını, içeriğin birlikte izlenmesini ve yemek, yatak odası gibi ekransız alanlar belirlenmesini önerir.",
            citation: "AAP Council on Communications and Media. Media and young minds. Pediatrics. 2016;138(5):e20162591.",
            doi: "10.1542/peds.2016-2591",
            year: 2016,
            // Kılavuz/uzman önerisi: "Uzman önerisi" etiketi aşağıdaki `tier` ile verilir.
            evidenceLevel: .moderate,
            relevantContentTypes: ContentCategory.allCases,
            keyTakeaway: "Aile medya planı yapın; kuralları tüm yetişkinler aynı biçimde uygulasın.",
            applicableAgeRange: "2-5 yaş"
        ),
    ]
}

extension AcademicFinding {
    /// Üç seviyeli kanıt etiketi. Kurum kılavuzları (AAP, DSÖ) "Uzman önerisi" sayılır.
    var tier: EvidenceTier {
        if AcademicFinding.citesInstitution(citation) {
            return .expert
        }
        return EvidenceTier(evidenceLevel)
    }

    /// Künye bir kurum kılavuzunu (AAP, DSÖ/WHO) anıyor mu? Kısaltmalar yalnız BÜYÜK harfle ve
    /// tam kelime olarak eşleşir ("children who ..." gibi metinler eşleşmez); tam adlar büyük/küçük harf duyarsız.
    static func citesInstitution(_ citation: String) -> Bool {
        let acronyms = "(?<![\\p{L}\\p{N}])(AAP|WHO|DSÖ)(?![\\p{L}\\p{N}])"
        if citation.range(of: acronyms, options: .regularExpression) != nil {
            return true
        }
        let names = [
            "american academy of pediatrics",
            "council on communications and media",
            "world health organization",
            "dünya sağlık örgütü"
        ]
        let lowered = citation.lowercased(with: Locale(identifier: "tr_TR"))
        return names.contains { lowered.contains($0) }
    }
}
