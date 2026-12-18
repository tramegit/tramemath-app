program TestEngineeringDoc;
{$mode objfpc}{$H+}
uses SysUtils,Classes,CalcDoc,EngineeringCSV,WorkspaceFiles;
procedure Check(B:Boolean;const Msg:string);
begin if not B then raise Exception.Create(Msg) end;
var Dir,Path,Doc,OutPath,T:string; L:TStringList; Rejected:Boolean;
begin
 Dir:=IncludeTrailingPathDelimiter(GetTempDir(False))+'tm-csv-test-'+IntToStr(GetProcessID);
 ForceDirectories(Dir); Path:=Dir+'/reactions.csv'; OutPath:=Dir+'/out.tsv'; L:=TStringList.Create;
 try
 L.Text:='Fx;Fy'+#10+'1,25;-2,5'+#10+'3,75;4,125'+#10; L.SaveToFile(Path);
 Doc:=ImportDelimited(Path,True,';',',');
 T:=ImportWorkspaceFile(Path,Dir,'reactions.calc',False,True,';',',');
 Check(FileExists(T),'workspace import');
 Check(Pos('Column header',Doc)>0,'header retained');
 Check(Pos('PASS',BuildDocument(Doc+#10+'@check 1kN ; 2kN % reference',Dir+'/reactions.calc'))>0,'PASS');
 Check(Pos('FAIL',BuildDocument(Doc+#10+'@check 1.000000001 ; 1',Dir+'/reactions.calc'))>0,'unrounded FAIL');
 Rejected:=False; try BuildDocument('@check 1m ; 1kN',Dir+'/reactions.calc') except on E:Exception do Rejected:=True end;
 Check(Rejected,'dimension check');
 ExportDocumentCSV(Doc,Dir+'/reactions.calc','data',OutPath);
 L.LoadFromFile(OutPath); Check((L.Count=2) and (L[0]='1.25'+#9+'-2.5') and (L[1]='3.75'+#9+'4.125'),'round trip');
 L.Text:='1;2'+#10+'3;bad'; L.SaveToFile(Path); Rejected:=False;
 try ImportDelimited(Path,False,';','.') except on E:Exception do Rejected:=Pos('line 2, column 2',E.Message)>0 end;
 Check(Rejected,'bad value line and column');
 T:=BuildDocument('>>'+#10+'switch 2'+#10+'case 1'+#10+'v=10;'+#10+'case 2'+#10+'v=20;'+#10+'otherwise'+#10+'v=30;'+#10+'endswitch'+#10+'assert(v==20);'+#10+'try'+#10+'assert(false);'+#10+'catch'+#10+'v=v+3;'+#10+'end_try_catch'+#10+'assert(v==23);'+#10+'<<'+#10+'@check v ; 23',Dir+'/reactions.calc');
 Check(Pos('PASS',T)>0,'switch/assert/try/catch');
 WriteLn('CSV/TSV import/export and engineering checks passed');
 finally L.Free; DeleteFile(Path); DeleteFile(OutPath); DeleteFile(Dir+'/reactions.calc'); RemoveDir(Dir) end;
end.
