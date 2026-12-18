program TestImageSyntax;
{$mode objfpc}{$H+}
uses SysUtils, ImageSyntax, CalcDoc;
var Tests:Integer; Ref:TImageReference; S,D:string;
procedure Check(B:Boolean; const Name:string);
begin Inc(Tests); if not B then raise Exception.Create('FAILED: '+Name) end;
procedure Reject(const Width:string);
var Failed:Boolean;
begin Failed:=False; try NormalizeImageWidth(Width) except Failed:=True end; Check(Failed,'reject '+Width) end;
begin
 Check(NormalizeImageWidth(' 50% ')='50%','percent'); Check(NormalizeImageWidth('8.5 cm')='8.5cm','absolute width');
 Reject('0%'); Reject('501%'); Check(NormalizeImageWidth('500%')='500%','enlargement'); Reject('-2cm'); Reject('NaNcm'); Reject('20px'); Reject('20mm); panic()');
 S:='Before ![Sketch](viga.svg){width=50%} after';
 Check(FindImageReference(S,20,Ref),'find reference'); Check(Ref.Width='50%','read width'); Check(Ref.Target='viga.svg','path unchanged');
 Check(WithImageWidth(S,Ref,'80mm')='Before ![Sketch](viga.svg){width=80mm} after','replace only width');
 Check(FindImageReference('![a](one.png) ![b](two.png)',22,Ref) and (Ref.Target='two.png'),'select second image');
 Check(not FindImageReference('![a](one.png) between ![b](two.png)',17,Ref),'ambiguous cursor rejected');
 Check(FindImageReference('![Sketch](viga.svg)',1,Ref) and (Ref.Width='85%'),'legacy default');
 D:=BuildDocument('![Sketch](viga.svg){width=80mm}',ExpandFileName('native/examples/test.calc'));
 Check(Pos('width: 80mm',D)>0,'width reaches Typst'); Check(Pos('height:',D)=0,'height unconstrained');
 WriteLn(Tests,' image width checks passed');
end.
