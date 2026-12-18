unit AppPaths;
{$mode objfpc}{$H+}
interface
uses Classes, SysUtils;
const AppVersion='0.9.1'; TutorialName='index.html';
function ApplicationDataDirectory(const ExecutablePath:string=''):string;
function TutorialFileName(const ExecutablePath:string=''; const Language:string='en'):string;
function DefaultWorkspace(const ExecutablePath:string=''):string;
procedure SeedEditableDirectory(const Source,Target:string; const Extensions:array of string);
implementation
uses WinFileCompat;
function ApplicationDataDirectory(const ExecutablePath:string):string;
var Exe,Base,Candidate:string;
begin
 Exe:=ExecutablePath; if Exe='' then Exe:=ParamStr(0); Base:=ExtractFilePath(ExpandFileName(Exe));
 if DirectoryExists(Base+'examples') then Exit(Base);
 Candidate:=IncludeTrailingPathDelimiter(ExpandFileName(Base+'../'));
 if DirectoryExists(Candidate+'examples') then Exit(IncludeTrailingPathDelimiter(Candidate));
 Candidate:=ExpandFileName(Base+'../../../share/tramemath');
 if DirectoryExists(Candidate) then Exit(IncludeTrailingPathDelimiter(Candidate));
 raise Exception.Create('Application resources were not found. Reinstall TRAME Math or keep its resource folders beside the project.');
end;
function TutorialFileName(const ExecutablePath:string; const Language:string):string;
begin
 Result:=ApplicationDataDirectory(ExecutablePath)+'docs'+PathDelim+'manual'+PathDelim;
 if (Language='pt') or (Language='es') then Result+=Language+PathDelim;
 Result+=TutorialName;
 if not FileExists(Result) then raise Exception.Create('The offline HTML manual was not found. Reinstall TRAME Math.');
end;
procedure CopyMissing(const Source,Target:string);
var Input:TFileStream; Output:THandleStream; Handle:THandle; Info:Stat;
begin
 if fpLStat(PChar(Target),Info)=0 then Exit;
 if (fpLStat(PChar(Source),Info)<>0) or ((Info.st_mode and S_IFMT)<>S_IFREG) then Exit;
 Input:=TFileStream.Create(Source,fmOpenRead or fmShareDenyWrite);
 try
 Handle:=fpOpen(PChar(Target),O_WRONLY or O_CREAT or O_EXCL,&666);
 if Handle=THandle(-1) then begin if FileExists(Target) then Exit; raise Exception.Create('Could not create a writable example: '+Target) end;
 Output:=THandleStream.Create(Handle);
 try try Output.CopyFrom(Input,0) finally Output.Free; FileClose(Handle) end except DeleteFile(Target); raise end;
 finally Input.Free end;
end;
procedure SeedEditableDirectory(const Source,Target:string; const Extensions:array of string);
 procedure Seed(const SourceFolder,TargetFolder:string; Depth:Integer);
 var R:TSearchRec; Ext,SourcePath,TargetPath:string; Info:Stat; I:Integer; Allowed:Boolean;
 begin
 if Depth>32 then raise Exception.Create('Resource folders exceed the supported nesting depth.');
 if (fpLStat(PChar(SourceFolder),Info)<>0) or ((Info.st_mode and S_IFMT)<>S_IFDIR) then Exit;
 // Existing user links and files are preserved and never used as traversal paths.
 if fpLStat(PChar(TargetFolder),Info)=0 then begin
 if (Info.st_mode and S_IFMT)<>S_IFDIR then Exit;
 end else if not ForceDirectories(TargetFolder) then raise Exception.Create('Could not create the editable resource folder: '+TargetFolder);
 if FindFirst(IncludeTrailingPathDelimiter(SourceFolder)+'*',faAnyFile,R)=0 then begin
 try repeat
 if (R.Name='') or (R.Name[1]='.') then Continue;
 SourcePath:=IncludeTrailingPathDelimiter(SourceFolder)+R.Name; TargetPath:=IncludeTrailingPathDelimiter(TargetFolder)+R.Name;
 if fpLStat(PChar(SourcePath),Info)<>0 then Continue;
 case Info.st_mode and S_IFMT of
 S_IFDIR:Seed(SourcePath,TargetPath,Depth+1);
 S_IFREG:begin
 Ext:=LowerCase(ExtractFileExt(R.Name)); Allowed:=False;
 for I:=Low(Extensions) to High(Extensions) do if Ext=LowerCase(Extensions[I]) then begin Allowed:=True; Break end;
 if Allowed then CopyMissing(SourcePath,TargetPath);
 end;
 end;
 until FindNext(R)<>0 finally FindClose(R) end;
 end;
 end;
begin Seed(ExcludeTrailingPathDelimiter(ExpandFileName(Source)),ExcludeTrailingPathDelimiter(ExpandFileName(Target)),0) end;
function DefaultWorkspace(const ExecutablePath:string):string;
var Exe,Base,Data,HomeData:string;
begin
 Exe:=ExecutablePath; if Exe='' then Exe:=ParamStr(0); Base:=ExtractFilePath(ExpandFileName(Exe)); Data:=ApplicationDataDirectory(Exe);
 if DirectoryExists(Base+'examples') and not FileExists(Base+'.installed') then Exit(ExpandFileName(Base+'examples'));
 if DirectoryExists(Base+'../examples') then Exit(ExpandFileName(Base+'../examples'));
 HomeData:=GetEnvironmentVariable('LOCALAPPDATA'); if (HomeData='') then HomeData:=GetUserDir;
 Result:=IncludeTrailingPathDelimiter(HomeData)+'tramemath/workspace'; SeedEditableDirectory(Data+'examples',Result,['.calc','.png','.svg','.sm','.jpg','.jpeg','.webp']);
 if DirectoryExists(Data+'docs/tutorial-examples') then SeedEditableDirectory(Data+'docs/tutorial-examples',Result+'/tutorial',['.calc','.png','.svg','.sm','.jpg','.jpeg','.webp']);
end;
end.
