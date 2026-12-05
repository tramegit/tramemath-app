program TestSaveAs;
{$mode objfpc}{$H+}
uses Classes,SysUtils,BaseUnix,CalculationFiles;
var Root,Origin,Target,Source,Returned:string; N:Integer; Info:Stat;
procedure Check(OK:Boolean; const Name:string);
begin Inc(N); if not OK then raise Exception.Create(Name) end;
procedure WriteBytes(const Path,Data:string);
var F:TFileStream;
begin ForceDirectories(ExtractFilePath(Path)); F:=TFileStream.Create(Path,fmCreate); try if Data<>'' then F.WriteBuffer(Data[1],Length(Data)) finally F.Free end end;
function ReadBytes(const Path:string):string;
var F:TFileStream;
begin F:=TFileStream.Create(Path,fmOpenRead); try SetLength(Result,F.Size); if Length(Result)>0 then F.ReadBuffer(Result[1],Length(Result)) finally F.Free end end;
procedure Reject(const Text,Destination,Expected:string; Overwrite:Boolean=False);
var MessageText:string;
begin
 MessageText:=''; try SaveCalculationAs(Text,Origin+'original.calc',Destination,Overwrite) except on E:Exception do MessageText:=E.Message end;
 Check(Pos(Expected,MessageText)>0,'expected '+Expected+'; got '+MessageText);
end;
procedure RemoveTree(const Folder:string);
var Search:TSearchRec; Path:string; Data:Stat;
begin
 if FindFirst(Folder+'/*',faAnyFile,Search)=0 then
 try repeat
 if (Search.Name='.') or (Search.Name='..') then Continue; Path:=Folder+'/'+Search.Name;
 if (fpLStat(PChar(Path),Data)=0) and ((Data.st_mode and S_IFMT)=S_IFDIR) then begin fpChmod(PChar(Path),&700); RemoveTree(Path) end else DeleteFile(Path);
 until FindNext(Search)<>0 finally FindClose(Search) end;
 RemoveDir(Folder);
