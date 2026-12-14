# TestCompass

<img src="inst/app/www/testcompass.svg" align="right" width="96" alt="TestCompass logosu" />

[English](README.md)

**TestCompass**, lisans ve yüksek lisans öğrencilerine hipotez testinde adım adım yol gösteren bir R paketidir. Veriyi okur, varsayımları kontrol eder, parametrik ya da nonparametrik testi önerir, testi çalıştırır ve sonucu etki büyüklüğü ve APA biçimli bir cümleyle raporlar. Her adımda bir kararın *neden* verildiğini açıklar. Böylece öğrenci hem mantığı öğrenir hem de tezde veya ödevde kullanabileceği sonuçları alır.

Arayüz ve bütün çıktılar İngilizce (varsayılan) ve Türkçe olarak kullanılabilir.

## Kurulum

```r
# install.packages("remotes")
remotes::install_github("emresaglamci0/Test_Compass")
```

R 4.4.0 veya üstü gerekir.

## Windows kurucusu

Windows'ta R'ı da içeren hazır bir kurucu kullanılabilir; başka bir şey kurmanız gerekmez. `TestCompass-Setup-0.3.exe` dosyasını öğretim üyenizin paylaştığı bağlantıdan (örneğin Google Drive) indirin (Google Drive 100 MB üzeri dosyaları tarayamadığını söylerse "Yine de indir" (Download anyway) düğmesine tıklayın; Edge veya Chrome dosyanın yaygın olarak indirilmediğini söylerse "Sakla" (Keep), sonra "Yine de sakla" (Keep anyway) seçin), çalıştırın (Windows SmartScreen uyarırsa "Ek bilgi", sonra "Yine de çalıştır" (Run anyway)), dili seçin ve programı masaüstü simgesinden açın (ilk açılış 20-30 saniye sürer; tekrar tıklamayın); pencereyi kapatınca program durur. Adım adım notlar (Türkçe ve İngilizce) [`installer/Windows-Kurulum.txt`](installer/Windows-Kurulum.txt) dosyasındadır; Mac kullanıcıları için [`installer/Mac-Kurulum.txt`](installer/Mac-Kurulum.txt).

## Shiny uygulaması

### Yerel proje ve ayrı pencere

Windows'ta proje klasöründeki **TestCompass.vbs** dosyasına çift tıklayın.
Uygulama Edge'in sekmesiz uygulama penceresinde açılır ve önce Türkçe/İngilizce
dil seçimini sorar. R ve Microsoft Edge gerekir. Eksik R paketleri için proje
konsolunda `source("scripts/setup.R")` çalıştırın.

Sol menü analiz akışını gösterir. Üst çubuktan dil ile **Açık**, **Akademik** veya **Koyu** tema seçilebilir.
**Tarayıcıda aç**, veri ve seçimlerin yerel bir kopyasını kaydeder ve tarayıcıda
devam etmek için bir bağlantı gösterir. Bu kopya aktarım anını yansıtır;
iki pencere sonradan birbirleriyle canlı eşitlenmez. Kaydedilen oturumlar
`inst/app/shiny_bookmarks/` altında tutulur ve paket derlemesine dahil edilmez.

Pencereyi kapatmak sunucuyu kapatmaz; bu, tarayıcıda analize devam etmenizi sağlar.
İşiniz bitince PowerShell'de `./scripts/stop-desktop.ps1` çalıştırabilirsiniz.
RStudio'da `testcompass.Rproj` dosyasını açıp `app.R` üzerinden Run App veya `shiny::runApp(".")` kullanılabilir.
Kurulu paketle `run_app()` Windows'ta ayrı pencereyi tercih eder;
`run_app(desktop = FALSE)` doğrudan tarayıcı açar.

### Raporlar ve görseller

