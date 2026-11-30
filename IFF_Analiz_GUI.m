function varargout = IFF_Analiz_GUI(varargin)
%IFF_ANALIZ_GUI CENK-S IFF anten dizisi örüntü testi analiz arayüzü.
%
%   IFF_Analiz_GUI  arayüzü açar.
%
%   Kullanım:
%     1. TEÜ Seri Numarası, Personel İsim Soyisim ve Personel Sicil
%        Numarası alanlarını doldurun.
%     2. "Analiz" butonuna basın ve açılan pencerede giriş metin
%        dosyalarının (6 adet *_FF.txt) bulunduğu klasörü seçin.
%     3. Sonuçlar tabloda ve grafiklerde gösterilir. Sonuç özet dosyası
%        (SonucOzetCENKIFFggaayyyy.txt) giriş dosyalarıyla AYNI klasöre
%        kaydedilir.
%
%   Gerekli dosyalar (aynı klasörde):
%     IFF_Analiz_GUI.m, IFF_Analiz_GUI.fig, IFF_Analiz_GUI_FigOlustur.m,
%     IFF_OruntuAnaliz.m, IFF_SonucRaporuYaz.m, FindBW.m, find_SLL.m
%   Gerekli araç kutusu: Signal Processing Toolbox (findpeaks)
%
%   IFF_Analiz_GUI.fig yoksa ilk çalıştırmada IFF_Analiz_GUI_FigOlustur
%   tarafından otomatik oluşturulur. Daha sonra yerleşim GUIDE ile
%   düzenlenebilir:  guide IFF_Analiz_GUI
%
%   Bkz. IFF_OruntuAnaliz, IFF_SonucRaporuYaz, IFF_Analiz_GUI_FigOlustur

% Edit the above text to modify the response to help IFF_Analiz_GUI

% Last Modified by GUIDE v2.5 30-Nov-2026 12:00:00

% İlk çalıştırmada .fig dosyası yoksa yerleşimi oluştur
if nargin == 0
    IFF_Analiz_GUI_FigOlustur();
end

% Begin initialization code - DO NOT EDIT
gui_Singleton = 1;
gui_State = struct('gui_Name',       mfilename, ...
                   'gui_Singleton',  gui_Singleton, ...
                   'gui_OpeningFcn', @IFF_Analiz_GUI_OpeningFcn, ...
                   'gui_OutputFcn',  @IFF_Analiz_GUI_OutputFcn, ...
                   'gui_LayoutFcn',  [] , ...
                   'gui_Callback',   []);
if nargin && ischar(varargin{1})
    gui_State.gui_Callback = str2func(varargin{1});
end

if nargout
    [varargout{1:nargout}] = gui_mainfcn(gui_State, varargin{:});
else
    gui_mainfcn(gui_State, varargin{:});
end
% End initialization code - DO NOT EDIT


% --- Executes just before IFF_Analiz_GUI is made visible.
function IFF_Analiz_GUI_OpeningFcn(hObject, eventdata, handles, varargin)
% hObject    handle to figure
% handles    structure with handles and user data (see GUIDATA)
handles.output = hObject;

% Tekil (singleton) arayüz tekrar çağrıldığında yeniden başlatma
if isfield(handles, 'Baslatildi') && handles.Baslatildi
    guidata(hObject, handles);
    return;
end

handles.Ayar         = local_Ayarlar();
handles.Sonuc        = [];      % IFF_OruntuAnaliz çıktısı
handles.SonucBilgi   = [];      % analiz anındaki genel bilgiler
handles.RaporDosyasi = '';      % yazılan sonuç dosyasının tam yolu
handles.VeriKlasoru  = '';      % giriş dosyalarının klasörü
handles.Dosyalar     = [];

local_PencereYerlestir(hObject);

A = handles.Ayar;
set(handles.txtStokEtiketi, 'String', ['TEÜ Stok No: ' A.StokNo]);
set(handles.txtSurum, 'String', ['Arayüz sürümü ' A.ArayuzSurumu]);
set(handles.edtStokNo, 'String', A.StokNo);
set(handles.edtYazilimVersiyonu, 'String', local_YazilimVersiyonu(), ...
    'Tooltip', [local_YazilimVersiyonu() '  (MATLAB sürümünden otomatik alınır)']);
set(handles.edtTestTarihi, 'String', local_TarihMetni(datetime('now')));
local_KlasorKutusuSifirla(handles);
local_DosyaListesiGoster(handles, []);
local_SonuclariSifirla(handles);

