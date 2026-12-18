unit OfficeExport;
{$mode objfpc}{$H+}
interface
uses Classes;
procedure ExportOfficeDocument(const Source,SourceFile,Destination,PandocPath:string; ShowValues:Boolean=False; Cancel:TThread=nil);
implementation
uses WinFileCompat,SysUtils,StrUtils,CalcDoc,CalcMetadata,DocumentOptions,OfficeMarkup,OfficePackage,AppPaths;
procedure RemoveTemporary(const Folder:string);
var R:TSearchRec; Path:string;
begin
 if FindFirst(IncludeTrailingPathDelimiter(Folder)+'*',faAnyFile,R)=0 then try repeat
 if (R.Name='.') or (R.Name='..') then Continue; Path:=IncludeTrailingPathDelimiter(Folder)+R.Name;
 if (R.Attr and faDirectory)<>0 then RemoveTemporary(Path) else DeleteFile(Path);
 until FindNext(R)<>0 finally FindClose(R) end;
 RemoveDir(Folder);
end;
procedure ExportOfficeDocument(const Source,SourceFile,Destination,PandocPath:string; ShowValues:Boolean; Cancel:TThread);
var Work,FormatName,Markdown,Log,Filter,Pending,OutputName,Body,Header:string; G:TGUID; L:TStringList; M:TDocumentMetadata;
 Options:TDocumentOptions; Offset,NumberArg,OffsetArg:string; Input,Output:TFileStream;
begin
 FormatName:=LowerCase(ExtractFileExt(Destination));
 if not AnsiMatchStr(FormatName,['.docx','.odt']) then raise Exception.Create('Choose a DOCX or ODT output file.');
 if not FileExists(PandocPath) then raise Exception.Create('Bundled Pandoc was not found. Keep pandoc beside the TRAME Math executable.');
 Filter:=ApplicationDataDirectory+'assets/office-export.lua';
 if not FileExists(Filter) then raise Exception.Create('The Office export filter was not found. Keep the assets folder with the application resources.');
 if not DirectoryExists(ExtractFilePath(ExpandFileName(Destination))) then raise Exception.Create('The destination folder does not exist.');
 CreateGUID(G); Work:=IncludeTrailingPathDelimiter(GetTempDir)+'tramemath-office-'+GUIDToString(G)+PathDelim; ForceDirectories(Work);
 Pending:='';
 try
 SetOfficeExportCancellation(Cancel); CheckOfficeExportCancellation;
 Markdown:=BuildEditableDocument(Source,ExpandFileName(SourceFile),Work,ShowValues);
 L:=TStringList.Create; try L.Text:=Markdown; L.SaveToFile(Work+'document.md') finally L.Free end;
 ReadMetadata(Source,M,Body,Header); if RenderLanguage<>'' then M.Language:=RenderLanguage; OutputName:=Work+'document'+FormatName;
 Options:=ReadDocumentOptions(Source); Offset:=IntToStr(Options.SummaryStart-1);
 if Options.SummaryNumber then begin NumberArg:='--number-sections'; OffsetArg:='--number-offset='+Offset end
 else begin NumberArg:='--metadata=tm-unnumbered:true'; OffsetArg:='--wrap=auto' end;
 OfficeRun(PandocPath,['--data-dir='+Work,'--from=markdown+tex_math_dollars+fenced_divs+bracketed_spans+pipe_tables+table_captions','--to='+Copy(FormatName,2,MaxInt),'--standalone',NumberArg,OffsetArg,'--metadata=tm-offset:'+Offset,'--lua-filter='+Filter,'--metadata=lang:'+M.Language,'--resource-path='+ExtractFilePath(ExpandFileName(SourceFile)),'--output='+OutputName,Work+'document.md'],Work,Log);
 if (Pos('Could not convert TeX math',Log)>0) or (Pos('Could not convert math',Log)>0) or (Pos('Could not fetch resource',Log)>0) then raise Exception.Create('The editable document could not preserve all equations or images: '+Log);
 FormatOfficePackage(OutputName,Work+'package',ExpandFileName(SourceFile),Work,Options,M,ReadPageOrientation(Source)='landscape');
 CheckOfficeExportCancellation;
 Pending:=IncludeTrailingPathDelimiter(ExtractFilePath(ExpandFileName(Destination)))+'.tramemath-export-'+GUIDToString(G)+FormatName;
 Input:=TFileStream.Create(OutputName,fmOpenRead or fmShareDenyWrite);
 try Output:=TFileStream.Create(Pending,fmCreate); try Output.CopyFrom(Input,0) finally Output.Free end finally Input.Free end;
 if not ReplaceFileAtomic(Pending,Destination) then raise Exception.Create('Could not save the exported document. Check the destination permissions and whether the file is open.');
 finally SetOfficeExportCancellation(nil); if Pending<>'' then DeleteFile(Pending); RemoveTemporary(Work) end;
end;
end.