end;
begin
 Root:=IncludeTrailingPathDelimiter(GetTempDir(False)+'tramemath-saveas-'+IntToStr(GetProcessID)); Origin:=Root+'source/'; Target:=Root+'target/'; ForceDirectories(Origin); ForceDirectories(Target);
 try
 WriteBytes(Origin+'original.calc','Saved original on disk');
 WriteBytes(Origin+'plot.png','PNG'+#0+#255+'bytes'); WriteBytes(Origin+'images/client logo.png','Client logo');
 WriteBytes(Origin+'images/diagram.svg','SVG bytes'); WriteBytes(Origin+'table.png','Table image'); WriteBytes(Origin+'images/a|b.png','Escaped table path'); WriteBytes(Origin+'unused.png','Not referenced');
 WriteBytes(Origin+'part.calc','Included text'+#13#10+'![Diagram](images/diagram.svg)'+#13#10+'>> include "nested.calc" <<'+#13#10);
 WriteBytes(Origin+'nested.calc','Nested text'+#10+'![Client](images/client logo.png)');
 Source:='---'+#10+'title: Unsaved title'+#10+'cover-image: "plot.png"'+#10+'client-image: "images/client logo.png"'+#10+'---'+#10+
 'Unsaved changes'+#10+'![One](plot.png) | ![Two](images/diagram.svg){width=50%}'+#10+
 '| Image |'+#10+'| --- |'+#10+'| ![Table](table.png) |'+#10+'| ![Pipe](images/a\|b.png) |'+#10+'| `![Literal](missing-cell.png)` |'+#10+
 '% ![Comment](missing-comment.png)'+#10+'`![Code](missing-code.png)`'+#10+
 'Text >> invalid expression ![Math](missing-inline.png) <<'+#10+
 '>> hidden'+#10+'disp("![Literal](missing-string.png)")'+#10+'<<'+#10+'>> include "part.calc" <<';
 Returned:=SaveCalculationAs(Source,Origin+'original.calc',Target+'renamed.calc');
 Check(Returned=Target+'renamed.calc','returns saved filename'); Check(ReadBytes(Returned)=Source,'saves current unsaved source byte for byte');
 Check(ReadBytes(Origin+'original.calc')='Saved original on disk','source worksheet unchanged');
 Check(ReadBytes(Target+'plot.png')=ReadBytes(Origin+'plot.png'),'binary image copied exactly');
 Check(ReadBytes(Target+'images/client logo.png')='Client logo','client logo and subfolder copied');
 Check(ReadBytes(Target+'images/diagram.svg')='SVG bytes','SVG and repeated references copied');
 Check(ReadBytes(Target+'table.png')='Table image','image within Markdown table copied');
 Check(ReadBytes(Target+'images/a|b.png')='Escaped table path','escaped pipe in table image path decoded like renderer');
 Check(ReadBytes(Target+'part.calc')=ReadBytes(Origin+'part.calc'),'included calculation copied exactly');
 Check(ReadBytes(Target+'nested.calc')=ReadBytes(Origin+'nested.calc'),'nested includes copied');
 Check(not FileExists(Target+'unused.png') and not FileExists(Target+'missing-code.png'),'unrelated files and literal references not copied');
 Returned:=SaveCalculationAs(Source,Origin+'original.calc',Target+'second.calc'); Check(ReadBytes(Returned)=Source,'identical existing assets reused');
 WriteBytes(Target+'plot.png','Different destination image');
 Returned:=SaveCalculationAs(Source,Origin+'original.calc',Target+'conflict.calc');
 Check(FileExists(Returned) and (Pos('![One](plot-2.png)',ReadBytes(Returned))>0),'conflicting image renamed and reference updated');
 Check(ReadBytes(Target+'plot-2.png')=ReadBytes(Origin+'plot.png'),'renamed image copied exactly');
 Check(ReadBytes(Target+'plot.png')='Different destination image','destination image conflict not overwritten');
 Reject('![Missing](missing.png)',Target+'missing.calc','Associated file not found'); Check(not FileExists(Target+'missing.calc'),'missing asset leaves no worksheet');
 Reject('![Outside](../outside.png)',Target+'outside.calc','outside the document folder');
 WriteBytes(Target+'existing.calc','Existing calculation');
 Reject('Replacement',Target+'existing.calc','already exists'); Check(ReadBytes(Target+'existing.calc')='Existing calculation','overwrite requires authorization');
 fpChmod(PChar(Target+'existing.calc'),&640); SaveCalculationAs('Replacement',Origin+'original.calc',Target+'existing.calc',True);
 Check(ReadBytes(Target+'existing.calc')='Replacement','authorized overwrite');
 Check((fpLStat(PChar(Target+'existing.calc'),Info)=0) and (Info.st_mode and &777=&640),'overwrite preserves destination permissions');
 Returned:=SaveCalculationAs('![Missing](missing.png)',Origin+'original.calc',Origin+'same-folder.calc'); Check(ReadBytes(Returned)='![Missing](missing.png)','same-folder save does not require copying assets');
 Reject('>> include "part.calc" <<',Target+'part.calc','conflicts with an associated',True);
 WriteBytes(Origin+'loop.calc','>> include "loop.calc" <<'); Reject('>> include "loop.calc" <<',Target+'loop-test.calc','Circular include');
 ForceDirectories(Target+'linked-images'); RemoveDir(Target+'linked-images'); ForceDirectories(Root+'outside');
 Check(fpSymlink(PChar(Root+'outside'),PChar(Target+'linked-images'))=0,'symlink directory fixture');
 WriteBytes(Origin+'linked-images/picture.png','Picture'); Reject('![Picture](linked-images/picture.png)',Target+'linked.calc','not a regular directory');
 Check(not FileExists(Root+'outside/picture.png'),'destination subfolder symlink not followed');
 if fpGetEUid<>0 then begin
 WriteBytes(Origin+'created/sub/first.png','First image'); WriteBytes(Origin+'protected/last.png','Last image');
 ForceDirectories(Target+'protected'); fpChmod(PChar(Target+'protected'),&555);
 Reject('![First](created/sub/first.png)'+#10+'![Last](protected/last.png)',Target+'existing.calc','Could not create',True);
 Check(ReadBytes(Target+'existing.calc')='Replacement','copy failure preserves existing destination calculation');
 Check(not DirectoryExists(Target+'created'),'copy failure rolls back new images and subfolders');
 fpChmod(PChar(Target+'protected'),&755);
 end;
 WriteLn(N,' Save as and associated file checks passed');
 finally RemoveTree(ExcludeTrailingPathDelimiter(Root)) end;
end.
