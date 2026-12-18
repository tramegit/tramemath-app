program TestEngineering;
{$mode objfpc}{$H+}
uses Classes,SysUtils,Math,CalcCore,CalcProgram;
var E:TCalcEngine; P:TCalcProgram; L,O:TStringList; S,Expected:string;
 A,B,QA,QB:TQuantity; I,N,R,C:Integer;
function Near(X,Y:Double):Boolean;
begin Result:=Abs(X-Y)<=1e-8*Max(1e-12,Max(Abs(X),Abs(Y)))+1e-13 end;
begin
 N:=0;
 while not EOF do begin
  ReadLn(S); ReadLn(Expected);
  E:=TCalcEngine.Create; P:=TCalcProgram.Create(E,False); L:=TStringList.Create; O:=nil;
  try
   L.Add('res = '+S+';'); O:=P.Execute(L); A:=E.Eval('res'); B:=E.Eval(Expected);
   R:=1; C:=1; if A.IsVector then begin R:=A.Rows; C:=A.Cols end;
   if B.IsVector then begin if (R<>B.Rows) or (C<>B.Cols) then raise Exception.Create('Shape mismatch: '+S) end
   else if (R<>1) or (C<>1) then raise Exception.Create('Shape mismatch: '+S);
   for I:=0 to R*C-1 do begin
    if A.IsVector then QA:=A.Items[I] else QA:=A;
    if B.IsVector then QB:=B.Items[I] else QB:=B;
    if not Near(QA.V,QB.V) or not Near(QA.Im,QB.Im) then raise Exception.Create('Value mismatch: '+S+' actual '+QuantityText(A)+' expected '+Expected)
   end;
   Inc(N); WriteLn('PASS ',S);
  finally O.Free; L.Free; P.Free; E.Free end
 end;
 if N<28 then raise Exception.Create('Missing reference cases');
 WriteLn(N,' numeric/shape comparisons passed')
end.
