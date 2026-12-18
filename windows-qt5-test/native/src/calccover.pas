unit CalcCover;
{$mode objfpc}{$H+}
interface
uses CalcMetadata,DocumentOptions;
function RenderCover(const Metadata:TDocumentMetadata; const FileName:string; Landscape:Boolean):string; overload;
function RenderCover(const Metadata:TDocumentMetadata; const FileName:string; Landscape:Boolean; const Options:TDocumentOptions):string; overload;
implementation
uses WinProcessArgs,SystemSettings,SysUtils,StrUtils,DocAppearance;
function Q(const S:string):string;
begin Result:='"'+StringReplace(StringReplace(StringReplace(S,'\','\\',[rfReplaceAll]),'"','\"',[rfReplaceAll]),#10,'\n',[rfReplaceAll])+'"' end;
function TextBlock(const Value,Size,Weight:string):string;
begin
 Result:=''; if Value='' then Exit;
 Result:='#block(below: 9pt)[#text(size: '+Size+', weight: '+Q(Weight)+', '+Q(Value)+')]'+#10;
end;
function Detail(const Caption,Value:string):string;
begin
 Result:=''; if Value='' then Exit;
 Result:='#block(below: 12pt)[#text(size: 8pt, fill: rgb("#607080"), '+Q(Caption)+')#linebreak()'+
 '#v(4pt)'+TextBlock(Value,'11pt','regular')+']'+#10;
end;
function Logo(const Name,Field,FileName:string):string;
var Root,Path:string;
begin
 Result:=''; if Name='' then Exit;
 Root:=IncludeTrailingPathDelimiter(ExtractFilePath(ExpandFileName(FileName)));
 if (ExtractFileDrive(Name)<>'') or (Name[1]=PathDelim) then raise Exception.Create(Field+': use an image path relative to the document folder.');
 Path:=ExpandFileName(Root+Name);
 if not StartsStr(Root,Path) then raise Exception.Create(Field+': image is outside the document folder.');
 if not FileExists(Path) then raise Exception.Create(Field+': image not found: '+Name);
 Result:='#image('+Q('/'+TypstPath(Copy(Path,Length(Root)+1,MaxInt)))+', width: 64mm, height: 22mm, fit: "contain")';
end;
function RenderCover(const Metadata:TDocumentMetadata; const FileName:string; Landscape:Boolean; const Options:TDocumentOptions):string;
var Title,Main,ClientInfo,CompanyLogo,ClientLogo:string;
 ProjectLabel,ClientLabel,AuthorLabel,DateLabel,RevisionLabel,DefaultTitle:string;
begin
 ProjectLabel:=UTF8Encode(UnicodeUpperCase(UTF8Decode(ReportLabel(Metadata.Language,rfProject))));
 ClientLabel:=UTF8Encode(UnicodeUpperCase(UTF8Decode(ReportLabel(Metadata.Language,rfClient))));
 AuthorLabel:=UTF8Encode(UnicodeUpperCase(UTF8Decode(ReportLabel(Metadata.Language,rfAuthor))));
 DateLabel:=UTF8Encode(UnicodeUpperCase(UTF8Decode(ReportLabel(Metadata.Language,rfDate))));
 RevisionLabel:=UTF8Encode(UnicodeUpperCase(UTF8Decode(ReportLabel(Metadata.Language,rfRevision))));
 DefaultTitle:=ReportLabel(Metadata.Language,rfReport);
 CompanyLogo:=Logo(Metadata.CoverImage,'cover-image',FileName);
 ClientLogo:=Logo(Metadata.ClientImage,'client-image',FileName);
 Title:=Metadata.Title; if Title='' then Title:=DefaultTitle;
 Main:='#block(below: 9pt)[#text('+FontArguments(Options.Styles[dsCoverTitle])+', weight: "bold", '+Q(Title)+')]'+#10;
 if Metadata.Subtitle<>'' then Main+='#block(below: 9pt)[#text('+FontArguments(Options.Styles[dsCoverSubtitle])+', '+Q(Metadata.Subtitle)+')]'+#10;
 if Metadata.Project<>'' then Main+='#v(10pt)'+Detail(ProjectLabel,Metadata.Project);
 ClientInfo:=Detail(ClientLabel,Metadata.Client);
 Result:='#page(numbering: none, header: none, footer: none, background: none)['+#10+
 '#counter(page).update(0)'+#10+'#set text(fill: rgb("#183248"))'+#10;
 if (CompanyLogo<>'') or (ClientLogo<>'') then
 Result+='#grid(columns: (1fr, 1fr), column-gutter: 16mm, align: (left, right), ['+CompanyLogo+'], ['+ClientLogo+'])'+#10+'#v(8mm)'+#10;
 Result+=TextBlock(Metadata.Company,'12pt','medium')+
 '#line(length: 100%, stroke: 1.2pt + rgb("#28718f"))'+#10+'#v(1fr)'+#10;
 if Landscape then begin
 if ClientInfo<>'' then Result+='#grid(columns: (2fr, 1fr), column-gutter: 18mm, ['+Main+'], ['+ClientInfo+'])'+#10
 else Result+=Main;
 end else begin
 Result+='#align(center)['+Main;
 if ClientInfo<>'' then Result+='#v(12mm)'+ClientInfo;
 Result+=']'+#10;
 end;
 Result+='#v(1fr)'+#10+'#line(length: 100%, stroke: 0.5pt + rgb("#ccd6de"))'+#10+'#v(6mm)'+#10+
 '#grid(columns: (1fr, 1fr, 1fr), column-gutter: 10mm, ['+Detail(AuthorLabel,Metadata.Author)+'], ['+
 Detail(DateLabel,Metadata.Date)+'], ['+Detail(RevisionLabel,Metadata.Revision)+'])'+#10+']'+#10+#10;
end;
function RenderCover(const Metadata:TDocumentMetadata; const FileName:string; Landscape:Boolean):string;
begin Result:=RenderCover(Metadata,FileName,Landscape,DefaultDocumentOptions) end;
end.
