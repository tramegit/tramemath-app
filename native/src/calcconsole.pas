unit CalcConsole;
{$mode objfpc}{$H+}
interface
uses CalcCore;
function ConsoleFormat(const Command:string; Engine:TCalcEngine):string;
implementation
uses Classes,SysUtils,Math,CalcPlot;
type TConsoleValue=record IsText:Boolean; Text:string; Value:Double end;
function Escaped(const S:string):string;
var I:Integer;
begin
 Result:=''; I:=1;
 while I<=Length(S) do begin
 if (S[I]='\') and (I<Length(S)) then begin Inc(I); case S[I] of
 'n':Result+=#10; 'r':Result+=#13; 't':Result+=#9; '\':Result+='\';
 else Result+='\'+S[I] end end else Result+=S[I]; Inc(I);
 end;
end;
function ConsoleFormat(const Command:string; Engine:TCalcEngine):string;
var Args:TStringList; Values:array of TConsoleValue; Q:TQuantity; Fmt,Text,Pad,Flags:string;
 I,J,P,First,NextArg,Start,Width,Precision,Count:Integer; Spec:Char; Settings:TFormatSettings; Scale:Double;
 procedure Append(const S:string);
 begin if Length(Result)+Length(S)>65536 then raise Exception.Create('Formatted output exceeds 65536 characters.'); Result+=S end;
begin
 Result:=''; P:=Pos('(',Command); if (P=0) or (Command[Length(Command)]<>')') then raise Exception.Create('Use printf(format, values) or fprintf(format, values).');
 Args:=SplitArguments(Copy(Command,P+1,Length(Command)-P-1));
 try
 if Args.Count=0 then raise Exception.Create('A format string is required.');
 if Args[0]='' then raise Exception.Create('A format string is required.');
 First:=0;
 if not (Args[0][1] in ['"',chr(39)]) then begin
 if Copy(Command,1,P-1)<>'fprintf' then raise Exception.Create('printf requires a quoted format string.');
 Q:=Engine.Eval(Args[0]); RequireScalar(Q);
 if not Compatible(Q,Scalar(0)) or ((Q.V<>1) and (Q.V<>2)) then raise Exception.Create('fprintf supports console output only (1 or 2).');
 First:=1;
 end;
 if First>=Args.Count then raise Exception.Create('A format string is required.');
 Fmt:=Escaped(StringArgument(Args[First])); Values:=nil;
 for I:=First+1 to Args.Count-1 do begin
 Count:=Length(Values);
 if (Args[I]<>'') and (Args[I][1] in ['"',chr(39)]) then begin SetLength(Values,Count+1); Values[Count].IsText:=True; Values[Count].Text:=StringArgument(Args[I]) end
 else begin
 Q:=Engine.Eval(Args[I]); RequireReal(Q); Scale:=Engine.PreferredScale(Args[I]);
 if Q.IsVector then begin
 SetLength(Values,Count+Length(Q.Items));
 for J:=0 to High(Q.Items) do Values[Count+J].Value:=Q.Items[(J mod Q.Rows)*Q.Cols+J div Q.Rows].V/Scale;
 end else begin SetLength(Values,Count+1); Values[Count].Value:=Q.V/Scale end;
 end;
 end;
 NextArg:=0; Settings:=DefaultFormatSettings; Settings.DecimalSeparator:='.';
 repeat
 Start:=NextArg; P:=1;
 while P<=Length(Fmt) do begin
 if Fmt[P]<>'%' then begin Append(Fmt[P]); Inc(P); Continue end;
 Inc(P); if (P<=Length(Fmt)) and (Fmt[P]='%') then begin Append('%'); Inc(P); Continue end;
 Flags:=''; while (P<=Length(Fmt)) and (Fmt[P] in ['-','+','0',' ']) do begin Flags+=Fmt[P]; Inc(P) end;
 Width:=0; while (P<=Length(Fmt)) and (Fmt[P] in ['0'..'9']) do begin Width:=Width*10+Ord(Fmt[P])-48; if Width>256 then raise Exception.Create('Format width must not exceed 256.'); Inc(P) end;
 Precision:=6;
 if (P<=Length(Fmt)) and (Fmt[P]='.') then begin
 Inc(P); Precision:=0; while (P<=Length(Fmt)) and (Fmt[P] in ['0'..'9']) do begin Precision:=Precision*10+Ord(Fmt[P])-48; if Precision>16 then raise Exception.Create('Format precision must not exceed 16.'); Inc(P) end;
 end;
 if P>Length(Fmt) then raise Exception.Create('Incomplete format conversion.');
 Spec:=Fmt[P]; Inc(P);
 if not (Spec in ['d','i','u','f','F','e','E','g','G','s']) then raise Exception.Create('Unsupported format conversion: %'+Spec);
 if NextArg>=Length(Values) then raise Exception.Create('Not enough values for the format string.');
 if Spec='s' then begin if not Values[NextArg].IsText then raise Exception.Create('%s requires a quoted string.'); Text:=Values[NextArg].Text end
 else begin
 if Values[NextArg].IsText then raise Exception.Create('A numeric format requires a numeric value.');
 Scale:=Values[NextArg].Value;
 case Spec of
 'd','i','u':begin if Abs(Scale)>=9.22e18 then raise Exception.Create('Formatted integer is out of range.'); if (Spec='u') and (Scale<0) then raise Exception.Create('%u requires a nonnegative value.'); Text:=IntToStr(Trunc(Scale)) end;
 'f','F':Text:=FloatToStrF(Scale,ffFixed,18,Precision,Settings);
 'e','E':Text:=FloatToStrF(Scale,ffExponent,Precision+1,2,Settings);
 'g','G':Text:=FloatToStrF(Scale,ffGeneral,Max(1,Precision),0,Settings);
 end;
 if Spec in ['e','g'] then Text:=LowerCase(Text);
 if (Scale>=0) and (Pos('+',Flags)>0) then Text:='+'+Text
 else if (Scale>=0) and (Pos(' ',Flags)>0) then Text:=' '+Text;
 end;
 Inc(NextArg); Pad:=StringOfChar(' ',Max(0,Width-Length(Text)));
 if Pos('-',Flags)>0 then Text+=Pad
 else if (Pos('0',Flags)>0) and (Spec<>'s') then begin
 Pad:=StringOfChar('0',Length(Pad)); if (Text<>'') and (Text[1] in ['-','+',' ']) then Text:=Text[1]+Pad+Copy(Text,2,MaxInt) else Text:=Pad+Text;
 end else Text:=Pad+Text;
 Append(Text);
 end;
 if (NextArg<Length(Values)) and (NextArg=Start) then raise Exception.Create('The format has no conversions for the supplied values.');
 until NextArg>=Length(Values);
 finally Args.Free end;
end;
end.
