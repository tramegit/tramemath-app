program TestTableLibrary;
{$mode objfpc}{$H+}
uses Classes,SysUtils,TableSyntax,TableLibrary,CalcDoc,BaseUnix;
var T,U:TMarkdownTable; Lines,Captions,Paths,Errors:TStringList; Root,Path,OtherPath,D,BeforeRename:string; N:Integer; Failed:Boolean; Info:Stat;
procedure Check(OK:Boolean; const Name:string);
begin Inc(N); if not OK then raise Exception.Create(Name) end;
procedure Reject(const Source:string);
begin
 Lines.Text:=Source; U:=nil; Failed:=False;
 try TryParseTable(Lines,0,U) except Failed:=True end;
 U.Free; U:=nil; Check(Failed,'invalid table widths rejected');
end;
begin
 Root:=IncludeTrailingPathDelimiter(GetTempDir(False)+'tramemath-table-library-'+IntToStr(GetProcessID)); ForceDirectories(Root);
 T:=TMarkdownTable.Create; U:=nil; Lines:=TStringList.Create; Captions:=TStringList.Create; Paths:=TStringList.Create; Errors:=TStringList.Create;
 try
 T.Resize(3,3); T.Caption:='Engineering data'; T.SetCell(0,0,'Name'); T.SetCell(1,0,'Beam'); T.SetCell(1,1,'>> 2m <<');
 T.Widths[0]:='120'; T.Widths[1]:='240'; T.Widths[2]:='360'; T.FixedCols:=1;
 Lines.Text:=T.Markdown; Check(Pos('widths=120,240,360',Lines.Text)>0,'widths serialized');
 Check(TryParseTable(Lines,0,U),'parse saved widths'); Check(U.Widths.CommaText='120,240,360','widths round trip');
 U.Resize(5,4); Check(U.Widths.CommaText='120,240,360,160','widths preserved when adding columns'); U.Resize(3,2); Check(U.Widths.CommaText='120,240','widths preserved when removing columns'); FreeAndNil(U);
 D:=BuildDocument(T.Markdown,Root+'test.calc'); Check(Pos('#table(columns: (120fr,240fr,360fr,)',D)>0,'column proportions reach renderer');
 Path:=SaveTableTemplate(T,Root); Check(FileExists(Path),'template saved');
 U:=LoadTableTemplate(Path); Check((U.Caption=T.Caption) and (U.Widths.CommaText=T.Widths.CommaText) and (U.Cell(1,1)=T.Cell(1,1)),'template preserves description, widths and cells'); FreeAndNil(U);
 OtherPath:=SaveTableTemplate(T,Root); Check(OtherPath<>Path,'saving does not overwrite existing template');
 ListTableTemplates(Root,Captions,Paths,Errors); Check((Captions.Count=2) and (Errors.Count=0) and (Captions[0]=T.Caption),'library lists descriptions');
 T.SetCell(1,0,'Revised beam'); T.Widths[0]:='180'; T.Alignments[1]:='right'; T.FixedRows:=2; T.Caption:='Updated design data';
 Check(fpChmod(PChar(Path),&640)=0,'set existing file permissions'); UpdateTableTemplate(T,Path,Root);
 U:=LoadTableTemplate(Path); Check((U.Cell(1,0)='Revised beam') and (U.Widths[0]='180') and (U.FixedRows=2) and (U.Alignments[1]='right') and (U.Caption=T.Caption),'update replaces grid and layout in selected file'); FreeAndNil(U);
 Check((fpLStat(PChar(Path),Info)=0) and (Info.st_mode and &777=&640),'update preserves file permissions');
 ListTableTemplates(Root,Captions,Paths,Errors); Check((Paths.Count=2) and (Paths.IndexOf(Path)>=0),'update keeps filename and creates no copy');
 U:=LoadTableTemplate(OtherPath); Check((U.Cell(1,0)='Beam') and (U.Caption='Engineering data'),'update leaves other templates intact'); FreeAndNil(U);
 RenameTableTemplateDescription(Path,Root,'  Dados atualizados — revisão 2  ');
 U:=LoadTableTemplate(Path); Check((U.Caption='Dados atualizados — revisão 2') and (U.Cell(1,0)='Revised beam') and (U.Widths.CommaText=T.Widths.CommaText) and (U.Alignments[1]='right') and (U.FixedRows=2),'rename changes description and preserves table'); FreeAndNil(U);
 ListTableTemplates(Root,Captions,Paths,Errors); Check((Paths.Count=2) and (Paths.IndexOf(Path)>=0) and (Captions.IndexOf('Dados atualizados — revisão 2')>=0),'renamed description listed without changing filename');
 Lines.LoadFromFile(Path); BeforeRename:=Lines.Text;
 Failed:=False; try RenameTableTemplateDescription(Path,Root,'   ') except Failed:=True end;
 Lines.LoadFromFile(Path); Check(Failed and (Lines.Text=BeforeRename),'empty description rejected without modifying file');
 Failed:=False; try UpdateTableTemplate(T,Path,Root+'elsewhere') except Failed:=True end;
 Lines.LoadFromFile(Path); Check(Failed and (Lines.Text=BeforeRename),'update outside folder rejected without modifying file');
 Failed:=False; try UpdateTableTemplate(T,Root+'missing.calc',Root) except Failed:=True end;
 Check(Failed and not FileExists(Root+'missing.calc'),'missing template is not recreated as a copy');
 T.Caption:=''; Failed:=False; try UpdateTableTemplate(T,Path,Root) except Failed:=True end;
 Lines.LoadFromFile(Path); Check(Failed and (Lines.Text=BeforeRename),'invalid update preserves original');
 T.Caption:='Updated design data';
 Lines.Text:='not a Markdown table'; Lines.SaveToFile(Root+'invalid.calc'); ListTableTemplates(Root,Captions,Paths,Errors); Check((Paths.Count=2) and (Errors.Count=1),'malformed template isolated');
 Failed:=False; try DeleteTableTemplate(Path,Root+'elsewhere') except Failed:=True end; Check(Failed and FileExists(Path),'cannot delete outside template folder');
 DeleteTableTemplate(Path,Root); Check(not FileExists(Path) and FileExists(OtherPath),'delete removes only selected template');
 Reject('| A | B |'+#10+'| --- | --- |'+#10+'{widths=100}');
 Reject('| A | B |'+#10+'| --- | --- |'+#10+'{widths=0,100}');
 Reject('| A | B |'+#10+'| --- | --- |'+#10+'{widths=100,abc}');
 Reject('| A | B |'+#10+'| --- | --- |'+#10+'{widths=100,10001}');
 WriteLn(N,' table width and template library checks passed');
 finally U.Free; T.Free; Lines.Free; Captions.Free; Paths.Free; Errors.Free; DeleteFile(Path); DeleteFile(OtherPath); DeleteFile(Root+'invalid.calc'); RemoveDir(ExcludeTrailingPathDelimiter(Root)) end;
end.
