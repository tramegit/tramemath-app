unit CalcRegions;
{$mode objfpc}{$H+}
interface
uses Classes;
type
 TCalcRegions=class
 private
  Shaded:array of Boolean;
 public
  procedure Update(Lines:TStrings);
  function IsShaded(LineIndex:Integer):Boolean;
 end;
implementation
uses SysUtils,CalcSyntax;
procedure TCalcRegions.Update(Lines:TStrings);
var I,J,Depth:Integer; S,WordText:string; InBlock,Hidden,Metadata:Boolean;
begin
 SetLength(Shaded,Lines.Count);
 InBlock:=False; Hidden:=False; Metadata:=False; Depth:=0;
 for I:=0 to Lines.Count-1 do begin
 Shaded[I]:=False; S:=Trim(Lines[I]);
 if (I=0) and (S='---') then begin Metadata:=True; Continue end;
 if Metadata then begin if S='---' then Metadata:=False; Continue end;
 if not InBlock then begin
 if IsCalculationBlockStart(S,Hidden) then begin InBlock:=True; Depth:=0; Shaded[I]:=Hidden end;
 Continue end;
 Shaded[I]:=Hidden or (Depth>0);
 if S='<<' then begin InBlock:=False; Depth:=0; Continue end;
 J:=1; while (J<=Length(S)) and (S[J] in ['a'..'z','A'..'Z','0'..'9','_']) do Inc(J);
 WordText:=Copy(S,1,J-1);
 case WordText of
 'for','while','if','function':begin Inc(Depth); Shaded[I]:=True end;
 'end','endfor','endwhile','endif','endfunction':
  if Depth>0 then Dec(Depth);
 end;
 end;
end;
function TCalcRegions.IsShaded(LineIndex:Integer):Boolean;
begin Result:=(LineIndex>=0) and (LineIndex<Length(Shaded)) and Shaded[LineIndex] end;
end.
