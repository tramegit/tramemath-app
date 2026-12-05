program TestPresentation;
{$mode objfpc}{$H+}
uses Classes, SysUtils, CalcCore, CalcDoc, CalcMath;
var E:TCalcEngine; S,D,WithValues,WithoutValues:string; Count:Integer;
procedure Check(B:Boolean; const Name:string);
begin Inc(Count); if not B then raise Exception.Create('FAILED: '+Name) end;
begin
 E:=TCalcEngine.Create;
 try
 E.Statement('a=200'); E.ShowSubstitution:=True;
 S:=E.Statement('b=a*2'); Check(S='b = a*2 = (200)*2 = 400','substitute before result');
 S:=E.Statement('a=a+1'); Check(S='a = a+1 = (200)+1 = 201','snapshot before redefinition');
 E.ShowSubstitution:=False; Check(E.Statement('b=a*2')='b = a*2 = 402','disabled substitution');
 E.ShowSubstitution:=True; Check(E.Statement('c=5')='c = 5','literal remains concise');
 E.Statement('load=5 % kN/m % load'); S:=E.Statement('force=load*2m'); Check(Pos('(5 kN/m)*2m',S)>0,'preserve declared units');
 E.Statement('tiny=1e-3'); S:=E.Statement('n=tiny+1e-3'); Check(Pos('(0.001)+1e-3',S)>0,'scientific notation is not a variable');
 S:=E.Statement('area=2m*3m'); Check(Pos('= (',S)=0,'no substitution for unit names');
 Check(MathExpression('q*L^2/8')='frac(q dot attach(L, tr: 2), 8)','complete numerator in fraction');
 Check(Pos('frac(1, frac(2, 3))',MathExpression('1/(2/3)'))=0,'explicit grouping preserved');
 Check(Pos('sqrt(',MathExpression('sqrt(4m^2)'))>0,'square root typesetting');
 Check(Pos('tr: n',MathExpression('x^n'))>0,'variable exponent');
 Check(Pos('10^(-3)',MathExpression('1e-3'))>0,'scientific typesetting');
 D:='>>'+#10+'a=200'+#10+'b=a*2'+#10+'<<';
 WithValues:=BuildDocument(D,ExpandFileName('native/examples/test.calc'),True);
 WithoutValues:=BuildDocument(D,ExpandFileName('native/examples/test.calc'),False);
 Check(WithValues<>WithoutValues,'render flag changes presentation');
 Check(Pos('display(= lr((200)) dot 2)',WithValues)>0,'display-style substitution row');
 Check(Pos('#text(size: 12pt)',WithValues)>0,'full-size equations');
 Check(Pos('math.display($',WithValues)=0,'no nested inline-equation style trap');
 Check(Pos('measure(math.equation',WithValues)>0,'wrap only when measured width exceeds available width');
 Check(Pos('for step in steps',WithValues)>0,'derivation stages are packed into one row when possible');
 Check(Pos('typst',WithValues)=0,'no implementation text in report');
 D:=BuildDocument('>> force=2 % kN % Description above equation <<',ExpandFileName('native/examples/test.calc'),True);
 Check(Pos('Description above equation',D)<Pos('let steps',D),'description precedes equation');
 Check(Pos('#block(below: 6pt)',D)>0,'description spacing is above expression');
 D:=BuildDocument('[Reference](https://example.com)',ExpandFileName('native/examples/test.calc'));
 Check(Pos('#show link: it => text(fill: rgb("#0057b8"), style: "italic", underline(it))',D)>0,'blue italic underlined link style');
 Check(Pos('#link("https://example.com")',D)>0,'link destination remains clickable');
 WriteLn(Count,' presentation checks passed');
 finally E.Free end;
end.