% Test tarihi alanı için canlı saat
handles.tmrSaat = local_SaatBaslat(handles.edtTestTarihi);

handles.Baslatildi = true;
guidata(hObject, handles);

local_TabloSutunlariniAyarla(handles);
local_Durum(handles, 'Hazır. Bilgileri girip "Analiz" butonuna basınız.', 'bilgi');


% --- Outputs from this function are returned to the command line.
function varargout = IFF_Analiz_GUI_OutputFcn(hObject, eventdata, handles)
if isempty(handles)
    varargout{1} = [];
    return;
end
varargout{1} = handles.output;
if isfield(handles, 'edtSeriNo') && ishghandle(handles.edtSeriNo)
    uicontrol(handles.edtSeriNo);       % imleci ilk giriş alanına koy
end


% =========================================================================
%  GİRİŞ ALANLARI
% =========================================================================

function edtSeriNo_Callback(hObject, eventdata, handles)
local_GirisAlaniDegisti(hObject);
% Klasör daha önce seçildiyse dosya eşleşmesini yeni seri no ile yenile
if ~isempty(handles.VeriKlasoru) && isfolder(handles.VeriKlasoru)
    handles = local_DosyalariYenile(handles);
    guidata(hObject, handles);
end


function edtIsimSoyisim_Callback(hObject, eventdata, handles)
local_GirisAlaniDegisti(hObject);


function edtSicilNo_Callback(hObject, eventdata, handles)
local_GirisAlaniDegisti(hObject);


% =========================================================================
%  ANALİZ
% =========================================================================

% --- Executes on button press in pbAnaliz.
function pbAnaliz_Callback(hObject, eventdata, handles)
A    = handles.Ayar;
hFig = handles.figure1;

% 1) Zorunlu alanlar ------------------------------------------------------
[bilgi, eksik, ilkEksik] = local_GirdileriOku(handles);
if ~isempty(eksik)
    local_Durum(handles, 'Eksik bilgi: lütfen zorunlu alanları doldurunuz.', 'uyari');
    uiwait(warndlg(sprintf(['Analize başlamadan önce lütfen aşağıdaki ' ...
        'alanları doldurunuz:\n\n%s'], sprintf('   •  %s\n', eksik{:})), ...
        'Eksik Bilgi', 'modal'));
    if ishghandle(ilkEksik)
        uicontrol(ilkEksik);
    end
    return;
end

% 2) Giriş dosyalarının klasörü -------------------------------------------
local_Durum(handles, 'Giriş dosyalarının bulunduğu klasörü seçiniz...', 'bilgi');
klasor = uigetdir(local_BaslangicKlasoru(handles), ...
    'Giriş metin dosyalarının (*_FF.txt) bulunduğu klasörü seçiniz');
if isequal(klasor, 0)
    local_Durum(handles, 'Analiz iptal edildi: giriş klasörü seçilmedi.', 'uyari');
    return;
end
handles.VeriKlasoru = klasor;
local_SonKlasoruKaydet(klasor);
handles = local_DosyalariYenile(handles);
guidata(hObject, handles);

if ~handles.DosyalarTamam
    local_Durum(handles, 'Seçilen klasörde gerekli giriş dosyaları eksik.', 'hata');
    uiwait(errordlg(local_EksikDosyaMesaji(handles), 'Giriş Dosyaları Eksik', 'modal'));
    return;
end

% 3) Analiz ---------------------------------------------------------------
local_ArayuzKilitle(hFig, true);
kilitAc = onCleanup(@() local_ArayuzKilitle(hFig, false)); %#ok<NASGU>

handles.Sonuc        = [];
handles.SonucBilgi   = [];
handles.RaporDosyasi = '';
guidata(hObject, handles);
local_SonuclariSifirla(handles);

testZamani = datetime('now');
try
    R = IFF_OruntuAnaliz(handles.Dosyalar, ...
        @(oran, mesaj) local_Ilerleme(handles, oran, mesaj));
catch ME
    local_Ilerleme(handles, [], '');
    local_Durum(handles, 'Analiz tamamlanamadı. Ayrıntılar hata penceresinde.', 'hata');
    uiwait(errordlg(sprintf('Analiz sırasında hata oluştu:\n\n%s', ME.message), ...
        'Analiz Hatası', 'modal'));
    return;
end

