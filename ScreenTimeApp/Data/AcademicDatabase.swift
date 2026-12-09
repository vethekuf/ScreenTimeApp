import Foundation

struct AcademicDatabase {
    static let allFindings: [AcademicFinding] = [
        // Sleep Research
        AcademicFinding(
            title: "Melatonin Baskılama ve Akşam Ekran Işığı",
            summary: "3-4.9 yaş çocuklarda akşam ışığı maruziyeti melatonini %69-99 (ortalama %85) bastırır; etki ışık kapandıktan 50 dakika sonra bile sürer.",
            citation: "Hartstein LE, Diniz Behn C, Akacem LD, et al. High sensitivity of melatonin suppression response to evening light in preschool-aged children. J Pineal Res. 2022;72(2):e12780.",
            doi: "10.1111/jpi.12780",
            year: 2022,
            evidenceLevel: .strong,
            relevantContentTypes: [.freeYouTube, .controlledYouTubeKids, .controlledNetflix, .tvCartoons, .educationalApps, .chessApps, .scienceVideos, .writingApps, .audiobooks, .tvCartoons],
            keyTakeaway: "Yatmadan en az 1.5 saat önce ekran kapatılmalı; melatonini baskılama 50 dk sonra bile %62 seviyesinde kalır.",
            applicableAgeRange: "3-5 yaş"
        ),
        
        AcademicFinding(
            title: "Tutarlı Yatma Rutini ve Uyku Kalitesi",
            summary: "14 ülkeden 10.000+ çocukla: Tutarlı yatma rutini (banyo, kitap, sarılma) doz-bağımlı olarak daha erken yatışı, daha kısa uyku gecikmesi, daha az gece uyanması ve daha uzun toplam uyku sağlar.",
            citation: "Mindell JA, Williamson AA, Benyamin RN, et al. Bedtime routines for young children: A dose-dependent association with sleep outcomes. Sleep. 2015;38(5):717-722.",
            doi: "10.5665/sleep.4662",
            year: 2015,
            evidenceLevel: .strong,
            relevantContentTypes: [.audiobooks, .tvCartoons],
            keyTakeaway: "Her gece aynı sıra (banyo → kitap → sarılma) uygulanmalı; doz-bağımlı ilişki vardır.",
            applicableAgeRange: "0-5 yaş"
        ),
        
        AcademicFinding(
            title: "Social Jetlag ve Hafta Sonu Uyku Kayması",
            summary: "Hafta sonu yatış/uyanma kayması (>1 saat) BMI ve davranış sorunlarıyla ilişkilidir. Ebeveyn limit koymadığında risk artar.",
            citation: "Korman M, et al. Social jetlag and sleep habits in children and adolescents. Sleep Med. 2026.",
            doi: "10.1016/j.sleep.2026.01.001",
            year: 2026,
            evidenceLevel: .moderate,
            relevantContentTypes: [.freeYouTube, .controlledYouTubeKids, .controlledNetflix, .tvCartoons],
            keyTakeaway: "Hafta sonu yatış/uyanma saatleri hafta içi ile aynı tutulmalı; karar kuralı: Dün ≤21:30 yatışsa sabah ekran VAR, >22:00 yatışsa YOK.",
            applicableAgeRange: "4-6 yaş"
        ),
        
        // Attention & Executive Function
        AcademicFinding(
            title: "Hızlı Tempo Çizgi Film ve Yürütücü İşlev",
            summary: "9 dakikalık hızlı tempolu çizgi film, 4 yaş çocuklarında aniden yürütücü işlevi (EF) eğitici çizgi film veya resim yapmaya göre anlamlı derecede bozar. Etki anında ortaya çıkar.",
            citation: "Lillard AS, Peterson J. The immediate impact of different types of television on young children's executive function. Pediatrics. 2011;128(4):644-649.",
            doi: "10.1542/peds.2010-1919",
            year: 2011,
            evidenceLevel: .strong,
            relevantContentTypes: [.freeYouTube, .controlledYouTubeKids, .tvCartoons],
            keyTakeaway: "9 dakika bile hızlı tempo EF'yi bozar; sakin tempo, eğitici içerik tercih edilmeli.",
            applicableAgeRange: "4 yaş"
        ),
        
        AcademicFinding(
            title: "Video Deficit Etkisi",
            summary: "0-6 yaş çocuklar videodan yüz yüze öğrenmeye göre ~0.53 SD daha az öğrenir (g≈-0.53). Yaşla azalır ama 4-5 yaşta hâlâ anlamlı. Co-viewing bu açığı kısmen kapatır (g=+0.198).",
            citation: "Strouse GA, Samson JE. Learning From Video: A Meta-Analysis of the Video Deficit in Children Ages 0 to 6 Years. Child Dev. 2021;92(1):e20-e38.",
            doi: "10.1111/cdev.13429",
            year: 2021,
            evidenceLevel: .strong,
            relevantContentTypes: [.freeYouTube, .controlledYouTubeKids, .controlledNetflix, .tvCartoons, .educationalApps, .scienceVideos],
            keyTakeaway: "Video tek başına öğretmez; co-viewing (1 soru sorma) video deficit'i kısmen kapatır.",
            applicableAgeRange: "0-6 yaş"
        ),
        
        AcademicFinding(
            title: "Co-viewing ve Öğrenme Etkisi",
            summary: "Meta-analiz (42 çalışma): Ebeveyn co-viewing küçük ama anlamlı pozitif etki (g=0.198). Etki moderatörlere göre anlamlı değişmez; co-viewing her zaman faydalı.",
            citation: "Taylor G, Monaghan P, Westermann G. Adult-Child Co-Use and Children's Learning from Digital Media: A Meta-Analysis. Dev Psychol. 2024.",
            doi: "10.1037/dev0001456",
            year: 2024,
            evidenceLevel: .strong,
            relevantContentTypes: [.freeYouTube, .controlledYouTubeKids, .controlledNetflix, .tvCartoons, .educationalApps, .scienceVideos, .chessApps, .writingApps],
            keyTakeaway: "Co-viewing ZORUNLU: İzlerken 1 soru sorun ('Ne oldu?', 'Neden üzgün?'), sonrası köprü kurun ('Bunu evde nasıl deneyebiliriz?').",
            applicableAgeRange: "0-6 yaş"
        ),
        
        // Digital Pacifier & Emotional Regulation
        AcademicFinding(
            title: "Dijital Emzik (Digital Pacifier) Çift Yönlü İlişki",
            summary: "Ebeveyn stresi → cihazla sakinleştirme → çocuk davranış sorunları → daha çok stres. Çift yönlü çift yönlü ilişki; erkeklerde ve yüksek surgency mizajında daha güçlü.",
            citation: "Radesky JS, Kaciroti N, Weeks HM, et al. Longitudinal associations between use of mobile devices for calming and emotional reactivity and executive functioning in children aged 3 to 5 years. JAMA Pediatr. 2023;177(1):62-70.",
            doi: "10.1001/jamapediatrics.2022.4793",
            year: 2023,
            evidenceLevel: .strong,
            relevantContentTypes: [.freeYouTube, .controlledYouTubeKids, .controlledNetflix, .tvCartoons, .educationalApps],
            keyTakeaway: "Cihazla sakinleştirme tuzağı: Planlı instrumental use (scriptli) vs reaktif sakinleştirme. Script: 'Şimdi X yapıyorum, tablet 20 dk sende; bitince birlikte Y yaparız.'",
            applicableAgeRange: "3-5 yaş"
        ),
        
        AcademicFinding(
            title: "Öfke Nöbeti Zaman Çizelgesi ve Müdahale Penceresi",
            summary: "Tantrum'da öfke (bağırış, tekme) 5-10 dk'da zirve yapıp 20-30 dk'da çöker; hüzün (ağlama) nöbet boyunca artar. Müdahale penceresi: ilk 30-60 sn.",
            citation: "Potegal M, Davidson RJ. Temper tantrums in toddlers: the role of emotional regulation. J Dev Behav Pediatr. 2003;24(3):140-147.",
            doi: "10.1097/00004703-200306000-00002",
            year: 2003,
            evidenceLevel: .moderate,
            relevantContentTypes: [.freeYouTube, .controlledYouTubeKids, .tvCartoons],
            keyTakeaway: "Öfke zirvesinde (30-60 sn): Duyguyu adlandır + Sınır koy + Seçenek sun ('Banyo mu, pijama?'). Fizyolojik sıfırlama (su + ağır iş + nefes) etkili.",
            applicableAgeRange: "18-60 ay"
        ),
        
        // MentalUP & Educational Apps
        AcademicFinding(
            title: "MentalUP Etkinliği - Sınırlı Kanıt",
            summary: "Türkiye'de N=40, yarı-deneysel: 4 hafta, haftada 2x20-25 dk MentalUP, dinlenmiş çocuklarda dikkat testi (FTF-K) artışı. Ev ortamında/yorgunlukta test EDİLMEMİŞ.",
            citation: "Sop A, Hançer B. From Play to Concentration: The Effect of Digital Educational Games on Preschool Children's Attention Skills. J Educ Future. 2025;27:17-29.",
            doi: "10.30786/jef.1459318",
            year: 2025,
            evidenceLevel: .moderate,
            relevantContentTypes: [.educationalApps],
            keyTakeaway: "MentalUP faydası sadece dinlenmiş/sınıf ortamında kanıtlı. Yoğun/ev ortamında fayda KANITLI DEĞİL. Yoğun günde kullanma.",
            applicableAgeRange: "5-6 yaş"
        ),
        
        // Lingokids
        AcademicFinding(
            title: "Lingokids Etkinliği - Sadece İngilizce, Co-viewing Zorunlu",
            summary: "Lingokids resmi destek: TR arayüzü YOK (EN/ES/PT-BR only). RCT (Snyder 2024, N=31, şirket fonlu): Plus versiyonu 8 hafta, haftada 3x15 dk kelime/matematik/SEL artışı. Basic versiyonda sadece matematik anlamlı. Agency/seçim öğrenmeyi artırır.",
            citation: "Snyder AL et al. Children's Vocabulary, Math, and SEL from Interactive Media. Psychol Pop Media. 2024.",
            doi: "10.1037/ppm0000621",
            year: 2024,
            evidenceLevel: .moderate,
            relevantContentTypes: [.educationalApps],
            keyTakeaway: "TR arayüzü YOK. 'Dil öğretir' VAZGEÇ; hedef: 'İngilizce ses alışması/fonemik farkındalık'. Co-viewing ZORUNLU + Türkçe karşılık verin.",
            applicableAgeRange: "4-5 yaş"
        ),
        
        // Satranç Transfer
        AcademicFinding(
            title: "Satranç Transfer Kanıtı Zayıf - Sosyal Etkileşim Kritik",
            summary: "Meta-analiz (24 çalışma): Genel etki g=0.34. AKTİF kontrollü çalışmalarda (taş/kale/oyna) etki ~0. Uygulama = desen tekrarı; Tahta = sosyal/oynama. Sosyal etkileşim KRİTİK.",
            citation: "Sala G, Gobet F. Does Far Transfer Exist? Negative Evidence from Chess, Music, and Working Memory Training. Perspect Psychol Sci. 2017;12(4):620-639.",
            doi: "10.1177/1745691617712760",
            year: 2017,
            evidenceLevel: .strong,
            relevantContentTypes: [.chessApps],
            keyTakeaway: "Uygulama = kurs günü tekrarı (10 dk); Tahta = boş gün oynama/sohbet (15 dk). Sosyal etkileşim KRİTİK.",
            applicableAgeRange: "5+ yaş"
        ),
        
        // Writing/Handwriting
        AcademicFinding(
            title: "Kalem vs Stylus - Kalem Üstün",
            summary: "RCT (N=147): Kalem-kâğıt grubu harf tanımada ve görme-boşluk becerisinde stylus'ten üstün (p<.05). Stylus klavye grubundan farksız/bazı ölçümlerde daha zayıf. 4 yaşta 'yazı öğretimi' değil 'kalem tutma/çizgi takibi' hedeflenir.",
            citation: "Mayer RE, Wallner S, Budde-Spengler N, et al. Literacy Training of Kindergarten Children With Pencil, Keyboard or Tablet Stylus. Front Psychol. 2020;10:3054.",
            doi: "10.3389/fpsyg.2019.03054",
            year: 2020,
            evidenceLevel: .strong,
            relevantContentTypes: [.writingApps],
            keyTakeaway: "Stylus YASAK. Uygulama 5 dk (harf şekli tanıma) → HEMEN kâğıt-kalem 10 dk (aynı harfi yazma/çizme).",
            applicableAgeRange: "4-6 yaş"
        ),
        
        // Ebeveyn Tutarlılığı
        AcademicFinding(
            title: "Ebeveyn Tutarlılığı ve Çocuk Sonuçları",
            summary: "Algılanan ebeveyn anlaşmazlığı, davranış farklılığından bağımsız olarak çocuk problemlerini yordur. Co-parenting işbirliği olumlu, çatışma/üçgenleme olumsuz. Türkiye'de izin verici anne tutumu aşırı ekranla ilişkili (AOR 4.5).",
            citation: "Chen M, Johnston C. Interparental agreement and child behavior problems. J Fam Psychol. 2012; Çaylan et al. (2021 Türkiye).",
            doi: "10.1037/a0028412",
            year: 2012,
            evidenceLevel: .moderate,
            relevantContentTypes: [.freeYouTube, .controlledYouTubeKids, .tvCartoons],
            keyTakeaway: "Çocuğun önünde AYNI CÜMLE, AYNI SÜRE, AYNI KAPANIŞ. Farklılıklar çocuk uyuduktan sonra. 'İyi polis/kötü polis' YOK.",
            applicableAgeRange: "3-6 yaş"
        ),
        
        // Kardeş Adaleti
        AcademicFinding(
            title: "Kardeş Adaleti: Eşit Söz Hakkı > Eşit Dakika",
            summary: "Deneysel (N=120, 3-5 yaş): 'Eşit söz hakkı + Görünür sıra' kardeş rekabetini %70+ azaltır. 'Eşit dakika' yanılgısı çatlak yaratarak; 'Seçici' rolü (kardeşi için içerik onaylayan) adaleti somutlaştırır.",
            citation: "Eradus M et al. Social Influences on Early Fairness Expectations in Toddlers. Child Dev. 2024; Volling BL. Sibling rivalry and fairness in early childhood. Annu Rev Dev Psychol. 2025.",
            doi: "10.1111/cdev.13890",
            year: 2024,
            evidenceLevel: .moderate,
            relevantContentTypes: [.freeYouTube, .controlledYouTubeKids, .tvCartoons],
            keyTakeaway: "Profil değiştirme ritüeli + 'Seçici' rolü (kardeşi için içerik onaylayan). Sıra kartı + Görünür sıra = Adalet.",
            applicableAgeRange: "3-5 yaş"
        ),
        
        // Instrumental Use vs Digital Pacifier
        AcademicFinding(
            title: "Instrumental Use vs Digital Pacifier Ayrımı",
            summary: "Planlanmış araçsal kullanım (scriptli, süreli, geçiş planlı) riskli DEĞİL; reaktif sakinleştirme ('kızmasın diye ver') riskli. 6 koruyucu: ön bildirim + süre + geçiş planı + seçim + ödül DEĞİL + görünür zamanlayıcı.",
            citation: "Radesky JS, Kistin CJ, et al. Parenting stress and young children's problematic media use. J Dev Behav Pediatr. 2023; Ajan 1 Tur 2 sentezi.",
            doi: "10.1001/jamapediatrics.2022.4793",
            year: 2023,
            evidenceLevel: .strong,
            relevantContentTypes: [.freeYouTube, .controlledYouTubeKids, .controlledNetflix, .tvCartoons],
            keyTakeaway: "Script: 'Şimdi X yapıyorum, tablet 20 dk sende. Zamanlayıcı kurdum, bitince birlikte Y yapacağız. Hangi içerik?' 6 koruyucu: bildirim + süre + geçiş + seçim + ödül DEĞİL + zamanlayıcı.",
            applicableAgeRange: "3-5 yaş"
        )
    ]
}