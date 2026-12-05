program TestResourceSeeding;
{$mode objfpc}{$H+}
uses Classes,SysUtils,BaseUnix,AppPaths,TableLibrary,TableSyntax;
var Root,Source,Target,Outside:string; Checks:Integer; T:TMarkdownTable;
procedure Check(OK:Boolean; const Message:string);
begin Inc(Checks); if not OK then raise Exception.Create(Message) end;
procedure Put(const Path,Text:string);
var F:TFileStream;
begin ForceDirectories(ExtractFileDir(Path)); F:=TFileStream.Create(Path,fmCreate); try if Text<>'' then F.WriteBuffer(Text[1],Length(Text)) finally F.Free end end;
function Get(const Path:string):string;
var F:TFileStream;
begin F:=TFileStream.Create(Path,fmOpenRead); try SetLength(Result,F.Size); if Result<>'' then F.ReadBuffer(Result[1],Length(Result)) finally F.Free end end;
procedure Clean(const Path:string);
var R:TSearchRec; Info:Stat;
begin
 if (fpLStat(PChar(Path),Info)<>0) then Exit;
 if (Info.st_mode and S_IFMT)<>S_IFDIR then begin DeleteFile(Path); Exit end;
 if FindFirst(IncludeTrailingPathDelimiter(Path)+'*',faAnyFile,R)=0 then
 try repeat if (R.Name='.') or (R.Name='..') then Continue; Clean(IncludeTrailingPathDelimiter(Path)+R.Name) until FindNext(R)<>0 finally FindClose(R) end;
 RemoveDir(Path);
end;
begin
 Root:=IncludeTrailingPathDelimiter(GetTempDir)+'tramemath-resource-seed-'+IntToStr(GetProcessID)+'-'+IntToStr(GetTickCount64);
 Source:=Root+'/source'; Target:=Root+'/editable'; Outside:=Root+'/outside'; ForceDirectories(Source); ForceDirectories(Target); ForceDirectories(Outside);
 try
 Put(Source+'/model.calc','| A | B |'+#10+'| --- | --- |'+#10+'| 1 | 2 |'+#10+': Seeded model'+#10);
 Put(Source+'/existing.calc','Packaged new version'); Put(Target+'/existing.calc','User edited version');
 Put(Source+'/nested/second.calc','Nested model'); Put(Source+'/ignore.txt','Ignored extension'); Put(Source+'/.hidden.calc','Hidden');
 Put(Outside+'/secret.calc','External secret');
 Check(fpSymlink(PChar(Source),PChar(Source+'/cycle'))=0,'Source cycle fixture');
 Check(fpSymlink(PChar(Outside),PChar(Source+'/external'))=0,'External source directory fixture');
 Check(fpSymlink(PChar(Outside+'/secret.calc'),PChar(Source+'/linked.calc'))=0,'Source file link fixture');
 Put(Source+'/blocked/escape.calc','Do not copy through destination link');
 Check(fpSymlink(PChar(Outside),PChar(Target+'/blocked'))=0,'Target directory link fixture');
 Put(Source+'/dangling.calc','Do not overwrite dangling target link');
 Check(fpSymlink(PChar(Outside+'/missing.calc'),PChar(Target+'/dangling.calc'))=0,'Dangling target fixture');
 SeedTableTemplates(Source,Target);
 Check(FileExists(Target+'/model.calc'),'Packaged template seeded');
 T:=LoadTableTemplate(Target+'/model.calc'); try Check(T.Caption='Seeded model','Seeded template is usable') finally T.Free end;
 Check(Get(Target+'/existing.calc')='User edited version','User template preserved');
 Check(Get(Target+'/nested/second.calc')='Nested model','Nested regular resources copied');
 Check(not FileExists(Target+'/ignore.txt') and not FileExists(Target+'/.hidden.calc'),'Only allowed visible resources copied');
 Check(not DirectoryExists(Target+'/cycle') and not DirectoryExists(Target+'/external') and not FileExists(Target+'/linked.calc'),'Source symbolic links not traversed');
 Check(not FileExists(Outside+'/escape.calc') and not FileExists(Outside+'/missing.calc'),'Target symbolic links not traversed or overwritten');
 Put(Target+'/model.calc','User model edit'); Put(Source+'/model.calc','Updated packaged model'); Put(Source+'/new.calc','Added in upgrade');
 SeedTableTemplates(Source,Target);
 Check(Get(Target+'/model.calc')='User model edit','Upgrade keeps existing editable model');
 Check(Get(Target+'/new.calc')='Added in upgrade','Upgrade seeds new resources');
 SeedTableTemplates(Source+'/external',Target+'/source-link-root');
 Check(not DirectoryExists(Target+'/source-link-root'),'Linked source root is not followed');
 Check(fpSymlink(PChar(Outside),PChar(Root+'/linked-target-root'))=0,'Root target link fixture');
 SeedTableTemplates(Source,Root+'/linked-target-root');
 Check(not FileExists(Outside+'/model.calc'),'Linked target root is not followed');
 Put(Source+'/image.PNG','PNG bytes'); SeedEditableDirectory(Source,Root+'/examples',['.calc','.png']);
 Check(Get(Root+'/examples/image.PNG')='PNG bytes','Example assets match extension case insensitively');
 Check(AppVersion='0.6.1','Application release version');
 WriteLn(Checks,' editable resource seeding and symlink checks passed');
 finally Clean(Root) end;
end.