bilgi.StokNo           = A.StokNo;
bilgi.TestTarihi       = local_TarihMetni(testZamani);
bilgi.YazilimVersiyonu = local_YazilimVersiyonu();

handles.Sonuc      = R;
handles.SonucBilgi = bilgi;
guidata(hObject, handles);
local_SonuclariGoster(handles);

% 4) Sonuç dosyası: giriş dosyalarıyla aynı klasöre -----------------------
local_Ilerleme(handles, 1, 'Sonuç dosyası yazılıyor...');
dosyaAdi  = [A.RaporOnEki local_DosyaTarihi(testZamani) '.txt'];
raporYolu = local_RaporYoluBelirle(fullfile(klasor, dosyaAdi));
local_Ilerleme(handles, [], '');

if R.GenelSonuc
    sonucMetni = 'GENEL SONUÇ: GEÇTİ';
else
    sonucMetni = 'GENEL SONUÇ: KALDI';
end

if isempty(raporYolu)
    local_Durum(handles, sprintf(['Analiz tamamlandı (%s). Sonuç dosyası ' ...
        'kaydedilmedi (kullanıcı iptal etti).'], sonucMetni), 'uyari');
    return;
end

try
    IFF_SonucRaporuYaz(raporYolu, bilgi, R);
catch ME
    local_Durum(handles, 'Analiz tamamlandı ancak sonuç dosyası yazılamadı.', 'hata');
    uiwait(errordlg(sprintf('Sonuç dosyası yazılamadı:\n\n%s', ME.message), ...
        'Dosya Hatası', 'modal'));
    return;
end

handles.RaporDosyasi = raporYolu;
guidata(hObject, handles);
[~, ad, uz] = fileparts(raporYolu);
local_Durum(handles, sprintf('Analiz tamamlandı (%s).  Sonuç dosyası kaydedildi: %s', ...
    sonucMetni, [ad uz]), 'basari');
set(handles.txtDurum, 'Tooltip', raporYolu);


% =========================================================================
%  DİĞER BUTONLAR
% =========================================================================

% --- Executes on button press in pbRaporAc.
function pbRaporAc_Callback(hObject, eventdata, handles)
f = handles.RaporDosyasi;
if isempty(f) || ~isfile(f)
    warndlg('Sonuç dosyası bulunamadı (taşınmış veya silinmiş olabilir).', ...
        'Sonuç Dosyası', 'modal');
    return;
end
try
    if ispc
        winopen(f);
    else
        open(f);
    end
catch
    edit(f);
end


% --- Executes on button press in pbTemizle.
function pbTemizle_Callback(hObject, eventdata, handles)
set([handles.edtSeriNo, handles.edtIsimSoyisim, handles.edtSicilNo], ...
    'String', '', 'BackgroundColor', [1 1 1]);
handles.Sonuc        = [];
handles.SonucBilgi   = [];
handles.RaporDosyasi = '';
handles.VeriKlasoru  = '';
handles.Dosyalar     = [];
guidata(hObject, handles);

local_KlasorKutusuSifirla(handles);
local_DosyaListesiGoster(handles, []);
local_SonuclariSifirla(handles);
set(handles.txtDurum, 'Tooltip', '');
local_Durum(handles, 'Form temizlendi. Yeni test için bilgileri giriniz.', 'bilgi');
uicontrol(handles.edtSeriNo);


% =========================================================================
%  GRAFİK
% =========================================================================

% --- Executes on selection change in popGrafik.
function popGrafik_Callback(hObject, eventdata, handles)
if ~isempty(handles.Sonuc)
    local_GrafikCiz(handles.axGrafik, handles.Sonuc, get(hObject, 'Value'), '');
end


% --- Executes on button press in pbAyriPencere.
function pbAyriPencere_Callback(hObject, eventdata, handles)
if isempty(handles.Sonuc)
    return;
end
secim     = get(handles.popGrafik, 'Value');
secenekler = get(handles.popGrafik, 'String');
b = handles.SonucBilgi;

hF = figure('Name', ['Örüntü Grafiği - ' secenekler{secim}], ...
    'NumberTitle', 'off', 'Color', [1 1 1], 'Units', 'pixels', ...
    'Position', [100 100 960 600]);
movegui(hF, 'center');
ax = axes('Parent', hF, 'NextPlot', 'add', 'FontSize', 10);
local_GrafikCiz(ax, handles.Sonuc, secim, ...
    sprintf('TEÜ Seri No: %s   |   Test Tarihi: %s', b.SeriNo, b.TestTarihi));


