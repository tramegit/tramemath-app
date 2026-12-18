program TestReductions;
{$mode objfpc}{$H+}
uses Classes, SysUtils, CalcCore;
var Engine:TCalcEngine; Line:string; Actual,Expected:TQuantity; N,I:Integer;
begin
 Engine:=TCalcEngine.Create;
 try
  N:=0;
  while not EOF do begin
   ReadLn(Line); Actual:=Engine.Eval(Line);
   ReadLn(Line); Expected:=Engine.Eval(Line);
   if (Actual.IsVector<>Expected.IsVector) or (Actual.Rows<>Expected.Rows) or
      (Actual.Cols<>Expected.Cols) or (Abs(Actual.V-Expected.V)>1e-10) then
    raise Exception.CreateFmt('Octave result mismatch at case %d: %s',[N+1,Line]);
   for I:=0 to High(Actual.Items) do
    if Abs(Actual.Items[I].V-Expected.Items[I].V)>1e-10 then
     raise Exception.CreateFmt('Octave entry mismatch at case %d: %s',[N+1,Line]);
   Inc(N)
  end;
  if N<>80 then raise Exception.Create('Expected 80 Octave reference cases');
  WriteLn(N,' Octave reduction comparisons passed.')
 finally Engine.Free end
end.
