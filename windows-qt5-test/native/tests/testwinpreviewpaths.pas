program TestWinPreviewPaths;
{$mode objfpc}{$H+}
uses {$IFDEF UNIX}cthreads,{$ENDIF} Classes,SysUtils,PreviewCompiler;
var P:TPreviewCompiler; Root,Dest,Source,Typst:string; L:TStringList; F:TFileStream;
begin
 Root:=IncludeTrailingPathDelimiter(ExpandFileName(ParamStr(1)));
 Typst:=ExpandFileName(ParamStr(2)); Dest:=Root+'Export files';
 ForceDirectories(Root+'images'+PathDelim+'subfolder'); L:=TStringList.Create;
 try L.Text:='<svg xmlns="http://www.w3.org/2000/svg" width="100" height="30"><rect width="100" height="30" fill="#225577"/></svg>'; L.SaveToFile(Root+'images'+PathDelim+'subfolder'+PathDelim+'fig.svg');
 finally L.Free end;
 Source:='#set page(width: 100mm, height: auto, margin: 5mm)'+LineEnding+'Hello from TRAME Math'+LineEnding+'#image("/images/subfolder/fig.svg")';
 P:=TPreviewCompiler.Create;
 try
  P.Compile(Typst,Source,Root+'test document.calc',Dest,nil);
  F:=TFileStream.Create(IncludeTrailingPathDelimiter(Dest)+'document.pdf',fmOpenRead);
  try if F.Size<100 then raise Exception.Create('PDF too small') finally F.Free end;
  WriteLn('PASS relative root, spaces, nested image and nil cancellation');
  P.Compile(Typst,Source+' '+LineEnding+'Second revision',Root+'test document.calc',Dest,nil);
  WriteLn('PASS second render');
 finally P.Free end;
end.
