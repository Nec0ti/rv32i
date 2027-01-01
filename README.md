# rv32i

this is a repo about building rv32i cpu using verilog. i am developing this with my tang nano 9k board.


## Tang Nano 9K
`rv32i.gprj` projesini Gowin'de açın ve Place & Route çalıştırın. Üst modül `tang_nano_9k`; 27 MHz saat, aktif düşük reset düğmesi ve aktif düşük LED'ler `src/tang_nano_9k.cst` içinde tanımlıdır. Zamanlama kısıtı `src/tang_nano_9k.sdc` dosyasındadır.

Kart örneği 0x100-0x13f adreslerinde 64 bayt RAM ve 0x200 adresinde LED yazmacı içerir. ROM programı RAM'e 42 yazar, geri okur ve karşılaştırır. Başarılıysa LED değeri 0x15, başarısızsa 0x2a olur. LED'ler aktif düşüktür; bit 1 ilgili LED'i yakar. Reset testi yeniden başlatır.

## Çekirdek ve sınırlar
`top` tek çevrimli çekirdektir; komut ve veri bellekleri dışarıdadır. Veri okuması hizalı 32-bit sözcük, yazması byte-enable sinyalleriyle little-endian yapılır. RAM ve x1-x31 reset ile temizlenmez; kullanılmadan önce yazılmalıdır.

Geçersiz komut, hizasız erişim veya veri hatası PC'yi durdurur ve `halted` sinyalini yükseltir. ECALL/EBREAK dahil SYSTEM komutları da durdurur; trap/CSR/interrupt altyapısı yoktur. FENCE bu tek çekirdekli, beklemesiz bellek modelinde işlem yapmaz. Tam ayrıcalıklı RISC-V sistem uyumluluğu iddia edilmez.

Gowin sentezi ve yerleştirme/yönlendirme donanım davranışını kanıtlamaz. Simülasyon yapılmadı; LED programı kart üzerinde ayrıca doğrulanmalıdır.