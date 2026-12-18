unit SystemSettings;
{$mode objfpc}{$H+}
interface
type
 TCommandId=(cmdSide,cmdLines,cmdPasteImage,cmdImage,cmdTable,cmdPlot,cmdRender,cmdDarkPage,cmdOptions,
  cmdFolders,cmdNew,cmdSave,cmdSaveAs,cmdExport,cmdFull,cmdHelp,cmdMath,cmdDark);
 TKeyMap=array[TCommandId] of Word;
 TSystemPrefs=record
  Language:Integer;
  Keys:TKeyMap;
 end;
const
 CommandNames:array[TCommandId] of string=('Side panel','Line numbers','Paste Image','Image','Table',
  'Plot Editor','Render','Dark page','Options','Folders','New .calc','Save','Save as…','Export…',
  'Full Screen','Help','Insert calculation','Dark mode');
 // LCL shortcut masks, also used by the headless state reader.
 Ctrl=$4000; CtrlShift=$6000;
 DefaultKeys:TKeyMap=(Ctrl+66,CtrlShift+76,CtrlShift+86,CtrlShift+73,CtrlShift+84,CtrlShift+80,
  Ctrl+13,CtrlShift+68,Ctrl+188,Ctrl+79,Ctrl+78,Ctrl+83,CtrlShift+83,Ctrl+69,122,112,Ctrl+77,CtrlShift+77);
 LanguageCodes:array[0..15] of string=('en', 'pt', 'es', 'fr', 'de', 'it', 'nl', 'ru', 'pl', 'uk', 'cs', 'sv', 'fi', 'tr', 'ja', 'zh');
 LanguageNames:array[0..High(LanguageCodes)] of string=('English', 'Português (Brasil)', 'Español', 'Français', 'Deutsch',
     'Italiano', 'Nederlands', 'Русский', 'Polski', 'Українська',
     'Čeština', 'Svenska', 'Suomi', 'Türkçe', '日本語', '简体中文');
type TReportField=(rfProject,rfClient,rfAuthor,rfDate,rfRevision,rfReport,rfContents);
const ReportLabels:array[0..High(LanguageCodes),TReportField] of string=(
('Project', 'Client', 'Author', 'Date', 'Revision', 'Calculation report', 'Contents'),
('Projeto', 'Cliente', 'Autor', 'Data', 'Revisão', 'Memória de cálculo', 'Sumário'),
('Proyecto', 'Cliente', 'Autor', 'Fecha', 'Revisión', 'Memoria de cálculo', 'Índice'),
('Projet', 'Client', 'Auteur', 'Date', 'Révision', 'Note de calcul', 'Sommaire'),
('Projekt', 'Kunde', 'Autor', 'Datum', 'Revision', 'Berechnungsbericht', 'Inhaltsverzeichnis'),
('Progetto', 'Cliente', 'Autore', 'Data', 'Revisione', 'Relazione di calcolo', 'Indice'),
('Project', 'Klant', 'Auteur', 'Datum', 'Revisie', 'Rekenrapport', 'Inhoudsopgave'),
('Проект', 'Заказчик', 'Автор', 'Дата', 'Ревизия', 'Расчётная записка', 'Оглавление'),
('Projekt', 'Klient', 'Autor', 'Data', 'Wersja', 'Raport obliczeń', 'Spis treści'),
('Проект', 'Замовник', 'Автор', 'Дата', 'Модифікація', 'Розрахункова записка', 'Зміст'),
('Projekt', 'Klient', 'Autor', 'Datum', 'Revize', 'Výpočetní zpráva', 'Obsah'),
('Projekt', 'Kund', 'Upphovsman', 'Datum', 'Revision', 'Beräkningsrapport', 'Innehåll'),
('Projekti', 'Asiakas', 'Tekijä', 'Päiväys', 'Versio', 'Laskentaraportti', 'Sisällys'),
('Proje', 'Müşteri', 'Yazar', 'Tarih', 'Sürüm', 'Hesap raporu', 'İçindekiler'),
('プロジェクト', '顧客', '作者', '日付', 'リビジョン', '計算書', '目次'),
('项目', '客户', '作者', '日期', '修订版本', '计算报告', '目录'));
function LanguageIndex(const Code:string):Integer;
function ReportLabel(const Code:string; Field:TReportField):string;
implementation
function LanguageIndex(const Code:string):Integer;
var I:Integer;
begin
 for I:=Low(LanguageCodes) to High(LanguageCodes) do if LanguageCodes[I]=Code then Exit(I);
 Result:=-1
end;
function ReportLabel(const Code:string; Field:TReportField):string;
var I:Integer;
begin
 I:=LanguageIndex(Code);
 if I<0 then I:=0;
 Result:=ReportLabels[I,Field]
end;
end.
