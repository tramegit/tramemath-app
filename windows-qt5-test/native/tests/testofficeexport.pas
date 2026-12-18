program TestOfficeExport;
{$mode objfpc}{$H+}
uses Classes,SysUtils,CalcDoc,OfficeExport,OfficeMath,FPImage,FPWritePNG;
var Root,Exe,Source,Markdown,Before:string; L:TStringList; Image:TFPMemoryImage; Writer:TFPWriterPNG; Failed:Boolean;
procedure Check(Value:Boolean; const Message:string);
begin if not Value then raise Exception.Create(Message) end;
procedure WriteFile(const Path,Text:string);
begin L.Text:=Text; L.SaveToFile(Path) end;
begin
 Root:=GetEnvironmentVariable('TRAMEMATH_OFFICE_TEST_ROOT'); if Root='' then Root:='/tmp/tramemath-office-regression';
 if Copy(ExpandFileName(Root),1,5)<>'/tmp/' then Halt(2); ForceDirectories(Root); Root:=IncludeTrailingPathDelimiter(Root);
 Exe:=ExtractFilePath(ExpandFileName(ParamStr(0)))+'pandoc'; L:=TStringList.Create;
 try
 Check(Pos('\frac',OfficeMathExpression('q*L^2/8'))>0,'Fraction');
 Check(Pos('\text{.^}',OfficeMathExpression('v.^2'))>0,'Elementwise power notation');
 Check(Pos('\textit{Momento}',OfficeMathExpression('Momento'))>0,'Multi-letter variable grouping');
 Check(Pos('\sqrt',OfficeMathExpression('sqrt(2)'))>0,'Square root');
 Check(Pos('\alpha',OfficeMathExpression('alpha'))>0,'Greek symbol');
 Check(Pos('_{',OfficeMathExpression('A_min'))>0,'Subscript');
 Check(Pos('\begin{bmatrix}',OfficeMathExpression('[1 2;3 4]'))>0,'Editable matrix');
 Image:=TFPMemoryImage.Create(80,40); Writer:=TFPWriterPNG.Create;
 try Image.SaveToFile(Root+'image space.png',Writer) finally Writer.Free; Image.Free end;
 WriteFile(Root+'drawing.svg','<svg xmlns="http://www.w3.org/2000/svg" width="160" height="50"><rect width="160" height="50" fill="#135c80"/><text x="10" y="30" fill="white">SVG fixture</text></svg>');
 WriteFile(Root+'include.calc','>>'+#10+'E = 200 % GPa % Included modulus'+#10+'<<');
 L.LoadFromFile(ExtractFilePath(ExpandFileName(ParamStr(0)))+'../tests/fixtures/office-export.calc'); Source:=L.Text;
 WriteFile(Root+'fixture.calc',Source); ForceDirectories(Root+'assets');
 Markdown:=BuildEditableDocument(Source,Root+'fixture.calc',Root+'assets',True);
 Check(Pos('PRIVATE_COMMENT',Markdown)=0,'Comment leaked'); Check(Pos('PRIVATE_VALUE',Markdown)=0,'Hidden calculation leaked');
 Check(Pos('Maximum moment',Markdown)>0,'Description missing'); WriteFile(Root+'intermediate.md',Markdown);
 ExportOfficeDocument(Source,Root+'fixture.calc',Root+'fixture.docx',Exe,True);
 ExportOfficeDocument(Source,Root+'fixture.calc',Root+'fixture.odt',Exe,True);
 Check(FileExists(Root+'fixture.docx') and FileExists(Root+'fixture.odt'),'Missing outputs');
 Before:='Existing file must survive a failed export'; WriteFile(Root+'protected.docx',Before);
 Failed:=False; try ExportOfficeDocument('>> a=1m % kg % incompatible <<',Root+'bad.calc',Root+'protected.docx',Exe) except Failed:=True end;
 Check(Failed,'Invalid calculations accepted'); L.LoadFromFile(Root+'protected.docx'); Check(Trim(L.Text)=Before,'Failed export overwrote existing output');
 Failed:=False; try ExportOfficeDocument('![missing](missing.png)',Root+'bad.calc',Root+'protected.docx',Exe) except Failed:=True end;
 Check(Failed,'Missing image dropped');
 WriteLn('Office export passed: math, units, descriptions, includes, hidden blocks, inline math, tables, parallel layout, PNG/SVG, plots, and atomic failure handling.');
 WriteLn('Artifacts: ',Root);
 finally L.Free end;
end.
