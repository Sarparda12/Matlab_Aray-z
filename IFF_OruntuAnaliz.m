function R = IFF_OruntuAnaliz(dosyalar, ilerlemeFcn)
%IFF_ORUNTUANALIZ CENK-S IFF anten dizisi far-field örüntü analizi.
%
%   R = IFF_OruntuAnaliz(DOSYALAR) altı adet NSI2000 far-field dosyasını
%   okur; toplam yanca/yükseliş -3 dB hüzme genişliğini (HPBW), toplam
%   yanca yan lob seviyesini (SLL) ve toplam kazancı hesaplar ve limitlerle
%   karşılaştırır. Hesaplama adımları oruntu_Pol90.m betiği ile birebir
%   aynıdır (FindBW.m ve find_SLL.m fonksiyonları kullanılır).
%
%   DOSYALAR alanları (tam dosya yolu):
%       SUM_1030, DIFF_1030, SGH_1030, SUM_1090, DIFF_1090, SGH_1090
%
%   R = IFF_OruntuAnaliz(DOSYALAR, ILERLEMEFCN) her adımda
%   ILERLEMEFCN(oran, mesaj) fonksiyonunu çağırır (oran: 0..1).
%
%   R = IFF_OruntuAnaliz() yalnızca test tanımlarını (parametre adları,
%   limitler) döndürür; değerler NaN'dır. Arayüzdeki boş tablo için
%   kullanılır.
%
%   Çıktı R:
%       R.Frekans     : [1030 1090]
%       R.Olcum(k)    : k. frekansın kesitleri ve hesaplanan değerleri
%       R.Testler(i)  : 4 test grubu (Deger, Gecti, Limit, ...)
%       R.GenelSonuc  : tüm testler geçtiyse true
%
%   Bkz. IFF_SonucRaporuYaz, IFF_Analiz_GUI

K = local_Sabitler();

if nargin == 0
    R = local_SonucOlustur(K, []);
    return;
end
if nargin < 2 || isempty(ilerlemeFcn)
    ilerlemeFcn = @(oran, mesaj) [];
end

local_BagimlilikKontrol();

nAdim = 3 * numel(K.Frekans);
adim  = 0;
Olcum = [];

for k = 1:numel(K.Frekans)
    f  = K.Frekans(k);
    fs = sprintf('%d', f);

    % --- SGH referans anteni: kazanç referansı -------------------------
    ilerlemeFcn(adim/nAdim, sprintf('%d MHz SGH referans verisi okunuyor...', f));
    sgh = local_FarFieldOku(dosyalar.(['SGH_' fs]), K);
    ref_dB = max(max(sgh)) - K.SghKazanc(k);
    adim = adim + 1;

    % --- Toplam (SUM) kanalı -------------------------------------------
    ilerlemeFcn(adim/nAdim, sprintf('%d MHz Toplam kanal verisi okunuyor...', f));
    [topGenlik, topFaz] = local_FarFieldOku(dosyalar.(['SUM_' fs]), K);
    adim = adim + 1;

    % --- Fark (DIFF) kanalı --------------------------------------------
    ilerlemeFcn(adim/nAdim, sprintf('%d MHz Fark kanal verisi okunuyor...', f));
    [farkGenlik, farkFaz] = local_FarFieldOku(dosyalar.(['DIFF_' fs]), K);
    adim = adim + 1;

    % --- Kesitler (oruntu_Pol90.m ile aynı) -----------------------------
    O = struct();
    O.Frekans         = f;
    O.Referans_dB     = ref_dB;
    O.AciAz           = (-90:K.AzRes:90).';
    O.AciEl           = -90:K.ElRes:90;
    O.ToplamAz_dB     = topGenlik(:, K.ElMerkez) - ref_dB;    % Yanca kesiti (El = 0)
    O.ToplamEl_dB     = topGenlik(K.AzMerkez, :) - ref_dB;    % Yükseliş kesiti (Az = 0)
    O.FarkAz_dB       = farkGenlik(:, K.ElMerkez) - ref_dB;

    topKompleks  = 10.^(O.ToplamAz_dB/10) .* exp(1i*topFaz(:, K.ElMerkez)/180*pi);
    farkKompleks = 10.^(O.FarkAz_dB/10)   .* exp(1i*farkFaz(:, K.ElMerkez)/180*pi);
    O.ToplamFarkAz_dB = 10*log10(abs(topKompleks ./ farkKompleks));

    % --- Parametreler ---------------------------------------------------
    O.YancaBW    = local_BW(O.ToplamAz_dB, K.AzRes, f, 'yanca', K);
    O.YukselisBW = local_BW(O.ToplamEl_dB, K.ElRes, f, 'yükseliş', K);
    O.Kazanc = max(O.ToplamEl_dB);
    try
        O.SLL = find_SLL(O.ToplamAz_dB);
    catch ME
        error('IFF:SLLHesaplanamadi', ...
            '%d MHz toplam yanca örüntüsünde yan lob seviyesi hesaplanamadı.\n(%s)', ...
            f, ME.message);
    end

    Olcum = [Olcum, O]; %#ok<AGROW>
