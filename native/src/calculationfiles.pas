unit CalculationFiles;
{$mode objfpc}{$H+}
interface
uses Classes,SysUtils;
function SaveCalculationAs(const Source,SourceFileName,DestinationFileName:string; Overwrite:Boolean=False):string; overload;
function SaveCalculationAs(const Source,SourceFileName,DestinationFileName:string; Overwrite:Boolean; out SavedSource:string):string; overload;
implementation
uses Contnrs,StrUtils,BaseUnix,CalcMetadata,CalcSyntax,TableSyntax,DocumentOptions;
type
 TAssociatedFile=class
  SourcePath,RelativePath,DestinationRelative,Data,SavedData:string;
  IsCalculation,Reuse,Finalized:Boolean;
  Includes:TList;
  constructor Create;
  destructor Destroy; override;
 end;
constructor TAssociatedFile.Create;
begin Includes:=TList.Create end;
destructor TAssociatedFile.Destroy;
begin Includes.Free; inherited end;
function ExistsAny(const Path:string):Boolean;
var Info:Stat;
begin Result:=fpLStat(PChar(Path),Info)=0 end;
function ReadBytes(const Path:string):string;
var Stream:TFileStream;
begin
 Stream:=TFileStream.Create(Path,fmOpenRead or fmShareDenyWrite);
 try SetLength(Result,Stream.Size); if Length(Result)>0 then Stream.ReadBuffer(Result[1],Length(Result)); finally Stream.Free end;
end;
function SameBytes(const A,B:string):Boolean;
var First,Second:TFileStream; X,Y:array[0..65535] of Byte; Count:Integer;
begin
 Result:=False; First:=TFileStream.Create(A,fmOpenRead or fmShareDenyWrite);
 try Second:=TFileStream.Create(B,fmOpenRead or fmShareDenyWrite);
 try
 if First.Size<>Second.Size then Exit;
 repeat Count:=First.Read(X,SizeOf(X)); if Count=0 then Break; Second.ReadBuffer(Y,Count); if not CompareMem(@X[0],@Y[0],Count) then Exit until False;
 Result:=True;
 finally Second.Free end;
 finally First.Free end;