% =========================================================================
%  FİGÜR
% =========================================================================

% --- Executes when figure1 is resized.
function figure1_SizeChangedFcn(hObject, eventdata, handles)
if isstruct(handles) && isfield(handles, 'tblSonuclar')
    local_TabloSutunlariniAyarla(handles);
end


% --- Executes during object deletion, before destroying properties.
function figure1_DeleteFcn(hObject, eventdata, handles)
if isstruct(handles) && isfield(handles, 'tmrSaat')
    local_SaatDurdur(handles.tmrSaat);
end


% =========================================================================
%  YARDIMCI FONKSİYONLAR
% =========================================================================

function A = local_Ayarlar()
A.StokNo       = '5840-7986-0012';
A.ArayuzSurumu = '1.0';
A.RaporOnEki   = 'SonucOzetCENKIFF';
% Giriş dosyaları: tür, frekans, arayüz etiketi
A.Dosyalar = { ...
    'SUM',  '1030', 'Toplam 1030 MHz'; ...
    'DIFF', '1030', 'Fark 1030 MHz'; ...
    'SGH',  '1030', 'SGH 1030 MHz'; ...
    'SUM',  '1090', 'Toplam 1090 MHz'; ...
    'DIFF', '1090', 'Fark 1090 MHz'; ...
    'SGH',  '1090', 'SGH 1090 MHz'};
A.Renk.Metin      = [0.145 0.165 0.196];
A.Renk.Soluk      = [0.408 0.443 0.502];
A.Renk.Gecti      = [0.118 0.533 0.271];
A.Renk.Kaldi      = [0.776 0.157 0.157];
A.Renk.Uyari      = [0.780 0.420 0.000];
A.Renk.Notr       = [0.553 0.588 0.643];
A.Renk.HataliAlan = [1.000 0.918 0.918];


function local_PencereYerlestir(hFig)
% Pencereyi ekrana sığacak şekilde boyutlandırır ve ortalar
boyut = [1240 740];
if isappdata(hFig, 'TasarimBoyutu')
    boyut = getappdata(hFig, 'TasarimBoyutu');
end
set(hFig, 'Units', 'pixels');
ekran = get(groot, 'ScreenSize');
olcek = min([1, 0.96*ekran(3)/boyut(1), 0.88*ekran(4)/boyut(2)]);
pos = get(hFig, 'Position');
pos(3:4) = round(boyut * olcek);
set(hFig, 'Position', pos);
movegui(hFig, 'center');


function s = local_YazilimVersiyonu()
s = ['MATLAB ' version];


function s = local_TarihMetni(t)
t.Format = 'dd.MM.yyyy HH:mm:ss';
s = char(t);


function s = local_DosyaTarihi(t)
t.Format = 'ddMMyyyy';
s = char(t);


function s = local_Temizle(s)
% Baştaki/sondaki boşlukları ve fazla iç boşlukları temizler
if iscell(s)
    s = strjoin(s, ' ');
end
s = strtrim(regexprep(char(s), '\s+', ' '));


function local_GirisAlaniDegisti(h)
metin = local_Temizle(get(h, 'String'));
set(h, 'String', metin);
if ~isempty(metin)
    set(h, 'BackgroundColor', [1 1 1]);
end


function [bilgi, eksik, ilkEksik] = local_GirdileriOku(handles)
% Zorunlu alanları okur; boş olanları vurgular
alanlar = { ...
    'edtSeriNo',      'SeriNo',      'TEÜ Seri Numarası'; ...
    'edtIsimSoyisim', 'IsimSoyisim', 'Personel İsim Soyisim'; ...
    'edtSicilNo',     'SicilNo',     'Personel Sicil Numarası'};
bilgi    = struct();
eksik    = {};
ilkEksik = [];
for i = 1:size(alanlar, 1)
    h = handles.(alanlar{i, 1});
    metin = local_Temizle(get(h, 'String'));
    set(h, 'String', metin);
    bilgi.(alanlar{i, 2}) = metin;
    if isempty(metin)
        eksik{end+1} = alanlar{i, 3}; %#ok<AGROW>
        set(h, 'BackgroundColor', handles.Ayar.Renk.HataliAlan);
        if isempty(ilkEksik)
            ilkEksik = h;
        end
    else
        set(h, 'BackgroundColor', [1 1 1]);
    end
end


