unit CalcHighlighter;
{$mode objfpc}{$H+}
interface
uses Classes, SysUtils, Graphics, SynEditHighlighter,SynEditHighlighterFoldBase;
type
 TCalcToken=(ctText,ctHeading,ctKeyword,ctNumber,ctString,ctOperator,ctUnit,ctDescription,ctComment,ctMetadata);
 TCalcHighlighter=class(TSynCustomFoldHighlighter)
 private
  Line:string; Position,Start,RangeState,PercentCount:Integer; Kind:TCalcToken; DescriptionMode,BlockHeader:Boolean;
  Attr:array[TCalcToken] of TSynHighlighterAttributes;
 public
  constructor Create(AOwner:TComponent); override;
  procedure SetDarkMode(Dark:Boolean);
  procedure SetLine(const NewValue:string; LineNumber:Integer); override;
  procedure Next; override;
  function GetEol:Boolean; override;
  function GetToken:string; override;
  procedure GetTokenEx(out TokenStart:PChar; out TokenLength:Integer); override;
  function GetTokenAttribute:TSynHighlighterAttributes; override;
  function GetTokenKind:Integer; override;
  function GetTokenPos:Integer; override;
  function GetDefaultAttribute(Index:Integer):TSynHighlighterAttributes; override;
  function GetRange:Pointer; override;
  procedure SetRange(Value:Pointer); override;
  procedure ResetRange; override;
  class function GetLanguageName:string; override;
 end;
implementation
uses StrUtils, CalcUnits, CalcSyntax;
constructor TCalcHighlighter.Create(AOwner:TComponent);
const Names:array[TCalcToken] of string=('Text','Heading','Keyword','Number','String','Operator','Unit','Description','Comment','Metadata');
var T:TCalcToken;
begin
 inherited; for T:=Low(TCalcToken) to High(TCalcToken) do begin Attr[T]:=TSynHighlighterAttributes.Create(Names[T],Names[T]); AddAttribute(Attr[T]) end;
 SetAttributesOnChange(@DefHighlightChange); SetDarkMode(False);
end;
procedure TCalcHighlighter.SetDarkMode(Dark:Boolean);
var T:TCalcToken;
begin
 for T:=Low(TCalcToken) to High(TCalcToken) do begin Attr[T].Background:=clNone; Attr[T].Style:=[] end;
 if Dark then begin
 Attr[ctText].Foreground:=$E8E8E8; Attr[ctHeading].Foreground:=$FFD080; Attr[ctKeyword].Foreground:=$FFA9C5;
 Attr[ctNumber].Foreground:=$80C7FF; Attr[ctString].Foreground:=$A5D9F5; Attr[ctOperator].Foreground:=$E0C080;
 Attr[ctUnit].Foreground:=$D9C980; Attr[ctDescription].Foreground:=$5CA85C; Attr[ctComment].Foreground:=$A8ABA5; Attr[ctMetadata].Foreground:=$D9B5FF;
 end else begin
 Attr[ctText].Foreground:=$202020; Attr[ctHeading].Foreground:=$853A14; Attr[ctKeyword].Foreground:=$A03B73;
 Attr[ctNumber].Foreground:=$184CA0; Attr[ctString].Foreground:=$205B85; Attr[ctOperator].Foreground:=$805020;
 Attr[ctUnit].Foreground:=$807000; Attr[ctDescription].Foreground:=$006400; Attr[ctComment].Foreground:=$696969; Attr[ctMetadata].Foreground:=$853A70;
 end;
 Attr[ctHeading].Style:=[fsBold]; Attr[ctKeyword].Style:=[fsBold];
 DefHighlightChange(Self);
