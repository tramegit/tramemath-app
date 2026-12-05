program TestSaveAsConflicts;
{$mode objfpc}{$H+}
uses Classes,SysUtils,BaseUnix,CalculationFiles;
var Root,Origin,Target,Source,Saved,Path,A,B,C:string; N:Integer; Failed:Boolean;
procedure Check(OK:Boolean; const Name:string);
begin Inc(N); if not OK then raise Exception.Create(Name) end;
procedure WriteBytes(const FileName,Data:string);
var F:TFileStream;
begin ForceDirectories(ExtractFilePath(FileName)); F:=TFileStream.Create(FileName,fmCreate); try if Data<>'' then F.WriteBuffer(Data[1],Length(Data)) finally F.Free end end;
function ReadBytes(const FileName:string):string;
var F:TFileStream;
begin F:=TFileStream.Create(FileName,fmOpenRead); try SetLength(Result,F.Size); if Length(Result)>0 then F.ReadBuffer(Result[1],Length(Result)) finally F.Free end end;
procedure RemoveTree(const Folder:string);
var Search:TSearchRec; FileName:string; Info:Stat;
begin
 if FindFirst(Folder+'/*',faAnyFile,Search)=0 then
 try repeat
 if (Search.Name='.') or (Search.Name='..') then Continue; FileName:=Folder+'/'+Search.Name;
 if (fpLStat(PChar(FileName),Info)=0) and ((Info.st_mode and S_IFMT)=S_IFDIR) then begin fpChmod(PChar(FileName),&700); RemoveTree(FileName) end else DeleteFile(FileName);
 until FindNext(Search)<>0 finally FindClose(Search) end;
 RemoveDir(Folder);