function local_Durum(handles, metin, tur)
Rk = handles.Ayar.Renk;
switch tur
    case 'basari'
        renk = Rk.Gecti;
    case 'hata'
        renk = Rk.Kaldi;
    case 'uyari'
        renk = Rk.Uyari;
    otherwise
        renk = Rk.Metin;
end
set(handles.txtDurum, 'String', metin, 'ForegroundColor', renk);
drawnow;


function local_Ilerleme(handles, oran, mesaj)
% Durum çubuğundaki ilerleme göstergesi. oran = [] ise gizler.
if isempty(oran)
    set(handles.pnlIlerleme, 'Visible', 'off');
    drawnow;
    return;
end
oran = min(max(oran, 0), 1);
set(handles.pnlIlerlemeDolgu, 'Position', [0 0 max(oran, 0.005) 1]);
set(handles.pnlIlerleme, 'Visible', 'on');
if isempty(mesaj)
    drawnow;
else
    local_Durum(handles, mesaj, 'bilgi');
end


function local_ArayuzKilitle(hFig, kilitli)
% Analiz sürerken kullanıcı etkileşimini kapatır / açar
if ~ishghandle(hFig)
    return;
end
handles = guidata(hFig);
temel = [handles.edtSeriNo, handles.edtIsimSoyisim, handles.edtSicilNo, ...
         handles.pbAnaliz, handles.pbTemizle];
if kilitli
    set([temel, handles.pbRaporAc, handles.popGrafik, handles.pbAyriPencere], ...
        'Enable', 'off');
    set(hFig, 'Pointer', 'watch');
else
    set(temel, 'Enable', 'on');
    local_SonucButonlariniAyarla(handles);
    set(hFig, 'Pointer', 'arrow');
end
drawnow;


function local_SonucButonlariniAyarla(handles)
if isempty(handles.Sonuc)
    e = 'off';
else
    e = 'on';
end
set([handles.popGrafik, handles.pbAyriPencere], 'Enable', e);
if ~isempty(handles.RaporDosyasi) && isfile(handles.RaporDosyasi)
    e = 'on';
else
    e = 'off';
end
set(handles.pbRaporAc, 'Enable', e);


% ------------------------------------------------------------- Klasör/dosya

function k = local_BaslangicKlasoru(handles)
% Klasör seçim penceresinin açılacağı klasör: son kullanılan klasör,
% yoksa arayüzün yanındaki inputs_outputs klasörü
adaylar = {handles.VeriKlasoru};
if ispref('IFF_Analiz_GUI', 'SonKlasor')
    adaylar{end+1} = getpref('IFF_Analiz_GUI', 'SonKlasor');
end
kok = fileparts(mfilename('fullpath'));
adaylar = [adaylar, {fullfile(kok, 'inputs_outputs'), kok}];
k = pwd;
for i = 1:numel(adaylar)
    if ischar(adaylar{i}) && ~isempty(adaylar{i}) && isfolder(adaylar{i})
        k = adaylar{i};
        return;
    end
end


function local_SonKlasoruKaydet(k)
try
    setpref('IFF_Analiz_GUI', 'SonKlasor', k);
catch
    % Tercih kaydedilemezse sessizce devam et
end


function local_KlasorKutusuSifirla(handles)
set(handles.edtVeriKlasoru, ...
    'String', 'Analiz butonuna basıldığında sorulacaktır', ...
    'ForegroundColor', handles.Ayar.Renk.Soluk, ...
    'Tooltip', ['Giriş dosyalarının klasörü Analiz butonuna basıldığında seçilir. ' ...
                'Sonuç dosyası aynı klasöre kaydedilir.']);


function handles = local_DosyalariYenile(handles)
seri = local_Temizle(get(handles.edtSeriNo, 'String'));
[handles.Dosyalar, durum, handles.DosyalarTamam] = ...
    local_DosyalariBul(handles.VeriKlasoru, seri, handles.Ayar);
handles.DosyaDurumu = durum;
set(handles.edtVeriKlasoru, ...
    'String', local_YolKisalt(handles.VeriKlasoru, 64), ...
    'ForegroundColor', handles.Ayar.Renk.Metin, ...
    'Tooltip', handles.VeriKlasoru);
local_DosyaListesiGoster(handles, durum);


