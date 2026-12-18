unit ImageSyntax;
{$mode objfpc}{$H+}
interface
uses SysUtils;
type
 TImageReference=record
  StartPos,EndPos:Integer;
  AltText,Target,Width,Alignment:string;
  HasWidth,HasAlignment:Boolean;
 end;
 TImageReferences=array of TImageReference;
function NormalizeImageWidth(const Value:string):string;
function ParseImageReference(const Line:string; StartPos:Integer; out Image:TImageReference):Boolean;
function FindImageReference(const Line:string; CaretColumn:Integer; out Image:TImageReference):Boolean;
function WithImageWidth(const Line:string; const Image:TImageReference; const Width:string):string;
function ParseImageRow(const Line:string; out Images:TImageReferences):Boolean;
implementation
uses StrUtils, Math;
function NormalizeImageWidth(const Value:string):string;
var S,UnitName,NumberText:string; I:Integer; V:Double; F:TFormatSettings;
begin
 S:=Trim(Value); I:=Length(S); while (I>0) and (S[I] in ['a'..'z','A'..'Z','%']) do Dec(I);
 NumberText:=Trim(Copy(S,1,I)); UnitName:=LowerCase(Copy(S,I+1,MaxInt));
 if not AnsiMatchStr(UnitName,['%','mm','cm','in','pt']) then raise Exception.Create('Use a width such as 50%, 80mm, 8cm, 3in or 240pt.');
 F:=DefaultFormatSettings; F.DecimalSeparator:='.';
 if not TryStrToFloat(NumberText,V,F) or IsNan(V) or IsInfinite(V) or (V<=0) then raise Exception.Create('Image width must be a positive number.');
 if (UnitName='%') and (V>500) then raise Exception.Create('Percentage width must be between 0% and 500%.');
 Result:=FloatToStr(V,F)+UnitName;
end;
function ParseImageReference(const Line:string; StartPos:Integer; out Image:TImageReference):Boolean;
var LabelEnd,PathEnd,AttrEnd:Integer; Options,Item,Value:string;
begin
 Result:=False; Image:=Default(TImageReference);
 if Copy(Line,StartPos,2)<>'![' then Exit;
 LabelEnd:=PosEx('](',Line,StartPos+2); if LabelEnd=0 then Exit;
 PathEnd:=PosEx(')',Line,LabelEnd+2); if PathEnd=0 then Exit;
 Image.StartPos:=StartPos; Image.EndPos:=PathEnd;
 Image.AltText:=Copy(Line,StartPos+2,LabelEnd-StartPos-2);
 Image.Target:=Copy(Line,LabelEnd+2,PathEnd-LabelEnd-2); Image.Width:='85%'; Image.Alignment:='center';
 if Copy(Line,PathEnd+1,1)='{' then begin
 AttrEnd:=PosEx('}',Line,PathEnd+2); if AttrEnd=0 then raise Exception.Create('Missing closing } in image width.');
 Options:=Trim(Copy(Line,PathEnd+2,AttrEnd-PathEnd-2));
 Image.EndPos:=AttrEnd;
 for Item in Options.Split(';') do begin
  Value:=Trim(Item);
  if StartsStr('width=',Value) then begin
   Image.Width:=NormalizeImageWidth(Copy(Value,7,MaxInt)); Image.HasWidth:=True;
  end else if StartsStr('align=',Value) then begin
   Value:=LowerCase(Trim(Copy(Value,7,MaxInt)));
   if (Length(Value)>=2) and (Value[1] in [#39,'"']) and (Value[Length(Value)]=Value[1]) then Value:=Copy(Value,2,Length(Value)-2);
   if not AnsiMatchStr(Value,['left','center','right']) then raise Exception.Create('Use left, center or right for image alignment.');
   Image.Alignment:=Value; Image.HasAlignment:=True;
  end else raise Exception.Create('Expected width=85% or align=left, center or right.');
 end;
 end;
 Result:=True;
end;
function FindImageReference(const Line:string; CaretColumn:Integer; out Image:TImageReference):Boolean;
var P,Count:Integer; Candidate,OnlyImage:TImageReference;
begin
 Result:=False; Image:=Default(TImageReference); P:=1; Count:=0;
 while P<=Length(Line) do begin
 P:=PosEx('![',Line,P); if P=0 then Break;
 if ParseImageReference(Line,P,Candidate) then begin
 Inc(Count); OnlyImage:=Candidate;
 if (CaretColumn>=Candidate.StartPos) and (CaretColumn<=Candidate.EndPos) then begin Image:=Candidate; Exit(True) end;
 P:=Candidate.EndPos+1;
 end else Inc(P,2);
 end;
 if Count=1 then begin Image:=OnlyImage; Result:=True end;
end;
function WithImageWidth(const Line:string; const Image:TImageReference; const Width:string):string;
var ClosePath:Integer;
begin
 ClosePath:=PosEx(')',Line,PosEx('](',Line,Image.StartPos)+2);
 Result:=Copy(Line,1,ClosePath)+'{width='+NormalizeImageWidth(Width)+'}'+Copy(Line,Image.EndPos+1,MaxInt);
end;
function ParseImageRow(const Line:string; out Images:TImageReferences):Boolean;
var I,N:Integer; Ref:TImageReference;
begin
 Images:=nil; I:=1; Result:=False;
 repeat
 while (I<=Length(Line)) and (Line[I] in [' ',#9]) do Inc(I);
 if not ParseImageReference(Line,I,Ref) then begin Images:=nil; Exit end;
 N:=Length(Images); SetLength(Images,N+1); Images[N]:=Ref; I:=Ref.EndPos+1;
 while (I<=Length(Line)) and (Line[I] in [' ',#9]) do Inc(I);
 if I>Length(Line) then Exit(True);
 if Line[I]<>'|' then begin Images:=nil; Exit end;
 Inc(I);
 until False;
end;
end.