end;
procedure TCalcHighlighter.SetLine(const NewValue:string; LineNumber:Integer);
var Hidden:Boolean; Header:string;
begin
 Start:=1; Position:=1; Line:=NewValue; Header:=Trim(NewValue); if (LineNumber=0) and (Copy(Header,1,3)=#$EF#$BB#$BF) then Delete(Header,1,3);
 inherited SetLine(NewValue,LineNumber);
 if (Header='---') and (LineNumber=0) then StartCodeFoldBlock(Pointer(PtrUInt(1)))
 else if (Header='---') and (RangeState=2) then EndCodeFoldBlock;
 Line:=NewValue; Position:=1; PercentCount:=0; DescriptionMode:=False;
 BlockHeader:=(RangeState=0) and IsCalculationBlockStart(Line,Hidden);
 if Header='---' then begin if RangeState=2 then RangeState:=0 else if LineNumber=0 then RangeState:=2 end;
 Next;
end;
procedure TCalcHighlighter.Next;
var EndCalc,J,Total:Integer; TokenText:string; QuoteChar:Char;
begin
 Start:=Position; Kind:=ctText; if Position>Length(Line) then Exit;
 if (RangeState<>2) and StartsStr('%',TrimLeft(Line)) then begin
 Kind:=ctComment; Position:=Length(Line)+1; Exit end;
 if DescriptionMode then begin
 Kind:=ctDescription; while (Position<=Length(Line)) and (Copy(Line,Position,2)<>'<<') do Inc(Position);
 if Position>Start then Exit; DescriptionMode:=False;
 end;
 if Copy(Line,Position,2)='>>' then begin RangeState:=1; PercentCount:=0; Inc(Position,2); Kind:=ctOperator; Exit end;
 if Copy(Line,Position,2)='<<' then begin RangeState:=0; PercentCount:=0; Inc(Position,2); Kind:=ctOperator; Exit end;
 if RangeState=2 then begin Position:=Length(Line)+1; Kind:=ctMetadata; Exit end;
 if RangeState=0 then begin
 if StartsStr('#',TrimLeft(Line)) then Kind:=ctHeading;
 if (Line[Position]='@') then Kind:=ctKeyword;
 while (Position<=Length(Line)) and (Copy(Line,Position,2)<>'>>') do Inc(Position); Exit;
 end;
 if Line[Position]='%' then begin
 Inc(PercentCount); Kind:=ctOperator; Inc(Position);
 EndCalc:=PosEx('<<',Line,Position); if EndCalc=0 then EndCalc:=Length(Line)+1;
 Total:=PercentCount; for J:=Position to EndCalc-1 do if Line[J]='%' then Inc(Total);
 if (Total=1) or (PercentCount>=2) then DescriptionMode:=True;
 Exit end;
 if Line[Position] in ['"',''''] then begin QuoteChar:=Line[Position]; Inc(Position); while (Position<=Length(Line)) and (Line[Position]<>QuoteChar) do Inc(Position); if Position<=Length(Line) then Inc(Position); Kind:=ctString; Exit end;
 if Line[Position] in ['0'..'9','.'] then begin Inc(Position); while (Position<=Length(Line)) and (Line[Position] in ['0'..'9','.']) do Inc(Position);
 if (Position<=Length(Line)) and (Line[Position] in ['e','E']) then begin Inc(Position); if (Position<=Length(Line)) and (Line[Position] in ['+','-']) then Inc(Position); while (Position<=Length(Line)) and (Line[Position] in ['0'..'9']) do Inc(Position) end; Kind:=ctNumber; Exit end;
 if Line[Position] in ['a'..'z','A'..'Z','_'] then begin
 Inc(Position); while (Position<=Length(Line)) and (Line[Position] in ['a'..'z','A'..'Z','0'..'9','_']) do Inc(Position);
 TokenText:=Copy(Line,Start,Position-Start);
 if (BlockHeader and AnsiMatchStr(TokenText,['hidden','size','code','source'])) or
 AnsiMatchStr(TokenText,['if','elseif','else','end','endif','for','endfor','while','endwhile','function','endfunction','switch','case','otherwise','endswitch','try','catch','end_try_catch','assert','return','break','continue','disp','printf','fprintf','polyout','true','false','plot','scatter','stem','stairs','bar','barh','area','hist','errorbar','semilogx','semilogy','loglog','fplot','tmparametric','polar','imagesc','contour','legend','xlim','ylim','xunit','yunit','xscale','yscale','axis','plotsize','colorbar','fill','figure','line','grid','hold','title','xlabel','ylabel','on','off']) then Kind:=ctKeyword
 else if (Position<=Length(Line)) and (Line[Position]='(') then Kind:=ctKeyword
 else if IsUnitName(TokenText) or (PercentCount=1) then Kind:=ctUnit;
 Exit end;
 if Line[Position] in ['+','-','*','/','^','=','<','>','(',')',':',';',',','&','|','!','~','[',']','@','\'] then Kind:=ctOperator;
 Inc(Position);
end;
function TCalcHighlighter.GetEol:Boolean;
begin Result:=Start>Length(Line) end;
function TCalcHighlighter.GetToken:string;
begin Result:=Copy(Line,Start,Position-Start) end;
procedure TCalcHighlighter.GetTokenEx(out TokenStart:PChar; out TokenLength:Integer);
begin TokenStart:=PChar(Line)+Start-1; TokenLength:=Position-Start end;
function TCalcHighlighter.GetTokenAttribute:TSynHighlighterAttributes;
begin Result:=Attr[Kind] end;
function TCalcHighlighter.GetTokenKind:Integer;
begin Result:=Ord(Kind) end;
function TCalcHighlighter.GetTokenPos:Integer;
begin Result:=Start-1 end;
function TCalcHighlighter.GetDefaultAttribute(Index:Integer):TSynHighlighterAttributes;
begin Result:=Attr[ctText] end;
function TCalcHighlighter.GetRange:Pointer;
begin CodeFoldRange.RangeType:=Pointer(PtrUInt(RangeState)); Result:=inherited GetRange end;
procedure TCalcHighlighter.SetRange(Value:Pointer);
begin inherited SetRange(Value); RangeState:=PtrUInt(CodeFoldRange.RangeType) end;
procedure TCalcHighlighter.ResetRange;
begin inherited ResetRange; RangeState:=0 end;
class function TCalcHighlighter.GetLanguageName:string;
begin Result:='TRAME Math Calc' end;
end.
