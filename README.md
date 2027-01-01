# rv32i

this is a repo about building rv32i cpu using verilog. i am developing this with my tang nano 9k board.


## Tang Nano 9K
`rv32i.gprj` projesini Gowin'de açın ve Place & Route çalıştırın. Üst modül `tang_nano_9k`; 27 MHz saat, aktif düşük reset düğmesi ve aktif düşük LED'ler `src/tang_nano_9k.cst` içinde tanımlıdır. Zamanlama kısıtı `src/tang_nano_9k.sdc` dosyasındadır.

Kart örneği 0x100-0x13f adreslerinde 64 bayt RAM ve 0x200 adresinde LED yazmacı içerir. ROM programı RAM'e 42 yazar, geri okur ve karşılaştırır. Başarılıysa LED değeri 0x15, başarısızsa 0x2a olur. LED'ler aktif düşüktür; bit 1 ilgili LED'i yakar. Reset testi yeniden başlatır.

## Çekirdek ve sınırlar
`top` tek çevrimli çekirdektir; komut ve veri bellekleri dışarıdadır. Veri okuması hizalı 32-bit sözcük, yazması byte-enable sinyalleriyle little-endian yapılır. RAM ve x1-x31 reset ile temizlenmez; kullanılmadan önce yazılmalıdır.

Çekirdek yalnızca makine kipinde çalışır. Geçersiz komut, hizasız hedef veya veri erişimi, veri erişim hatası, ECALL ve EBREAK trap oluşturur; hatalı komutun yan etkileri bastırılır. `halted` çıkışı geriye dönük uyumluluk için tutulur ve 0'dır. FENCE bu tek çekirdekli, beklemesiz bellek modelinde işlem yapmaz.

## Trap ve CSR

CSRRW/CSRRS/CSRRC ve immediate biçimleri ile MRET desteklenir. `mstatus` (MIE/MPIE; MPP=3), `misa` (RV32I), `mie`, `mtvec`, `mscratch`, `mepc`, `mcause`, `mtval`, `mip` ve sıfır dönen kimlik CSR'leri uygulanır. Tanınmayan CSR erişimi ve salt okunur CSR'ye yazma illegal instruction trap üretir. `mtvec` yalnızca direct moddur; reset değeri 0'dır. İşleyici adresi yazılım tarafından ayarlanmalıdır.

Makine external, timer ve software interrupt girişleri `mie` ve `mstatus.MIE` ile etkinleşir. Girişlerin saat alanına senkronlanması entegratörün sorumluluğudur; Tang Nano örneğinde üçü de 0'a bağlıdır. Komut erişim hatası arayüzü ve sayaç CSR'leri yoktur. Tam ayrıcalıklı RISC-V uyumluluğu iddia edilmez.

Gowin sentezi ve yerleştirme/yönlendirme donanım davranışını kanıtlamaz. Simülasyon yapılmadı; kart ROM örneği RAM/LED yolunu sınar, trap/CSR işlevlerini doğrulamaz.