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
 inherited CreateNew(AOwner); Name:='AboutDialog'; Caption:='About TRAME Math'; Position:=poOwnerFormCenter; BorderStyle:=bsDialog; ClientWidth:=780; ClientHeight:=640; Font.Name:='DejaVu Sans'; Font.Size:=10;
 Header:=TPanel.Create(Self); Header.Parent:=Self; Header.Align:=alTop; Header.Height:=68; Header.BevelOuter:=bvNone; Header.Caption:='';
 Title:=TLabel.Create(Self); Title.Parent:=Header; Title.Left:=18; Title.Top:=14; Title.Font.Size:=20; Title.Font.Style:=[fsBold]; Title.Caption:='TRAME Math '+AppVersion;
 Actions:=TPanel.Create(Self); Actions.Parent:=Self; Actions.Align:=alBottom; Actions.Height:=144; Actions.BevelOuter:=bvNone; Actions.Caption:='';
 Link('Project page','https://trametools/tm',18,12);
 Link('GitHub / source code','https://github.com/TrameGit/tramemath-app',270,12);
 Link('LinkedIn - Paulo C. Ormonde','https://www.linkedin.com/in/paulo-ormonde-75354836/',18,44);
 Link('TRAMETOOLS website','https://trametools.com',18,76);
 Link('About the author','https://trametools.com/sobre.php?lang=pt',270,76);
 Button:=TButton.Create(Self); Button.Parent:=Actions; Button.Caption:='Close'; Button.SetBounds(650,104,110,32); Button.ModalResult:=mrOK; Button.Default:=True; Button.Cancel:=True;
 Tabs:=TPageControl.Create(Self); Tabs.Parent:=Self; Tabs.Align:=alClient; Tabs.BorderSpacing.Left:=12; Tabs.BorderSpacing.Right:=12;
 InfoPage('Project','TRAME Math is an open-source desktop workspace for readable, reproducible calculation reports. It brings Markdown-style writing, physical units and a practical subset of MATLAB/Octave-style mathematics and programming into editable plain-text .calc files.'+LineEnding+LineEnding+
 'Developed by Paulo C. Ormonde for daily structural-engineering work at TRAMETOOLS, it connects assumptions, equations, images, tables and 2D plots in one document. Its lasting value is the technical content that can be collected, reviewed and reused for calculation reports, procedure documentation, research and teaching.'+LineEnding+LineEnding+
 'Calculations run locally in Pascal. Typst produces the typeset PDF; Pandoc exports DOCX and ODT reports with editable equations. The native interface provides a Plot Editor, worksheet-data tools, reusable function categories, document styles, table templates and clipboard-image insertion. Landscape pages can also be used for presentation-style PDFs.'+LineEnding+LineEnding+
 'TRAME Math is an evolving workflow project, not a complete MATLAB/Octave implementation. Planned directions include 3D plotting, tablet sketches and parametric drawings linked to calculation variables. The application source is MIT licensed; bundled third-party tools retain their own licences.');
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
