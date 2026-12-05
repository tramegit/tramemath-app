program TestWorkspaceFiles;
{$mode objfpc}{$H+}
uses Classes, SysUtils, Base64, BaseUnix, WorkspaceFiles;
var Root,SourceDir,DestDir,S,Target,Folder,PNG:string; Tests:Integer;
procedure Check(Value:Boolean; const Name:string);
begin Inc(Tests); if not Value then raise Exception.Create('FAILED: '+Name) end;
procedure WriteBytes(const Path,Data:string);
var F:TFileStream;
begin F:=TFileStream.Create(Path,fmCreate); try if Data<>'' then F.WriteBuffer(Data[1],Length(Data)) finally F.Free end end;
function ReadBytes(const Path:string):string;
var F:TFileStream;
begin F:=TFileStream.Create(Path,fmOpenRead); try SetLength(Result,F.Size); if Result<>'' then F.ReadBuffer(Result[1],Length(Result)) finally F.Free end end;
procedure RejectName(const Name:string; IsFolder:Boolean=False);
var Failed:Boolean;
begin Failed:=False; try if IsFolder then NewWorkspaceFolderPath(DestDir,Name) else NewWorkspacePath(DestDir,Name,'.calc') except Failed:=True end; Check(Failed,'reject name '+Name) end;
procedure RejectImport(const Source,Name:string);
var Failed:Boolean;
begin Failed:=False; try ImportWorkspaceFile(Source,DestDir,Name) except Failed:=True end; Check(Failed,'reject import '+Name) end;
begin
 Tests:=0; Root:=IncludeTrailingPathDelimiter(GetTempDir)+'tramemath-file-tests-'+IntToStr(GetProcessID); SourceDir:=Root+'/source'; DestDir:=Root+'/destination';
 ForceDirectories(SourceDir); ForceDirectories(DestDir);
 try
 Check(SupportedWorkspaceFile('beam.calc'),'accept calc'); Check(SupportedWorkspaceFile('beam.CALC'),'accept uppercase calc'); Check(SupportedWorkspaceFile('image.PNG'),'accept uppercase PNG'); Check(not SupportedWorkspaceFile('test.txt'),'reject text');
 S:='---'+#10+'title: Cálculo'+#10+'---'+#10+'>> force=2 %kN%Força <<'+#13#10; WriteBytes(SourceDir+'/beam.calc',S);
 Check(WorkspaceFolderEmpty(DestDir),'initial empty folder'); Folder:=NewWorkspaceFolderPath(DestDir,'New calculations'); Check(CreateDir(Folder),'create folder'); Check(WorkspaceFolderEmpty(Folder),'new folder empty');
 WriteBytes(Folder+'/.hidden','data'); Check(not WorkspaceFolderEmpty(Folder),'hidden files prevent empty-folder deletion'); DeleteFile(Folder+'/.hidden'); Check(RemoveDir(Folder),'remove empty folder');
 Target:=ImportWorkspaceFile(SourceDir+'/beam.calc',DestDir,'beam.calc'); Check(ReadBytes(Target)=S,'CALC copy is byte-exact'); Check(ReadBytes(SourceDir+'/beam.calc')=S,'source untouched');
 Check(SuggestedImportName(DestDir,SourceDir+'/beam.calc')='beam-2.calc','collision suggestion');
 RejectImport(SourceDir+'/beam.calc','beam.calc'); Check(ReadBytes(Target)=S,'existing destination unchanged');
 WriteBytes(DestDir+'/beam-2.calc','existing'); Check(SuggestedImportName(DestDir,SourceDir+'/beam.calc')='beam-3.calc','second collision suggestion');
 Check(ImportWorkspaceFile(Target,DestDir,'copy.calc')<>Target,'copy another workspace file'); Check(ReadBytes(DestDir+'/copy.calc')=S,'copy content');
 RejectName('../outside.calc'); RejectName('/tmp/outside.calc'); RejectName('bad.png'); RejectName('bad(name).calc'); RejectName('.hidden.calc'); RejectName('');
 RejectName('..',True); RejectName('a/b',True); RejectName('.hidden',True); RejectName('beam.calc',True);
 RejectImport(SourceDir+'/missing.calc','missing.calc'); Check(not FileExists(DestDir+'/missing.calc'),'missing source leaves no output');
 WriteBytes(SourceDir+'/bad.png','not a PNG'); RejectImport(SourceDir+'/bad.png','bad.png'); Check(not FileExists(DestDir+'/bad.png'),'invalid PNG leaves no output');
 WriteBytes(SourceDir+'/wrong.txt','data'); RejectImport(SourceDir+'/wrong.txt','wrong.calc');
 PNG:=DecodeStringBase64('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+lmukAAAAASUVORK5CYII='); WriteBytes(SourceDir+'/image.PNG',PNG);
 Target:=ImportWorkspaceFile(SourceDir+'/image.PNG',DestDir,'image.PNG'); Check(ExtractFileExt(Target)='.png','normalize imported extension'); Check(ReadBytes(Target)=PNG,'PNG copy is byte-exact'); Check(ReadBytes(SourceDir+'/image.PNG')=PNG,'PNG original preserved');
 RejectImport(SourceDir+'/image.PNG','wrong.calc'); Check(not FileExists(DestDir+'/wrong.calc'),'extension mismatch leaves no output');
 Check(fpSymlink(PChar(SourceDir+'/beam.calc'),PChar(DestDir+'/linked.calc'))=0,'symlink fixture'); RejectImport(SourceDir+'/beam.calc','linked.calc'); Check(ReadBytes(SourceDir+'/beam.calc')=S,'symlink target preserved');
 Check(fpSymlink(PChar(SourceDir+'/missing.calc'),PChar(DestDir+'/broken.calc'))=0,'broken symlink fixture'); RejectImport(SourceDir+'/beam.calc','broken.calc');
 WriteLn(Tests,' workspace file checks passed');
 finally
 DeleteFile(DestDir+'/beam.calc'); DeleteFile(DestDir+'/beam-2.calc'); DeleteFile(DestDir+'/copy.calc'); DeleteFile(DestDir+'/image.png'); fpUnlink(PChar(DestDir+'/linked.calc')); fpUnlink(PChar(DestDir+'/broken.calc'));
 DeleteFile(SourceDir+'/beam.calc'); DeleteFile(SourceDir+'/bad.png'); DeleteFile(SourceDir+'/wrong.txt'); DeleteFile(SourceDir+'/image.PNG'); RemoveDir(SourceDir); RemoveDir(DestDir); RemoveDir(Root);
 end;
end.
