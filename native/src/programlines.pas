unit ProgramLines;
{$mode objfpc}{$H+}
interface
uses Classes;
function PrepareProgramLines(Source:TStrings):TStringList;
implementation
uses SysUtils,StrUtils;
function PrepareProgramLines(Source:TStrings):TStringList;
var I,J,Start,Brackets,Parens:Integer; S,T,Pending,Head:string; QuoteChar,Ch,Last:Char;
    Continued,WasPending,Control:Boolean;
begin
 Result:=TStringList.Create;
 try
 for I:=0 to Source.Count-1 do Result.Add('');
 Pending:=''; Brackets:=0; Parens:=0; Start:=0;
 for I:=0 to Source.Count-1 do begin
 S:=Trim(Source[I]); if (S='') or StartsStr('%',S) then Continue;
 WasPending:=Pending<>''; if not WasPending then Start:=I;
 Head:=S; J:=1; while (J<=Length(Head)) and (Head[J] in ['a'..'z']) do Inc(J); Head:=Copy(Head,1,J-1);
 Control:=AnsiMatchStr(Head,['if','elseif','else','for','while','function','end','endif','endfor','endwhile','endfunction','switch','case','otherwise','endswitch','try','catch','end_try_catch']);
 T:=''; QuoteChar:=#0; Continued:=False; J:=1; Last:=#0;
 while J<=Length(S) do begin
 Ch:=S[J];
 if QuoteChar<>#0 then begin
 T+=Ch;
 if Ch=QuoteChar then begin
 if (J<Length(S)) and (S[J+1]=QuoteChar) then begin T+=Ch; Inc(J) end else QuoteChar:=#0;
 end;
 end else if (Ch=chr(39)) and (J>1) and (S[J-1] in ['a'..'z','A'..'Z','0'..'9','_',')',']','.',chr(39)]) then T+=Ch
 else if Ch in ['"',chr(39)] then begin QuoteChar:=Ch; T+=Ch end
 else if Copy(S,J,3)='...' then begin Continued:=True; Break end
 else if Ch='%' then begin
 if not (Control or (Brackets>0) or (Parens>0) or (Last=';')) then T+=Copy(S,J,MaxInt);
 Break;
 end
 else begin
 T+=Ch;
 case Ch of '[':Inc(Brackets); ']':Dec(Brackets); '(':Inc(Parens); ')':Dec(Parens) end;
 end;
 if not (Ch in [' ',#9]) then Last:=Ch;
 Inc(J);
 end;
 if QuoteChar<>#0 then raise Exception.CreateFmt('calculation line %d: Unclosed string literal.',[I+1]);
 if (Brackets<0) or (Parens<0) then raise Exception.CreateFmt('calculation line %d: Unbalanced brackets or parentheses.',[I+1]);
 if Pending<>'' then Pending+=' '; Pending+=Trim(T);
 if Continued or (Brackets>0) or (Parens>0) then begin
 if (Brackets>0) and (Parens=0) and not Continued and (Pending<>'') and not (Pending[Length(Pending)] in ['[',';',',','+','-','*','/','^','\']) then Pending+=';';
 Continue;
 end;
 Result[Start]:=Pending; Pending:='';
 end;
 if Pending<>'' then raise Exception.CreateFmt('calculation line %d: Incomplete continued statement.',[Start+1]);
 except Result.Free; raise end;
end;
end.
