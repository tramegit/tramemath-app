program TestBlockSize;
{$mode objfpc}{$H+}
uses Classes,SysUtils,CalcSyntax,CalcRegions;
var Hidden:Boolean; Size:Double; Count,I:Integer; R:TCalcRegions; L:TStringList; MessageText:string;
procedure Check(OK:Boolean; const Name:string);
begin Inc(Count); if not OK then raise Exception.Create(Name) end;
procedure Reject(const Line:string);
begin
 MessageText:=''; try ParseCalculationBlockStart(Line,Hidden,Size) except on E:Exception do MessageText:=E.Message end;
 Check(Pos('Calculation block:',MessageText)=1,'Expected actionable error for '+Line);
 Check(IsCalculationBlockStart(Line,Hidden),'Structural scan must retain malformed block: '+Line);
end;
begin
 Check(ParseCalculationBlockStart('>>',Hidden,Size) and not Hidden and (Size=0),'Default block');
 Check(ParseCalculationBlockStart(' >> size 12 ',Hidden,Size) and not Hidden and (Size=12),'Sized block');
 Check(ParseCalculationBlockStart('>> hidden size 12',Hidden,Size) and Hidden and (Size=12),'Hidden sized block');
 Check(ParseCalculationBlockStart('>> size 12.5 hidden',Hidden,Size) and Hidden and (Size=12.5),'Fractional size and alternate modifier order');
 Check(ParseCalculationBlockStart('>>'+#9+'size'+#9+'6',Hidden,Size) and (Size=6),'Whitespace and lower limit');
 Check(ParseCalculationBlockStart('>> size 48',Hidden,Size) and (Size=48),'Upper limit');
 Check(not ParseCalculationBlockStart('>> size=12 <<',Hidden,Size),'size remains a variable inline');
 Check(not ParseCalculationBlockStart('>> hidden=12 <<',Hidden,Size),'hidden remains a variable inline');
 Check(not ParseCalculationBlockStart('Text >> size 12',Hidden,Size),'Prose is not a block start');
 Check(not ParseCalculationBlockStart('>> size(12) <<',Hidden,Size),'Inline function is not a modifier');
 Reject('>> size'); Reject('>> size abc'); Reject('>> size 5'); Reject('>> size 49');
 Reject('>> size NaN'); Reject('>> size Infinity'); Reject('>> size 12 size 14');
 Reject('>> hidden hidden'); Reject('>> hidden size 12 unknown');
 R:=TCalcRegions.Create; L:=TStringList.Create;
 try
 L.Text:='>> size 15'+#10+'for i=1:3'+#10+'x=i'+#10+'endfor'+#10+'<<'+#10+'Text'+#10+
 '>> size 9 hidden'+#10+'x=2'+#10+'<<';
 R.Update(L);
 for I:=0 to L.Count-1 do Check(R.IsShaded(I)=(((I>=1) and (I<=3)) or (I>=6)),'Sized block shading line '+IntToStr(I));
 L.Text:='>> hidden size'+#10+'x=2'; R.Update(L); Check(R.IsShaded(1),'Unfinished sized hidden block shading');
 Check(not HasCoverDirective('>> size 12'+#10+'@cover'+#10+'<<'),'Cover directive inside sized calculation ignored');
 Check(HasCoverDirective('>> size 12'+#10+'x=1'+#10+'<<'+#10+'@cover'),'Cover directive after sized block recognized');
 finally L.Free; R.Free end;
 WriteLn(Count,' sized calculation block and editor-region checks passed');
end.
