program AuditSMath;
{$mode objfpc}{$H+}
uses Classes,SysUtils,Math,StrUtils,fpjson,CalcCore,CalcProgram,CalcMetadata;
var Source,Code,Checks,Fields,Output:TStringList; E:TCalcEngine; P:TCalcProgram; I,J,Region:Integer;
 InBlock:Boolean; CurrentFile,LastText:string; Report:TFileStream; Row:TJSONObject; Actual,Expected,Tolerance:TQuantity; UnitsOK,Matches:Boolean; FS:TFormatSettings;
procedure WriteRow(Value:TJSONObject);
var S:string;
begin S:=Value.AsJSON+LineEnding; Report.WriteBuffer(S[1],Length(S)); Value.Free end;
procedure AuditRegion;
var K:Integer; Cache,Expression,UnitExpr,TolExpr:string;
begin
 if Region=0 then begin Code.Clear; Exit end;
 Output:=P.Execute(Code); LastText:='';
 try for K:=0 to Output.Count-1 do if StartsStr(TextOutputPrefix,Output[K]) then LastText:=Copy(Output[K],Length(TextOutputPrefix)+1,MaxInt) finally Output.Free end;
 for K:=0 to Checks.Count-1 do begin
 Fields.DelimitedText:=Checks[K]; if Fields.Count<8 then Continue;
 if (Fields[0]<>ExtractFileName(CurrentFile)) or (StrToInt(Fields[1])<>Region) then Continue;
 Expression:=Fields[2]; Cache:=Fields[3]; UnitExpr:=Fields[4]; TolExpr:=Fields[5];
 Row:=TJSONObject.Create; Row.Add('file',Fields[0]); Row.Add('region',Region); Row.Add('source_top',Fields[7]); Row.Add('expression',Expression); Row.Add('cached',Cache);
 try
 if Fields[6]='text' then begin Row.Add('actual_text',LastText); Row.Add('match',LastText=Cache) end
 else begin
 Actual:=E.Eval(Expression); Expected:=E.Eval('('+Cache+')*('+UnitExpr+')'); Tolerance:=E.Eval('('+TolExpr+')*('+UnitExpr+')');
 UnitsOK:=Compatible(Actual,Expected); if Expected.V=0 then if Compatible(Expected,Scalar(0)) then UnitsOK:=True;
 Matches:=UnitsOK and not Actual.IsVector and (Abs(Actual.V-Expected.V)<=Abs(Tolerance.V)+Max(1e-12,Abs(Expected.V)*1e-11));
 Row.Add('actual_si',Actual.V); Row.Add('expected_si',Expected.V); Row.Add('tolerance_si',Abs(Tolerance.V)); Row.Add('difference_si',Actual.V-Expected.V); Row.Add('units_match',UnitsOK); Row.Add('match',Matches);
 end;
 except on X:Exception do begin Row.Add('error',X.Message); Row.Add('match',False) end end;
 WriteRow(Row);
 end;
 Code.Clear;
end;
begin
 if ParamCount<>3 then Halt(2);
 Checks:=TStringList.Create; Fields:=TStringList.Create; Source:=TStringList.Create; Code:=TStringList.Create;
 Fields.StrictDelimiter:=True; Fields.Delimiter:=#9; Fields.QuoteChar:=#0; Checks.LoadFromFile(ParamStr(1));
 Report:=TFileStream.Create(ParamStr(3),fmCreate);
 try
 for J:=0 to Checks.Count-1 do begin
 Fields.DelimitedText:=Checks[J]; if Fields.Count<8 then Continue;
 if (J>0) then begin Fields.DelimitedText:=Checks[J-1]; LastText:=Fields[0]; Fields.DelimitedText:=Checks[J]; if Fields[0]=LastText then Continue end;
 CurrentFile:=IncludeTrailingPathDelimiter(ParamStr(2))+Fields[0]; Source.LoadFromFile(CurrentFile);
 E:=TCalcEngine.Create; E.SMathZeroCompatibility:=ReadSMathZeroCompatibility(Source.Text); P:=TCalcProgram.Create(E); Region:=0; InBlock:=False; Code.Clear;
 try
 for I:=0 to Source.Count-1 do begin
 if Trim(Source[I])='>>' then begin InBlock:=True; Continue end;
 if Trim(Source[I])='<<' then begin AuditRegion; Region:=0; InBlock:=False; Continue end;
 if not InBlock then Continue;
 if StartsStr('% @smath-region ',Trim(Source[I])) then begin AuditRegion; Region:=StrToInt(Trim(Copy(Trim(Source[I]),17,MaxInt))); Continue end;
 Code.Add(Source[I]);
 end;
 except on X:Exception do begin Row:=TJSONObject.Create; Row.Add('file',ExtractFileName(CurrentFile)); Row.Add('region',Region); Row.Add('fatal',X.Message); Row.Add('match',False); WriteRow(Row) end end;
 P.Free; E.Free;
 end;
 finally Report.Free; Code.Free; Source.Free; Fields.Free; Checks.Free end;
end.
