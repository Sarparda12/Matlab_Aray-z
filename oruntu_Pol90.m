%% 1030 MHz

clear all
close all
clc

yancaangleres=0.5;
yuksangleres=0.1;

ref_1030_dB=9.54;

dat=dlmread('SN9_SGH_1030MHz_FF.txt','',[79 2 650239 2]);
dat=reshape(dat,1801,361);
ref_1030_dB=max(max(dat(:,:)))-ref_1030_dB;

dat=dlmread('SN9_SUM_1030MHz_FF.txt','',[79 2 650239 2]);
dat=reshape(dat,1801,361);
sum_1030_dB=dat(:,181)-(ref_1030_dB);

sum_elev_1030_dB=dat(901,:)-(ref_1030_dB);

[hpbwsumaz1030]=FindBW(sum_1030_dB,3,0.01,yuksangleres);
[hpbwsumelev1030]=FindBW(sum_elev_1030_dB,3,0.01,yancaangleres);
gainsum1030=max(sum_elev_1030_dB);

dat=dlmread('SN9_SUM_1030MHz_FF.txt','',[79 3 650239 3]);
dat=reshape(dat,1801,361);
sum_1030_angdeg=dat(:,181);

sum_1030_comp=10.^(sum_1030_dB/10).*exp(1i*sum_1030_angdeg/180*pi);

dat=dlmread('SN9_DIFF_1030MHz_FF.txt','',[79 2 650239 2]);
dat=reshape(dat,1801,361);
dif_1030_dB=dat(:,181)-(ref_1030_dB);

dat=dlmread('SN9_DIFF_1030MHz_FF.txt','',[79 3 650239 3]);
dat=reshape(dat,1801,361);
dif_1030_angdeg=dat(:,181);

dif_1030_comp=10.^(dif_1030_dB/10).*exp(1i*dif_1030_angdeg/180*pi);

sum_over_dif_1030_comp=sum_1030_comp./dif_1030_comp;

figure(1)
grid on
hold on
plot(-90:.1:90,sum_1030_dB,'Linewidth',2)
plot(-90:.1:90,dif_1030_dB,'Linewidth',2)
plot(-90:.1:90,10*log10(abs(sum_over_dif_1030_comp)),'Linewidth',2)
title("IFF Yanca 1030 MHz")
axis([-90 90 -50 40])
legend Toplam Fark Toplam/Fark

figure(2)
grid on
hold on
plot(-90:.5:90,sum_elev_1030_dB,'Linewidth',2)
title("IFF Yukseliþ 1030 MHz")
axis([-90 90 -50 40])
legend Toplam

%% 1090 MHz

ref_1090_dB=10.07;

dat=dlmread('SN9_SGH_1090MHz_FF.txt','',[79 2 650239 2]);
dat=reshape(dat,1801,361);
ref_1090_dB=max(max(dat(:,:)))-ref_1090_dB;

dat=dlmread('SN9_SUM_1090MHz_FF.txt','',[79 2 650239 2]);
dat=reshape(dat,1801,361);
sum_1090_dB=dat(:,181)-(ref_1090_dB);

sum_elev_1090_dB=dat(901,:)-(ref_1090_dB);

[hpbwsumaz1090]=FindBW(sum_1090_dB,3,0.01,yuksangleres);
[hpbwsumelev1090]=FindBW(sum_elev_1090_dB,3,0.01,yancaangleres);
gainsum1090=max(sum_elev_1090_dB);

dat=dlmread('SN9_SUM_1090MHz_FF.txt','',[79 3 650239 3]);
dat=reshape(dat,1801,361);
sum_1090_angdeg=dat(:,181);

sum_1090_comp=10.^(sum_1090_dB/10).*exp(1i*sum_1090_angdeg/180*pi);


dat=dlmread('SN9_DIFF_1090MHz_FF.txt','',[79 2 650239 2]);
dat=reshape(dat,1801,361);
dif_1090_dB=dat(:,181)-(ref_1090_dB);

dat=dlmread('SN9_DIFF_1090MHz_FF.txt','',[79 3 650239 3]);
dat=reshape(dat,1801,361);
dif_1090_angdeg=dat(:,181);

dif_1090_comp=10.^(dif_1090_dB/10).*exp(1i*dif_1090_angdeg/180*pi);

sum_over_dif_1090_comp=sum_1090_comp./dif_1090_comp;

