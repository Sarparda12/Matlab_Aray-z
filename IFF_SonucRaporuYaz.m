function IFF_SonucRaporuYaz(dosyaYolu, bilgi, R)
%IFF_SONUCRAPORUYAZ Sonuç özet dosyasını (SonucOzetCENKIFFggaayyyy.txt) yazar.
%
%   IFF_SonucRaporuYaz(DOSYAYOLU, BILGI, R)
%
%   BILGI alanları (metin):
%       StokNo, SeriNo, IsimSoyisim, SicilNo, TestTarihi, YazilimVersiyonu
%   R : IFF_OruntuAnaliz çıktısı
%
%   Dosya iki bölümden oluşur:
%       Genel Bilgiler : 6 satır (stok no, seri no, personel, tarih, sürüm)
%       Test Sonuçları : oruntu_Pol90.m ile aynı biçimde 4 test tablosu
%   Kodlama UTF-8, satır sonları CRLF'dir.
%
%   Bkz. IFF_OruntuAnaliz, IFF_Analiz_GUI

ayrac = repmat('#', 1, 94);

[fid, msj] = fopen(dosyaYolu, 'w', 'n', 'UTF-8');
if fid < 0
    error('IFF:RaporYazilamadi', 'Sonuç dosyası oluşturulamadı: %s\n(%s)', dosyaYolu, msj);
end
kapat = onCleanup(@() fclose(fid));

% ---------------- Genel Bilgiler ----------------------------------------
etiket = {'TEÜ Stok Numarası', 'TEÜ Seri Numarası', 'Personel İsim Soyisim', ...
          'Personel Sicil Numarası', 'Test Tarihi', 'Test Yazılım Versiyonu'};
deger  = {bilgi.StokNo, bilgi.SeriNo, bilgi.IsimSoyisim, ...
          bilgi.SicilNo, bilgi.TestTarihi, bilgi.YazilimVersiyonu};

fprintf(fid, '%s\r\n', ayrac);
fprintf(fid, '%s\r\n', 'Genel Bilgiler');
fprintf(fid, '%s\r\n', ayrac);
for i = 1:numel(etiket)
    fprintf(fid, '%-24s: %s\r\n', etiket{i}, deger{i});
end

% ---------------- Test Sonuçları (oruntu_Pol90.m biçimi) -----------------
fprintf(fid, '%s\r\n', ayrac);
fprintf(fid, '%s\r\n', 'Test Sonuçları');
fprintf(fid, '%s\r\n', ayrac);
for i = 1:numel(R.Testler)
    T = R.Testler(i);
    fprintf(fid, '%12s %32s %14s %14s\r\n', 'Frekans(MHz)', T.Baslik, T.LimitBaslik, 'Sonuç');
    for k = 1:numel(T.Frekans)
        if T.Gecti(k)
            sonuc = 'GEÇTİ';
        else
            sonuc = 'KALDI';
        end
        fprintf(fid, '%12.0f %32.4f %14.4f %14s\r\n', T.Frekans(k), T.Deger(k), T.Limit, sonuc);
    end
    fprintf(fid, '%s\r\n', ayrac);
end
end
