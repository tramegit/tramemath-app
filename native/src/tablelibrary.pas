unit TableLibrary;
{$mode objfpc}{$H+}
interface
uses Classes,SysUtils,TableSyntax;
function PersonalTablesDirectory:string;
procedure SeedTableTemplates(const Source,Target:string);
function LoadTableTemplate(const FileName:string):TMarkdownTable;
function SaveTableTemplate(Table:TMarkdownTable; const Folder:string):string;
procedure UpdateTableTemplate(Table:TMarkdownTable; const FileName,Folder:string);
procedure RenameTableTemplateDescription(const FileName,Folder,Description:string);
procedure ListTableTemplates(const Folder:string; Descriptions,Paths,Errors:TStrings);
procedure DeleteTableTemplate(const FileName,Folder:string);
implementation
uses AppPaths,BaseUnix;
function PersonalTablesDirectory:string;
var Data,HomeData:string;
begin
 Result:=GetEnvironmentVariable('TRAMEMATH_USER_TABLES'); if Result<>'' then Exit(ExpandFileName(Result));
 try Data:=ApplicationDataDirectory except Data:='' end;
 if (Data<>'') and DirectoryExists(Data+'src') and DirectoryExists(Data+'bin') then Exit(Data+'tables');
 HomeData:=GetEnvironmentVariable('XDG_DATA_HOME'); if (HomeData='') or (HomeData[1]<>PathDelim) then HomeData:=GetUserDir+'.local/share';
 Result:=IncludeTrailingPathDelimiter(HomeData)+'tramemath/tables';
 if Data<>'' then SeedTableTemplates(Data+'tables',Result);