function [dosyalar, durum, tamam] = local_DosyalariBul(klasor, seri, A)
% Klasörde *_SUM_1030MHz_FF.txt vb. dosyaları arar. Aynı türden birden
% fazla dosya varsa (farklı seri numaraları) TEÜ seri numarasıyla eşleşen
% ön eki (örn. "SN9_") seçer.
Rk = A.Renk;
seriN = local_Normalize(seri);
dosyalar = struct();
durum = repmat(struct('Metin', '', 'Renk', Rk.Metin, 'Ipucu', '', 'Tamam', false), ...
    1, size(A.Dosyalar, 1));
for i = 1:size(A.Dosyalar, 1)
    tur  = A.Dosyalar{i, 1};
    frek = A.Dosyalar{i, 2};
    son  = [tur '_' frek 'MHz_FF.txt'];

    liste = dir(fullfile(klasor, ['*' son]));
    liste = liste(~[liste.isdir]);
    adlar = {liste.name};
    onEk  = regexprep(adlar, ['_?' regexptranslate('escape', son) '$'], '', 'ignorecase');

    eslesen = false(size(adlar));
    if ~isempty(seriN)
        for j = 1:numel(adlar)
            p = local_Normalize(onEk{j});
            eslesen(j) = strcmp(p, seriN) || strcmp(p, ['SN' seriN]) || strcmp(['SN' p], seriN);
        end
    end

    secilen = '';
    if numel(adlar) == 1
        secilen = adlar{1};
        if ~isempty(seriN) && ~eslesen(1)
            durum(i) = struct('Metin', [secilen '  (seri no farklı?)'], ...
                'Renk', Rk.Uyari, ...
                'Ipucu', sprintf(['Dosya ön eki "%s", girilen TEÜ seri numarası ' ...
                    '"%s" ile eşleşmiyor. Doğru klasörü seçtiğinizden emin olun.'], ...
                    onEk{1}, seri), ...
                'Tamam', true);
        else
            durum(i) = struct('Metin', secilen, 'Renk', Rk.Gecti, ...
                'Ipucu', fullfile(klasor, secilen), 'Tamam', true);
        end
    elseif numel(adlar) > 1 && nnz(eslesen) == 1
        secilen = adlar{eslesen};
        durum(i) = struct('Metin', secilen, 'Renk', Rk.Gecti, ...
            'Ipucu', fullfile(klasor, secilen), 'Tamam', true);
    elseif numel(adlar) > 1
        durum(i) = struct('Metin', sprintf('%d dosya var, seri no ile seçilemedi', numel(adlar)), ...
            'Renk', Rk.Kaldi, 'Ipucu', strjoin(adlar, ', '), 'Tamam', false);
    else
        durum(i) = struct('Metin', ['Bulunamadı  (*' son ')'], 'Renk', Rk.Kaldi, ...
            'Ipucu', sprintf('Klasörde "*%s" adlı dosya yok.', son), 'Tamam', false);
    end

    if isempty(secilen)
        dosyalar.([tur '_' frek]) = '';
    else
        dosyalar.([tur '_' frek]) = fullfile(klasor, secilen);
    end
end
tamam = all([durum.Tamam]);


function s = local_Normalize(s)
s = upper(regexprep(char(s), '[\s_\-\.]', ''));


function s = local_YolKisalt(yol, n)
if numel(yol) <= n
    s = yol;
else
    s = ['...' yol(end-n+4:end)];
end


function local_DosyaListesiGoster(handles, durum)
for i = 1:size(handles.Ayar.Dosyalar, 1)
    h = handles.(sprintf('txtDosya%d', i));
    if isempty(durum)
        set(h, 'String', '–', 'ForegroundColor', handles.Ayar.Renk.Soluk, 'Tooltip', '');
    else
        set(h, 'String', durum(i).Metin, 'ForegroundColor', durum(i).Renk, ...
            'Tooltip', durum(i).Ipucu);
    end
end


function m = local_EksikDosyaMesaji(handles)
d = handles.DosyaDurumu;
satir = {};
for i = 1:numel(d)
    if ~d(i).Tamam
        satir{end+1} = sprintf('   •  %s:  %s', handles.Ayar.Dosyalar{i, 3}, d(i).Metin); %#ok<AGROW>
    end
end
m = sprintf(['Seçilen klasörde gerekli giriş dosyalarının tümü bulunamadı.\n\n' ...
    'Klasör:\n%s\n\nEksik / belirsiz dosyalar:\n%s\n\n' ...
    'Beklenen dosya adları (örnek): SN9_SUM_1030MHz_FF.txt, SN9_DIFF_1030MHz_FF.txt, ' ...
    'SN9_SGH_1030MHz_FF.txt ve 1090 MHz için aynıları.'], ...
    handles.VeriKlasoru, strjoin(satir, newline));


