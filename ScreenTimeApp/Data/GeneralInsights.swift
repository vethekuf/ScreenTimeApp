import SwiftUI

/// İpuçları Kitaplığı (TipsLibraryView) genel bilgileri: hakemli çalışmalara veya resmî
/// kılavuzlara dayanır. Kalıcı veri DEĞİLDİR (yalnız kodda), alanlar güvenle değiştirilebilir.
/// Tek kalıp: Başlık / Durum (`situation`) / Neden önemli (`whyItMatters`) /
/// Bugün ne yapabilirsiniz (`todayAction`) / Kaynak (`source`, `fullCitation`, `doi`, `tier`).
struct GeneralInsight: Identifiable, Hashable {
    let id: String
    let topic: Topic
    let title: String
    /// Durum / bulgu metni (eski adı korunur; `situation` ile okunur)
    let body: String
    /// Bugün ne yapabilirsiniz (eski adı korunur; `todayAction` ile okunur)
    let action: String
    let source: String
    let doi: String?
    let evidence: Evidence
    // İsteğe bağlı yeni alanlar (memberwise init'te varsayılanlı)
    var whyItMatters: String? = nil
    var fullCitation: String? = nil
    var minAgeMonths: Int = 0
    var maxAgeMonths: Int = 216

    var situation: String { body }
    var todayAction: String { action }

    /// Üç seviyeli kanıt etiketi (resmî kılavuz → Uzman önerisi)
    var tier: EvidenceTier {
        switch evidence {
        case .guideline: return .expert
        case .strong: return .strong
        case .moderate, .limited: return .emerging
        }
    }

    func fits(ageMonths: Int?) -> Bool {
        guard let m = ageMonths else { return true }
        return m >= minAgeMonths && m <= maxAgeMonths
    }

    enum Topic: String, CaseIterable, Identifiable {
        case limits = "Süre"
        case sleep = "Uyku"
        case content = "İçerik"
        case together = "Birlikte"
        case emotion = "Duygu"
        case body = "Beden"
        var id: String { rawValue }

        var icon: String {
            switch self {
            case .limits: return "timer"
            case .sleep: return "moon.stars.fill"
            case .content: return "play.rectangle.fill"
            case .together: return "person.2.fill"
            case .emotion: return "heart.fill"
            case .body: return "figure.run"
            }
        }

        var color: Color {
            switch self {
            case .limits: return .blue
            case .sleep: return .indigo
            case .content: return .orange
            case .together: return .green
            case .emotion: return .pink
            case .body: return .teal
            }
        }
    }

    enum Evidence: String {
        case guideline = "Resmî kılavuz"
        case strong = "Güçlü kanıt"
        case moderate = "Orta düzey kanıt"
        case limited = "Sınırlı kanıt"

        var color: Color {
            switch self {
            case .guideline: return .blue
            case .strong: return .green
            case .moderate: return .orange
            case .limited: return .gray
            }
        }
    }

    var doiURL: URL? {
        guard let doi, !doi.isEmpty else { return nil }
        return URL(string: "https://doi.org/" + doi)
    }
}

