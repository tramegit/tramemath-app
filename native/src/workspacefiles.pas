unit WorkspaceFiles;
{$mode objfpc}{$H+}
interface
uses Classes, SysUtils;
function SupportedWorkspaceFile(const FileName:string):Boolean;
function NewWorkspacePath(const Folder,Name,RequiredExtension:string):string;
function NewWorkspaceFolderPath(const Folder,Name:string):string;
function SuggestedImportName(const Folder,SourcePath:string):string;
function ImportWorkspaceFile(const SourcePath,Folder,Name:string; CalculateOctave:Boolean=False; CSVHeader:Boolean=False; CSVSeparator:Char=#0; CSVDecimal:Char=#0):string;
function WorkspaceFolderEmpty(const Folder:string):Boolean;
implementation
uses EngineeringCSV,OctaveScript,SMathImport,Contnrs {$IFDEF UNIX},BaseUnix{$ENDIF};
function ExistsAny(const Path:string):Boolean;
{$IFDEF UNIX}var Info:Stat;{$ENDIF}
begin
 {$IFDEF UNIX}Result:=fpLStat(PChar(Path),Info)=0;{$ELSE}Result:=FileExists(Path) or DirectoryExists(Path);{$ENDIF}
end;
function SupportedWorkspaceFile(const FileName:string):Boolean;
var Ext:string;
begin Ext:=LowerCase(ExtractFileExt(FileName)); Result:=(Ext='.calc') or (Ext='.png') end;
procedure ValidateName(const Name:string);
var I:Integer;
begin
 if (Name='') or (Name='.') or (Name='..') or (ExtractFileName(Name)<>Name) then raise Exception.Create('Enter a name without folder paths.');
 if Name[1]='.' then raise Exception.Create('Choose a name without a leading dot.');
 for I:=1 to Length(Name) do if Name[I] in [#0..#31,'/','\','(',')','[',']','"','*','?',':','<','>','|'] then raise Exception.Create('The name contains an unsupported character.');
end;
function NewWorkspacePath(const Folder,Name,RequiredExtension:string):string;
begin
 if not DirectoryExists(Folder) then raise Exception.Create('Destination folder not found: '+Folder);
 ValidateName(Name);
 if (RequiredExtension<>'') and (LowerCase(ExtractFileExt(Name))<>RequiredExtension) then raise Exception.Create('Enter a '+RequiredExtension+' filename.');
 Result:=IncludeTrailingPathDelimiter(ExpandFileName(Folder))+Name;
 if ExistsAny(Result) then raise Exception.Create('A file or folder with this name already exists.');
end;
function NewWorkspaceFolderPath(const Folder,Name:string):string;
begin Result:=NewWorkspacePath(Folder,Name,'') end;
function SuggestedImportName(const Folder,SourcePath:string):string;
var Base,Ext:string; N:Integer;
begin
 Ext:=LowerCase(ExtractFileExt(SourcePath)); if (Ext='.sm') or (Ext='.m') or (Ext='.csv') or (Ext='.tsv') then Ext:='.calc'; Base:=ChangeFileExt(ExtractFileName(SourcePath),'');
 Result:=Base+Ext; N:=2;
 while ExistsAny(IncludeTrailingPathDelimiter(Folder)+Result) do begin Result:=Base+'-'+IntToStr(N)+Ext; Inc(N) end;
end;
function ImportWorkspaceFile(const SourcePath,Folder,Name:string; CalculateOctave:Boolean=False; CSVHeader:Boolean=False; CSVSeparator:Char=#0; CSVDecimal:Char=#0):string;
const PNGSignature:array[0..7] of Byte=($89,$50,$4E,$47,$0D,$0A,$1A,$0A);
var Source:TFileStream; Target:THandleStream; Handle:THandle; Header:array[0..7] of Byte; I:Integer; Converted,AssetPath,Bytes:string; Images:TObjectList; Image:TSMathImage; Created:TStringList; Existing:TFileStream;
begin
 if (LowerCase(ExtractFileExt(SourcePath))='.sm') or (LowerCase(ExtractFileExt(SourcePath))='.m') or (LowerCase(ExtractFileExt(SourcePath))='.csv') or (LowerCase(ExtractFileExt(SourcePath))='.tsv') then begin
 Result:=NewWorkspacePath(Folder,Name,'.calc'); Images:=TObjectList.Create(True); Created:=TStringList.Create;
 try
 if LowerCase(ExtractFileExt(SourcePath))='.m' then Converted:=ImportOctave(SourcePath,CalculateOctave)
 else if (LowerCase(ExtractFileExt(SourcePath))='.csv') or (LowerCase(ExtractFileExt(SourcePath))='.tsv') then Converted:=ImportDelimited(SourcePath,CSVHeader,CSVSeparator,CSVDecimal)
 else Converted:=ConvertSMathFileWithAssets(SourcePath,Images);
 try
 for I:=0 to Images.Count-1 do begin
 Image:=TSMathImage(Images[I]); AssetPath:=IncludeTrailingPathDelimiter(Folder)+Image.FileName;
 if ExistsAny(AssetPath) then begin
 Existing:=TFileStream.Create(AssetPath,fmOpenRead or fmShareDenyWrite);
 try
 if Existing.Size<>Length(Image.Data) then raise Exception.Create('An image destination has different content: '+Image.FileName);
 SetLength(Bytes,Existing.Size); if Length(Bytes)>0 then Existing.ReadBuffer(Bytes[1],Length(Bytes));
 if Bytes<>Image.Data then raise Exception.Create('An image destination has different content: '+Image.FileName);
 finally Existing.Free end;
 Continue;
 end;
 Handle:=fpOpen(PChar(AssetPath),O_WRONLY or O_CREAT or O_EXCL,&666);
 if Handle=THandle(-1) then raise Exception.Create('Could not create the embedded image: '+Image.FileName);
 Created.Add(AssetPath); Target:=THandleStream.Create(Handle);
 try try Target.WriteBuffer(Image.Data[1],Length(Image.Data)) finally Target.Free; FileClose(Handle) end except raise end;
 end;
 Handle:=fpOpen(PChar(Result),O_WRONLY or O_CREAT or O_EXCL,&666);
 if Handle=THandle(-1) then raise Exception.Create('Could not create the destination file; existing files are never overwritten.');
 Created.Add(Result); Target:=THandleStream.Create(Handle);
 try if Converted<>'' then Target.WriteBuffer(Converted[1],Length(Converted)) finally Target.Free; FileClose(Handle) end;
 except for I:=0 to Created.Count-1 do DeleteFile(Created[I]); raise end;
 finally Created.Free; Images.Free end;
 Exit;
 end;
 if not SupportedWorkspaceFile(SourcePath) then raise Exception.Create('Import accepts .png, .calc, Octave .m and SMath .sm files.');
 Result:=NewWorkspacePath(Folder,Name,LowerCase(ExtractFileExt(SourcePath)));
 if ExtractFileExt(Name)<>LowerCase(ExtractFileExt(SourcePath)) then Result:=NewWorkspacePath(Folder,ChangeFileExt(Name,LowerCase(ExtractFileExt(SourcePath))),LowerCase(ExtractFileExt(SourcePath)));
 Source:=TFileStream.Create(SourcePath,fmOpenRead or fmShareDenyWrite);
 try
 if LowerCase(ExtractFileExt(SourcePath))='.png' then begin
 if Source.Read(Header,SizeOf(Header))<>SizeOf(Header) then raise Exception.Create('The source file is not a PNG image.');
 for I:=0 to High(Header) do if Header[I]<>PNGSignature[I] then raise Exception.Create('The source file is not a PNG image.');
 Source.Position:=0;
 end;
 {$IFDEF UNIX}Handle:=fpOpen(PChar(Result),O_WRONLY or O_CREAT or O_EXCL,&666);{$ELSE}Handle:=FileCreate(Result);{$ENDIF}
 if Handle=THandle(-1) then raise Exception.Create('Could not create the destination file; existing files are never overwritten.');
 Target:=THandleStream.Create(Handle);
 try
 try Target.CopyFrom(Source,0) finally Target.Free; FileClose(Handle) end;
 except DeleteFile(Result); raise end;
 finally Source.Free end;
end;
function WorkspaceFolderEmpty(const Folder:string):Boolean;
var R:TSearchRec;
begin
 if not DirectoryExists(Folder) then raise Exception.Create('Folder not found: '+Folder);
 Result:=True;
 if FindFirst(IncludeTrailingPathDelimiter(Folder)+'*',faAnyFile,R)=0 then begin
 try repeat if (R.Name<>'.') and (R.Name<>'..') then Exit(False) until FindNext(R)<>0 finally FindClose(R) end;
 end;
end;
end.
