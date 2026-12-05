program TestSMath;
{$mode objfpc}{$H+}
uses Classes, SysUtils, Math, SMathImport, CalcCore, CalcProgram, CalcDoc, CalcMetadata, WorkspaceFiles;
var Source,Converted,Doc,Root,Target,Original:string; S,Code,Output:TStringList; E:TCalcEngine; P:TCalcProgram; I,Checks:Integer; InBlock,Failed:Boolean; Q,U:TQuantity;
procedure Check(OK:Boolean; const MessageText:string);
begin Inc(Checks); if not OK then raise Exception.Create(MessageText) end;
procedure Value(const Expression,Units:string; Expected,Tolerance:Double);
begin Q:=E.Eval(Expression); U:=E.Eval(Units); Check(Compatible(Q,U) and (Abs(Q.V/U.V-Expected)<=Tolerance),Expression+' result/unit') end;
procedure Reject(const XML:string; const MessageText:string);
begin Failed:=False; try ConvertSMath(XML,'test.sm') except on X:Exception do Failed:=Pos(MessageText,X.Message)>0 end; Check(Failed,'reject '+MessageText) end;
begin
 S:=TStringList.Create; Code:=TStringList.Create; E:=TCalcEngine.Create; P:=TCalcProgram.Create(E);
 Root:=IncludeTrailingPathDelimiter(GetTempDir)+'tramemath-smath-'+IntToStr(GetProcessID); ForceDirectories(Root);
 try
 S.LoadFromFile('tests/fixtures/cantoneira-simples.sm'); Source:=S.Text;
 Converted:=ConvertSMath(Source,'cantoneira-simples.sm');
 Check(Pos('Área bruta da seção transversal',Converted)>0,'original UTF-8 description');
 Check(Pos('lambda_0',Converted)>0,'Greek indexed variable'); Check(Pos('sigma_el',Converted)>0,'Greek stress variable');
 Check(Pos('L_x1eq',Converted)>0,'dotted variable'); Check(Pos('if ',Converted)>0,'conditional retained'); Check(Pos('NÃO ATENDE!',Converted)>0,'text branches retained');
 Doc:=BuildDocument(Converted,Root+'/cantoneira.calc'); Check(Pos('58.9243',Doc)>0,'final resistance'); Check(ReadDecimalPlaces(Converted)=4,'original decimal precision');
 S.Text:=Converted; InBlock:=False; Original:='';
 for I:=0 to S.Count-1 do begin
 if Trim(S[I])='>>' then begin InBlock:=True; Continue end;
 if Trim(S[I])='<<' then begin Output:=P.Execute(Code); Original+=Output.Text; Output.Free; Code.Clear; InBlock:=False; Continue end;
 if InBlock then Code.Add(S[I]);
 end;
 Check(Pos('Ok!',Original)>0,'original status output');
 Value('Ag','cm^2',6.9304,0.00005); Value('xg','cm',2.0816,0.00005);
 Value('Ix','cm^4',40.0083,0.00005); Value('Ixy','cm^4',23.8856,0.00005);
 Value('Imin','cm^4',16.1227,0.00005); Value('Imax','cm^4',63.8938,0.00005);
 Value('rx','cm',2.4027,0.00005); Value('rmim','cm',1.53,0.005);
 Value('b/t','1',16.0084,0.00005); Value('0.71*sqrt(E/fy)','1',20.0818,0.00005);
 Value('L_x1eq','cm',326.8856,0.00005); Value('lambda','1',136.0507,0.00005);
 Value('Ne','kN',73.9074,0.00005); Value('lambda_0','1',1.5311,0.00005);
 Value('chi','1',0.3741,0.00005); Value('bt_lim','1',12.7279,0.00005);
 Value('bt_lim/sqrt(chi)','1',20.8096,0.00005); Value('lambda_b','1',16.0084,0.00005);
 Value('sigma_el','MPa',350.8581,0.00005); Value('b*(1-c1*sqrt(sigma_el/(chi*fy)))*sqrt(sigma_el/(chi*fy))','mm',84.7,0.05);
 Value('bef','cm',7.62,0.005); Value('Aef','cm^2',6.9304,0.00005); Value('N_cRd','kN',58.9243,0.00005);
 S.Text:=Source; S.SaveToFile(Root+'/source.sm');
 Check(SuggestedImportName(Root,Root+'/source.sm')='source.calc','SMath destination extension');
 Target:=ImportWorkspaceFile(Root+'/source.sm',Root,'converted.calc'); Check(FileExists(Target),'conversion file created');
 S.LoadFromFile(Root+'/source.sm'); Check(S.Text=Source,'source preserved');
 Failed:=False; try ImportWorkspaceFile(Root+'/source.sm',Root,'converted.calc') except Failed:=True end; Check(Failed,'overwrite blocked');
 Reject('<worksheet><regions><region><math><input><e type="operator" args="2">+</e></input></math></region></regions></worksheet>','Invalid argument');
 Reject('<worksheet><regions><region><math><input><e type="operand">1</e><e type="function" args="1">unsupported</e></input></math></region></regions></worksheet>','Unsupported function');
 Reject('<worksheet/>','content regions'); Reject('<!DOCTYPE worksheet><worksheet/>','entity declarations'); Reject('<other/>','Not a SMath');
 S.Text:='<worksheet/>'; S.SaveToFile(Root+'/bad.sm'); Failed:=False;
 try ImportWorkspaceFile(Root+'/bad.sm',Root,'bad.calc') except Failed:=True end;
 Check(Failed and not FileExists(Root+'/bad.calc'),'failed conversion creates no partial file');
 Doc:=BuildDocument(ConvertSMath(StringReplace(Source,'>4.76<','>0.5<',[rfReplaceAll]),'local-fail.sm'),Root+'/local-fail.calc');
 Check(Pos('NÃO ATENDE!',Doc)>0,'local failed branch preserved');
 Doc:=BuildDocument(ConvertSMath(StringReplace(Source,'>200<','>2000<',[]),'global-fail.sm'),Root+'/global-fail.calc');
 Check(Pos('NÃO ATENDE!',Doc)>0,'global failed branch preserved');
 Doc:=ConvertSMath('<worksheet><regions><region><math><input><e type="operand">g</e><e type="operand">3</e><e type="operator" args="2">:</e></input></math></region></regions></worksheet>','reserved.sm');
 Check(Pos('sm_g = 3',Doc)>0,'unit name used as variable renamed');
 Doc:=ConvertSMath('<worksheet><regions><region><math><input><e type="operand">x</e><e type="operand">1</e><e type="operand">2</e><e type="operand">3</e><e type="function" args="3">if</e><e type="operator" args="2">:</e></input></math></region></regions></worksheet>','conditional.sm');
 Check(Pos('x = 2',BuildDocument(Doc,Root+'/conditional.calc'))>0,'conditional expression assigned to variable');
 WriteLn(Checks,' SMath import checks passed');
 finally
 DeleteFile(Root+'/source.sm'); DeleteFile(Root+'/converted.calc'); DeleteFile(Root+'/bad.sm'); RemoveDir(Root);
 P.Free; E.Free; Code.Free; S.Free;
 end;
end.
