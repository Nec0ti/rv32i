# rv32i

this is a repo about building rv32i cpu using verilog. i am developing this with my tang nano 9k board.


## Tang Nano 9K
`rv32i.gprj` projesini Gowin'de açın ve Place & Route çalıştırın. Üst modül `tang_nano_9k`; 27 MHz saat, aktif düşük reset düğmesi ve aktif düşük LED'ler `src/tang_nano_9k.cst` içinde tanımlıdır. Zamanlama kısıtı `src/tang_nano_9k.sdc` dosyasındadır.

Kart örneği 0x100-0x13f adreslerinde 64 bayt RAM ve 0x200 adresinde LED yazmacı içerir. LED'ler aktif düşüktür; yazılan 1 ilgili LED'i yakar. `src/tang_nano_9k.v` içinde varsayılan `LED_SHOW=1`, `led_show.S` programına karşılık gelen ROM'u seçer: iki LED'lik desen sağa ve sola kayar. Reset programı yeniden başlatır.

`LED_SHOW=0` ve `CSR_TEST=1` seçilirse `trap_csr_test.S` ROM'u çalışır. İkisi de 0 ise RAM'e 42 yazıp okuyan eski RAM/LED duman testi seçilir; başarı 0x15, hata 0x2a LED desenidir. LED ve CSR test ROM'larının komut sözcükleri elle kodlandı; assembler ile doğrulanmadı.

## Çekirdek ve sınırlar
`top` tek çevrimli çekirdektir; komut ve veri bellekleri dışarıdadır. Veri okuması hizalı 32-bit sözcük, yazması byte-enable sinyalleriyle little-endian yapılır. RAM ve x1-x31 reset ile temizlenmez; kullanılmadan önce yazılmalıdır.

Çekirdek yalnızca makine kipinde çalışır. Geçersiz komut, hizasız hedef veya veri erişimi, veri erişim hatası, ECALL ve EBREAK trap oluşturur; hatalı komutun yan etkileri bastırılır. `halted` çıkışı geriye dönük uyumluluk için tutulur ve 0'dır. FENCE bu tek çekirdekli, beklemesiz bellek modelinde işlem yapmaz.

## Trap ve CSR

CSRRW/CSRRS/CSRRC ve immediate biçimleri ile MRET desteklenir. `mstatus` (MIE/MPIE; MPP=3), `misa` (RV32I), `mie`, `mtvec`, `mscratch`, `mepc`, `mcause`, `mtval`, `mip` ve sıfır dönen kimlik CSR'leri uygulanır. Tanınmayan CSR erişimi ve salt okunur CSR'ye yazma illegal instruction trap üretir. `mtvec` yalnızca direct moddur; reset değeri 0'dır. İşleyici adresi yazılım tarafından ayarlanmalıdır.

Makine external, timer ve software interrupt girişleri `mie` ve `mstatus.MIE` ile etkinleşir. Girişlerin saat alanına senkronlanması entegratörün sorumluluğudur; Tang Nano örneğinde üçü de 0'a bağlıdır. Komut erişim hatası arayüzü ve sayaç CSR'leri yoktur. Tam ayrıcalıklı RISC-V uyumluluğu iddia edilmez.

## Doğrulama ve yükleme

Gowin sentezi ve yerleştirme/yönlendirme başarılıdır. LED gösterisi tasarımında 27 MHz için Fmax 27,427 MHz, en kötü setup slack +0,577 ns ve TNS 0'dır. Bu, işlevsel doğrulama değildir; simülasyon yapılmadı.

Kartta RAM/LED duman testi beklenen 0x15'i gösterdi. CSR duman testi mtvec ve mscratch için CSRRW/CSRRS, ECALL'da mcause/mepc ve mepc güncellemesi ile MRET dönüşünü sınadı; 0x15 PASS gözlendi. IRQ, diğer CSR biçimleri, hata durumları ve tüm RV32I komutları kapsamlı şekilde test edilmedi.

LED gösterisi Gowin Programmer ile embFlash Erase,Program,Verify kullanılarak kalıcı belleğe yüklendi ve doğrulandı. Güç döngüsünden sonra gösterinin otomatik başladığı kullanıcı tarafından doğrulandı. SRAM'e programlama ise geçicidir.