end;
function SaveCalculationAs(const Source,SourceFileName,DestinationFileName:string; Overwrite:Boolean; out SavedSource:string):string;
var Files:TObjectList; Paths,Visited,Stack,Created,Directories,Reserved:TStringList;
 SourceRoot,DestinationRoot,OriginalPath,Temporary,Target:string;
 Original,Current:Stat; HadDestination,ReferencesChanged:Boolean; I:Integer; G:TGUID; Asset:TAssociatedFile;
 function AddFile(const Name:string; IsCalculation:Boolean):TAssociatedFile;
 var Index:Integer; FullPath,Data:string;
 begin
 FullPath:=ExpandFileName(SourceRoot+Name);
 if not StartsStr(SourceRoot,FullPath) then raise Exception.Create('An associated file is outside the document folder: '+Name);
 Index:=Paths.IndexOf(FullPath);
 if Index>=0 then begin
 Result:=TAssociatedFile(Files[Index]);
 if Result.IsCalculation<>IsCalculation then raise Exception.Create('A file is referenced as both an image and a calculation: '+Name);
 Exit;
 end;
 if not FileExists(FullPath) or DirectoryExists(FullPath) then raise Exception.Create('Associated file not found: '+Name);
 Data:=''; if IsCalculation then Data:=ReadBytes(FullPath);
 Result:=TAssociatedFile.Create; Result.SourcePath:=FullPath; Result.RelativePath:=ExtractRelativePath(SourceRoot,FullPath); Result.DestinationRelative:=Result.RelativePath; Result.IsCalculation:=IsCalculation; Result.Data:=Data;
 Files.Add(Result); Paths.Add(FullPath);
 end;
 procedure CollectImages(const Line:string);
 var P,K,Q:Integer; Name:string;
 begin
 P:=1;
 while P<=Length(Line) do begin
 if Line[P]='`' then begin K:=PosEx('`',Line,P+1); if K>0 then begin P:=K+1; Continue end end;
 if Copy(Line,P,2)='>>' then begin K:=PosEx('<<',Line,P+2); if K=0 then Break; P:=K+2; Continue end;
 if Copy(Line,P,2)='![' then begin
 K:=PosEx('](',Line,P+2); if K>0 then begin Q:=PosEx(')',Line,K+2); if Q>0 then begin
 Name:=Copy(Line,K+2,Q-K-2); AddFile(Name,False); P:=Q+1; Continue;
 end end;
 end;
 Inc(P);
 end;
 end;
 procedure Collect(const Text,FileName:string; Depth:Integer; Document:TAssociatedFile);
 var Lines:TStringList; J,R,C,SkipTo,Colon:Integer; Line,S,B,Name,Key:string; InBlock,Hidden,InHeader,IsTable:Boolean; M:TDocumentMetadata; Body,Header:string; Included:TAssociatedFile; Table:TMarkdownTable;
 begin
 if Depth>16 then raise Exception.Create('Include depth limit of 16 exceeded while copying dependencies.');
 if Stack.IndexOf(FileName)>=0 then raise Exception.Create('Circular include: '+ExtractFileName(FileName));
 if Visited.IndexOf(FileName)>=0 then Exit;
 if Visited.Count>=200 then raise Exception.Create('Too many included calculation files.');
 Stack.Add(FileName); Visited.Add(FileName); Lines:=TStringList.Create;
 try
 Lines.Text:=Text; InBlock:=False; InHeader:=False; SkipTo:=-1;
 for J:=0 to Lines.Count-1 do begin
 if J<=SkipTo then Continue;
 Line:=Lines[J]; if (J=0) and StartsStr(#$EF#$BB#$BF,Line) then Delete(Line,1,3); S:=Trim(Line);
 if (J=0) and (S='---') then begin InHeader:=True; Continue end;
 if InHeader then begin
 if S='---' then begin InHeader:=False; Continue end;
 Colon:=Pos(':',S); Key:=Trim(Copy(S,1,Colon-1));
 if (Colon>0) and ((Key='cover-image') or (Key='client-image') or (Key='header-image')) then begin
 ReadMetadata('---'+LineEnding+S+LineEnding+'---'+LineEnding,M,Body,Header);
 if Key='header-image' then Name:=ReadDocumentOptions('---'+LineEnding+Line+LineEnding+'---').HeaderImage
 else if Key='cover-image' then Name:=M.CoverImage else Name:=M.ClientImage;
 if Name<>'' then AddFile(Name,False);
 end;
 Continue;
 end;
 if InBlock then begin if S='<<' then InBlock:=False; Continue end;
 if StartsStr('%',S) then Continue;
 if IsCalculationBlockStart(S,Hidden) then begin InBlock:=True; Continue end;
 if StartsStr('>>',S) and EndsStr('<<',S) then begin
 B:=Trim(Copy(S,3,Length(S)-4));
 if StartsStr('include ',B) then begin
 Name:=Trim(Copy(B,9,MaxInt));
 if (Length(Name)<3) or (Name[1]<>'"') or (Name[Length(Name)]<>'"') then raise Exception.Create('include requires "file.calc"');
 Name:=Copy(Name,2,Length(Name)-2);
 if (ExtractFileName(Name)<>Name) or (ExtractFileExt(Name)<>'.calc') then raise Exception.Create('include accepts only a .calc filename in the same folder');
 Included:=AddFile(Name,True);
 if (Document<>nil) and (Document.Includes.IndexOf(Included)<0) then Document.Includes.Add(Included);
 Collect(Included.Data,Included.SourcePath,Depth+1,Included);
 end;
 Continue;
 end;
 Table:=nil; try IsTable:=TryParseTable(Lines,J,Table) except IsTable:=False end;
 if IsTable then begin
 try
 CollectImages(Table.Caption);
 for R:=0 to Table.Rows.Count-1 do for C:=0 to Table.ColumnCount-1 do CollectImages(Table.Cell(R,C));
 SkipTo:=Table.EndLine;
 finally Table.Free end;
 end else CollectImages(Line);
 end;
 finally Lines.Free; Stack.Delete(Stack.Count-1) end;
 end;
 procedure CheckParents(const Relative:string; CreateMissing:Boolean);
 var Parts:TStringList; J:Integer; Folder:string; Info:Stat;
 begin
 Parts:=TStringList.Create;
 try
 Parts.StrictDelimiter:=True; Parts.Delimiter:=PathDelim; Parts.DelimitedText:=ExtractFilePath(Relative); Folder:=ExcludeTrailingPathDelimiter(DestinationRoot);
 for J:=0 to Parts.Count-1 do begin
 if Parts[J]='' then Continue; Folder+=PathDelim+Parts[J];
 if fpLStat(PChar(Folder),Info)=0 then begin
 if (Info.st_mode and S_IFMT)<>S_IFDIR then raise Exception.Create('An associated destination folder is not a regular directory: '+Folder);
 end else if CreateMissing then begin
 if CreateDir(Folder) then Directories.Add(Folder) else if not DirectoryExists(Folder) then raise Exception.Create('Could not create the image folder: '+Folder);
 end;
 end;
 finally Parts.Free end;
 end;
 function MappedName(const Name:string; IsCalculation:Boolean):string;
 var Index:Integer; Item:TAssociatedFile;
 begin
 Result:=''; Index:=Paths.IndexOf(ExpandFileName(SourceRoot+Name)); if Index<0 then Exit;
 Item:=TAssociatedFile(Files[Index]);
 if (Item.IsCalculation=IsCalculation) and (Item.DestinationRelative<>Item.RelativePath) then Result:=Item.DestinationRelative;
 end;
 function DecodeCellPath(const Name:string):string;
 var P:Integer;
 begin
 Result:=''; P:=1;
 while P<=Length(Name) do begin
 if (Name[P]='\') and (P<Length(Name)) and (Name[P+1] in ['\','|']) then Inc(P);
 Result+=Name[P]; Inc(P);
 end;
 end;
 function RewriteImages(const Line:string; InTable:Boolean):string;
 var P,K,Q,Start:Integer; Name,Replacement:string;
 begin
 Result:=''; P:=1; Start:=1;
 while P<=Length(Line) do begin
 if Line[P]='`' then begin K:=PosEx('`',Line,P+1); if K>0 then begin P:=K+1; Continue end end;
 if Copy(Line,P,2)='>>' then begin K:=PosEx('<<',Line,P+2); if K=0 then Break; P:=K+2; Continue end;
 if Copy(Line,P,2)='![' then begin
 K:=PosEx('](',Line,P+2); if K>0 then begin Q:=PosEx(')',Line,K+2); if Q>0 then begin
 Name:=Copy(Line,K+2,Q-K-2); if InTable then Name:=DecodeCellPath(Name);
 Replacement:=MappedName(Name,False);
 if Replacement<>'' then begin
 if InTable then begin Replacement:=StringReplace(Replacement,'\','\\',[rfReplaceAll]); Replacement:=StringReplace(Replacement,'|','\|',[rfReplaceAll]) end;
 Result+=Copy(Line,Start,K+2-Start)+Replacement; Start:=Q;
 end;
 P:=Q+1; Continue;
 end end;
 end;
 Inc(P);
 end;
 Result+=Copy(Line,Start,MaxInt);
 end;
 function RewriteDocument(const Text:string):string;
 var Lines,Endings:TStringList; P,A,E,J,K,Colon,ValueStart,ValueEnd,Q1,Q2,BodyEnd:Integer;
 Line,S,B,Key,Name,Replacement,Body,Header:string; InHeader,InBlock,Hidden,IsTable:Boolean;
 M:TDocumentMetadata; Table:TMarkdownTable;
 begin
 Result:=Text; if not ReferencesChanged then Exit;
 Lines:=TStringList.Create; Endings:=TStringList.Create;
 try
 P:=1;
 while P<=Length(Text) do begin
 A:=P; while (P<=Length(Text)) and not (Text[P] in [#10,#13]) do Inc(P);
 Lines.Add(Copy(Text,A,P-A)); E:=P;
 if (P<=Length(Text)) and (Text[P]=#13) then Inc(P);
 if (P<=Length(Text)) and (Text[P]=#10) then Inc(P);
 Endings.Add(Copy(Text,E,P-E));
 end;
 InHeader:=False; InBlock:=False; J:=0;
 while J<Lines.Count do begin
 Line:=Lines[J]; S:=Trim(Line); if (J=0) and StartsStr(#$EF#$BB#$BF,S) then Delete(S,1,3);
 if (J=0) and (S='---') then begin InHeader:=True; Inc(J); Continue end;
 if InHeader then begin
 if S='---' then begin InHeader:=False; Inc(J); Continue end;
 Colon:=Pos(':',Line); Key:=Trim(Copy(Line,1,Colon-1));
 if (Colon>0) and ((Key='cover-image') or (Key='client-image') or (Key='header-image')) then begin
 ReadMetadata('---'+LineEnding+Line+LineEnding+'---'+LineEnding,M,Body,Header);
 if Key='header-image' then Name:=ReadDocumentOptions('---'+LineEnding+Line+LineEnding+'---').HeaderImage
 else if Key='cover-image' then Name:=M.CoverImage else Name:=M.ClientImage;
 Replacement:=MappedName(Name,False);
 if Replacement<>'' then begin
 ValueStart:=Colon+1; while (ValueStart<=Length(Line)) and (Line[ValueStart] in [' ',#9]) do Inc(ValueStart);
 ValueEnd:=Length(Line); while (ValueEnd>=ValueStart) and (Line[ValueEnd] in [' ',#9]) do Dec(ValueEnd);
 Replacement:='"'+StringReplace(StringReplace(Replacement,'\','\\',[rfReplaceAll]),'"','\"',[rfReplaceAll])+'"';
 Lines[J]:=Copy(Line,1,ValueStart-1)+Replacement+Copy(Line,ValueEnd+1,MaxInt);
 end;
 end;
 Inc(J); Continue;
 end;
 if InBlock then begin if S='<<' then InBlock:=False; Inc(J); Continue end;
 if StartsStr('%',S) then begin Inc(J); Continue end;
 if IsCalculationBlockStart(S,Hidden) then begin InBlock:=True; Inc(J); Continue end;
 if StartsStr('>>',S) and EndsStr('<<',S) then begin
 B:=Trim(Copy(S,3,Length(S)-4));
 if StartsStr('include ',B) then begin
 Q1:=Pos('"',Line); Q2:=RPos('"',Line); Name:=Copy(Line,Q1+1,Q2-Q1-1); Replacement:=MappedName(Name,True);
 if Replacement<>'' then Lines[J]:=Copy(Line,1,Q1)+Replacement+Copy(Line,Q2,MaxInt);
 end;
 Inc(J); Continue;
 end;
 Table:=nil; try IsTable:=TryParseTable(Lines,J,Table) except IsTable:=False end;
 if IsTable then begin
 try
 BodyEnd:=J+Table.Rows.Count;
 for K:=J to Table.EndLine do Lines[K]:=RewriteImages(Lines[K],K<=BodyEnd);
 J:=Table.EndLine+1;
 finally Table.Free end;
 end else begin Lines[J]:=RewriteImages(Line,False); Inc(J) end;
 end;
 Result:=''; for J:=0 to Lines.Count-1 do Result+=Lines[J]+Endings[J];
 finally Endings.Free; Lines.Free end;
 end;
 function MatchesDestination(Item:TAssociatedFile; const Relative:string):Boolean;
 var Info:Stat; FileName:string;
 begin
 FileName:=DestinationRoot+Relative; Result:=False;
 if (fpLStat(PChar(FileName),Info)<>0) or ((Info.st_mode and S_IFMT)<>S_IFREG) then Exit;
 if Item.IsCalculation then Result:=ReadBytes(FileName)=Item.SavedData else Result:=SameBytes(Item.SourcePath,FileName);
 end;
 procedure AssignDestination(Item:TAssociatedFile);
 var Candidate,Folder,Base,Ext:string; Number:Integer;
 begin
 CheckParents(Item.RelativePath,False);
 if not ExistsAny(DestinationRoot+Item.RelativePath) then Exit;
 if MatchesDestination(Item,Item.RelativePath) then begin Item.Reuse:=True; Exit end;
 Folder:=ExtractFilePath(Item.RelativePath); Ext:=ExtractFileExt(Item.RelativePath); Base:=ChangeFileExt(ExtractFileName(Item.RelativePath),'');
 for Number:=2 to 10000 do begin
 Candidate:=Folder+Base+'-'+IntToStr(Number)+Ext;
 if Reserved.IndexOf(Candidate)>=0 then Continue;
 if ExistsAny(DestinationRoot+Candidate) then begin
 if not MatchesDestination(Item,Candidate) then Continue;
 Item.Reuse:=True;
 end;
 Item.DestinationRelative:=Candidate; Reserved.Add(Candidate); ReferencesChanged:=True; Exit;
 end;
 raise Exception.Create('Could not find an available associated filename: '+Item.RelativePath);
 end;
 procedure FinalizeCalculation(Item:TAssociatedFile);
 var J:Integer;
 begin
 if Item.Finalized then Exit;
 for J:=0 to Item.Includes.Count-1 do FinalizeCalculation(TAssociatedFile(Item.Includes[J]));
 Item.SavedData:=RewriteDocument(Item.Data); AssignDestination(Item); Item.Finalized:=True;
 end;
 procedure WriteNew(const FileName,Data,CopyFrom:string);
 var H:THandle; Input:TFileStream; Output:THandleStream;
 begin
 H:=fpOpen(PChar(FileName),O_WRONLY or O_CREAT or O_EXCL,&666);
 if H=-1 then raise Exception.Create('Could not create the destination file; existing files are never overwritten without confirmation: '+FileName);
 Created.Add(FileName); Output:=THandleStream.Create(H);
 try
 if CopyFrom<>'' then begin Input:=TFileStream.Create(CopyFrom,fmOpenRead or fmShareDenyWrite); try Output.CopyFrom(Input,0) finally Input.Free end end
 else if Data<>'' then Output.WriteBuffer(Data[1],Length(Data));
 finally Output.Free; fpClose(H) end;
 end;
begin
 Result:=ExpandFileName(DestinationFileName); OriginalPath:=ExpandFileName(SourceFileName);
 SourceRoot:=IncludeTrailingPathDelimiter(ExtractFilePath(OriginalPath)); DestinationRoot:=IncludeTrailingPathDelimiter(ExtractFilePath(Result));
 if LowerCase(ExtractFileExt(Result))<>'.calc' then raise Exception.Create('Choose a .calc filename.');
 if not DirectoryExists(DestinationRoot) then raise Exception.Create('Destination folder not found: '+DestinationRoot);
 HadDestination:=fpLStat(PChar(Result),Original)=0;
 if HadDestination then begin
 if (Original.st_mode and S_IFMT)<>S_IFREG then raise Exception.Create('Choose a regular destination file.');
 if not Overwrite then raise Exception.Create('The destination calculation already exists. Confirm overwrite in Save as.');
 end;
 Files:=TObjectList.Create(True); Paths:=TStringList.Create; Paths.CaseSensitive:=True; Visited:=TStringList.Create; Visited.CaseSensitive:=True; Stack:=TStringList.Create; Stack.CaseSensitive:=True;
 Created:=TStringList.Create; Directories:=TStringList.Create; Reserved:=TStringList.Create; Reserved.CaseSensitive:=True; Temporary:=''; ReferencesChanged:=False;
 try
 if SourceRoot<>DestinationRoot then Collect(Source,OriginalPath,0,nil);
 Reserved.Add(ExtractFileName(Result));
 for I:=0 to Files.Count-1 do begin
 Asset:=TAssociatedFile(Files[I]); Target:=DestinationRoot+Asset.RelativePath;
 if Target=Result then raise Exception.Create('The destination filename conflicts with an associated calculation or image: '+Asset.RelativePath);
 Reserved.Add(Asset.RelativePath);
 end;
 for I:=0 to Files.Count-1 do begin Asset:=TAssociatedFile(Files[I]); if not Asset.IsCalculation then AssignDestination(Asset) end;
 for I:=0 to Files.Count-1 do begin Asset:=TAssociatedFile(Files[I]); if Asset.IsCalculation then FinalizeCalculation(Asset) end;
 SavedSource:=RewriteDocument(Source);
 try
 if CreateGUID(G)<>0 then raise Exception.Create('Could not create a temporary calculation file.');
 Temporary:=DestinationRoot+'.save-as-'+GUIDToString(G)+'.tmp'; WriteNew(Temporary,SavedSource,'');
 if HadDestination and (fpChmod(PChar(Temporary),Original.st_mode and &777)<>0) then raise Exception.Create('Could not preserve destination file permissions.');
 for I:=0 to Files.Count-1 do begin
 Asset:=TAssociatedFile(Files[I]); if Asset.Reuse then Continue;
 Target:=DestinationRoot+Asset.DestinationRelative; CheckParents(Asset.DestinationRelative,True);
 if Asset.IsCalculation then WriteNew(Target,Asset.SavedData,'') else WriteNew(Target,'',Asset.SourcePath);
 end;
 if HadDestination then begin
 if (fpLStat(PChar(Result),Current)<>0) or (Original.st_dev<>Current.st_dev) or (Original.st_ino<>Current.st_ino) or (Original.st_size<>Current.st_size) or (Original.st_mtime<>Current.st_mtime) then raise Exception.Create('The destination calculation changed on disk. Choose Save as again.');
 if not RenameFile(Temporary,Result) then raise Exception.Create('Could not save the calculation.');
 end else if fpLink(PChar(Temporary),PChar(Result))<>0 then WriteNew(Result,SavedSource,'');
 DeleteFile(Temporary); Created.Clear;
 except
 for I:=Created.Count-1 downto 0 do DeleteFile(Created[I]);
 for I:=Directories.Count-1 downto 0 do RemoveDir(Directories[I]);
 raise;
 end;
 finally Reserved.Free; Directories.Free; Created.Free; Stack.Free; Visited.Free; Paths.Free; Files.Free end;
end;
function SaveCalculationAs(const Source,SourceFileName,DestinationFileName:string; Overwrite:Boolean):string;
var SavedSource:string;
begin Result:=SaveCalculationAs(Source,SourceFileName,DestinationFileName,Overwrite,SavedSource) end;
end.
