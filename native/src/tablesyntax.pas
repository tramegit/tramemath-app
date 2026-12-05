unit TableSyntax;
{$mode objfpc}{$H+}
interface
uses Classes,SysUtils,Contnrs;
type
 TMarkdownTable=class
 public
  Rows:TObjectList; Alignments,Widths:TStringList; Caption:string;
  FixedRows,FixedCols,StartLine,EndLine:Integer;
  constructor Create; destructor Destroy; override;
  procedure Resize(RowCount,ColCount:Integer);
  function ColumnCount:Integer;
  function Cell(Row,Col:Integer):string;
  procedure SetCell(Row,Col:Integer; const Value:string);
  function Markdown:string;
  function CopyTable:TMarkdownTable;
 end;
function ParseMarkdownRow(const Source:string; Cells:TStrings):Boolean;
function TryParseTable(Lines:TStrings; StartLine:Integer; out Table:TMarkdownTable):Boolean;
function FindNearbyTable(Lines:TStrings; CursorLine:Integer):TMarkdownTable;
function TableInsertionAllowed(Lines:TStrings; CursorLine:Integer):Boolean;
implementation
uses StrUtils,CalcSyntax;
constructor TMarkdownTable.Create;
begin Rows:=TObjectList.Create(True); Alignments:=TStringList.Create; Widths:=TStringList.Create; FixedRows:=1; StartLine:=-1; EndLine:=-1 end;
destructor TMarkdownTable.Destroy;
begin Rows.Free; Alignments.Free; Widths.Free; inherited end;
function TMarkdownTable.ColumnCount:Integer;
begin Result:=Alignments.Count end;
function TMarkdownTable.Cell(Row,Col:Integer):string;
begin Result:=TStringList(Rows[Row])[Col] end;
procedure TMarkdownTable.SetCell(Row,Col:Integer; const Value:string);
begin TStringList(Rows[Row])[Col]:=Value end;
procedure TMarkdownTable.Resize(RowCount,ColCount:Integer);
var I:Integer; R:TStringList;
begin
 if (RowCount<1) or (RowCount>500) or (ColCount<1) or (ColCount>50) then raise Exception.Create('Tables support 1–500 rows and 1–50 columns.');
 while Rows.Count>RowCount do Rows.Delete(Rows.Count-1);
 while Rows.Count<RowCount do Rows.Add(TStringList.Create);
 while Alignments.Count>ColCount do Alignments.Delete(Alignments.Count-1);
 while Alignments.Count<ColCount do Alignments.Add('left');
 while Widths.Count>ColCount do Widths.Delete(Widths.Count-1);
 while Widths.Count<ColCount do Widths.Add('160');
 for I:=0 to Rows.Count-1 do begin R:=TStringList(Rows[I]); while R.Count>ColCount do R.Delete(R.Count-1); while R.Count<ColCount do R.Add('') end;
 if FixedRows>=RowCount then FixedRows:=RowCount-1;
 if FixedCols>=ColCount then FixedCols:=ColCount-1;
