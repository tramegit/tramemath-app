unit MatrixLabels;
{$mode objfpc}{$H+}
interface
uses Classes;
function ResultUnit(const Stage:string):string;
function MatrixLabelMap(const Stage,Original,Name,Units,Id:string):TStringList;
implementation
uses SysUtils,StrUtils,CalcMath,CalcUnits;
function Quoted(const S:string):string;
begin Result:='"'+StringReplace(StringReplace(StringReplace(S,'\','\\',[rfReplaceAll]),'"','\"',[rfReplaceAll]),#10,'\n',[rfReplaceAll])+'"' end;
function Formula(const S:string):string;
begin
 try if S='' then Exit('($1$).body'); Result:='($'+MathExpression(S)+'$).body';
 except Result:='text('+Quoted(S)+')' end;
end;
function CloseAt(const S:string; Start:Integer; Opening,Closing:Char):Integer;
var Depth:Integer;
begin
 Result:=Start; Depth:=0;
 while Result<=Length(S) do begin
 if S[Result]=Opening then Inc(Depth) else if S[Result]=Closing then begin Dec(Depth); if Depth=0 then Exit end;
 Inc(Result);
 end;
 Result:=0;
end;
function ResultUnit(const Stage:string):string;
var P:Integer;
begin
 P:=RPos(']',Stage); if P=0 then P:=Pos(' ',Trim(Stage));
 Result:=Trim(Copy(Stage,P+1,MaxInt)); if P=0 then Result:='';
end;
function MatrixLabelMap(const Stage,Original,Name,Units,Id:string):TStringList;
var Names:TStringList; Starts,Ends:array of Integer; I,J,A,B,Last,Depth,N:Integer; Token,Title,UnitText,Symbol:string; Anonymous:Boolean;
 procedure Replacements;
 var O,S,T,Close:Integer;
 begin
 O:=1; S:=1;
 while (O<=Length(Original)) and (S<=Length(Stage)) do begin
 if Original[O] in ['a'..'z','A'..'Z','_'] then begin
 T:=O+1; while (T<=Length(Original)) and (Original[T] in ['a'..'z','A'..'Z','_','0'..'9']) do Inc(T);
 Token:=Copy(Original,O,T-O);
 if Copy(Stage,S,Length(Token))=Token then Inc(S,Length(Token))
 else if Stage[S]='(' then begin
 Close:=CloseAt(Stage,S,'(',')'); if Close=0 then Exit;
 N:=Names.Count; Names.Add(Token); SetLength(Starts,N+1); SetLength(Ends,N+1); Starts[N]:=S; Ends[N]:=Close;
 S:=Close+1;
 end else Exit;
 O:=T;
 end else if Original[O]=Stage[S] then begin Inc(O); Inc(S) end else Exit;
 end;
 end;
begin
 Result:=TStringList.Create; Names:=TStringList.Create;
 try
 if Original<>'' then Replacements;
 I:=1;
 while I<=Length(Stage) do begin
 if Stage[I]<>'[' then begin Inc(I); Continue end;
 Last:=CloseAt(Stage,I,'[',']'); if Last=0 then Break;
 Title:=Name; Anonymous:=(Title='') or (Length(Title)>160) or (Pos('[',Title)>0); if Anonymous then Title:='Matrix'; UnitText:=Units;
 for J:=0 to Names.Count-1 do if (I>Starts[J]) and (I<Ends[J]) then begin Title:=Names[J]; Anonymous:=False; UnitText:=''; Break end;
 J:=Last+1;
 if (J<=Length(Stage)) and (Stage[J] in [' ',#9]) then begin
 while (J<=Length(Stage)) and (Stage[J] in [' ',#9]) do Inc(J); A:=J;
 while (J<=Length(Stage)) and (Stage[J] in ['a'..'z','A'..'Z','_','0'..'9']) do Inc(J);
 Symbol:=Copy(Stage,A,J-A);
 if IsUnitName(Symbol) then begin
 Depth:=0; B:=A;
 while B<=Length(Stage) do begin
 if Stage[B]='(' then Inc(Depth);
 if Stage[B]=')' then begin if Depth=0 then Break; Dec(Depth) end;
 if (Depth=0) and (Stage[B] in [',',';','[',']']) then Break;
 if (Stage[B] in ['+','-']) and ((B=A) or (Stage[B-1]<>'^')) then Break;
 if not (Stage[B] in ['a'..'z','A'..'Z','_','0'..'9',' ','*','/','^','-','.','(',')']) then Break;
 Inc(B);
 end;
 UnitText:=Trim(Copy(Stage,A,B-A));
 end;
 end;
 Result.Values[IntToStr(I)]:='(id: '+Quoted(Id+'-'+IntToStr(I))+', name: '+Quoted(Title)+', title: '+Formula(Title)+', units: '+Formula(UnitText)+', anonymous: '+LowerCase(BoolToStr(Anonymous,True))+', region: size.width)';
 Inc(I);
 end;
 finally Names.Free end;
end;
end.
