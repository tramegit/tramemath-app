program TestSMathAssets;
{$mode objfpc}{$H+}
uses Classes,SysUtils,Contnrs,Base64,SMathImport,WorkspaceFiles,CalcDoc,CalcCore;
const PNG='iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+a5wAAAABJRU5ErkJggg==';
var Root,XML,Converted,AssetName,Bytes,Original:string; Images:TObjectList; S:TStringList; F:TFileStream; Failed:Boolean; E:TCalcEngine; Count:Integer;
procedure Check(Value:Boolean; const Name:string);
begin Inc(Count); if not Value then raise Exception.Create(Name) end;
function MathRegion(const Input:string):string;
begin Result:='<region><math><input>'+Input+'</input></math></region>' end;
function A(const Value:string):string;
begin Result:='<e type="operand">'+Value+'</e>' end;
function Op(const Name:string; N:Integer):string;
begin Result:='<e type="operator" args="'+IntToStr(N)+'">'+Name+'</e>' end;
procedure Source(const Text:string);
begin S.Text:=Text; S.SaveToFile(Root+'/source.sm') end;
begin
 Root:=IncludeTrailingPathDelimiter(GetTempDir)+'smath-assets-'+IntToStr(GetProcessID); ForceDirectories(Root);
 S:=TStringList.Create; Images:=TObjectList.Create(True); E:=TCalcEngine.Create;
 try
 XML:='<worksheet><regions><region width="120"><picture><raw format="png" encoding="base64">'+PNG+'</raw></picture></region>'+MathRegion(A('x')+A('2')+Op(':',2))+'</regions></worksheet>'; Source(XML);
 Converted:=ConvertSMathFileWithAssets(Root+'/source.sm',Images); Check(Images.Count=1,'embedded PNG extracted'); AssetName:=TSMathImage(Images[0]).FileName;
 Check(TSMathImage(Images[0]).Data=DecodeStringBase64(PNG),'embedded bytes preserved'); Check(Pos(AssetName,Converted)>0,'image reference retained');
 ImportWorkspaceFile(Root+'/source.sm',Root,'a.calc'); Check(FileExists(Root+'/'+AssetName),'image written with calculation');
 S.LoadFromFile(Root+'/a.calc'); Check(Pos('#image(',BuildDocument(S.Text,Root+'/a.calc'))>0,'calculation renders image');
 ImportWorkspaceFile(Root+'/source.sm',Root,'b.calc'); Check(FileExists(Root+'/b.calc'),'identical asset safely reused');
 S.LoadFromFile(Root+'/source.sm'); Check(S.Text=XML+LineEnding,'source untouched');
 F:=TFileStream.Create(Root+'/'+AssetName,fmCreate); try Bytes:='keep existing user image'; F.WriteBuffer(Bytes[1],Length(Bytes)) finally F.Free end;
 Failed:=False; try ImportWorkspaceFile(Root+'/source.sm',Root,'collision.calc') except Failed:=True end;
 Check(Failed and not FileExists(Root+'/collision.calc'),'different existing asset is not overwritten'); F:=TFileStream.Create(Root+'/'+AssetName,fmOpenRead);try SetLength(Original,F.Size);F.ReadBuffer(Original[1],Length(Original)) finally F.Free end;Check(Original=Bytes,'existing image preserved'); DeleteFile(Root+'/'+AssetName);
 XML:='<worksheet><regions>'+MathRegion(A('x')+A('y')+A('1')+Op('+',2)+Op(':',2))+MathRegion(A('y')+A('2')+Op(':',2))+'</regions></worksheet>';
 Converted:=ConvertSMath(XML,'forward.sm'); Check(Pos('3',BuildDocument(Converted,Root+'/forward.calc'))>0,'forward reference resolved'); Check(Pos('reordering 1',Converted)>0,'reordering disclosed');
 XML:='<worksheet><regions>'+MathRegion(A('3')+A('1')+A('2')+A('1')+A('3')+'<e type="function" args="5">mat</e><e type="function" args="1">min</e>')+'</regions></worksheet>';
 Check(Pos('1',BuildDocument(ConvertSMath(XML,'vector.sm'),Root+'/vector.calc'))>0,'SMath row vector min');
 XML:='<worksheet><regions>'+MathRegion(A('1.234')+A('2')+'<e type="function" args="2">round</e>')+'</regions></worksheet>';
 Check(Pos('1.23',BuildDocument(ConvertSMath(XML,'round.sm'),Root+'/round.calc'))>0,'round with decimal places');
 Failed:=False; try E.Eval('1m+0Pa') except Failed:=True end; Check(Failed,'ordinary calculations retain strict units');
 E.SMathZeroCompatibility:=True; Check(Abs(E.Eval('1m+0Pa').V-1)<1e-12,'SMath compatibility applies to zero only');
 Failed:=False; try E.Eval('1m+1Pa') except Failed:=True end; Check(Failed,'nonzero terms still enforce dimensions');
 XML:='<worksheet><regions>'+MathRegion(A('0')+A('unknown_value')+'<e type="function" args="2">if</e>')+'</regions></worksheet>';
 Converted:=ConvertSMath(XML,'inactive.sm'); Check(Pos('Warning: source symbol `unknown_value`',Converted)>0,'undefined inactive branch reported');
 WriteLn(Count,' SMath asset, dependency and zero-compatibility checks passed');
 finally E.Free; Images.Free; S.Free; DeleteFile(Root+'/source.sm'); DeleteFile(Root+'/a.calc'); DeleteFile(Root+'/b.calc'); DeleteFile(Root+'/'+AssetName); RemoveDir(Root) end;
end.
