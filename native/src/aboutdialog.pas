unit AboutDialog;
{$mode objfpc}{$H+}
interface
uses Classes,Forms,Controls,StdCtrls,ExtCtrls,ComCtrls;
type TAboutDialog=class(TForm)
 public constructor Create(AOwner:TComponent); override;
 private procedure LinkClick(Sender:TObject);
 end;
implementation
uses Graphics,LCLIntf,AppPaths,SysUtils;
constructor TAboutDialog.Create(AOwner:TComponent);
var Header,Actions:TPanel; Title:TLabel; Tabs:TPageControl; Page:TTabSheet; Memo:TMemo; Button:TButton;
 procedure InfoPage(const Caption,Body:string);
 begin
 Page:=TTabSheet.Create(Self); Page.PageControl:=Tabs; Page.Caption:=Caption;
 Memo:=TMemo.Create(Self); Memo.Parent:=Page; Memo.Align:=alClient; Memo.ReadOnly:=True; Memo.ScrollBars:=ssAutoVertical; Memo.BorderStyle:=bsNone; Memo.WordWrap:=True; Memo.BorderSpacing.Around:=12; Memo.Text:=Body;
 end;
 procedure Link(const Caption,URL:string; Left,Top:Integer);
 var L:TLabel;
 begin
 L:=TLabel.Create(Self); L.Parent:=Actions; L.Caption:=Caption; L.Hint:=URL; L.ShowHint:=True; L.Cursor:=crHandPoint; L.Font.Color:=clBlue; L.Font.Style:=[fsUnderline]; L.Left:=Left; L.Top:=Top; L.OnClick:=@LinkClick;
 end;
begin
 inherited CreateNew(AOwner); Name:='AboutDialog'; Caption:='About TrameMath'; Position:=poOwnerFormCenter; BorderStyle:=bsDialog; ClientWidth:=730; ClientHeight:=550; Font.Name:='DejaVu Sans'; Font.Size:=10;
 Header:=TPanel.Create(Self); Header.Parent:=Self; Header.Align:=alTop; Header.Height:=68; Header.BevelOuter:=bvNone; Header.Caption:='';
 Title:=TLabel.Create(Self); Title.Parent:=Header; Title.Left:=18; Title.Top:=14; Title.Font.Size:=20; Title.Font.Style:=[fsBold]; Title.Caption:='TrameMath '+AppVersion;
 Actions:=TPanel.Create(Self); Actions.Parent:=Self; Actions.Align:=alBottom; Actions.Height:=110; Actions.BevelOuter:=bvNone; Actions.Caption:='';
 Link('TRAMETOOLS website','https://trametools.com',18,10);
 Link('About the author','https://trametools.com/sobre.php?lang=pt',250,10);
 Link('GitHub / source code','https://github.com/TrameGit/tramemath-app',18,40);
 Button:=TButton.Create(Self); Button.Parent:=Actions; Button.Caption:='Close'; Button.SetBounds(600,66,110,32); Button.ModalResult:=mrOK; Button.Default:=True; Button.Cancel:=True;
 Tabs:=TPageControl.Create(Self); Tabs.Parent:=Self; Tabs.Align:=alClient; Tabs.BorderSpacing.Left:=12; Tabs.BorderSpacing.Right:=12;
 InfoPage('Project','Open-source engineering worksheets'+LineEnding+LineEnding+
 'TrameMath is developed for calculation reports, procedure documentation, research and teaching at TRAMETOOLS Engenharia e Tecnologia.'+LineEnding+LineEnding+
 'Its central value is the technical content collected in readable .calc documents: reusable calculations, functions, examples and engineering knowledge.'+LineEnding+LineEnding+
 'The native Pascal/Lazarus application works offline, combines text with unit-aware mathematics and plots, and exports PDF, editable DOCX and ODT reports.'+LineEnding+LineEnding+
 'Copyright (c) 2026 Paulo C. Ormonde / TRAMETOOLS Engenharia e Tecnologia.'+LineEnding+'Project source code: MIT License. Third-party components retain their own licences.');
 InfoPage('Author','Paulo C. Ormonde'+LineEnding+'Civil engineer, MSc in Structures, teacher and software developer.'+LineEnding+LineEnding+
 'More than 30 years connecting professional practice, academic knowledge and technology.'+LineEnding+LineEnding+
 'MSc in Structures - Universidade Federal de Sao Carlos (UFSCar), 2013.'+LineEnding+
 'Specialization in Structural Engineering - Unilins, 2010.'+LineEnding+
 'Civil Engineering - Universidade Sao Francisco, 2001.'+LineEnding+LineEnding+
 'Author of TRAME 5.2, an educational program for linear and nonlinear analysis of plane frames.'+LineEnding+LineEnding+
 'Biography source: https://trametools.com/sobre.php?lang=pt');
 InfoPage('Credits','Free Pascal - native Pascal compiler and runtime.'+LineEnding+
 'Lazarus LCL - native interface; modified LGPL with linking exception.'+LineEnding+'SynEdit - source editor; MPL-1.1 or GPL-2.0-or-later (per-file terms).'+LineEnding+LineEnding+
 'Typst - offline PDF typesetting and SVG/plot rendering; Apache-2.0.'+LineEnding+
 'Pandoc - editable DOCX/ODT conversion; GPL-2.0-or-later. Invoked as a separate program.'+LineEnding+LineEnding+
 'Poppler GLib and Cairo - native PDF page rasterization; GPL and LGPL/MPL terms apply to their respective components.'+LineEnding+
 'GTK, GLib, Pango and GdkPixbuf - Linux desktop integration; respective upstream licences.'+LineEnding+LineEnding+
 'DejaVu fonts and New Computer Modern mathematics - font authors and their respective font licences.'+LineEnding+LineEnding+
 'GNU Octave - numerical compatibility references and independent developer checks. Not required at runtime. Gnuplot is not needed for native graphs.'+LineEnding+LineEnding+
 'Detailed credits and upstream links are in THIRD_PARTY_NOTICES.md and the bundled licences directory.');
end;
procedure TAboutDialog.LinkClick(Sender:TObject);
begin if Sender is TLabel then OpenURL(TLabel(Sender).Hint) end;
end.