end;
function EscapeCell(const S:string):string;
begin
 Result:=StringReplace(S,'\','\\',[rfReplaceAll]); Result:=StringReplace(Result,'|','\|',[rfReplaceAll]);
 Result:=StringReplace(Result,#13#10,'<br>',[rfReplaceAll]); Result:=StringReplace(Result,#10,'<br>',[rfReplaceAll]); Result:=StringReplace(Result,#13,'<br>',[rfReplaceAll]);
end;
function TMarkdownTable.Markdown:string;
var I,J:Integer; CustomWidths:Boolean;
begin
 Result:='';
 for I:=0 to Rows.Count-1 do begin
 Result+='|'; for J:=0 to ColumnCount-1 do Result+=' '+EscapeCell(Cell(I,J))+' |'; Result+=LineEnding;
 if I=0 then begin
 Result+='|'; for J:=0 to ColumnCount-1 do case Alignments[J] of 'center':Result+=' :---: |'; 'right':Result+=' ---: |'; else Result+=' --- |' end; Result+=LineEnding;
 end;
 end;
 if Caption<>'' then Result+=': '+StringReplace(StringReplace(Caption,#10,' ',[rfReplaceAll]),#13,' ',[rfReplaceAll])+LineEnding;
 CustomWidths:=False; for J:=0 to Widths.Count-1 do if Widths[J]<>'160' then CustomWidths:=True;
 if (FixedRows<>1) or (FixedCols<>0) or CustomWidths then begin
 Result+='{fixed-rows='+IntToStr(FixedRows)+' fixed-cols='+IntToStr(FixedCols);
 if CustomWidths then Result+=' widths='+Widths.CommaText;
 Result+='}'+LineEnding;
 end;
end;
function TMarkdownTable.CopyTable:TMarkdownTable;
var I,J:Integer;
begin
 Result:=TMarkdownTable.Create; Result.Resize(Rows.Count,ColumnCount);
 for I:=0 to Rows.Count-1 do for J:=0 to ColumnCount-1 do Result.SetCell(I,J,Cell(I,J));
 Result.Alignments.Assign(Alignments); Result.Widths.Assign(Widths); Result.Caption:=Caption; Result.FixedRows:=FixedRows; Result.FixedCols:=FixedCols; Result.StartLine:=StartLine; Result.EndLine:=EndLine;
end;
function ParseMarkdownRow(const Source:string; Cells:TStrings):Boolean;
var S,Part:string; I:Integer; InCode,InMath,HadPipe:Boolean;
begin
 Cells.Clear; S:=Trim(Source); Part:=''; I:=1; InCode:=False; InMath:=False; HadPipe:=False;
 if StartsStr('|',S) then begin Delete(S,1,1); HadPipe:=True end;
 while I<=Length(S) do begin
 if (S[I]='\') and (I<Length(S)) and (S[I+1] in ['|','\']) then begin Part+=S[I+1]; Inc(I,2); Continue end;
 if S[I]='`' then InCode:=not InCode;
 if not InCode and (Copy(S,I,2)='>>') then InMath:=True;
 if not InCode and (Copy(S,I,2)='<<') then InMath:=False;
 if (S[I]='|') and not InCode and not InMath then begin Cells.Add(Trim(Part)); Part:=''; HadPipe:=True end else Part+=S[I];
 Inc(I);
 end;
 if (Part<>'') or not EndsStr('|',S) then Cells.Add(Trim(Part));
 Result:=HadPipe and (Cells.Count>0);
end;
function Separator(Cells:TStrings; Alignments:TStrings):Boolean;
var I,J:Integer; S,Alignment:string;
begin
 Result:=False; Alignments.Clear;
 for I:=0 to Cells.Count-1 do begin
 S:=Trim(Cells[I]); Alignment:='left';
 if EndsStr(':',S) then begin Alignment:='right'; Delete(S,Length(S),1) end;
 if StartsStr(':',S) then begin if Alignment='right' then Alignment:='center'; Delete(S,1,1) end;
 if Length(S)<3 then Exit;
 for J:=1 to Length(S) do if S[J]<>'-' then Exit;
 Alignments.Add(Alignment);
 end;
 Result:=Cells.Count>0;
end;
function TryParseTable(Lines:TStrings; StartLine:Integer; out Table:TMarkdownTable):Boolean;
var Header,Cells,Aligns,Options:TStringList; I,J,K,P,Value:Integer; S,Key:string;
begin
 Result:=False; Table:=nil;
 if (StartLine<0) or (StartLine+1>=Lines.Count) then Exit;
 Header:=TStringList.Create; Cells:=TStringList.Create; Aligns:=TStringList.Create; Options:=TStringList.Create;
 try
 if not ParseMarkdownRow(Lines[StartLine],Header) or not ParseMarkdownRow(Lines[StartLine+1],Cells) then Exit;
 if (Header.Count<>Cells.Count) or not Separator(Cells,Aligns) then Exit;
 Table:=TMarkdownTable.Create;
 try
 Table.Resize(2,Header.Count); Table.Rows.Delete(1); TStringList(Table.Rows[0]).Assign(Header); Table.Alignments.Assign(Aligns);
 I:=StartLine+2;
 while (I<Lines.Count) and (Trim(Lines[I])<>'') and ParseMarkdownRow(Lines[I],Cells) do begin
 if Cells.Count<>Header.Count then raise Exception.CreateFmt('Table row %d has %d cells; expected %d.',[I+1,Cells.Count,Header.Count]);
 if Table.Rows.Count>=500 then raise Exception.Create('Table exceeds 500 rows.');
 Table.Rows.Add(TStringList.Create); TStringList(Table.Rows[Table.Rows.Count-1]).Assign(Cells); Inc(I);
 end;
 if (I<Lines.Count) and StartsStr(': ',Trim(Lines[I])) then begin Table.Caption:=Trim(Copy(Trim(Lines[I]),3,MaxInt)); Inc(I) end;
 if (I<Lines.Count) and (StartsStr('{fixed-',Trim(Lines[I])) or StartsStr('{widths=',Trim(Lines[I]))) then begin
 S:=Trim(Lines[I]); if not EndsStr('}',S) then raise Exception.Create('Missing } in table options.');
 S:=Copy(S,2,Length(S)-2); Options.Delimiter:=' '; Options.StrictDelimiter:=True; Options.DelimitedText:=S;
 for J:=0 to Options.Count-1 do begin
 if Options[J]='' then Continue; P:=Pos('=',Options[J]); Key:=Copy(Options[J],1,P-1);
 if Key='widths' then begin
 Cells.StrictDelimiter:=True; Cells.Delimiter:=','; Cells.DelimitedText:=Copy(Options[J],P+1,MaxInt);
 if Cells.Count<>Table.ColumnCount then raise Exception.Create('widths requires one positive integer per table column.');
 for K:=0 to Cells.Count-1 do begin
 if not TryStrToInt(Cells[K],Value) or (Value<1) or (Value>10000) then raise Exception.Create('Column widths must be integers between 1 and 10000.');
 Table.Widths[K]:=IntToStr(Value);
 end;
 end else begin
 if (P=0) or not TryStrToInt(Copy(Options[J],P+1,MaxInt),Value) then raise Exception.Create('Use {fixed-rows=1 fixed-cols=0 widths=160,230,160}.');
 if Key='fixed-rows' then Table.FixedRows:=Value else if Key='fixed-cols' then Table.FixedCols:=Value else raise Exception.Create('Unknown table option: '+Key);
 end;
 end;
 Inc(I);
 end;
 if (Table.FixedRows<0) or (Table.FixedRows>Table.Rows.Count) or (Table.FixedCols<0) or (Table.FixedCols>Table.ColumnCount) then raise Exception.Create('Fixed rows or columns exceed the table dimensions.');
 Table.StartLine:=StartLine; Table.EndLine:=I-1; Result:=True;
 except FreeAndNil(Table); raise end;
 finally Header.Free; Cells.Free; Aligns.Free; Options.Free end;
end;
function TableInsertionAllowed(Lines:TStrings; CursorLine:Integer):Boolean;
var I:Integer; S:string; InBlock,Hidden,Metadata:Boolean;
begin
 InBlock:=False; Metadata:=False; Result:=True;
 for I:=0 to Lines.Count-1 do begin
 S:=Trim(Lines[I]);
 if (I=0) and (S='---') then Metadata:=True
 else if Metadata and (S='---') then begin Metadata:=False; if I=CursorLine then Exit(False); Continue end;
 if I=CursorLine then Exit(not Metadata and not InBlock and not IsCalculationBlockStart(S,Hidden)
 and not (StartsStr('>>',S) and EndsStr('<<',S)));
 if Metadata then Continue;
 if InBlock then begin if S='<<' then InBlock:=False end
 else if IsCalculationBlockStart(S,Hidden) then InBlock:=True;
 end;
 Result:=not Metadata and not InBlock;
end;
function FindNearbyTable(Lines:TStrings; CursorLine:Integer):TMarkdownTable;
var I,Distance,Best:Integer; S:string; InBlock,Hidden,Metadata:Boolean; Candidate:TMarkdownTable;
begin
 Result:=nil; I:=0; Best:=3; InBlock:=False; Metadata:=False;
 try
 while I<Lines.Count do begin
 S:=Trim(Lines[I]);
 if (I=0) and (S='---') then begin Metadata:=True; Inc(I); Continue end;
 if Metadata then begin if S='---' then Metadata:=False; Inc(I); Continue end;
 if InBlock then begin if S='<<' then InBlock:=False; Inc(I); Continue end;
 if StartsStr('%',S) then begin Inc(I); Continue end;
 if IsCalculationBlockStart(S,Hidden) then begin InBlock:=True; Inc(I); Continue end;
 if TryParseTable(Lines,I,Candidate) then begin
 Distance:=0; if CursorLine<I then Distance:=I-CursorLine else if CursorLine>Candidate.EndLine then Distance:=CursorLine-Candidate.EndLine;
 I:=Candidate.EndLine;
 if Distance<Best then begin Result.Free; Result:=Candidate; Best:=Distance end else Candidate.Free;
 end;
 Inc(I);
 end;
 except Result.Free; raise end;
end;
end.