figure(3)
grid on
hold on
plot(-90:.1:90,sum_1090_dB,'Linewidth',2)
plot(-90:.1:90,dif_1090_dB,'Linewidth',2)
title("IFF 1090 MHz")
axis([-90 90 -50 40])
legend Toplam Fark

sumSLL1030=find_SLL(sum_1030_dB);
sumSLL1090=find_SLL(sum_1090_dB);

%% Sonuc Olusturma

fid=fopen('SonucOzetCENKIFF05112025.txt','w');
fprintf(fid,'%90s\r\n','##############################################################################################');
fprintf(fid,'%12s %32s %14s %14s\r\n', 'Frekans(MHz)', 'Toplam_Yanca_BW(Derece)','Üst Limit(Derece)','Sonuç');

if(hpbwsumaz1030<19)
    fprintf(fid,'%12.0f %32.4f %14.4f %14s\r\n', 1030,hpbwsumaz1030,19,'GEÇTÝ');
else
    fprintf(fid,'%12.0f %32.4f %14.4f %14s\r\n', 1030,hpbwsumaz1030,19,'KALDI');
end
if(hpbwsumaz1090<19)
    fprintf(fid,'%12.0f %32.4f %14.4f %14s\r\n', 1090,hpbwsumaz1090,19,'GEÇTÝ');
else
    fprintf(fid,'%12.0f %32.4f %14.4f %14s\r\n', 1090,hpbwsumaz1090,19,'KALDI');
end
fprintf(fid,'%90s\r\n','##############################################################################################');
fprintf(fid,'%12s %32s %14s %14s\r\n', 'Frekans(MHz)','Toplam_Yuks_BW(Derece)', 'Alt Limit(Derece)','Sonuç');
if(hpbwsumelev1030>29)
    fprintf(fid,'%12.0f %32.4f %14.4f %14s\r\n', 1030,hpbwsumelev1030,29,'GEÇTÝ');
else
    fprintf(fid,'%12.0f %32.4f %14.4f %14s\r\n', 1030,hpbwsumelev1030,29,'KALDI');
end
if(hpbwsumelev1090>29)
    fprintf(fid,'%12.0f %32.4f %14.4f %14s\r\n', 1090,hpbwsumelev1090,29,'GEÇTÝ');
else
    fprintf(fid,'%12.0f %32.4f %14.4f %14s\r\n', 1090,hpbwsumelev1090,29,'KALDI');
end
fprintf(fid,'%90s\r\n','##############################################################################################');
fprintf(fid,'%12s %32s %14s %14s\r\n', 'Frekans(MHz)', 'Toplam_Yanca_SLL(dB)','Üst Limit(dB)','Sonuç');

if(sumSLL1030<-20)
    fprintf(fid,'%12.0f %32.4f %14.4f %14s\r\n', 1030,sumSLL1030,-20,'GEÇTÝ');
else
    fprintf(fid,'%12.0f %32.4f %14.4f %14s\r\n', 1030,sumSLL1030,-20,'KALDI');
end
if(sumSLL1090<-20)
    fprintf(fid,'%12.0f %32.4f %14.4f %14s\r\n', 1090,sumSLL1090,-20,'GEÇTÝ');
else
    fprintf(fid,'%12.0f %32.4f %14.4f %14s\r\n', 1090,sumSLL1090,-20,'KALDI');
end
fprintf(fid,'%90s\r\n','###############################################################################################');

fprintf(fid,'%12s %32s %14s %14s\r\n', 'Frekans(MHz)','Toplam_Kazanç(dBi)','Alt Limit(dBi)','Sonuç');
if(gainsum1030>=15)
    fprintf(fid,'%12.0f %32.4f %14.4f %14s\r\n', 1030,gainsum1030,15,'GEÇTÝ');
else
    fprintf(fid,'%12.0f %32.4f %14.4f %14s\r\n', 1030,gainsum1030,15,'KALDI');
end
if(gainsum1090>=15)
    fprintf(fid,'%12.0f %32.4f %14.4f %14s\r\n', 1090,gainsum1090,15,'GEÇTÝ');
else
    fprintf(fid,'%12.0f %32.4f %14.4f %14s\r\n', 1090,gainsum1090,15,'KALDI');
end
fprintf(fid,'%90s\r\n','###############################################################################################');

fclose all;