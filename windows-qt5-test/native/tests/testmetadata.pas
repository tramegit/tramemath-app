program TestMetadata;
{$mode objfpc}{$H+}
uses Classes, SysUtils, CalcCore, CalcDoc, CalcMetadata;
var M,N:TDocumentMetadata; Body,Header,Source,OutputText,Doc:string;
 E:TCalcEngine; Q:TQuantity; Tests:Integer;
procedure Check(B:Boolean; const Name:string);
begin Inc(Tests); if not B then raise Exception.Create('FALHOU: '+Name) end;
procedure Reject(const S:string);
var Failed:Boolean;
begin Failed:=False; try ReadMetadata(S,N,Body,Header) except Failed:=True end; Check(Failed,'cabeçalho inválido') end;
begin
 E:=TCalcEngine.Create;
 try
 ReadMetadata('# Seção'+#10,M,Body,Header); Check(M.Title='','sem cabeçalho'); Check(Body='# Seção'+#10,'corpo intacto');
 Source:='---'+#10+'title: Memória: exemplo'+#10+'subtitle: "Uma frase com \"aspas\""'+#10+'author: ''D''''Ávila'''+#10+'date: 2026-12-01'+#10+'# comentário preservado'+#10+'project: abc'+#10+'---'+#10+'# Dados'+#10;
 ReadMetadata(Source,M,Body,Header);
 Check(M.Title='Memória: exemplo','dois pontos no título'); Check(M.Subtitle='Uma frase com "aspas"','aspas duplas'); Check(M.Author='D''Ávila','aspas simples'); Check(M.Date='2026-12-01','data');
 M.Title:='Novo título'; OutputText:=WriteMetadata(Source,M); ReadMetadata(OutputText,N,Body,Header);
 Check(N.Title=M.Title,'round trip'); Check(Body='# Dados'+#10,'edição preserva corpo'); Check(N.Project='abc','projeto preservado'); Check(Pos('# comentário preservado',Header)>0,'comentário preservado');
 OutputText:=WriteMetadata('# Dados',M); ReadMetadata(OutputText,N,Body,Header); Check(Body='# Dados','adiciona cabeçalho');
 Doc:=BuildDocument(OutputText,ExpandFileName('native/examples/test.calc'));
 Check(Pos('size: 24pt',Doc)>0,'título 24pt'); Check(Pos('#set document(title:',Doc)>0,'metadados do PDF'); Check(Pos('#heading(level: 1)[#text("Dados")]',Doc)>0,'seção preservada');
 Check(Pos('#heading(level: 1)[#text("Novo título")]',Doc)=0,'título fora do sumário');
 Reject('---'+#10+'title: x'); Reject('---'+#10+'title: x'+#10+'title: y'+#10+'---'); Reject('---'+#10+'title: "incompleto'+#10+'---');
 Check(Pos('sacos de farinha',E.Statement('a = 200 % sacos de farinha'))>0,'descrição com um percentual');
 Q:=E.Eval('a'); Check((Q.V=200) and Compatible(Q,Scalar(0)),'descrição não altera dimensão');
 Check(Pos('200',E.Statement('b = a % m'))>0,'nome de unidade como descrição'); Q:=E.Eval('b'); Check(Compatible(Q,Scalar(0)),'m único não vira unidade');
 E.Statement('distancia = 200 % cm % Length'); Q:=E.Eval('distancia'); Check(Q.V=2,'dois separadores atribuem unidade');
 Check(Pos('200 cm',E.Statement('distancia % cm %'))>0,'conversão sem descrição');
 Check(Pos('área',E.Statement('2m*2m % área'))>0,'descrição inline');
 Check(Pos('cm^2',E.Statement('2m*2m % cm^2 %'))>0,'unidade inline explícita');
 Check(Pos('sacos',BuildDocument('>> a = 200 % sacos <<',ExpandFileName('native/examples/test.calc')))>0,'descrição no documento');
 Check(E.Statement('a = 200 % sacos de farinha')='a = 200 — sacos de farinha','literal sem repetição');
 Check(E.Statement('massa = 200 % kg % Massa')='massa = 200 kg — Massa','literal com unidade sem repetição');
 Check(E.Statement('negativo = -2.5')='negativo = -2.5','literal negativo');
 Check(E.Statement('pequeno = 1e-3')='pequeno = 0.001','literal científico');
 Check(E.Statement('dobro = a*2 % sacos de farinha')='dobro = a*2 = 400 — sacos de farinha','equação preserva expressão');
 Check(E.Statement('soma = 100+100')='soma = 100+100 = 200','operações literais preservadas');
 Check(E.Statement('copia = a')='copia = a = 200','referência preservada');
 WriteLn(Tests,' verificações de metadados e separadores passaram');
 finally E.Free end;
end.