Sonuç ekranındaki **Word raporunu indir**; araştırma tasarımını, seçilen
değişkenleri, normallik tablolarını ve açıklamalarını, uygulandığında Levene
testini, kullanıcı kararını, test gerekçelerini, sonuçları, etki büyüklüğünü,
post-hoc karşılaştırmaları ve görselleri `.docx` olarak üretir.
Tablolarda APA 7 düzeni esas alınır: kalın tablo numarası, italik başlık,
dikey çizgisiz beyaz tablo, gerekli yatay çizgiler ve açıklayıcı notlar.
Biçim referansı: [APA Style tablolar ve şekiller](https://apastyle.apa.org/style-grammar-guidelines/tables-figures).

Varsayımlar ekranında **Renkli / Siyah beyaz** seçimi hem indirilen PNG'lere
hem Word'e eklenen şekillere uygulanır. Histogram ve sonuç dağılım grafikleri
ayrı PNG olarak **300 dpi** ile indirilir. Ekran teması çıktıdaki beyaz zemini
değiştirmez. Denemek için ilk ekranda **Örnek veriyle dene** kullanılabilir
(PlantGrowth: üç bağımsız grup; sayısal değişken `weight`, grup `group`).

Geliştirme kontrolü: `source("scripts/check.R")`. Word üretimi, iki dilde rapor
içeriği, PNG çözünürlük metadatası ve eşleştirilmiş analizlerde çıkarılan satır
sayısı test edilir. Otomatik DOCX sayfa render kontrolü bu ortamda paketli
LibreOffice bulunmadığı için tamamlanamadı; farklı Word sürümlerindeki sayfa
kırılımları ayrıca gözden geçirilmelidir.

```r
testcompass::run_app(lang = "tr") # Türkçe
testcompass::run_app()            # İngilizce
```

Uygulama dört adımlı bir sihirbazdır:

1. **Veri:** Excel (.xlsx/.xls), CSV, SPSS (.sav) ya da .dat dosyası yüklersiniz. Satırlar gözlemler, sütunlar değişkenlerdir. Ayırıcı, ondalık işareti ve karakter kodlaması otomatik algılanır. Buna Türkçe Excel'in kaydettiği CSV dosyaları da dahildir. SPSS değer etiketleri korunur.
2. **Tasarım:** Tek örneklem, iki örneklem ya da üç ve daha fazla örneklem seçersiniz. Gözlemlerin bağımsız olup olmadığını ve ölçümlerin eşleştirilmiş mi bağımsız mı olduğunu siz yanıtlarsınız.
3. **Varsayımlar:** Normallik değerlendirilir ve isteğe bağlı normal eğriyle birlikte histogram çizilir. Bağımsız gruplarda Levene testi de çalışır ve bir öneri sunar, ama varyansların eşitliği konusunda son kararı siz verirsiniz.
4. **Sonuç:** Önerilen test ve gerekçeleri, test istatistiği, p değeri, etki büyüklüğü, post-hoc karşılaştırmalar, APA cümlesi ve sade bir açıklama gösterilir.


## İlişki analizleri

Araştırma tasarımı ekranından **Ki-kare bağımsızlık testi** seçip iki kategorik değişken belirtin. Çıktıda çapraz tablo ve Cramér V etki büyüklüğü yer alır. Beklenen frekanslar düşükse p değeri Monte Carlo ile hesaplanır. Genel sonuç anlamlıysa kategori birleşimleri Fisher'ın kesin testiyle ve Holm düzeltmesiyle incelenir. Tablo, hangi birleşimlerin beklenenden daha sık veya daha seyrek görüldüğünü gösterir.

İki sayısal veya sıralı değişken için **Korelasyon** seçin. Otomatik mod, iki sayısal dağılım da ±1 kuralını sağladığında Pearson'ı, diğer durumlarda Spearman'ı önerir. Serpme grafiğinden ilişkinin biçimini ve aykırı gözlemleri inceleyebilir, yöntemi kendiniz de seçebilirsiniz. Her iki analizde Word raporu ve PNG grafiği indirilebilir.

Sayısal bir sonuç değişkeni ve bir veya daha fazla sayısal yordayıcı için **Regresyon** (basit veya çoklu doğrusal regresyon) seçin. Doğrusallığın (RESET testi ve artık grafiği), hataların bağımsızlığının (Durbin-Watson, önerilen aralık 1,5-2,5), varyansların eşitliğinin (Breusch-Pagan) ve çoklu regresyonda çoklu doğrusal bağlantının (VIF < 10) sağlanıp sağlanmadığına siz karar verirsiniz. Artıkların normalliği ±1 kuralıyla otomatik denetlenir. Varsayımlardan biri sağlanmıyorsa analiz durur. Raporda katsayılar, R² ve düzeltilmiş R² ile etki büyüklüğü olarak Cohen f² yer alır.

R konsolundan `run_chisq(x, y, lang = "tr")`, `run_correlation(x, y, lang = "tr")` veya `run_regression()` kullanabilirsiniz.

## Kararlar nasıl veriliyor

**Normallik.** Çarpıklık ve basıklık (fazla basıklık) değerlerinin ikisi de **±1** aralığındaysa veri normal kabul edilir. Uygulama ayrıca Shapiro-Wilk, Kolmogorov-Smirnov ve Lilliefors testlerini, örneklem büyüklüğüne göre değişen notlarla birlikte raporlar. Bir test ±1 kuralıyla çeliştiğinde bunun neden olabileceğini açıklar. Normallik şu şekilde kontrol edilir:

- bağımsız gruplarda her grup için ayrı ayrı;
- eşleştirilmiş veride farklar üzerinde;
- tekrarlı ölçümlerde her ölçüm için ayrı ayrı.

**Bağımsızlık.** Gözlemlerin bağımsız olmadığını yanıtlarsanız analiz durur ve uygulama nedenini açıklar.

**Test haritası**

| Durum | Parametrik | Nonparametrik | Post-hoc |
|---|---|---|---|
| Tek örneklem (μ₀ ile) | Tek örneklem t | Wilcoxon işaretli sıralar | — |
| İki bağımsız grup | Student t / Welch t | Mann-Whitney U | — |
| İki eşleştirilmiş ölçüm | Eşleştirilmiş t | Wilcoxon işaretli sıralar | — |
| 3+ bağımsız grup | ANOVA / Welch ANOVA | Kruskal-Wallis | Tukey / Games-Howell; Dunn (Holm) |
| 3+ tekrarlı ölçüm | Tekrarlı ölçümler ANOVA (gerekirse Greenhouse-Geisser) | Friedman | Bonferroni ikili karşılaştırma |

Etki büyüklükleri Cohen's d, r, η², ε², kısmi η² ve Kendall's W'dir. Post-hoc testler yalnızca genel test anlamlı olduğunda çalışır. Bütün sayılar R'ın varsayılan ayarlarına göre hesaplanır.

## Konsoldan kullanım

Her adım aynı zamanda sade bir R fonksiyonudur. Bu, tez için tekrarlanabilir scriptler yazmayı kolaylaştırır:

```r
library(testcompass)

d   <- PlantGrowth                      # ya da read_data("veri.xlsx")
nrm <- check_normality(d$weight, d$group, lang = "tr")
lev <- check_variance(d$weight, d$group, lang = "tr")
s   <- suggest_test("k", independent_obs = TRUE, paired = FALSE,
                    normality = nrm, equal_var = lev$equal_suggested, lang = "tr")
s$test                                  # "anova"
r   <- run_test(s$test, y = d$weight, group = d$group, lang = "tr")
r$apa                                   # "F(2, 27) = 4,85, p = 0,016, η² = 0,26"
```

Türkçe çıktı için fonksiyonlara `lang = "tr"` verin.

## Lisans

MIT © Emre Sağlamcı
