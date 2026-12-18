unit InterfaceText;
{$mode objfpc}{$H+}
interface
uses Classes,Forms,Controls,StdCtrls,ExtCtrls,ComCtrls,DarkControls;
var UILanguage:Integer;
function UIString(const English:string):string;
procedure TranslateControls(Parent:TWinControl; Previous:Integer);
implementation
uses SystemSettings;
const Captions:array[0..169,0..High(LanguageCodes)] of string=(
 {$I captions.inc}
);

function Translate(const S:string; Previous:Integer):string;
var I:Integer;
begin
 Result:=S;
 if (Previous=UILanguage) or (S='') then Exit;
 for I:=0 to High(Captions) do if Captions[I,Previous]=S then Exit(Captions[I,UILanguage])
end;

function UIString(const English:string):string;
begin Result:=Translate(English,0) end;

procedure TranslateControls(Parent:TWinControl; Previous:Integer);
var I:Integer; C:TControl; S:string;
begin
 for I:=0 to Parent.ControlCount-1 do begin
  C:=Parent.Controls[I];
  if (C is TLabel) or (C is TButton) or (C is TDarkCommand) or (C is TCheckBox) or
     (C is TTabSheet) or (C is TGroupBox) or (C is TRadioGroup) then begin
   S:=Translate(C.Caption,Previous);
   if S<>C.Caption then C.Caption:=S
  end;
  if C is TWinControl then TranslateControls(TWinControl(C),Previous)
 end
end;
end.
