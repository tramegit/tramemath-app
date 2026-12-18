unit OfficeMarkup;
{$mode objfpc}{$H+}
interface
uses Classes,ImageSyntax,CalcMetadata;
procedure SetOfficeExportCancellation(Thread:TThread);
procedure CheckOfficeExportCancellation;
function OfficeText(const S:string):string;
function OfficeAnswer(const Answer:string; DisplayMode:Boolean):string;
function OfficeColumns(Items:TStrings):string;
function OfficeImageWidth(const Width:string; AvailableWidth:Double):string;
function OfficeImage(const Ref:TImageReference; const SourceFile,Root,Assets:string; AvailableWidth:Double):string;
function OfficePlot(const SVG,Assets:string):string;
function OfficeCover(const M:TDocumentMetadata; const SourceFile,Root,Assets:string; AvailableWidth:Double):string;
function RasterOfficeImage(const Path,Assets:string; ForcePNG:Boolean=False):string;
procedure OfficeRun(const Executable:string; const Args:array of string; const Directory:string; out Log:string);
implementation
uses WinProcessArgs,SystemSettings,SysUtils,StrUtils,Math,Process,OfficeMath,MD5,FPImage,FPReadPNG,FPReadJPEG;
type TOfficeThreadAccess=class(TThread);
threadvar Cancellation:TThread;
procedure SetOfficeExportCancellation(Thread:TThread);
begin Cancellation:=Thread end;
procedure CheckOfficeExportCancellation;
begin if (Cancellation<>nil) and TOfficeThreadAccess(Cancellation).Terminated then raise Exception.Create('Document export cancelled.') end;
function OfficeText(const S:string):string;
var C:Char;
begin
 Result:=''; for C in S do case C of
 '\','*','_','`','[',']','<','>','#','|','$','!','{','}':Result+='\'+C;
 #10:Result+='\'+LineEnding;
 #13:;
 else Result+=C end;
end;
function OfficeAnswer(const Answer:string; DisplayMode:Boolean):string;
var A,Description,Stage,Formula:string; K,Start:Integer;
begin
 A:=Answer; Description:=''; K:=Pos(' — ',A);
 if K>0 then begin Description:=Copy(A,K+Length(' — '),MaxInt); A:=Copy(A,1,K-1) end;
 Formula:=''; Start:=1;
 repeat
 K:=PosEx(' = ',A,Start); if K=0 then Stage:=Copy(A,Start,MaxInt) else Stage:=Copy(A,Start,K-Start);
 if Formula<>'' then Formula+=' = ';
 Formula+=OfficeMathExpression(Stage); if K=0 then Break; Start:=K+3;
 until False;
 if DisplayMode then begin
 Result:=''; if Description<>'' then Result+='::: {custom-style="Calculation Description"}'+LineEnding+OfficeText(Description)+LineEnding+':::'+LineEnding+LineEnding;
 Result+='::: {custom-style="Calculation Math"}'+LineEnding+'$$'+LineEnding+Formula+LineEnding+'$$'+LineEnding+':::'+LineEnding+LineEnding;
 end else begin Result:='$'+Formula+'$'; if Description<>'' then Result+=' — '+OfficeText(Description) end;
end;
function OfficeColumns(Items:TStrings):string;
var I:Integer;
begin
 Result:=':::: {.tm-parallel}'+LineEnding;
 for I:=0 to Items.Count-1 do Result+='::: {.tm-cell}'+LineEnding+Items[I]+LineEnding+':::'+LineEnding;
 Result+='::::'+LineEnding+LineEnding;
end;
procedure OfficeRun(const Executable:string; const Args:array of string; const Directory:string; out Log:string);
var P:TProcess; I,N:Integer; Started:QWord; Buffer:array[0..4095]of Byte; Chunk:string;
begin
 CheckOfficeExportCancellation; P:=TProcess.Create(nil); Log:='';
 try
 P.Executable:=Executable; P.CurrentDirectory:=Directory; for I:=0 to High(Args) do P.Parameters.Add(WindowsArgument(Args[I]));
 P.Options:=[poUsePipes,poStderrToOutPut,poNoConsole]; P.Execute; Started:=GetTickCount64;
 repeat
 while P.Output.NumBytesAvailable>0 do begin N:=P.Output.Read(Buffer,SizeOf(Buffer)); SetString(Chunk,PChar(@Buffer[0]),N); Log+=Chunk end;
 if P.Running then begin
 if (Cancellation<>nil) and TOfficeThreadAccess(Cancellation).Terminated then begin P.Terminate(1); P.WaitOnExit; raise Exception.Create('Document export cancelled.') end;
 if GetTickCount64-Started>120000 then begin P.Terminate(1); P.WaitOnExit; raise Exception.Create('Document export exceeded the two-minute limit.') end;
 Sleep(10);
 end;
 until not P.Running;
 while P.Output.NumBytesAvailable>0 do begin N:=P.Output.Read(Buffer,SizeOf(Buffer)); SetString(Chunk,PChar(@Buffer[0]),N); Log+=Chunk end;
 if P.ExitStatus<>0 then raise Exception.Create(ExtractFileName(Executable)+': '+Log);
 finally P.Free end;
end;
function TypstQuote(const S:string):string;
begin Result:='"'+StringReplace(StringReplace(S,'\','\\',[rfReplaceAll]),'"','\"',[rfReplaceAll])+'"' end;
function RasterOfficeImage(const Path,Assets:string; ForcePNG:Boolean):string;
var Base,SVGPath,Input,Log,Typst,Ext:string; L:TStringList; Source,Dest:TFileStream;
begin
 CheckOfficeExportCancellation; Result:=Path; Ext:=LowerCase(ExtractFileExt(Path)); if (Ext<>'.svg') and (not ForcePNG or (Ext='.png')) then Exit;
 Base:='image-'+MD5Print(MD5File(Path)); SVGPath:=IncludeTrailingPathDelimiter(Assets)+Base+Ext; Result:=IncludeTrailingPathDelimiter(Assets)+Base+'.png';
 if FileExists(Result) then Exit;
 if ExpandFileName(Path)<>ExpandFileName(SVGPath) then begin
 Source:=TFileStream.Create(Path,fmOpenRead or fmShareDenyWrite);
 try Dest:=TFileStream.Create(SVGPath,fmCreate); try Dest.CopyFrom(Source,0) finally Dest.Free end finally Source.Free end;
 end;
 Input:=IncludeTrailingPathDelimiter(Assets)+Base+'.typ'; Typst:=ExtractFilePath(ExpandFileName(ParamStr(0)))+'typst.exe';
 if not FileExists(Typst) then raise Exception.Create('Bundled Typst was not found for image conversion.');
 L:=TStringList.Create;
 try L.Text:='#set page(width: auto, height: auto, margin: 0pt)'+LineEnding+'#image('+TypstQuote(Base+Ext)+', width: 170mm)'; L.SaveToFile(Input) finally L.Free end;
 OfficeRun(Typst,['compile','--root',Assets,'--ppi','144',Input,Result],Assets,Log);
end;
function ImageTarget(const Path:string):string;
var C:Char;
begin
 Result:=''; for C in Path do if C in [' ',#9,#10,#13,'%','#','<','>','(',')','[',']','"','\'] then Result+='%'+IntToHex(Ord(C),2) else Result+=C;
end;
function OfficeImageWidth(const Width:string; AvailableWidth:Double):string;
var V,Factor:Double; F:TFormatSettings; K:Integer; Units:string;
begin
 F:=DefaultFormatSettings; F.DecimalSeparator:='.'; K:=1;
 while (K<=Length(Width)) and (Width[K] in ['0'..'9','.']) do Inc(K);
 V:=StrToFloat(Copy(Width,1,K-1),F); Units:=Copy(Width,K,MaxInt); Factor:=1;
 case Units of '%':Factor:=AvailableWidth/100; 'cm':Factor:=10; 'in':Factor:=25.4; 'pt':Factor:=25.4/72 end;
 if Units='%' then Result:=FloatToStr(V*Factor,F)+'mm' else Result:=FloatToStr(Min(AvailableWidth,V*Factor),F)+'mm';
end;
function OfficeImage(const Ref:TImageReference; const SourceFile,Root,Assets:string; AvailableWidth:Double):string;
var Path,Width:string; V:Double; F:TFormatSettings;
begin
 Path:=ExpandFileName(ExtractFilePath(SourceFile)+Ref.Target);
 if not StartsStr(Root,Path) then raise Exception.Create('Image is outside the working folder.');
 if not FileExists(Path) then raise Exception.Create('Image not found: '+Ref.Target);
 Path:=RasterOfficeImage(Path,Assets); Width:=OfficeImageWidth(Ref.Width,AvailableWidth);
 if EndsStr('%',Width) then begin
 F:=DefaultFormatSettings; F.DecimalSeparator:='.'; V:=StrToFloat(Copy(Width,1,Length(Width)-1),F)*AvailableWidth/100;
 Width:=FloatToStr(V,F)+'mm';
 end;
 Result:='!['+OfficeText(Ref.AltText)+'](<'+ImageTarget(Path)+'>){width='+Width+'}';
end;
function OfficePlot(const SVG,Assets:string):string;
var Path:string; L:TStringList;
begin
 Path:=IncludeTrailingPathDelimiter(Assets)+'plot-'+MD5Print(MD5String(SVG))+'.svg'; L:=TStringList.Create;
 try L.Text:=SVG; L.SaveToFile(Path) finally L.Free end;
 Path:=RasterOfficeImage(Path,Assets); Result:='![Calculation plot](<'+ImageTarget(Path)+'>){width=100%}'+LineEnding+LineEnding;
end;
function OfficeCover(const M:TDocumentMetadata; const SourceFile,Root,Assets:string; AvailableWidth:Double):string;
var Ref:TImageReference; Logos:TStringList; ProjectLabel,ClientLabel,AuthorLabel,DateLabel,RevisionLabel:string;
 procedure Detail(const LabelText,Value:string);
 begin if Value<>'' then Result+='**'+LabelText+':** '+OfficeText(Value)+LineEnding+LineEnding end;
 procedure Logo(const Name:string);
 var Path:string; Img:TFPMemoryImage; F:TFormatSettings; Width:Double;
 begin
 if Name='' then Exit;
 Path:=ExpandFileName(ExtractFilePath(SourceFile)+Name); if not StartsStr(Root,Path) then raise Exception.Create('Cover image is outside the document folder.');
 Path:=RasterOfficeImage(Path,Assets); Img:=TFPMemoryImage.Create(0,0);
 try Img.LoadFromFile(Path); Width:=Min(64,22*Img.Width/Max(1,Img.Height)) finally Img.Free end;
 F:=DefaultFormatSettings; F.DecimalSeparator:='.'; Ref:=Default(TImageReference); Ref.Target:=Name; Ref.Width:=FloatToStr(Width,F)+'mm';
 Logos.Add(OfficeImage(Ref,SourceFile,Root,Assets,AvailableWidth));
 end;

begin
 Result:='::: {.tm-cover-start}'+LineEnding+':::'+LineEnding+LineEnding; ProjectLabel:=ReportLabel(M.Language,rfProject);
 ClientLabel:=ReportLabel(M.Language,rfClient);
 AuthorLabel:=ReportLabel(M.Language,rfAuthor);
 DateLabel:=ReportLabel(M.Language,rfDate);
 RevisionLabel:=ReportLabel(M.Language,rfRevision);
 Logos:=TStringList.Create; try Logo(M.CoverImage); Logo(M.ClientImage); if Logos.Count>0 then Result+=StringReplace(OfficeColumns(Logos),'tm-parallel','tm-cover-logos',[]); finally Logos.Free end;
 if M.Company<>'' then Result+=OfficeText(M.Company)+LineEnding+LineEnding;
 Result+='::: {custom-style="Title"}'+LineEnding+OfficeText(IfThen(M.Title='',ReportLabel(M.Language,rfReport),M.Title))+LineEnding+':::'+LineEnding+LineEnding;
 if M.Subtitle<>'' then Result+='::: {custom-style="Subtitle"}'+LineEnding+OfficeText(M.Subtitle)+LineEnding+':::'+LineEnding+LineEnding;
 Detail(ProjectLabel,M.Project); Detail(ClientLabel,M.Client); Detail(AuthorLabel,M.Author); Detail(DateLabel,M.Date); Detail(RevisionLabel,M.Revision);
 Result+='::: {.tm-pagebreak}'+LineEnding+':::'+LineEnding+LineEnding;
end;
end.
