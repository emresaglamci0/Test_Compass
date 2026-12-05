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

## Shiny uygulaması

```r
testcompass::run_app(lang = "tr") # Türkçe
testcompass::run_app()            # İngilizce
```

İlk açılışta dil seçimi sorulur. Windows'ta uygulama ayrı bir Edge penceresinde açılır. Sol menü analiz adımlarını izler. Üst araç çubuğundan dili değiştirebilir, Açık, Akademik ve Koyu temalar arasında geçiş yapabilirsiniz. **Demo veri** butonu, denemek için örnek bir veri seti (PlantGrowth) yükler. **Hakkında** sayfasında geliştiriciler, sürüm bilgisi ve atıf biçimi yer alır.

Uygulama dört adımlı bir sihirbazdır:

1. **Veri:** Excel (.xlsx/.xls), CSV, SPSS (.sav) ya da .dat dosyası yüklersiniz. Satırlar gözlemler, sütunlar değişkenlerdir. Ayırıcı, ondalık işareti ve karakter kodlaması otomatik algılanır. Buna Türkçe Excel'in kaydettiği CSV dosyaları da dahildir. SPSS değer etiketleri korunur.
2. **Tasarım:** Tek örneklem, iki örneklem ya da üç ve daha fazla örneklem seçersiniz. Gözlemlerin bağımsız olup olmadığını ve ölçümlerin eşleştirilmiş mi bağımsız mı olduğunu siz yanıtlarsınız.
3. **Varsayımlar:** Normallik değerlendirilir ve isteğe bağlı normal eğriyle birlikte histogram çizilir. Bağımsız gruplarda Levene testi de çalışır ve bir öneri sunar, ama varyansların eşitliği konusunda son kararı siz verirsiniz.
4. **Sonuç:** Önerilen test ve gerekçeleri, test istatistiği, p değeri, etki büyüklüğü, post-hoc karşılaştırmalar, APA cümlesi ve sade bir açıklama gösterilir. Sonuçlar APA 7 biçiminde bir Word raporu (.docx) olarak, grafikler 300 dpi renkli ya da siyah-beyaz PNG olarak indirilebilir.

## İlişki analizleri

Tasarım ekranında **Ki-kare bağımsızlık testi**ni seçip iki kategorik değişken belirleyin. Rapor gözlenen frekansları ve Cramér's V etki büyüklüğünü içerir. Beklenen frekanslar küçük olduğunda p değeri Monte Carlo yöntemiyle hesaplanır. Genel sonuç anlamlıysa, kategori karşılaştırmaları hangi birleşimlerin beklenenden daha sık ya da daha seyrek gözlendiğini Holm düzeltmeli Fisher kesin testleriyle gösterir.

İki sayısal ya da sıralı değişken için **Korelasyon**u seçin. Otomatik seçimde iki sayısal değişken de ±1 kuralını sağlıyorsa Pearson, sağlamıyorsa Spearman önerilir. İlişkinin biçimini ve uç değerleri saçılım grafiğinden kontrol edin. Yöntemi elle de seçebilirsiniz. Her iki analiz de Word raporu ve PNG grafik desteği sunar.

R konsolundan `run_chisq(x, y)` ya da `run_correlation(x, y)` kullanın.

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