end;
procedure SeedTableTemplates(const Source,Target:string);
begin SeedEditableDirectory(Source,Target,['.calc']) end;
function LoadTableTemplate(const FileName:string):TMarkdownTable;
var Stream:TFileStream; Lines:TStringList; I:Integer; S:string;
begin
 Result:=nil; Stream:=TFileStream.Create(FileName,fmOpenRead or fmShareDenyWrite); Lines:=TStringList.Create;
 try
 if Stream.Size>1024*1024 then raise Exception.Create('Table template exceeds 1 MB.');
 Lines.LoadFromStream(Stream);
 if (Lines.Count>0) and (Copy(Lines[0],1,3)=#$EF#$BB#$BF) then Lines[0]:=Copy(Lines[0],4,MaxInt);
 for I:=0 to Lines.Count-1 do begin
 S:=Trim(Lines[I]); if (S='') or (S[1]='%') then Continue;
 if TryParseTable(Lines,I,Result) then begin Result.StartLine:=-1; Result.EndLine:=-1; Exit end;
 Break;
 end;
 raise Exception.Create('The template must contain a Markdown table.');
 finally Lines.Free; Stream.Free end;
end;
function SaveTableTemplate(Table:TMarkdownTable; const Folder:string):string;
var Slug,Data,Temporary:string; I,N:Integer; C:Char; Handle:THandle; G:TGUID;
begin
 if (Table=nil) or (Trim(Table.Caption)='') then raise Exception.Create('Enter a table description before saving a template.');
 if not ForceDirectories(Folder) then raise Exception.Create('Could not create the table template folder.');
 Slug:='';
 for I:=1 to Length(Table.Caption) do begin
 C:=Table.Caption[I]; if C in ['A'..'Z'] then C:=Chr(Ord(C)+32);
 if C in ['a'..'z','0'..'9'] then Slug+=C
 else if (Slug<>'') and (Slug[Length(Slug)]<>'-') then Slug+='-';
 if Length(Slug)>=60 then Break;
 end;
 while (Slug<>'') and (Slug[Length(Slug)]='-') do Delete(Slug,Length(Slug),1);
 if Slug='' then Slug:='table';
 if CreateGUID(G)<>0 then raise Exception.Create('Could not create a temporary table file.');
 Temporary:=IncludeTrailingPathDelimiter(Folder)+'.table-'+GUIDToString(G)+'.tmp'; Data:=Table.Markdown;
 Handle:=fpOpen(PChar(Temporary),O_WRONLY or O_CREAT or O_EXCL,&666);
 if Handle=-1 then raise Exception.Create('Could not create the table template.');
 try
 try if (Data<>'') and (fpWrite(Handle,Data[1],Length(Data))<>Length(Data)) then raise Exception.Create('Could not write the complete table template.'); finally fpClose(Handle) end;
 for N:=1 to 10000 do begin
 Result:=IncludeTrailingPathDelimiter(Folder)+Slug; if N>1 then Result+='-'+IntToStr(N); Result+='.calc';
 if fpLink(PChar(Temporary),PChar(Result))=0 then Exit;
 if fpGetErrNo<>ESysEEXIST then raise Exception.Create('Could not save the table template.');
 end;
 raise Exception.Create('Too many templates have the same description.');
 finally DeleteFile(Temporary) end;
end;
procedure UpdateTableTemplate(Table:TMarkdownTable; const FileName,Folder:string);
var Original,Current:Stat; Existing:TMarkdownTable; Handle:THandle; Temporary,Data:string; G:TGUID;
begin
 if (Table=nil) or (Trim(Table.Caption)='') then raise Exception.Create('Enter a table description before updating a template.');
 if (ExcludeTrailingPathDelimiter(ExpandFileName(ExtractFilePath(FileName)))<>ExcludeTrailingPathDelimiter(ExpandFileName(Folder))) or
 (LowerCase(ExtractFileExt(FileName))<>'.calc') then raise Exception.Create('Choose a template from the table folder.');
 if fpLStat(PChar(FileName),Original)<>0 then raise Exception.Create('The selected table template no longer exists. Reload the list.');
 if (Original.st_mode and S_IFMT)<>S_IFREG then raise Exception.Create('Choose a regular table template file.');
 Existing:=LoadTableTemplate(FileName); Existing.Free;
 if CreateGUID(G)<>0 then raise Exception.Create('Could not create a temporary table file.');
 Temporary:=IncludeTrailingPathDelimiter(Folder)+'.table-'+GUIDToString(G)+'.tmp'; Data:=Table.Markdown;
 Handle:=fpOpen(PChar(Temporary),O_WRONLY or O_CREAT or O_EXCL,&666);
 if Handle=-1 then raise Exception.Create('Could not create the updated table template.');
 try
 try
 if (Data<>'') and (fpWrite(Handle,Data[1],Length(Data))<>Length(Data)) then raise Exception.Create('Could not write the complete table template.');
 if fpChmod(PChar(Temporary),Original.st_mode and &777)<>0 then raise Exception.Create('Could not preserve the table template permissions.');
 finally fpClose(Handle) end;
 if (fpLStat(PChar(FileName),Current)<>0) or (Current.st_ino<>Original.st_ino) or (Current.st_dev<>Original.st_dev) or
 (Current.st_size<>Original.st_size) or (Current.st_mtime<>Original.st_mtime) then raise Exception.Create('The table template changed on disk. Reload it before updating.');
 if not RenameFile(Temporary,FileName) then raise Exception.Create('Could not update the selected table template.');
 finally DeleteFile(Temporary) end;
end;
procedure RenameTableTemplateDescription(const FileName,Folder,Description:string);
var Table:TMarkdownTable; Caption:string;
begin
 Caption:=Trim(StringReplace(StringReplace(Description,#13,' ',[rfReplaceAll]),#10,' ',[rfReplaceAll]));
 if Caption='' then raise Exception.Create('Enter a description for the table template.');
 Table:=LoadTableTemplate(FileName);
 try Table.Caption:=Caption; UpdateTableTemplate(Table,FileName,Folder) finally Table.Free end;
end;
procedure ListTableTemplates(const Folder:string; Descriptions,Paths,Errors:TStrings);
var Search:TSearchRec; Files:TStringList; I:Integer; Path,Caption:string; Table:TMarkdownTable; Info:Stat;
begin
 Descriptions.Clear; Paths.Clear; Errors.Clear; if not DirectoryExists(Folder) then Exit;
 Files:=TStringList.Create;
 try
 if FindFirst(IncludeTrailingPathDelimiter(Folder)+'*',faAnyFile,Search)=0 then
 try repeat
 if (Search.Name='') or (Search.Name[1]='.') or (Search.Attr and faDirectory<>0) or (LowerCase(ExtractFileExt(Search.Name))<>'.calc') then Continue;
 Files.Add(Search.Name);
 until FindNext(Search)<>0 finally FindClose(Search) end;
 Files.Sort;
 for I:=0 to Files.Count-1 do begin
 Path:=IncludeTrailingPathDelimiter(Folder)+Files[I];
 if (fpLStat(PChar(Path),Info)=0) and ((Info.st_mode and S_IFMT)=S_IFLNK) then Continue;
 try
 Table:=LoadTableTemplate(Path);
 try Caption:=Table.Caption; if Caption='' then Caption:=ChangeFileExt(Files[I],''); Descriptions.Add(Caption); Paths.Add(Path);
 finally Table.Free end;
 except on E:Exception do Errors.Add(Files[I]+': '+E.Message) end;
 end;
 finally Files.Free end;
end;
procedure DeleteTableTemplate(const FileName,Folder:string);
begin
 if (ExcludeTrailingPathDelimiter(ExpandFileName(ExtractFilePath(FileName)))<>ExcludeTrailingPathDelimiter(ExpandFileName(Folder))) or
 (LowerCase(ExtractFileExt(FileName))<>'.calc') then raise Exception.Create('Choose a template from the table folder.');
 if not DeleteFile(FileName) then raise Exception.Create('Could not delete the table template.');
end;
end.