enum GeneralInsights {
    static let all: [GeneralInsight] = [
        // Süre
        GeneralInsight(id: "GI-01", topic: .limits, title: "2-5 yaş için günde en fazla 1 saat",
                       body: "Amerikan Pediatri Akademisi ve Dünya Sağlık Örgütü, 2-5 yaş çocuklar için günlük ekran süresinin 1 saati geçmemesini, daha azının daha iyi olduğunu önerir.",
                       action: "Günlük limiti çocuk profilinden 60 dakika veya altına ayarlayın.",
                       source: "AAP, 2016 · Pediatrics; DSÖ, 2019", doi: "10.1542/peds.2016-2591", evidence: .guideline, minAgeMonths: 24, maxAgeMonths: 71),
        GeneralInsight(id: "GI-02", topic: .limits, title: "2 yaş altında ekran yerine etkileşim",
                       body: "18-24 ay altındaki çocuklarda görüntülü konuşma dışında ekran kullanımı önerilmez. Bu dönemde dil ve bağlanma, yüz yüze etkileşimle gelişir.",
                       action: "Görüntülü aramaları büyükanne-büyükbabayla bağ kurmak için kullanın.",
                       source: "AAP, 2016 · Pediatrics; Kanada Pediatri Derneği, 2017", doi: "10.1542/peds.2016-2591", evidence: .guideline, minAgeMonths: 0, maxAgeMonths: 23),
        GeneralInsight(id: "GI-03", topic: .limits, title: "Erken ve fazla ekran, dil gelişimiyle ters ilişkili",
                       body: "42 çalışmanın meta-analizi, ekran süresi arttıkça ve ekrana başlama yaşı erkenleştikçe dil becerilerinin zayıfladığını gösterdi.",
                       action: "Ekran süresini kısaltıp yerine sohbet ve kitap koyun.",
                       source: "Madigan ve ark., 2020 · JAMA Pediatrics", doi: "10.1001/jamapediatrics.2020.0327", evidence: .strong),
        GeneralInsight(id: "GI-04", topic: .limits, title: "Arka plan TV'yi kapatın",
                       body: "Kimse izlemese de açık kalan televizyon, çocuğun oyununu böler ve evdeki konuşmayı azaltır.",
                       action: "İzlenmeyen televizyonu kapatma alışkanlığı edinin.",
                       source: "Schmidt ve ark., 2008 · Child Development; Kirkorian ve ark., 2009 · Child Development", doi: "10.1111/j.1467-8624.2008.01180.x", evidence: .strong),
        // Uyku
        GeneralInsight(id: "GI-05", topic: .sleep, title: "Yatmadan 1 saat önce ekranı kapatın",
                       body: "Okul öncesi çocuklar akşam ışığına çok duyarlıdır; yatmadan önceki parlak ışık, uyku hormonu melatonini belirgin biçimde baskılar.",
                       action: "Akşam rutininde son ekran saatini yatıştan en az 1 saat önceye koyun.",
                       source: "Hartstein ve ark., 2022 · Journal of Pineal Research", doi: "10.1111/jpi.12780", evidence: .moderate),
        GeneralInsight(id: "GI-06", topic: .sleep, title: "Düzenli yatma rutini işe yarar",
                       body: "Her gece aynı sırayla yapılan sakin bir rutin (banyo, kitap, sarılma), daha erken ve daha hızlı uykuya dalmayla ilişkilidir.",
                       action: "Rutini kısa, sakin ve ekransız tutun.",
                       source: "Mindell ve ark., 2015 · Sleep", doi: "10.5665/sleep.4662", evidence: .moderate),
        GeneralInsight(id: "GI-07", topic: .sleep, title: "Yatak odasında ekran olmasın",
                       body: "Yatak odasında ekranlı cihaz bulunması, yetersiz uyku ve gündüz uykululuk riskinin artmasıyla ilişkilidir.",
                       action: "Tablet ve telefonları geceleri oda dışında şarj edin.",
                       source: "Carter ve ark., 2016 · JAMA Pediatrics", doi: nil, evidence: .strong),
        // İçerik
        GeneralInsight(id: "GI-08", topic: .content, title: "Hızlı tempo dikkati yorar",
                       body: "Sadece 9 dakikalık hızlı tempolu çizgi film, 4 yaş çocuklarda hemen sonrasında dikkat ve öz denetim performansını düşürdü.",
                       action: "Sakin, yavaş tempolu ve hikâyeli içerik seçin.",
                       source: "Lillard ve Peterson, 2011 · Pediatrics", doi: "10.1542/peds.2010-1919", evidence: .strong),
        GeneralInsight(id: "GI-09", topic: .content, title: "İçerik, süreden daha belirleyici olabilir",
                       body: "Şiddet içeren programların yerine paylaşmayı ve yardımlaşmayı öğreten içerik konulduğunda, toplam süre değişmeden çocukların sosyal-duygusal davranışları iyileşti.",
                       action: "Önce içeriği değiştirin, sonra süreyi azaltın.",
                       source: "Christakis ve ark., 2013 · Pediatrics", doi: "10.1542/peds.2012-1493", evidence: .strong),
        GeneralInsight(id: "GI-10", topic: .content, title: "Otomatik oynatmayı kapatın",
                       body: "Bir sonraki video kendiliğinden başladığında doğal bitiş noktası kaybolur ve ekranı kapatmak zorlaşır.",
                       action: "Uygulama ayarlarından otomatik oynatmayı kapatın; tek bölümlük içerik seçin.",
                       source: "Hiniker ve ark., 2016 · ACM CHI", doi: nil, evidence: .limited),
        GeneralInsight(id: "GI-11", topic: .content, title: "Küçük çocuklar reklamı ayırt edemez",
                       body: "Yaklaşık 7-8 yaşından küçük çocuklar reklamın ikna amacını anlayamaz. Çocuk uygulamalarının büyük çoğunluğunda reklam bulunur.",
                       action: "Reklamsız içerik ve platformları tercih edin.",
                       source: "Kunkel ve ark., 2004 · APA; Meyer ve ark., 2019 · JDBP", doi: nil, evidence: .moderate),
        // Birlikte
        GeneralInsight(id: "GI-12", topic: .together, title: "Videodan öğrenme sınırlıdır",
                       body: "6 yaş altındaki çocuklar yeni bilgiyi videodan, canlı bir kişiden öğrendikleri kadar iyi öğrenemez (video açığı).",
                       action: "Ekranda görüleni gerçek hayatta tekrar edin.",
                       source: "Strouse ve Samson, 2021 · Child Development", doi: "10.1111/cdev.13429", evidence: .strong, minAgeMonths: 0, maxAgeMonths: 71),
        GeneralInsight(id: "GI-13", topic: .together, title: "Durdurun, sorun, bağlayın",
                       body: "Ebeveynin izlerken videoyu durdurup soru sorması, okul öncesi çocukların videodan öğrendiği kelime ve bilgiyi belirgin biçimde artırdı.",
                       action: "“Sence şimdi ne olacak?” gibi açık uçlu sorular sorun.",
                       source: "Strouse, O'Doherty ve Troseth, 2013 · Developmental Psychology", doi: nil, evidence: .strong, minAgeMonths: 24, maxAgeMonths: 71),
        GeneralInsight(id: "GI-14", topic: .together, title: "Ebeveynin ekranı da önemli",
                       body: "Ebeveynin günlük ekran süresi, çocuğun ekran süresinin en güçlü belirleyicilerinden biridir.",
                       action: "Yemek ve oyun zamanında kendi telefonunuzu uzaklaştırın.",
                       source: "Lauricella, Wartella ve Rideout, 2015 · J. Applied Developmental Psychology", doi: nil, evidence: .moderate),
        // Duygu
        GeneralInsight(id: "GI-15", topic: .emotion, title: "Sakinleştirmek için ekran vermeyin",
                       body: "Çocuğu sakinleştirmek için sık sık cihaz vermek, 3-5 yaş çocuklarda sonraki aylarda duygusal tepkiselliğin artmasıyla ilişkili bulundu.",
                       action: "Önce duyguyu adlandırın, birlikte nefes alın veya sarılın.",
                       source: "Radesky ve ark., 2023 · JAMA Pediatrics", doi: "10.1001/jamapediatrics.2022.4793", evidence: .moderate, minAgeMonths: 24, maxAgeMonths: 71),
        GeneralInsight(id: "GI-16", topic: .emotion, title: "Öfke nöbetleri çoğunlukla kısadır",
                       body: "Küçük çocuklarda öfke nöbetlerinin büyük çoğunluğu birkaç dakika içinde kendiliğinden söner.",
                       action: "Sakin ve tutarlı kalın; sınırı ekranla değil, sakinlikle koruyun.",
                       source: "Potegal ve Davidson, 2003 · J. Developmental & Behavioral Pediatrics", doi: nil, evidence: .moderate),
        // Beden
        GeneralInsight(id: "GI-17", topic: .body, title: "Günde en az 3 saat hareket",
                       body: "3-4 yaş çocuklar için günde en az 180 dakika fiziksel etkinlik önerilir; bunun en az 60 dakikası tempolu olmalıdır.",
                       action: "Ekran süresini bir oyun parkı veya dans saatiyle dengeleyin.",
                       source: "Dünya Sağlık Örgütü (DSÖ), 2019", doi: nil, evidence: .guideline, minAgeMonths: 36, maxAgeMonths: 59),
        GeneralInsight(id: "GI-18", topic: .body, title: "Açık hava gözü korur",
                       body: "Günde 40 dakika ek açık hava etkinliği, 3 yıl içinde miyopi (uzağı net görememe) gelişme oranını azalttı.",
                       action: "Her gün dışarıda oyun zamanı planlayın.",
                       source: "He ve ark., 2015 · JAMA", doi: "10.1001/jama.2015.10803", evidence: .strong),
        GeneralInsight(id: "GI-19", topic: .body, title: "Ekran başında yemek yemeyin",
                       body: "Televizyon izlerken yemek, çocuklarda daha düşük beslenme kalitesiyle ilişkilidir.",
                       action: "Yemek masasını ekransız alan yapın.",
                       source: "Avery, Anderson ve McCullough, 2017 · Maternal & Child Nutrition", doi: nil, evidence: .moderate),
    ]

    /// Her gün değişen 3 ipucu (aynı gün içinde sabit kalır)
    static func daily(count: Int = 3, topic: GeneralInsight.Topic? = nil, date: Date = Date()) -> [GeneralInsight] {
        let pool = topic.map { t in all.filter { $0.topic == t } } ?? all
        guard !pool.isEmpty else { return [] }
        let day = Calendar.current.ordinality(of: .day, in: .era, for: date) ?? 0
        let start = (day * count) % pool.count
        return (0..<min(count, pool.count)).map { pool[(start + $0) % pool.count] }
    }
}
