# İsrafı Önle – Gıda Stok ve İsraf Yönetimi Mobil Uygulaması

## Proje Hakkında

İsrafı Önle, evlerde ve gıda işletmelerinde yaşanan gıda israfını azaltmayı amaçlayan bir mobil uygulama projesidir.

Günlük hayatta satın alınan ürünlerin unutulması, tüketim tarihlerinin takip edilememesi ve stokların düzenli kontrol edilmemesi gıda israfına neden olabilmektedir. Bu projede, kullanıcıların ellerindeki ürünleri kolayca takip edebilmeleri ve ihtiyaçlarına göre tüketim planı oluşturabilmeleri hedeflenmektedir.

Uygulama sayesinde kullanıcılar gıda ürünlerini sisteme ekleyebilecek, stok miktarlarını takip edebilecek ve tüketim tarihi yaklaşan ürünler hakkında bildirim alabilecektir.

## Projenin Amacı

Projenin temel amacı, gıda ürünlerinin daha verimli kullanılmasını sağlamak ve gereksiz ürün kayıplarını azaltmaktır.

Bu doğrultuda:
- Gıda ürünlerinin kolayca sisteme eklenmesi,
- Ürün miktarlarının ve tüketim tarihlerinin takip edilmesi,
- Tarihi yaklaşan ürünler için hatırlatma yapılması,
- Stok durumuna göre tüketim önerileri sunulması,
- Ev kullanıcıları ve gıda işletmeleri için uygun stok yönetimi sağlanması amaçlanmaktadır.

## Uygulamanın Özellikleri

### Bireysel Kullanıcılar
- Kullanıcı kayıt ve giriş işlemleri
- Barkod okutarak ürün ekleme
- Ürün etiketlerini fotoğraftan tanıma (OCR)
- Ürün miktarı ve tarih bilgilerinin kaydedilmesi
- Tüketim tarihi yaklaşan ürünleri görüntüleme
- Hatırlatma bildirimleri
- Mevcut malzemelere göre tarif önerileri
- Alışveriş listesi oluşturma
- Tüketim ve israf geçmişini görüntüleme

### İşletme Yönetimi
- İşletme çalışma alanı oluşturma
- Çalışanları davet etme ve rol tanımlama
- Toplu stok yönetimi
- Farklı teslimat partilerini ayrı ayrı takip etme
- Kilogram, litre ve adet gibi farklı ölçü birimlerini kullanma
- Stok giriş ve çıkışlarını kaydetme
- Fire ve kayıp kayıtları oluşturma
- Kritik stok seviyelerini takip etme
- Stok ve fire raporları görüntüleme
- Fire maliyetlerini hesaplama

## Kullanılan Teknolojiler

| Teknoloji | Kullanım Alanı |
|---|---|
| Flutter | Mobil uygulama geliştirme |
| Dart | Mobil uygulamanın programlama dili |
| Node.js | Backend çalışma ortamı |
| Express.js | Backend API geliştirme |
| PostgreSQL | Veritabanı yönetimi |
| Barkod Okuyucu Kütüphanesi | Ürün barkodlarını okuma |
| OCR | Etiket üzerindeki bilgileri tanıma |
| Mobil Bildirim Altyapısı | Tarih hatırlatmaları ve bildirimler |

## Sistem Nasıl Çalışacak?

1. Kullanıcı uygulamaya giriş yapar.
2. Eklemek istediği ürünün barkodunu okutur veya etiket fotoğrafını yükler.
3. Ürüne ait bilgiler sistem tarafından alınır.
4. Kullanıcı bilgileri kontrol eder ve eksik alanları tamamlar.
5. Ürün, ilgili kullanıcının veya işletmenin stoklarına eklenir.
6. Uygulama stok miktarlarını ve tüketim tarihlerini takip eder.
7. Tarihi yaklaşan ürünler için hatırlatmalar ve tüketim önerileri sunulur.
8. Yapılan tüketim ve fire işlemleri sisteme kaydedilir.

## Projenin Öne Çıkan Yönü

Uygulamanın temel farkı yalnızca ürünlerin tüketim tarihlerini hatırlatmakla sınırlı kalmamasıdır.

Aynı ürünün farklı tarihlerde satın alınmış stokları ayrı ayrı takip edilebilecektir. Sistem, ürünlerin tarihlerini ve miktarlarını birlikte değerlendirerek öncelikle hangi ürünlerin tüketilmesi gerektiğine yönelik öneriler sunmayı hedeflemektedir.

İşletmelerde ise geçmiş fire kayıtları değerlendirilerek ürün kayıplarının azaltılmasına yardımcı olunması amaçlanmaktadır.

## Geliştirme Süreci

Proje aşağıdaki aşamalar doğrultusunda geliştirilecektir:

1. Analiz ve tasarım
2. Flutter mobil uygulama altyapısının oluşturulması
3. Backend ve veritabanı bağlantısının yapılması
4. Kullanıcı işlemlerinin geliştirilmesi
5. Stok yönetimi özelliklerinin eklenmesi
6. Barkod ve OCR entegrasyonu
7. Bildirim ve tüketim önerilerinin geliştirilmesi
8. Test ve değerlendirme

## Proje Ekibi

- **Beyza Akçoban**
- **Eda Bor**

## Proje Bilgisi

**Ders:** Mobil Programlama

**Proje Adı:** İsrafı Önle

**Proje Türü:** Mobil Uygulama