function yol = local_RaporYoluBelirle(yol)
% Aynı adlı sonuç dosyası varsa kullanıcıya sorar. İptal: yol = ''
if ~isfile(yol)
    return;
end
[klasor, ad, uz] = fileparts(yol);
secim = questdlg(sprintf(['"%s" dosyası bu klasörde zaten mevcut.\n\n' ...
    'Mevcut dosyanın üzerine yazılsın mı, yoksa yeni bir dosya mı oluşturulsun?'], ...
    [ad uz]), 'Sonuç Dosyası Mevcut', ...
    'Üzerine Yaz', 'Yeni Dosya Oluştur', 'İptal', 'Yeni Dosya Oluştur');
switch secim
    case 'Üzerine Yaz'
        % yol aynen kullanılır
    case 'Yeni Dosya Oluştur'
        n = 2;
        while isfile(fullfile(klasor, sprintf('%s_%d%s', ad, n, uz)))
            n = n + 1;
        end
        yol = fullfile(klasor, sprintf('%s_%d%s', ad, n, uz));
    otherwise
        yol = '';
end


% --------------------------------------------------------- Sonuç gösterimi

function local_SonuclariSifirla(handles)
local_TabloDoldur(handles, IFF_OruntuAnaliz());     % yalnızca test tanımları
local_GenelSonucGoster(handles, []);
local_GrafikBos(handles.axGrafik);
set([handles.popGrafik, handles.pbAyriPencere, handles.pbRaporAc], 'Enable', 'off');


function local_SonuclariGoster(handles)
R = handles.Sonuc;
local_TabloDoldur(handles, R);
local_GenelSonucGoster(handles, R.GenelSonuc);
local_GrafikCiz(handles.axGrafik, R, get(handles.popGrafik, 'Value'), '');


function local_TabloDoldur(handles, R)
Rk = handles.Ayar.Renk;
veri = cell(0, 5);
for i = 1:numel(R.Testler)
    T = R.Testler(i);
    for k = 1:numel(T.Frekans)
        if R.Bos
            olculen = '–';
            sonuc   = '–';
        elseif T.Gecti(k)
            olculen = sprintf('%.4f', T.Deger(k));
            sonuc   = local_Html('GEÇTİ', Rk.Gecti, true);
        else
            olculen = local_Html(sprintf('%.4f', T.Deger(k)), Rk.Kaldi, false);
            sonuc   = local_Html('KALDI', Rk.Kaldi, true);
        end
        veri(end+1, :) = {T.GuiAd, sprintf('%d', T.Frekans(k)), olculen, ...
            sprintf('%s %g', T.KosulMetni, T.Limit), sonuc}; %#ok<AGROW>
    end
end
set(handles.tblSonuclar, 'Data', veri);


function s = local_Html(metin, renk, kalin)
hex = sprintf('%02X', round(255 * renk));
if kalin
    s = sprintf('<html><b><font color="#%s">%s</font></b></html>', hex, metin);
else
    s = sprintf('<html><font color="#%s">%s</font></html>', hex, metin);
end


function local_GenelSonucGoster(handles, gecti)
Rk = handles.Ayar.Renk;
if isempty(gecti)
    renk  = Rk.Notr;
    metin = 'GENEL SONUÇ:  –';
elseif gecti
    renk  = Rk.Gecti;
    metin = 'GENEL SONUÇ:  GEÇTİ';
else
    renk  = Rk.Kaldi;
    metin = 'GENEL SONUÇ:  KALDI';
end
set(handles.pnlGenelSonuc, 'BackgroundColor', renk);
set(handles.txtGenelSonuc, 'BackgroundColor', renk, 'String', metin);


function local_TabloSutunlariniAyarla(handles)
% Sütun genişliklerini tablo genişliğine göre orantılı ayarlar
t = handles.tblSonuclar;
if ~ishghandle(t)
    return;
end
p = getpixelposition(t);
w = max(p(3) - 4, 300);
oran = [0.35 0.14 0.18 0.15 0.18];
set(t, 'ColumnWidth', num2cell(floor(w * oran)));


function local_LejantKapat(ax)
try
    legend(ax, 'off');
catch
    % lejant yoksa yapılacak bir şey yok
end


