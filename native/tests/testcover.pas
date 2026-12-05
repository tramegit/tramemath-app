program TestCover;
{$mode objfpc}{$H+}
uses Classes,SysUtils,CalcSyntax,CalcMetadata,CalcDoc;
var M,N:TDocumentMetadata; Source,Body,Header,D,Folder:string; L:TStringList; Checks:Integer;
procedure Check(OK:Boolean; const Name:string);
begin Inc(Checks); if not OK then raise Exception.Create(Name) end;
procedure Reject(const Text,Expected:string);
var MessageText:string;
begin
 MessageText:=''; try BuildDocument(Text,Folder+'test.calc') except on E:Exception do MessageText:=E.Message end;
 Check(Pos(Expected,MessageText)>0,'expected error: '+Expected+'; got '+MessageText);
end;
begin
 Folder:=IncludeTrailingPathDelimiter(GetTempDir(False)+'tramemath-cover-'+IntToStr(GetProcessID)); ForceDirectories(Folder);
 L:=TStringList.Create;
 try
 Source:='---'+#10+'title: "Report"'+#10+'project: Factory'+#10+'company: "Engineering & Design"'+#10+
 'client: "Client #1 [Building] 100%"'+#10+'revision: "01"'+#10+'cover-image: company.svg'+#10+'client-image: client.svg'+#10+
 'orientation: landscape'+#10+'decimals: 4'+#10+'custom: preserved'+#10+'---'+#10+'% Heading comment'+#10+'@cover'+#10+'@summary Table of Contents'+#10+'# Introduction';
 ReadMetadata(Source,M,Body,Header);
 Check(M.CoverPage,'cover directive enables cover'); Check(M.Project='Factory','project'); Check(M.Company='Engineering & Design','company');
 Check(M.Client='Client #1 [Building] 100%','client literal'); Check(M.Revision='01','revision');
 Check((M.CoverImage='company.svg') and (M.ClientImage='client.svg'),'both logo paths');
 D:=WriteMetadata(Source,M); ReadMetadata(D,N,Body,Header);
 Check(N.CoverPage and (N.Client=M.Client) and (N.Company=M.Company),'cover metadata round trip');
 Check((ReadDecimalPlaces(D)=4) and (ReadPageOrientation(D)='landscape'),'other document settings preserved');
 Check(Pos('custom: preserved',Header)>0,'unknown metadata preserved');
 M.CoverPage:=False; D:=WriteMetadata(Source,M); Check(not HasCoverDirective(D),'checkbox removes cover');
 M.CoverPage:=True; D:=WriteMetadata(D,M); Check(HasCoverDirective(D),'checkbox inserts cover');
 Check(WithCoverDirective(Body,True)=WithCoverDirective(WithCoverDirective(Body,True),True),'adding cover is idempotent');
 Check(not HasCoverDirective('% @cover'+#10+'Text @cover'+#10+'>> hidden'+#10+'% @cover'+#10+'@cover'+#10+'<<'),'only standalone prose directive enables cover');
 L.Text:='<svg xmlns="http://www.w3.org/2000/svg" width="100" height="50"><rect width="100" height="50" fill="navy"/></svg>';
 L.SaveToFile(Folder+'company.svg'); L.SaveToFile(Folder+'client.svg');
 D:=BuildDocument(Source,Folder+'test.calc');
 Check(Pos('#page(numbering: none',D)>0,'cover is a separate unnumbered page'); Check(Pos('#counter(page).update(0)',D)>0,'body numbering restarts at 1');
 Check(Pos('columns: (2fr, 1fr)',D)>0,'landscape layout'); Check(Pos('fit: "contain"',D)>0,'logos preserve aspect ratio');
 Check(Pos('#text(size: 24pt',D)=0,'normal title suppressed with cover'); Check(Pos('#heading(level: 1)[#text("Introduction")]',D)>0,'body preserved');
 D:=BuildDocument(WithPageOrientation(Source,'portrait'),Folder+'test.calc'); Check(Pos('#align(center)',D)>0,'portrait centered layout');
 D:=BuildDocument('@cover',Folder+'test.calc'); Check(Pos('Calculation report',D)>0,'default cover title'); Check(Pos('AUTHOR',D)=0,'empty optional fields omitted');
 D:=BuildDocument('---'+#10+'title: No cover'+#10+'cover-image: missing.png'+#10+'---'+#10+'# Introduction',Folder+'test.calc');
 Check(Pos('size: 24pt',D)>0,'legacy title without cover unchanged'); Check(Pos('#page(numbering: none',D)=0,'cover is opt-in');
 Reject('@cover'+#10+'@cover','Only one @cover'); Reject('Text'+#10+'@cover','before visible document content');
 Reject('---'+#10+'cover-image: missing.png'+#10+'---'+#10+'@cover','cover-image: image not found');
 Reject('---'+#10+'client-image: ../outside.png'+#10+'---'+#10+'@cover','client-image: image is outside');
 Reject('---'+#10+'cover-image: /tmp/logo.png'+#10+'---'+#10+'@cover','relative to the document folder');
 L.Text:='@cover'; L.SaveToFile(Folder+'included.calc'); Reject('>> include "included.calc" <<','main document');
 L.Text:='>> hidden'+#10+'a=2'+#10+'<<'+#10+'@cover'+#10+'Result >>a<<'; D:=BuildDocument(L.Text,Folder+'test.calc');
 Check(Pos('$2$',D)>0,'hidden preparation before cover executes normally');
 ReadMetadata('# No metadata',M,Body,Header); Check(M.Language='en','default document language');
 Source:='---'+#10+'language: pt'+#10+'project: Projeto Alfa'+#10+'client: Cliente Alfa'+#10+'author: Paulo'+#10+'date: 2026-12-03'+#10+'revision: "01"'+#10+'---'+#10+'@cover';
 ReadMetadata(Source,M,Body,Header); Check(M.Language='pt','Portuguese language parsed');
 D:=BuildDocument(Source,Folder+'test.calc');
 Check((Pos('PROJETO',D)>0) and (Pos('CLIENTE',D)>0) and (Pos('AUTOR',D)>0) and (Pos('DATA',D)>0) and (Pos('REVISÃO',D)>0),'Portuguese cover labels');
 Check((Pos('Memória de cálculo',D)>0) and (Pos('lang: "pt"',D)>0),'Portuguese default title and text language');
 M.Language:='es'; D:=WriteMetadata(Source,M); ReadMetadata(D,N,Body,Header);
 Check((N.Language='es') and N.CoverPage and (N.Client=M.Client),'language saved without changing cover fields');
 D:=BuildDocument(D,Folder+'test.calc');
 Check((Pos('PROYECTO',D)>0) and (Pos('CLIENTE',D)>0) and (Pos('AUTOR',D)>0) and (Pos('FECHA',D)>0) and (Pos('REVISIÓN',D)>0),'Spanish cover labels');
 Check((Pos('Memoria de cálculo',D)>0) and (Pos('lang: "es"',D)>0),'Spanish default title and text language');
 M.Language:='en'; D:=BuildDocument(WriteMetadata(Source,M),Folder+'test.calc');
 Check((Pos('PROJECT',D)>0) and (Pos('CLIENT',D)>0) and (Pos('AUTHOR',D)>0) and (Pos('DATE',D)>0) and (Pos('REVISION',D)>0),'English cover labels');
 ReadMetadata('---'+#10+'language: "ES"'+#10+'---',M,Body,Header); Check(M.Language='es','quoted and uppercase language normalized');
 Reject('---'+#10+'language: fr'+#10+'---','language must be en, pt or es');
 Reject('---'+#10+'language:'+ #10+'---','language must be en, pt or es');
 Reject('---'+#10+'language: en'+#10+'language: pt'+#10+'---','Duplicate metadata field: language');
 WriteLn(Checks,' cover metadata, directives and layout checks passed');
 finally L.Free; DeleteFile(Folder+'company.svg'); DeleteFile(Folder+'client.svg'); DeleteFile(Folder+'included.calc'); RemoveDir(ExcludeTrailingPathDelimiter(Folder)) end;
end.
