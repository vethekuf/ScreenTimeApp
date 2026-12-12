import SwiftUI

/// Başlık + paragraflardan oluşan sade metin sayfası
struct LegalTextView: View {
    let title: String
    let updated: String
    let intro: String
    let sections: [(String, String)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(intro)
                    .font(.body)
                Text("Son güncelleme: \(updated)")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                ForEach(Array(sections.enumerated()), id: \.offset) { index, item in
                    VStack(alignment: .leading, spacing: 6) {
                        Text("\(index + 1). \(item.0)")
                            .font(.headline)
                        Text(LocalizedStringKey(item.1))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                Divider()
                AppSignature()
            }
            .padding()
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct PrivacyPolicyView: View {
    var body: some View {
        LegalTextView(
            title: "Gizlilik Politikası",
            updated: "Aralık 2026",
            intro: "ScreenTime Analiz, ailenizin bilgilerini yalnızca sizin cihazınızda saklayacak şekilde tasarlanmıştır. Bu metin hangi bilgilerin nasıl işlendiğini açıklar.",
            sections: [
                ("Toplanan bilgiler",
                 "Uygulamaya yalnızca sizin girdiğiniz bilgiler kaydedilir: çocuk profili (ad, doğum tarihi, uyku saatleri, günlük limit), izleme kayıtları, kurs programı, notlar ve uygulama ayarları."),
                ("Bilgilerin saklandığı yer",
                 "Tüm bilgiler **yalnızca bu cihazda** saklanır. Uygulamanın bir sunucusu yoktur; hesap açmanız gerekmez ve bilgileriniz geliştiriciye veya üçüncü kişilere **gönderilmez**."),
                ("Reklam ve takip",
                 "Uygulamada **reklam, analiz aracı veya kullanıcı takibi bulunmaz**. Kişisel bilgileriniz pazarlama amacıyla kullanılmaz veya satılmaz."),
                ("Bildirimler",
                 "Günlük özet ve hatırlatma bildirimleri cihazınızda yerel olarak oluşturulur. Bildirim izni dilediğiniz zaman iPhone Ayarları'ndan kapatılabilir."),
                ("Dışa aktarma ve paylaşım",
                 "“Verileri Dışa Aktar” veya rapor paylaşma özelliğini kullandığınızda oluşturulan dosya, **yalnızca sizin seçtiğiniz** uygulama veya kişiyle paylaşılır. Paylaşılan dosyanın sonraki kullanımı ilgili hizmetin kurallarına tabidir."),
                ("Yedekleme",
                 "Cihazınızın iCloud veya bilgisayar yedeklemesi açıksa, uygulama bilgileri de cihaz yedeğinin bir parçası olarak Apple'ın koşullarına göre yedeklenebilir."),
                ("Bilgilerin silinmesi",
                 "Ayarlar › Veri Yönetimi › **Tüm Verileri Temizle** ile profilleri, kayıtları, raporları, ayarları ve dışa aktarılmış geçici dosyaları bu cihazdan kalıcı olarak silebilirsiniz. Uygulamayı cihazdan kaldırmak da uygulama verilerini siler. Daha önce aldığınız cihaz yedeklerinde veya paylaştığınız dosyalarda kalan kopyalar bu işlemle silinmez."),
                ("Çocukların gizliliği",
                 "Uygulama ebeveynler tarafından kullanılmak üzere tasarlanmıştır. Çocuklara ait bilgiler ebeveynin cihazında tutulur; yalnızca siz dışa aktarma veya paylaşma özelliğini kullanırsanız, sizin seçtiğiniz yere gönderilir."),
                ("Yasal dayanak",
                 "Bilgiler ebeveynin kendi cihazında ve kendi kontrolünde işlendiğinden, 6698 sayılı **Kişisel Verilerin Korunması Kanunu** kapsamında geliştiriciye herhangi bir veri aktarımı yapılmaz."),
                ("Değişiklikler",
                 "Bu politika güncellenirse, güncel metin uygulama içinde bu sayfada yayımlanır."),
                ("İletişim",
                 "Gizlilikle ilgili sorularınız için App Store'daki uygulama sayfasında yer alan geliştirici iletişim bilgilerini kullanabilirsiniz."),
            ]
        )
    }
}

struct TermsOfUseView: View {
    var body: some View {
        LegalTextView(
            title: "Kullanım Şartları",
            updated: "Aralık 2026",
            intro: "ScreenTime Analiz'i kullanarak aşağıdaki şartları kabul etmiş olursunuz.",
            sections: [
                ("Uygulamanın amacı",
                 "Uygulama, ebeveynlerin çocuklarının ekran kullanımını kaydetmesine ve bilimsel kaynaklara dayalı genel bilgilerle değerlendirmesine yardımcı olan bir **bilgilendirme ve takip aracıdır**."),
                ("Tıbbi tavsiye değildir",
                 "Uygulamadaki bilgiler, ipuçları ve raporlar **tıbbi, psikolojik veya eğitimsel tanı ve tedavi yerine geçmez**. Çocuğunuzun gelişimi, uykusu veya davranışlarıyla ilgili kaygılarınız için çocuk doktorunuza veya bir uzmana danışın."),
                ("Acil durumlar",
                 "Acil bir sağlık durumunda uygulamaya güvenmeyin; **112 Acil Çağrı Merkezi**'ni arayın."),
                ("Bilimsel içerik ve sınırları",
                 "İpuçları hakemli bilimsel yayınlara ve resmî kılavuzlara dayanır. Bulguların çoğu **genel eğilimleri** gösterir; her çocuk için aynı sonucu öngörmez. Gözlemsel çalışmalar ilişki gösterir, kesin neden-sonuç kanıtlamaz."),
                ("Raporların doğruluğu",
                 "Raporlar, uygulamaya sizin girdiğiniz kayıtlardan hesaplanır. Eksik veya hatalı kayıtlar sonuçları etkileyebilir."),
                ("Kullanıcı sorumluluğu",
                 "Cihazınızın güvenliği, ekran kilidi ve yedekleri sizin sorumluluğunuzdadır. Uygulama içindeki öneriler, ailenizin koşullarına göre sizin değerlendirmenizle uygulanmalıdır."),
                ("Markalar",
                 "Uygulamada adı geçen ürün, platform ve kurum adları (ör. YouTube, Netflix, Apple, Google, TRT) ilgili sahiplerinin markalarıdır; yalnızca tanımlama amacıyla anılır ve herhangi bir iş birliği veya onay anlamına gelmez."),
                ("Sorumluluğun sınırı",
                 "Uygulama “olduğu gibi” sunulur. Yürürlükteki mevzuatın izin verdiği ölçüde, uygulamanın kullanımından doğabilecek dolaylı zararlardan geliştirici sorumlu tutulamaz."),
                ("Fikrî mülkiyet",
                 "Uygulamanın tasarımı, metinleri ve yazılımı geliştiriciye aittir. Kaynak gösterilen bilimsel çalışmaların hakları yazarlarına ve yayıncılarına aittir."),
                ("Uygulanacak hukuk",
                 "Bu şartlar Türkiye Cumhuriyeti hukukuna tabidir."),
            ]
        )
    }
}

// MARK: - Akademik Kaynaklar
struct AcademicSource: Identifiable {
    let id = UUID()
    let citation: String
    let note: String
    let doi: String?
}

struct AcademicSourcesView: View {
    private let guidelines: [AcademicSource] = [
        AcademicSource(citation: "American Academy of Pediatrics, Council on Communications and Media (2016). Media and Young Minds. Pediatrics, 138(5), e20162591.",
                       note: "2-5 yaş için günde en fazla 1 saat kaliteli içerik, birlikte izleme, ekransız alanlar.", doi: "10.1542/peds.2016-2591"),
        AcademicSource(citation: "Dünya Sağlık Örgütü (2019). 5 Yaş Altı Çocuklarda Fiziksel Aktivite, Hareketsiz Davranış ve Uyku Kılavuzu.",
                       note: "2-4 yaş için günde en fazla 1 saat ekran (daha azı daha iyi); 3-4 yaş için günde en az 180 dk hareket ve 10-13 saat uyku. 2 yaş altında ekran önerilmez.", doi: nil),
        AcademicSource(citation: "Canadian Paediatric Society, Digital Health Task Force (2017). Screen time and young children. Paediatrics & Child Health, 22(8).",
                       note: "Ekranı en aza indirme, bilinçli kullanım ve ebeveynin örnek olması.", doi: "10.1093/pch/pxx123"),
        AcademicSource(citation: "Paruthi S. ve ark. (2016). Recommended Amount of Sleep for Pediatric Populations. Journal of Clinical Sleep Medicine, 12(6), 785-786.",
                       note: "Yaşa göre önerilen uyku süreleri.", doi: "10.5664/jcsm.5866"),
        AcademicSource(citation: "T.C. Sağlık Bakanlığı Halk Sağlığı Genel Müdürlüğü ve T.C. Millî Eğitim Bakanlığı; çocuk ve ekran kullanımı üzerine aile rehberleri.",
                       note: "Türkiye'deki ailelere yönelik resmî bilgilendirme kaynakları.", doi: nil),
    ]

    private let studies: [AcademicSource] = [
        AcademicSource(citation: "Madigan S. ve ark. (2020). Associations Between Screen Use and Child Language Skills. JAMA Pediatrics, 174(7), 665-675.",
                       note: "42 çalışmanın meta-analizi: fazla ve erken ekran ↔ zayıf dil; birlikte izleme ve eğitici içerik ↔ daha iyi dil.", doi: "10.1001/jamapediatrics.2020.0327"),
        AcademicSource(citation: "Madigan S. ve ark. (2019). Association Between Screen Time and Children's Performance on a Developmental Screening Test. JAMA Pediatrics, 173(3), 244-250.",
                       note: "Erken ekran süresi sonraki gelişim tarama puanlarını öngördü.", doi: "10.1001/jamapediatrics.2018.5056"),
        AcademicSource(citation: "Lillard A.S., Peterson J. (2011). The Immediate Impact of Different Types of Television on Young Children's Executive Function. Pediatrics, 128(4), 644-649.",
                       note: "Hızlı tempolu çizgi film sonrası öz denetimde anlık düşüş.", doi: "10.1542/peds.2010-1919"),
        AcademicSource(citation: "Strouse G.A., Samson J.E. (2021). Learning From Video: A Meta-Analysis of the Video Deficit in Children Ages 0 to 6 Years. Child Development, 92(1), e20-e38.",
                       note: "Küçük çocuklar videodan canlı etkileşime göre daha az öğrenir.", doi: "10.1111/cdev.13429"),
        AcademicSource(citation: "Radesky J.S. ve ark. (2023). Longitudinal Associations Between Use of Mobile Devices for Calming and Emotional Reactivity and Executive Functioning in Children Aged 3 to 5 Years. JAMA Pediatrics, 177(1), 62-70.",
                       note: "Sakinleştirmek için cihaz kullanımı ↔ artan duygusal tepkisellik.", doi: "10.1001/jamapediatrics.2022.4793"),
        AcademicSource(citation: "Hartstein L.E. ve ark. (2022). High sensitivity of melatonin suppression response to evening light in preschool-aged children. Journal of Pineal Research, 72(2), e12780.",
                       note: "Okul öncesi çocuklarda akşam ışığına yüksek melatonin duyarlılığı.", doi: "10.1111/jpi.12780"),
        AcademicSource(citation: "Mindell J.A. ve ark. (2015). Bedtime Routines for Young Children: A Dose-Dependent Association with Sleep Outcomes. Sleep, 38(5), 717-722.",
                       note: "Düzenli yatma rutini ↔ daha iyi uyku.", doi: "10.5665/sleep.4662"),
        AcademicSource(citation: "Christakis D.A. ve ark. (2013). Modifying Media Content for Preschool Children: A Randomized Controlled Trial. Pediatrics, 131(3), 431-438.",
                       note: "İçerik değişikliği ile sosyal-duygusal davranışta iyileşme.", doi: "10.1542/peds.2012-1493"),
        AcademicSource(citation: "Kirkorian H.L. ve ark. (2009). The Impact of Background Television on Parent-Child Interaction. Child Development, 80(5), 1350-1359.",
                       note: "Arka planda açık TV, ebeveynin çocukla konuşmasını ve etkileşimini azalttı.", doi: "10.1111/j.1467-8624.2009.01337.x"),
        AcademicSource(citation: "Schmidt M.E., Pempek T.A., Kirkorian H.L., Lund A.F. ve Anderson D.R. (2008). The Effects of Background Television on the Toy Play Behavior of Very Young Children. Child Development, 79(4), 1137-1151.",
                       note: "Arka planda açık TV, küçük çocukların oyun sürelerini ve odaklanmasını azalttı.", doi: "10.1111/j.1467-8624.2008.01180.x"),
        AcademicSource(citation: "He M. ve ark. (2015). Effect of Time Spent Outdoors at School on the Development of Myopia Among Children in China. JAMA, 314(11), 1142-1148.",
                       note: "Açık havada geçirilen zaman miyopi gelişimini azalttı.", doi: "10.1001/jama.2015.10803"),
        AcademicSource(citation: "Mayer C. ve ark. (2020). Literacy Training of Kindergarten Children With Pencil, Keyboard or Tablet Stylus. Frontiers in Psychology, 10, 3054.",
                       note: "Elle yazma, klavyeye göre harf öğrenmeyi daha iyi destekledi.", doi: "10.3389/fpsyg.2019.03054"),
        AcademicSource(citation: "Potegal M., Davidson R.J. (2003). Temper Tantrums in Young Children: 1. Behavioral Composition. Journal of Developmental & Behavioral Pediatrics, 24(3), 140-147.",
                       note: "Öfke nöbetlerinin süresi ve yapısı.", doi: nil),
        AcademicSource(citation: "Hirsh-Pasek K. ve ark. (2015). Putting Education in “Educational” Apps: Lessons From the Science of Learning. Psychological Science in the Public Interest, 16(1), 3-34.",
                       note: "Eğitici uygulama seçiminde dört ilke.", doi: "10.1177/1529100615569721"),
    ]

    /// activities_tr.json > kaynaklar (künyeye göre sıralı)
    private var catalogSources: [CatalogSource] {
        ContentCatalog.shared.sources.sorted { $0.kunye < $1.kunye }
    }

    var body: some View {
        List {
            Section {
                Text("Uygulamadaki öneriler ve ipuçları aşağıdaki resmî kılavuzlara ve hakemli bilimsel yayınlara dayanır. Her ipucunun altında kendi kaynağı ayrıca gösterilir.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Section("Resmî Kılavuzlar") {
                ForEach(guidelines) { SourceRow(source: $0) }
            }
            Section("Öne Çıkan Bilimsel Çalışmalar") {
                ForEach(studies) { SourceRow(source: $0) }
            }
            if !catalogSources.isEmpty {
                Section {
                    ForEach(catalogSources) { CatalogSourceRow(source: $0) }
                } header: {
                    Text("Ekransız Etkinlikler ve Aile Planı")
                } footer: {
                    Text("Etkinlik kazanım notları, gelişim alanı önerileri ve aile medya planı kuralları bu kaynaklara dayanır.")
                }
            }
            Section {
                ForEach(EvidenceTier.allCases, id: \.self) { tier in
                    VStack(alignment: .leading, spacing: 4) {
                        EvidenceBadge(tier: tier)
                        Text(tier.explanation)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 2)
                    .accessibilityElement(children: .combine)
                }
            } header: {
                Text("Kanıt Etiketleri")
            } footer: {
                Text("Her ipucu ve önerinin yanında bu üç etiketten biri gösterilir. Araştırmaların çoğu ilişki gösterir; her çocukta aynı sonucu beklemek doğru değildir. Bilgiler genel bilgilendirme amaçlıdır, tıbbi tavsiye yerine geçmez.")
            }
        }
        .navigationTitle("Akademik Kaynaklar")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct SourceRow: View {
    let source: AcademicSource

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(source.citation)
                .font(.subheadline)
                .textSelection(.enabled)
            Text(source.note)
                .font(.caption)
                .foregroundStyle(.secondary)
            if let doi = source.doi, let url = URL(string: "https://doi.org/\(doi)") {
                Link(destination: url) {
                    Label("doi.org/\(doi)", systemImage: "arrow.up.right.square")
                        .font(.caption)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

private struct CatalogSourceRow: View {
    let source: CatalogSource

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(source.kunye)
                .font(.subheadline)
                .textSelection(.enabled)
            if let url = source.doiURL, let doi = source.doi {
                Link(destination: url) {
                    Label("doi.org/" + doi, systemImage: "arrow.up.right.square")
                        .font(.caption)
                }
            } else if let link = source.url, let url = URL(string: link), url.scheme == "https" {
                Link(destination: url) {
                    Label("Kaynağı aç", systemImage: "arrow.up.right.square")
                        .font(.caption)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

/// Ayarlar sayfasının ve yasal metinlerin altındaki geliştirici imzası
struct AppSignature: View {
    private var version: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(v) (\(b))"
    }

    var body: some View {
        VStack(spacing: 4) {
            Text("ScreenTime Analiz · Sürüm \(version)")
            Text("Developed by UF")
                .fontWeight(.semibold)
            Text("© 2026 UF. All rights reserved.")
        }
        .font(.caption2)
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity)
        .multilineTextAlignment(.center)
    }
}