end

ilerlemeFcn(1, 'Hesaplama tamamlandı.');
R = local_SonucOlustur(K, Olcum);
end

% =========================================================================
function K = local_Sabitler()
% Ölçüm ızgarası ve test sabitleri (oruntu_Pol90.m'deki değerler)
K.Frekans    = [1030 1090];     % MHz
K.SghKazanc  = [9.54 10.07];    % SGH referans anten kazancı (dBi)
K.NAz        = 1801;            % Az: -90:0.1:90
K.NEl        = 361;             % El: -90:0.5:90
K.AzRes      = 0.1;             % Yanca açı çözünürlüğü (derece)
K.ElRes      = 0.5;             % Yükseliş açı çözünürlüğü (derece)
K.AzMerkez   = 901;             % Az = 0 derece indisi
K.ElMerkez   = 181;             % El = 0 derece indisi
K.BaslikSatiri = 79;            % NSI2000 başlık satır sayısı (varsayılan)
K.BWSeviye   = 3;               % -3 dB hüzme genişliği
K.BWTolerans = 0.01;

% Test tanımları: rapor başlığı, limit başlığı, arayüz adı, limit, koşul
K.Test = struct( ...
    'Alan',        {'YancaBW', 'YukselisBW', 'SLL', 'Kazanc'}, ...
    'Baslik',      {'Toplam_Yanca_BW(Derece)', 'Toplam_Yuks_BW(Derece)', ...
                    'Toplam_Yanca_SLL(dB)', 'Toplam_Kazanç(dBi)'}, ...
    'LimitBaslik', {'Üst Limit(Derece)', 'Alt Limit(Derece)', ...
                    'Üst Limit(dB)', 'Alt Limit(dBi)'}, ...
    'GuiAd',       {'Toplam Yanca HPBW (Derece)', 'Toplam Yükseliş HPBW (Derece)', ...
                    'Toplam Yanca SLL (dB)', 'Toplam Kazanç (dBi)'}, ...
    'Limit',       {19, 29, -20, 15}, ...
    'Kosul',       {'<', '>', '<', '>='}, ...
    'KosulMetni',  {'<', '>', '<', '≥'});
end

% =========================================================================
function R = local_SonucOlustur(K, Olcum)
R.Frekans = K.Frekans;
R.Olcum   = Olcum;
T = K.Test;
for i = 1:numel(T)
    T(i).Frekans = K.Frekans;
    if isempty(Olcum)
        T(i).Deger = nan(1, numel(K.Frekans));
        T(i).Gecti = false(1, numel(K.Frekans));
    else
        T(i).Deger = [Olcum.(T(i).Alan)];
        T(i).Gecti = local_Karsilastir(T(i).Deger, T(i).Kosul, T(i).Limit);
    end
end
R.Testler    = T;
R.Bos        = isempty(Olcum);
R.GenelSonuc = ~R.Bos && all([T.Gecti]);
end

% =========================================================================
function g = local_Karsilastir(deger, kosul, limit)
switch kosul
    case '<',  g = deger <  limit;
    case '>',  g = deger >  limit;
    case '>=', g = deger >= limit;
    otherwise, error('IFF:Kosul', 'Bilinmeyen koşul: %s', kosul);
end
end

% =========================================================================
function bw = local_BW(oruntu, res, f, kesit, K)
try
    bw = FindBW(oruntu, K.BWSeviye, K.BWTolerans, res);
catch ME
    error('IFF:BWHesaplanamadi', ...
        ['%d MHz toplam %s örüntüsünde -3 dB hüzme genişliği hesaplanamadı ' ...
         '(örüntü tepe noktasının bir yanında -3 dB seviyesine inmiyor).\n(%s)'], ...
        f, kesit, ME.message);
end
end

% =========================================================================
function local_BagimlilikKontrol()
if isempty(which('FindBW')) || isempty(which('find_SLL'))
    error('IFF:FonksiyonYok', ...
        ['FindBW.m ve/veya find_SLL.m bulunamadı. Bu dosyalar arayüz ile ' ...
         'aynı klasörde (veya MATLAB yolunda) olmalıdır.']);
end
if isempty(which('findpeaks'))
    error('IFF:FindpeaksYok', ...
        ['findpeaks fonksiyonu bulunamadı. SLL hesabı için Signal Processing ' ...
         'Toolbox gereklidir.']);
end
end

% =========================================================================
function [genlik, faz] = local_FarFieldOku(dosya, K)
%LOCAL_FARFIELDOKU NSI2000 far-field metin dosyasını okur.
%   Genlik (dB) ve faz (derece) sütunlarını NAz x NEl matrislerine çevirir.
%   oruntu_Pol90.m'deki dlmread(...,[79 2 650239 2]) + reshape ile aynı
%   veriyi üretir; dosya her sinyal için yalnızca bir kez okunur.

[~, ad, uz] = fileparts(dosya);
dosyaAdi = [ad uz];

[fid, msj] = fopen(dosya, 'r');
if fid < 0
    error('IFF:DosyaAcilamadi', 'Dosya açılamadı: %s\n(%s)', dosya, msj);
end
kapat = onCleanup(@() fclose(fid));

% Başlığı atla: "Data starts on next line" satırına kadar
satirNo = 0;
bulundu = false;
while satirNo < 500
    satir = fgetl(fid);
    if ~ischar(satir)
        break;
    end
    satirNo = satirNo + 1;
    if ~isempty(strfind(lower(satir), 'data starts on next line')) %#ok<STREMP>
        bulundu = true;
        break;
    end
end
if ~bulundu
    % İşaret satırı yoksa orijinal betikteki sabit başlık uzunluğu
    frewind(fid);
    for s = 1:K.BaslikSatiri
        fgetl(fid);
    end
end

C = textscan(fid, '%f %f %f %f', 'CollectOutput', true);
veri = C{1};

N = K.NAz * K.NEl;
if size(veri, 1) < N
    error('IFF:EksikVeri', ...
        ['"%s" dosyasında yeterli veri yok.\nBeklenen: %d satır ' ...
         '(%d Az x %d El), okunan: %d satır.'], ...
        dosyaAdi, N, K.NAz, K.NEl, size(veri, 1));
end
veri = veri(1:N, :);

% Izgara kontrolü: Az hızlı değişen (-90:0.1:90), El yavaş değişen (-90:0.5:90)
az = veri(:, 1);
el = veri(:, 2);
tol = 1e-2;
elMerkezSatir = (K.ElMerkez - 1) * K.NAz + 1;
if abs(az(1) + 90) > tol || abs(az(K.NAz) - 90) > tol || ...
        abs(az(K.AzMerkez)) > tol || abs(el(1) + 90) > tol || ...
        abs(el(N) - 90) > tol || abs(el(elMerkezSatir)) > tol
    error('IFF:IzgaraHatasi', ...
        ['"%s" dosyasının açı ızgarası beklenenden farklı.\nBeklenen: Az -90:0.1:90 ' ...
         '(%d nokta), El -90:0.5:90 (%d nokta).'], dosyaAdi, K.NAz, K.NEl);
end

genlik = reshape(veri(:, 3), K.NAz, K.NEl);
if nargout > 1
    faz = reshape(veri(:, 4), K.NAz, K.NEl);
end
end
