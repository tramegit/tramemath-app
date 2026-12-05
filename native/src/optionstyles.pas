unit OptionStyles;
{$mode objfpc}{$H+}
interface
uses Classes,SysUtils,DocumentOptions,CalcMetadata;
function StylesDirectory:string;
procedure ListStyles(Names,Paths:TStrings);
function SaveStyle(const Name:string; const Options:TDocumentOptions; const Existing:string=''):string;
function SaveDocumentStyle(const Name:string; const Options:TDocumentOptions; const Metadata:TDocumentMetadata; const DocumentDirectory:string; const Existing:string=''):string;
procedure LoadDocumentStyle(const Path,DocumentDirectory:string; out Options:TDocumentOptions; var Metadata:TDocumentMetadata);
procedure DeleteStyle(const Path:string);
procedure RenameStyle(const Path,Name:string);
implementation
uses AppPaths,BaseUnix,StrUtils,MD5;
function StylesDirectory:string;
var Base,Data,Marker:string; Info:Stat; Handle:Integer;
begin
 Result:=GetEnvironmentVariable('TRAMEMATH_USER_STYLES'); if Result<>'' then Exit(ExpandFileName(Result));
 Data:=''; try Data:=ApplicationDataDirectory; if DirectoryExists(Data+'src') then Exit(Data+'styles') except end;
 Base:=GetEnvironmentVariable('XDG_DATA_HOME'); if (Base='') or (Base[1]<>'/') then Base:=GetUserDir+'.local/share';
 Result:=IncludeTrailingPathDelimiter(Base)+'tramemath/styles'; if Data<>'' then begin
 Marker:=IncludeTrailingPathDelimiter(Result)+'.initialized';
 if fpLStat(PChar(Marker),Info)<>0 then begin
 SeedEditableDirectory(Data+'styles',Result,['.calcstyle','.png','.jpg','.jpeg','.svg','.webp']);
 Handle:=fpOpen(PChar(Marker),O_WRONLY or O_CREAT or O_EXCL,&600);
 if Handle>=0 then fpClose(Handle);
 end;
 end;
