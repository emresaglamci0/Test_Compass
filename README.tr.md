# testcompass

[English](README.md)

**testcompass**, lisans ve yüksek lisans öğrencilerine hipotez testinde adım adım yol gösteren bir R paketidir. Veriyi okur, varsayımları kontrol eder, parametrik ya da nonparametrik testi önerir, testi çalıştırır ve sonucu etki büyüklüğü ve APA biçimli bir cümleyle raporlar. Her adımda bir kararın *neden* verildiğini açıklar. Böylece öğrenci hem mantığı öğrenir hem de tezde veya ödevde kullanabileceği sonuçları alır.

Arayüz ve bütün çıktılar İngilizce (varsayılan) ve Türkçe olarak kullanılabilir.

## Kurulum

```r
# install.packages("remotes")
remotes::install_github("<github-kullanici>/testcompass")
```

R 4.4.0 veya üstü gerekir.

## Shiny uygulaması

```r
testcompass::run_app(lang = "tr") # Türkçe
testcompass::run_app()            # İngilizce
```

Uygulama dört adımlı bir sihirbazdır:

1. **Veri:** Excel (.xlsx/.xls), CSV, SPSS (.sav) ya da .dat dosyası yüklersiniz. Satırlar gözlemler, sütunlar değişkenlerdir. Ayırıcı, ondalık işareti ve karakter kodlaması otomatik algılanır. Buna Türkçe Excel'in kaydettiği CSV dosyaları da dahildir. SPSS değer etiketleri korunur.
2. **Tasarım:** Tek örneklem, iki örneklem ya da üç ve daha fazla örneklem seçersiniz. Gözlemlerin bağımsız olup olmadığını ve ölçümlerin eşleştirilmiş mi bağımsız mı olduğunu siz yanıtlarsınız.
3. **Varsayımlar:** Normallik değerlendirilir ve isteğe bağlı normal eğriyle birlikte histogram çizilir. Bağımsız gruplarda Levene testi de çalışır ve bir öneri sunar, ama varyansların eşitliği konusunda son kararı siz verirsiniz.
4. **Sonuç:** Önerilen test ve gerekçeleri, test istatistiği, p değeri, etki büyüklüğü, post-hoc karşılaştırmalar, APA cümlesi ve sade bir açıklama gösterilir.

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
