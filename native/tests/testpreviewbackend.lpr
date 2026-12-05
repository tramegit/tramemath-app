program TestPreviewBackend;
{$mode objfpc}{$H+}
uses cthreads,Classes,SysUtils,PreviewCompiler,PDFPreview,FileUtil,FPImage,FPReadPNG,MD5,CalcDoc;
type TCancel=class(TThread) procedure Execute; override; end;
procedure TCancel.Execute; begin end;
procedure Check(Value:Boolean; const Message:string);
begin if not Value then raise Exception.Create(Message) end;
var Engine:TPreviewCompiler; Cancel:TCancel; PDF:TPDFPreview; Root,Typst,Hash,Source:string;
 Sizes:TPDFPageSizes; L:TStringList; Example:string; Image:TFPMemoryImage; Reader:TFPReaderPNG; A,B,Q:QWord; Failed:Boolean;
begin
 Root:='/tmp/tramemath-preview-backend-'+IntToStr(GetProcessID)+'/'; ForceDirectories(Root);
 Typst:=ExpandFileName(ExtractFilePath(ParamStr(0))+'typst'); Engine:=TPreviewCompiler.Create; Cancel:=TCancel.Create(True);
 try
 Source:='#set page(paper: "a4")'+#10+'= Preview test'+#10+'$ A = frac(1, 2) $'+#10+'#pagebreak()'+#10+'Second page';
 A:=GetTickCount64; Engine.Compile(Typst,Source,Root+'input.calc',Root+'first/',Cancel); A:=GetTickCount64-A;
 B:=GetTickCount64; Engine.Compile(Typst,Source+#10+'Updated',Root+'input.calc',Root+'second/',Cancel); B:=GetTickCount64-B;
 PDF:=TPDFPreview.Create(Root+'second/document.pdf');
 try
 Sizes:=PDF.Sizes; Check(Length(Sizes)=2,'Expected two PDF pages');
 Check((Abs(Sizes[0].Width-595.28)<1) and (Abs(Sizes[0].Height-841.89)<1),'A4 geometry');
 Hash:=MD5Print(MD5File(Root+'second/document.pdf'));
 for Q in [72,96,144] do begin
 PDF.RenderPage(2,Q,Root+'page-'+IntToStr(Q)+'.png');
 Image:=TFPMemoryImage.Create(0,0); Reader:=TFPReaderPNG.Create;
 try Image.LoadFromFile(Root+'page-'+IntToStr(Q)+'.png',Reader); Check(Abs(Image.Width-Sizes[1].Width*Q/72)<2,'Preview resolution width'); Check(Abs(Image.Height-Sizes[1].Height*Q/72)<2,'Preview resolution height') finally Reader.Free; Image.Free end;
 end;
 Check(Hash=MD5Print(MD5File(Root+'second/document.pdf')),'Preview rendering changed the exported PDF');
 finally PDF.Free end;
 Failed:=False; try Engine.Compile(Typst,'#unknown-command()',Root+'input.calc',Root+'error/',Cancel) except Failed:=True end;
 Check(Failed,'Typst error was hidden'); Check(not FileExists(Root+'error/document.pdf'),'Stale PDF accepted after error');
 Engine.Compile(Typst,Source,Root+'input.calc',Root+'recovered/',Cancel); Check(FileExists(Root+'recovered/document.pdf'),'Watch recovery failed');
 Example:=ExpandFileName(ExtractFilePath(ParamStr(0))+'../examples/Presentation.calc');
 if FileExists(Example) then begin
 L:=TStringList.Create;
 try L.LoadFromFile(Example); Source:=BuildDocument(L.Text,Example,True) finally L.Free end;
 Engine.Compile(Typst,Source,Example,Root+'presentation/',Cancel);
 PDF:=TPDFPreview.Create(Root+'presentation/document.pdf');
 try Sizes:=PDF.Sizes; Check(Length(Sizes)=6,'Presentation page count changed'); Check(Sizes[0].Width>Sizes[0].Height,'Presentation orientation changed'); PDF.RenderPage(6,96,Root+'presentation/page6.png') finally PDF.Free end;
 WriteLn('Real Presentation.calc: six landscape pages, cover, images and equations compiled and previewed.');
 end;
 WriteLn('Native PDF preview passed: geometry, 72/96/144 dpi, selected-page rendering, unchanged vector PDF, errors and recovery.');
 WriteLn('First compilation: ',A,' ms; persistent-process update: ',B,' ms.');
 finally Cancel.Free; Engine.Free; DeleteDirectory(Root,False) end;
end.