function local_GrafikBos(ax)
local_LejantKapat(ax);
cla(ax);
title(ax, '');
set(ax, 'XLim', [-90 90], 'YLim', [-50 40], 'XTick', -90:30:90);
xlabel(ax, 'Açı (Derece)');
ylabel(ax, 'Genlik (dBi)');
text(ax, 0.5, 0.5, 'Analiz tamamlandığında örüntü grafikleri burada görüntülenecektir.', ...
    'Units', 'normalized', 'HorizontalAlignment', 'center', ...
    'Color', [0.55 0.58 0.63], 'FontSize', 10, 'HitTest', 'off');


function local_GrafikCiz(ax, R, secim, altBaslik)
% secim: 1 = 1030 Yanca, 2 = 1030 Yükseliş, 3 = 1090 Yanca, 4 = 1090 Yükseliş
local_LejantKapat(ax);
cla(ax);
set(ax, 'NextPlot', 'add');
O = R.Olcum(1 + (secim > 2));
renk = [0.000 0.447 0.741; 0.850 0.325 0.098; 0.466 0.674 0.188];
if mod(secim, 2) == 1
    plot(ax, O.AciAz, O.ToplamAz_dB,     'Color', renk(1,:), 'LineWidth', 1.6);
    plot(ax, O.AciAz, O.FarkAz_dB,       'Color', renk(2,:), 'LineWidth', 1.6);
    plot(ax, O.AciAz, O.ToplamFarkAz_dB, 'Color', renk(3,:), 'LineWidth', 1.6);
    lejant  = {'Toplam', 'Fark', 'Toplam/Fark'};
    ozet    = sprintf('HPBW = %.2f°     SLL = %.2f dB', O.YancaBW, O.SLL);
    baslik  = sprintf('IFF Yanca %d MHz', O.Frekans);
    xEtiket = 'Yanca Açısı (Derece)';
else
    plot(ax, O.AciEl, O.ToplamEl_dB, 'Color', renk(1,:), 'LineWidth', 1.6);
    lejant  = {'Toplam'};
    ozet    = sprintf('HPBW = %.2f°     Kazanç = %.2f dBi', O.YukselisBW, O.Kazanc);
    baslik  = sprintf('IFF Yükseliş %d MHz', O.Frekans);
    xEtiket = 'Yükseliş Açısı (Derece)';
end
set(ax, 'XLim', [-90 90], 'YLim', [-50 40], 'XTick', -90:30:90, ...
    'XGrid', 'on', 'YGrid', 'on', 'Box', 'on');
xlabel(ax, xEtiket);
ylabel(ax, 'Genlik (dBi)');
legend(ax, lejant, 'Location', 'northeast');
text(ax, 0.012, 0.965, ozet, 'Units', 'normalized', 'VerticalAlignment', 'top', ...
    'FontSize', get(ax, 'FontSize'), 'BackgroundColor', [1 1 1], ...
    'EdgeColor', [0.80 0.82 0.85], 'Margin', 3, 'HitTest', 'off');
if isempty(altBaslik)
    title(ax, '');
else
    title(ax, baslik);
    subtitle(ax, altBaslik);
end


% ------------------------------------------------------------- Canlı saat

function t = local_SaatBaslat(hEdit)
try
    eski = timerfindall('Tag', 'IFF_Analiz_GUI_Saat');
    if ~isempty(eski)
        stop(eski);
        delete(eski(isvalid(eski)));
    end
catch
end
t = timer( ...
    'Tag',           'IFF_Analiz_GUI_Saat', ...
    'Name',          'IFF_Analiz_GUI_Saat', ...
    'ExecutionMode', 'fixedSpacing', ...
    'Period',        1, ...
    'BusyMode',      'drop', ...
    'TimerFcn',      @(tm, ~) local_SaatGuncelle(tm, hEdit), ...
    'StopFcn',       @(tm, ~) local_SaatSil(tm));
start(t);


function local_SaatGuncelle(tm, hEdit)
if ishghandle(hEdit)
    set(hEdit, 'String', local_TarihMetni(datetime('now')));
else
    stop(tm);
end


function local_SaatSil(tm)
if isvalid(tm)
    delete(tm);
end


function local_SaatDurdur(t)
try
    if isa(t, 'timer') && isvalid(t)
        if strcmp(get(t, 'Running'), 'on')
            stop(t);            % StopFcn zamanlayıcıyı siler
        else
            delete(t);
        end
    end
catch
end
