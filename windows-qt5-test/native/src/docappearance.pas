unit DocAppearance;
{$mode objfpc}{$H+}
interface
uses DocumentOptions;
function FontArguments(const Style:TFontOptions):string;
function AppearancePreamble(const Options:TDocumentOptions; const FileName:string; Continuations:Boolean; Landscape:Boolean=False):string;
function StyledMath(const Markup:string; const Options:TDocumentOptions; BlockSize:Double):string;
implementation
uses WinProcessArgs,SysUtils,StrUtils,Math;
function Q(const S:string):string;
begin Result:='"'+StringReplace(StringReplace(StringReplace(S,'\','\\',[rfReplaceAll]),'"','\"',[rfReplaceAll]),#10,'\n',[rfReplaceAll])+'"' end;
function N(V:Double):string;
var F:TFormatSettings;
begin F:=DefaultFormatSettings; F.DecimalSeparator:='.'; Result:=FloatToStr(V,F) end;
function FontArguments(const Style:TFontOptions):string;
begin Result:='font: '+Q(Style.Font)+', size: '+N(Style.Size)+'pt, fill: rgb('+Q(Style.Color)+')' end;
function StyledMath(const Markup:string; const Options:TDocumentOptions; BlockSize:Double):string;
var M,D:TFontOptions; Defaults:TDocumentOptions; Scale:Double;
begin
 Result:=Markup; Defaults:=DefaultDocumentOptions; M:=Options.Styles[dsMath]; D:=Options.Styles[dsDescription]; Scale:=1;
 if BlockSize>0 then Scale:=BlockSize/M.Size; M.Size*=Scale; D.Size*=Scale;
 if (M.Size<>12) or (M.Font<>Defaults.Styles[dsMath].Font) or (M.Color<>Defaults.Styles[dsMath].Color) then
 Result:=StringReplace(Result,'#text(size: 12pt)','#text('+FontArguments(M)+')',[rfReplaceAll]);
 if (D.Size<>9) or (D.Font<>Defaults.Styles[dsDescription].Font) or (D.Font<>Options.Styles[dsBody].Font) or (D.Color<>Defaults.Styles[dsDescription].Color) then
 Result:=StringReplace(Result,'#text(size: 9pt, fill: rgb("#526070"), ','#text('+FontArguments(D)+', ',[rfReplaceAll]);
end;
function AppearancePreamble(const Options:TDocumentOptions; const FileName:string; Continuations:Boolean; Landscape:Boolean):string;
var HeaderBody,FooterBody,Picture,Root,Path:string; HLast,FLast,I:Integer; HeaderHeight,FooterHeight,Top,Bottom,Reserve,Offset,TextWidth,PageWidth:Double; VisualLines:Integer; HasHeader,HasFooter:Boolean;
 function Lines(const Values:array of string; Last:Integer):string;
 var J:Integer;
 begin Result:=''; for J:=0 to Last do begin if J>0 then Result+='#linebreak()'; Result+='#text('+Q(Values[J])+')' end end;
begin
 HLast:=-1; FLast:=-1;
 for I:=0 to 2 do if Options.HeaderLines[I]<>'' then HLast:=I;
 for I:=0 to 1 do if Options.FooterLines[I]<>'' then FLast:=I;
 HasHeader:=(HLast>=0) or (Options.HeaderImage<>'') or Options.HeaderRule;
 HasFooter:=(FLast>=0) or Options.FooterRule;
 HeaderHeight:=0; FooterHeight:=12; Reserve:=0; Offset:=0;
 PageWidth:=210+87*Ord(Landscape);
 TextWidth:=(PageWidth-Options.MarginLeft-Options.MarginRight)*72/25.4;
 if Options.HeaderImage<>'' then begin
 if Options.HeaderImageWidth>PageWidth-Options.MarginLeft-Options.MarginRight then raise Exception.Create('Header image width exceeds the printable page width.');
 if Options.HeaderImagePosition='center' then TextWidth:=(TextWidth-(Options.HeaderImageWidth+8)*72/25.4)/2
 else TextWidth-=(Options.HeaderImageWidth+6)*72/25.4;
 end;
 if (HLast>=0) and (TextWidth<12*72/25.4) then raise Exception.Create('Header logo and margins leave too little room for text. Reduce the logo width or margins.');
 if HasHeader then begin
 VisualLines:=0;
 for I:=0 to HLast do VisualLines+=Max(1,Ceil(Length(Options.HeaderLines[I])*Options.Styles[dsHeader].Size/Max(1,TextWidth)));
 HeaderHeight:=VisualLines*Options.Styles[dsHeader].Size*1.5;
 if Options.HeaderImage<>'' then HeaderHeight:=Max(HeaderHeight,Options.HeaderImageHeight*72/25.4);
 if Options.HeaderRule then HeaderHeight+=7;
 Offset:=HeaderHeight+5;
 end;
 if Continuations then Reserve:=Max(36,Options.Styles[dsHeader].Size*4);
 Top:=Max(Options.MarginTop*72/25.4,(5*72/25.4+HeaderHeight+Reserve+8)*Ord(HasHeader or Continuations));
 if HasFooter then begin
 TextWidth:=Max(1,(PageWidth-Options.MarginLeft-Options.MarginRight-20)*72/25.4); VisualLines:=0;
 for I:=0 to FLast do VisualLines+=Max(1,Ceil(Length(Options.FooterLines[I])*Options.Styles[dsFooter].Size/TextWidth));
 FooterHeight:=Max(1,VisualLines)*Options.Styles[dsFooter].Size*1.5+7*Ord(Options.FooterRule);
 end;
 Bottom:=Max(Options.MarginBottom*72/25.4,(FooterHeight+8)/0.7);
 if Top+Bottom > (297-30-87*Ord(Landscape))*72/25.4 then
 raise Exception.Create('Header, footer and margins leave less than 30 mm for document content. Reduce their sizes or margins.');

 HeaderBody:=Lines(Options.HeaderLines,HLast); FooterBody:=Lines(Options.FooterLines,FLast); Picture:='';
 if Options.HeaderImage<>'' then begin
 Root:=IncludeTrailingPathDelimiter(ExtractFilePath(ExpandFileName(FileName))); Path:=ExpandFileName(Root+Options.HeaderImage);
 if (Options.HeaderImage[1]=PathDelim) or not StartsStr(Root,Path) then raise Exception.Create('header-image must be inside the document folder.');
 if not FileExists(Path) then raise Exception.Create('Header image not found: '+Options.HeaderImage);
 Picture:='#image('+Q('/'+TypstPath(Copy(Path,Length(Root)+1,MaxInt)))+', width: '+N(Options.HeaderImageWidth)+'mm, height: '+N(Options.HeaderImageHeight)+'mm, fit: "contain")';
 case Options.HeaderImagePosition of
 'left':HeaderBody:='#grid(columns: (auto, 1fr), column-gutter: 6mm, align: horizon, ['+Picture+'], ['+HeaderBody+'])';
 'center':HeaderBody:='#grid(columns: (1fr, auto, 1fr), column-gutter: 4mm, align: horizon, [], ['+Picture+'], ['+HeaderBody+'])';
 'right':HeaderBody:='#grid(columns: (1fr, auto), column-gutter: 6mm, align: horizon, ['+HeaderBody+'], ['+Picture+'])';
 end;
 end;
 if Options.HeaderRule then HeaderBody+='#block(above: 3pt)[#line(length: 100%, stroke: 0.4pt + rgb("#9ba5af"))]';
 if Options.FooterRule then FooterBody:='#block(below: 3pt)[#line(length: 100%, stroke: 0.4pt + rgb("#9ba5af"))]'+FooterBody;
 Result:='#let tm-margin-left = '+N(Options.MarginLeft)+'mm'+#10+
 '#let tm-margin-top = '+N(Top)+'pt'+#10+
 '#let tm-continuation-header-offset = '+N(Offset)+'pt'+#10+
 '#let tm-header-font = '+Q(Options.Styles[dsHeader].Font)+#10+
 '#let tm-header-size = '+N(Options.Styles[dsHeader].Size)+'pt'+#10+
 '#let tm-header-color = rgb('+Q(Options.Styles[dsHeader].Color)+')'+#10+
 '#set page(margin: (top: '+N(Top)+'pt, bottom: '+N(Bottom)+'pt, left: '+N(Options.MarginLeft)+'mm, right: '+N(Options.MarginRight)+'mm), header-ascent: 80%, footer-descent: 30%)'+#10+
 '#set text('+FontArguments(Options.Styles[dsBody])+')'+#10+
 '#show math.equation: set text(font: '+Q(Options.Styles[dsMath].Font)+', fill: rgb('+Q(Options.Styles[dsMath].Color)+'))'+#10;
 for I:=1 to 3 do Result+='#show heading.where(level: '+IntToStr(I)+'): set text('+FontArguments(Options.Styles[TDocumentStyle(Ord(dsHeading1)+I-1)])+')'+#10;
 Result+='#let tm-document-header() = [#place(top + left, box(width: 100%)[#set text('+FontArguments(Options.Styles[dsHeader])+')'+#10+
 '#set par(leading: 0.3em)'+#10+'#show math.equation: set text(fill: tm-header-color)'+#10+HeaderBody+'])]'+#10+
 '#let tm-document-footer() = [#set text('+FontArguments(Options.Styles[dsFooter])+')'+#10+'#set par(leading: 0.3em)'+#10;
 if HasFooter then Result+='#grid(columns: (1fr, auto), column-gutter: 6mm, ['+FooterBody+'], [#counter(page).display("1")])'
 else Result+='#align(center)[#counter(page).display("1")]';
 Result+=']'+#10+
 '#let tm-running-header(extra) = context layout(size => place(top + left, dx: tm-margin-left, dy: 5mm, block(width: size.width - tm-margin-left - '+N(Options.MarginRight)+'mm)[#tm-document-header()#extra()]))'+#10+
 '#set page(header: none, background: align(top + left, context tm-running-header(() => [])), footer: context tm-document-footer())'+#10;
end;
end.
