program TestCore;
{$mode objfpc}{$H+}
uses Classes, SysUtils, Math, CalcCore, CalcDoc;
var E:TCalcEngine; Q:TQuantity; Tests:Integer; S:TStringList; D:string; Failed:Boolean;
procedure Check(B:Boolean; const Name:string);
begin Inc(Tests); if not B then raise Exception.Create('FALHOU: '+Name) end;
procedure Value(const X:string; V:Double);
begin Q:=E.Eval(X); Check(Abs(Q.V-V)<1e-8,X) end;
procedure Bad(const X:string);
var Failed:Boolean;
begin Failed:=False; try E.Eval(X) except Failed:=True end; Check(Failed,'rejeitar '+X) end;
procedure BadDoc(const Text:string);
var Failed:Boolean;
begin Failed:=False; try BuildDocument(Text,GetCurrentDir+'/native/examples/test.calc') except Failed:=True end; Check(Failed,'documento inválido') end;
begin
 E:=TCalcEngine.Create; S:=TStringList.Create;
 try
 Value('2+3*4',14); Value('2^3^2',512); Value('-2^2',-4); Value('2^-2',0.25);
 Value('2m*2m',4); Check(Q.D[1]=2,'área'); Value('1e-3',0.001);
 Value('sqrt(4m^2)',2); Check(Q.D[1]=1,'raiz com unidades');
 Value('sin(pi/2)',1); Value('2 kN',2000);
 Bad('2m+2s'); Bad('sin(2m)'); Bad('1/0'); Bad('unknown'); Bad('2;3');
 Check(Pos('100 cm',E.Statement('A = 1m % cm % comprimento'))>0,'conversão');
 Value('A',1); Check(Q.D[1]=1,'contexto');
 Check(Pos('2 m',E.Statement('B = 2 % m % dado'))>0,'unidade de entrada');
 try E.Statement('C = A % s %'); Check(False,'dimensões saída') except on Ex:Exception do Check(Pos('Incompatible',Ex.Message)>0,'dimensões saída') end;
 S.LoadFromFile('native/tests/fixtures/beam-report.calc'); D:=BuildDocument(S.Text,ExpandFileName('native/tests/fixtures/beam-report.calc'));
 Check(Pos('10.41666667',D)>0,'inclusão e viga'); Check(Pos('#outline',D)>0,'sumário'); Check(Pos('#image',D)>0,'imagem');
 Check(Pos('MathMarkup',D)=0,'geração');
 BadDoc('>> include "dados.calc" <<'+LineEnding+'>> include "test.calc" <<');
 BadDoc('>> include "../fora.calc" <<'); BadDoc('>>'+LineEnding+'A = 2'); BadDoc('texto >> 2');
 S.LoadFromFile('native/tests/fixtures/a.calc'); Failed:=False;
 try BuildDocument(S.Text,ExpandFileName('native/tests/fixtures/a.calc')) except on Ex:Exception do Failed:=Pos('Circular',Ex.Message)>0 end;
 Check(Failed,'inclusão circular real');
 D:=BuildDocument('>> A = 2 % m % <<'+LineEnding+'>> include "vars.calc" <<'+LineEnding+'Resultado >> B % cm % <<',ExpandFileName('native/tests/fixtures/main.calc'));
 Check(Pos('400',D)>0,'contexto compartilhado e conversão inline');
 D:=BuildDocument('>> A = 2 <<'+LineEnding+'>> A = A+1 <<'+LineEnding+'Resposta >> A <<',ExpandFileName('native/tests/fixtures/main.calc'));
 Check(Pos('$3$',D)>0,'redefinição sequencial');
 WriteLn(Tests,' verificações passaram');
 finally S.Free; E.Free end;
end.