end;
procedure ValidName(const Name:string);
begin
 if (Trim(Name)='') or (Name<>ExtractFileName(Name)) or (Pos('/',Name)>0) or (Pos('\',Name)>0) or (Name[1]='.') then raise Exception.Create('Enter a style name without path separators or a leading dot.');
end;
procedure ValidPath(const Path:string);
var S:Stat;
begin
 if (ExtractFilePath(ExpandFileName(Path))<>IncludeTrailingPathDelimiter(ExpandFileName(StylesDirectory))) or (ExtractFileExt(Path)<>'.calcstyle') then raise Exception.Create('Choose a style in the styles folder.');
 if (fpLStat(PChar(Path),S)=0) and ((S.st_mode and S_IFMT)<>S_IFREG) then raise Exception.Create('The style must be a regular text file.');
end;
procedure ListStyles(Names,Paths:TStrings);
var R:TSearchRec; P:string; S:Stat;
begin
 Names.Clear; Paths.Clear;
 if FindFirst(IncludeTrailingPathDelimiter(StylesDirectory)+'*.calcstyle',faAnyFile,R)=0 then
 try repeat P:=IncludeTrailingPathDelimiter(StylesDirectory)+R.Name;
 if (fpLStat(PChar(P),S)=0) and ((S.st_mode and S_IFMT)=S_IFREG) then begin Names.Add(ChangeFileExt(R.Name,'')); Paths.Add(P) end;
 until FindNext(R)<>0 finally FindClose(R) end;
end;
function CopyStyleImage(const Name,SourceRoot,TargetRoot,Subfolder:string):string;
var Source,Target,Relative,Part,Walk:string; Parts:TStringList; I:Integer; Info:Stat; Input,Output:TFileStream;
begin
 Result:=''; if Name='' then Exit;
 if SourceRoot='' then raise Exception.Create('A document folder is required to preserve style images.');
 if (Name[1]='/') or (Pos(':',Name)>0) or (Pos('\',Name)>0) then raise Exception.Create('Style images must use relative file paths.');
 Parts:=TStringList.Create;
 try
 Parts.StrictDelimiter:=True; Parts.Delimiter:='/'; Parts.DelimitedText:=Name; Walk:=IncludeTrailingPathDelimiter(ExpandFileName(SourceRoot));
 for I:=0 to Parts.Count-1 do begin
 Part:=Parts[I]; if (Part='..') or (Part='') then raise Exception.Create('Invalid style image path.'); if Part='.' then Continue;
 Walk+=Part;
 if (fpLStat(PChar(Walk),Info)<>0) or ((Info.st_mode and S_IFMT)=S_IFLNK) then raise Exception.Create('Style image is missing or uses a symbolic link: '+Name);
 if I<Parts.Count-1 then Walk+=PathDelim;
 end;
 Source:=Walk;
 if (Info.st_mode and S_IFMT)<>S_IFREG then raise Exception.Create('Style image must be a regular file.');
 Relative:=Subfolder+'/'+MD5Print(MD5File(Source))+LowerCase(ExtractFileExt(Name)); Target:=IncludeTrailingPathDelimiter(TargetRoot)+Relative;
 if (fpLStat(PChar(ExcludeTrailingPathDelimiter(ExtractFilePath(Target))),Info)=0) and ((Info.st_mode and S_IFMT)<>S_IFDIR) then raise Exception.Create('The style image folder must be a regular folder.');
 ForceDirectories(ExtractFilePath(Target));
 if fpLStat(PChar(Target),Info)=0 then begin
 if ((Info.st_mode and S_IFMT)<>S_IFREG) or (MD5Print(MD5File(Target))<>MD5Print(MD5File(Source))) then raise Exception.Create('The stored style image has unexpected contents: '+Target);
 end else begin
 Input:=TFileStream.Create(Source,fmOpenRead or fmShareDenyWrite);
 try Output:=TFileStream.Create(Target,fmCreate); try Output.CopyFrom(Input,0) finally Output.Free end finally Input.Free end;
 end;
 Result:=Relative;
 finally Parts.Free end;
end;
function SaveStyle(const Name:string; const Options:TDocumentOptions; const Existing:string):string;
var M:TDocumentMetadata;
begin M:=Default(TDocumentMetadata); M.Language:='en'; Result:=SaveDocumentStyle(Name,Options,M,'',Existing) end;
function SaveDocumentStyle(const Name:string; const Options:TDocumentOptions; const Metadata:TDocumentMetadata; const DocumentDirectory:string; const Existing:string):string;
var L:TStringList; Temp:string; G:TGUID; H:THandle; Data:string; O:TDocumentOptions; M:TDocumentMetadata;
begin
 ValidName(Name); ValidateDocumentOptions(Options); ForceDirectories(StylesDirectory);
 if Existing<>'' then Result:=Existing else Result:=IncludeTrailingPathDelimiter(StylesDirectory)+Trim(Name)+'.calcstyle';
 ValidPath(Result); if (Existing='') and FileExists(Result) then raise Exception.Create('A style with this name exists. Select it and use Update.');
 O:=Options; M:=Default(TDocumentMetadata); M.Language:='en';
 O.HeaderImage:=CopyStyleImage(O.HeaderImage,DocumentDirectory,StylesDirectory,'assets');
 M.CoverImage:=CopyStyleImage(Metadata.CoverImage,DocumentDirectory,StylesDirectory,'assets');
 M.ClientImage:=CopyStyleImage(Metadata.ClientImage,DocumentDirectory,StylesDirectory,'assets');
 CreateGUID(G); Temp:=IncludeTrailingPathDelimiter(StylesDirectory)+'.style-'+GUIDToString(G)+'.tmp';
 L:=TStringList.Create;
 try Data:=WriteMetadata(WriteDocumentOptions('',O),M); L.Text:=Data; L.SaveToFile(Temp);
 if Existing<>'' then begin if not RenameFile(Temp,Result) then raise Exception.Create('Could not update the style.') end
 else begin H:=fpLink(PChar(Temp),PChar(Result)); if H<>0 then raise Exception.Create('Could not create the style without replacing an existing file.') end;
 finally DeleteFile(Temp); L.Free end;
end;
procedure LoadDocumentStyle(const Path,DocumentDirectory:string; out Options:TDocumentOptions; var Metadata:TDocumentMetadata);
var L:TStringList; M:TDocumentMetadata; O:TDocumentOptions; Body,Header:string;
 function RestoreImage(const Name:string):string;
 var SourceRoot:string;
 begin
 SourceRoot:=StylesDirectory;
 if (Name<>'') and not FileExists(IncludeTrailingPathDelimiter(SourceRoot)+Name) and FileExists(IncludeTrailingPathDelimiter(DocumentDirectory)+Name) then SourceRoot:=DocumentDirectory;
 Result:=CopyStyleImage(Name,SourceRoot,DocumentDirectory,'style-images');
 end;
begin
 ValidPath(Path); L:=TStringList.Create;
 try
 L.LoadFromFile(Path); O:=ReadDocumentOptions(L.Text); ReadMetadata(L.Text,M,Body,Header);
 O.HeaderImage:=RestoreImage(O.HeaderImage);
 M.CoverImage:=RestoreImage(M.CoverImage);
 M.ClientImage:=RestoreImage(M.ClientImage);
 Options:=O; Metadata.CoverImage:=M.CoverImage; Metadata.ClientImage:=M.ClientImage;
 finally L.Free end;
end;
procedure DeleteStyle(const Path:string);
begin ValidPath(Path); if not DeleteFile(Path) then raise Exception.Create('Could not delete the style.') end;
procedure RenameStyle(const Path,Name:string);
var Target:string;
begin
 ValidPath(Path); ValidName(Name); Target:=IncludeTrailingPathDelimiter(StylesDirectory)+Trim(Name)+'.calcstyle';
 if Target=Path then Exit;
 if fpLink(PChar(Path),PChar(Target))<>0 then raise Exception.Create('That style name already exists or cannot be created.');
 if not DeleteFile(Path) then begin DeleteFile(Target); raise Exception.Create('Could not rename the style.') end;
end;
end.