end;
begin
 Root:=IncludeTrailingPathDelimiter(GetTempDir(False)+'tramemath-saveas-conflicts-'+IntToStr(GetProcessID)); Origin:=Root+'source/'; Target:=Root+'destination/'; ForceDirectories(Origin); ForceDirectories(Target);
 try
 WriteBytes(Origin+'logo.png','Source image'); WriteBytes(Origin+'logo-2.png','Reserved source image'); WriteBytes(Origin+'imgs/a|b.png','Pipe image');
 WriteBytes(Target+'logo.png','Destination image'); WriteBytes(Target+'logo-2.png','Reserved source image'); WriteBytes(Target+'logo-3.png','Occupied suffix'); WriteBytes(Target+'imgs/a|b.png','Different pipe image');
 Source:=#$EF#$BB#$BF+'---'+#13#10+'title: "![Title](logo.png)"'+#13#10+'header-image: logo.png'+#13#10+'cover-image: logo.png'+#13#10+'client-image: "imgs/a|b.png"'+#13#10+'---'+#13#10+
 '![One](logo.png){width=50%} | ![Alias](./logo.png)'+#13#10+'![Reserved](logo-2.png)'+#13#10+
 '| Image |'+#13#10+'| --- |'+#13#10+'| ![Pipe](imgs/a\|b.png) |'+#13#10+': Images'+#13#10+'{fixed-rows=1 fixed-cols=0 widths=200}'+#13#10+
 '% ![Comment](logo.png)'+#13#10+'`![Code](logo.png)`'+#13#10+'[Link](logo.png)'+#13#10+
 'Text >> f("![Inline](logo.png)") <<'+#13#10+'>> hidden'+#13#10+'disp("![Calculation](logo.png)")'+#13#10+'<<';
 Path:=SaveCalculationAs(Source,Origin+'original.calc',Target+'copied.calc',False,Saved);
 Check(ReadBytes(Path)=Saved,'returned source equals saved source');
 Check(Pos('header-image: "logo-4.png"'+#13#10+'cover-image: "logo-4.png"',Saved)>0,'metadata logo collision chooses unreserved suffix');
 Check(Pos('client-image: "imgs/a|b-2.png"',Saved)>0,'client logo reference renamed');
 Check(Pos('![One](logo-4.png){width=50%} | ![Alias](logo-4.png)',Saved)>0,'all image aliases rewritten and width preserved');
 Check(Pos('![Reserved](logo-2.png)',Saved)>0,'other source filenames not stolen');
 Check(Pos('![Pipe](imgs/a\|b-2.png)',Saved)>0,'Markdown table path remains escaped');
 Check((Pos('% ![Comment](logo.png)',Saved)>0) and (Pos('`![Code](logo.png)`',Saved)>0) and (Pos('[Link](logo.png)',Saved)>0),'comments, literal code and links unchanged');
 Check((Pos('title: "![Title](logo.png)"',Saved)>0) and (Pos('disp("![Calculation](logo.png)")',Saved)>0) and (Pos('f("![Inline](logo.png)")',Saved)>0),'non-image metadata and calculations unchanged');
 Check((Pos(#$EF#$BB#$BF,Saved)=1) and (Pos(#13#10,Saved)>0) and (Copy(Saved,Length(Saved)-1,2)='<<'),'BOM, CRLF and absent final newline preserved');
 Check(ReadBytes(Target+'logo.png')='Destination image','existing destination image preserved');
 Check(ReadBytes(Target+'logo-3.png')='Occupied suffix','occupied numbered file preserved');
 Check(ReadBytes(Target+'logo-4.png')='Source image','renamed image contains source bytes');
 Check(ReadBytes(Target+'imgs/a|b-2.png')='Pipe image','renamed table image copied');
 Check(ReadBytes(Origin+'logo.png')='Source image','source image unchanged');
 Path:=SaveCalculationAs(Source,Origin+'original.calc',Target+'again.calc',False,Saved);
 Check((Pos('logo-4.png',Saved)>0) and not FileExists(Target+'logo-5.png'),'repeated save reuses identical renamed image');
 C:='% Keep CRLF'+#13#10+'![Shared](shared.png){width=40%}';
 A:='Parent A'+#13#10+'  >> include "C.calc" <<  '+#13#10;
 B:='Parent B'+#10+'>> include "A.calc" <<';
 WriteBytes(Origin+'shared.png','Source shared'); WriteBytes(Target+'shared.png','Destination shared');
 WriteBytes(Origin+'A.calc',A); WriteBytes(Origin+'B.calc',B); WriteBytes(Origin+'C.calc',C);
 WriteBytes(Target+'A.calc',A); WriteBytes(Target+'B.calc','Unrelated existing calculation'); WriteBytes(Target+'C.calc',C);
 WriteBytes(Target+'C-2.calc',StringReplace(C,'shared.png','shared-2.png',[rfReplaceAll]));
 Source:='>> include "A.calc" <<'+#10+'>> include "B.calc" <<';
 Path:=SaveCalculationAs(Source,Origin+'original.calc',Target+'included.calc',False,Saved);
 Check((Pos('include "A-2.calc"',Saved)>0) and (Pos('include "B-2.calc"',Saved)>0),'root include references updated');
 Check(ReadBytes(Target+'A-2.calc')=StringReplace(A,'C.calc','C-2.calc',[rfReplaceAll]),'parent references renamed child and preserves CRLF/spacing');
 Check(ReadBytes(Target+'B-2.calc')=StringReplace(B,'A.calc','A-2.calc',[rfReplaceAll]),'shared dependency finalized before other parent');
 Check(ReadBytes(Target+'C-2.calc')=StringReplace(C,'shared.png','shared-2.png',[rfReplaceAll]),'child uses renamed image');
 Check(not FileExists(Target+'C-3.calc'),'identical rewritten include reused');
 Check((ReadBytes(Target+'A.calc')=A) and (ReadBytes(Target+'C.calc')=C) and (ReadBytes(Target+'B.calc')='Unrelated existing calculation'),'existing included files not overwritten');
 Check((ReadBytes(Origin+'A.calc')=A) and (ReadBytes(Origin+'C.calc')=C),'source included files unchanged');
 Check(ReadBytes(Target+'shared-2.png')='Source shared','included image bytes copied');
 if fpGetEUid<>0 then begin
 WriteBytes(Origin+'rollback.png','New rollback image'); WriteBytes(Target+'rollback.png','Existing rollback image');
 WriteBytes(Origin+'protected/image.png','Protected image'); ForceDirectories(Target+'protected'); fpChmod(PChar(Target+'protected'),&555);
 WriteBytes(Target+'existing.calc','Original destination calculation'); Failed:=False;
 try SaveCalculationAs('![First](rollback.png)'+#10+'![Last](protected/image.png)',Origin+'original.calc',Target+'existing.calc',True,Saved) except Failed:=True end;
 Check(Failed and not FileExists(Target+'rollback-2.png'),'failed copy rolls back renamed image');
 Check((ReadBytes(Target+'existing.calc')='Original destination calculation') and (ReadBytes(Target+'rollback.png')='Existing rollback image'),'failed copy preserves destination originals');
 fpChmod(PChar(Target+'protected'),&755);
 end;
 WriteLn(N,' Save as collision and reference rewrite checks passed');
 finally RemoveTree(ExcludeTrailingPathDelimiter(Root)) end;
end.
