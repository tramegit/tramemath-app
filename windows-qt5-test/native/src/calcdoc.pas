unit CalcDoc;
{$mode objfpc}{$H+}
interface
uses SystemSettings,Classes, SysUtils, StrUtils, CalcCore, CalcProgram, CalcMetadata, CalcMath, ImageSyntax, CalcPlot;
procedure ExportDocumentCSV(const Source,FileName,VariableName,Destination:string);
procedure ExportOctave(const Source,FileName,Destination:string);
function BuildDocument(const Source, FileName: string; ShowValues:Boolean=False): string;
function BuildEditableDocument(const Source,FileName,Assets:string; ShowValues:Boolean=False):string;
function Quote(const S:string):string;
implementation
uses WinProcessArgs,EngineeringCSV,OctaveScript,CalcSyntax,CalcCover,TableSyntax,Math,CalcVectorLayout,MatrixLabels,DocumentOptions,DocAppearance,OfficeMarkup;
function Quote(const S:string):string;
begin Result:='"'+StringReplace(StringReplace(StringReplace(S,'\','\\',[rfReplaceAll]),'"','\"',[rfReplaceAll]),#10,'\n',[rfReplaceAll])+'"' end;
function MathMarkup(const S,Id,Name,Units,Original:string):string;
var Formula:string; Count:Integer; Labels:TStringList;
begin
 Labels:=MatrixLabelMap(S,Original,Name,Units,Id);
 try
 try
 Formula:=MathExpression(S,'vector-width',Count,Labels);
 if Count=0 then Result:='$'+Formula+'$'
 else Result:='#context layout(size => tm-inline-vector(vector-width => ($'+Formula+'$).body, '+IntToStr(Count)+', size.width))';
 except Result:='#text('+Quote(S)+')' end;
 finally Labels.Free end;
end;
function ArrayAnswer(const A,Description,Id,NameHint:string):string;
var Stages,Labels:TStringList; Start,K,Count:Integer; Stage,Formula,Prefix,Name,Units,Original:string;
begin
 Result:='#block(width: 100%, inset: (x: 12pt, y: 8pt), above: 8pt, below: 8pt, stroke: (left: 1.5pt + rgb("#c5d5e3")))['+#10;
 if Description<>'' then Result+='#block(below: 6pt)[#text(size: 9pt, fill: rgb("#526070"), '+Quote(Description)+')]'+#10;
 Stages:=TStringList.Create;
 try
 Start:=1;
 repeat K:=PosEx(' = ',A,Start); if K=0 then Stages.Add(Copy(A,Start,MaxInt)) else Stages.Add(Copy(A,Start,K-Start)); if K=0 then Break; Start:=K+3 until False;
 Name:=NameHint; if Stages.Count>1 then Name:=Stages[0]; Units:=ResultUnit(Stages[Stages.Count-1]);
 Result+='#text(size: 12pt)[#layout(size => {'+#10+'let steps = ('+#10;
 for K:=0 to Stages.Count-1 do begin
 if (K=0) and (Stages.Count>1) then Continue;
 Stage:=Stages[K]; Prefix:='';
 if K=1 then Prefix:=MathExpression(Stages[0])+' = ' else if K>1 then Prefix:='= ';
 Original:=''; if (Stages.Count>=4) and (K>1) and (K<Stages.Count-1) then Original:=Stages[1];
 Labels:=MatrixLabelMap(Stage,Original,Name,Units,Id+'-'+IntToStr(K));
 try
 try
 Formula:=MathExpression(Stage,'vector-width',Count,Labels);
 Result+='((vector-width) => ($display('+Prefix+Formula+')$).body, '+IntToStr(Count)+'),'+#10;
 except
 if K=1 then Stage:=Stages[0]+' = '+Stage else if K>1 then Stage:='= '+Stage;
 Result+='((vector-width) => [#text('+Quote(Stage)+')], 0),'+#10;
 end;
 finally Labels.Free end;
 end;
 Result+=');'+#10+
 'let row = none;'+#10+
 'for (render, count) in steps {'+#10+
 '  let step = tm-fit-vector(render, count, size.width);'+#10+
 '  let candidate = if row == none { step } else { row + h(0.4em) + step };'+#10+
 '  if row != none and measure(math.equation(block: false, candidate)).width > size.width {'+#10+
 '    align(left, math.equation(block: true, row)); row = step;'+#10+
 '  } else { row = candidate }'+#10+
 '}'+#10+
 'if row != none { align(left, math.equation(block: true, row)) }'+#10+
 '})]'+#10+']'+#10+#10;
 finally Stages.Free end;
end;
function FormatAnswer(const Answer:string; DisplayMode:Boolean; const Id,NameHint:string):string;
var A,Description,Stage,MathStage,InlineName,InlineUnits,Original:string; K,Start,VectorCount,Index:Integer; Stages:TStringList;
begin
 A:=Answer; Description:=''; K:=Pos(' — ',A);
 if K>0 then begin Description:=Copy(A,K+Length(' — '),MaxInt); A:=Copy(A,1,K-1) end;
 if DisplayMode and (Pos('[',A)>0) then begin
 Start:=1;
 repeat
 K:=PosEx(' = ',A,Start); if K=0 then Stage:=Copy(A,Start,MaxInt) else Stage:=Copy(A,Start,K-Start);
 VectorCount:=0; try MathExpression(Stage,'vector-width',VectorCount) except end;
 if VectorCount>0 then Exit(ArrayAnswer(A,Description,Id,NameHint));
 if K=0 then Break; Start:=K+3;
 until False;
 end;
 if not DisplayMode then begin
 Stages:=TStringList.Create;
 try
 Start:=1;
 repeat K:=PosEx(' = ',A,Start); if K=0 then Stages.Add(Copy(A,Start,MaxInt)) else Stages.Add(Copy(A,Start,K-Start)); if K=0 then Break; Start:=K+3 until False;
 InlineName:=NameHint; if Stages.Count>1 then InlineName:=Stages[0];
 InlineUnits:=ResultUnit(Stages[Stages.Count-1]); Result:='';
 for Index:=0 to Stages.Count-1 do begin
 Original:=''; if (Stages.Count>=4) and (Index>1) and (Index<Stages.Count-1) then Original:=Stages[1];
 if Result<>'' then Result+=' #text(" = ") ';
 Result+=MathMarkup(Stages[Index],Id+'-'+IntToStr(Index),InlineName,InlineUnits,Original);
 end;
 if Description<>'' then Result+=' #text('+Quote(' — '+Description)+')';
 finally Stages.Free end;
 Exit;
 end;
 Result:='#block(width: 100%, inset: (x: 12pt, y: 8pt), above: 8pt, below: 8pt, stroke: (left: 1.5pt + rgb("#c5d5e3")))['+#10;
 if Description<>'' then Result+='#block(below: 6pt)[#text(size: 9pt, fill: rgb("#526070"), '+Quote(Description)+')]'+#10;
 Stages:=TStringList.Create;
 try
 Start:=1;
 repeat K:=PosEx(' = ',A,Start); if K=0 then Stages.Add(Copy(A,Start,MaxInt)) else Stages.Add(Copy(A,Start,K-Start)); if K=0 then Break; Start:=K+3 until False;
 Result+='#text(size: 12pt)[#layout(size => {'+#10+'let steps = ('+#10;
 for K:=0 to Stages.Count-1 do begin
 Stage:=Stages[K];
 try MathStage:=MathExpression(Stage);
 if K=0 then begin if Stages.Count>1 then MathStage+=' =' end else if K>1 then MathStage:='= '+MathStage;
 { The first lhs and first rhs are measured as a single fragment. }
 if (K=0) and (Stages.Count>1) then Continue;
 if K=1 then MathStage:=MathExpression(Stages[0])+' = '+MathExpression(Stage);
 Result+='($display('+MathStage+')$).body,'+#10;
 except
 if K=0 then begin if Stages.Count>1 then Continue end;
 if K=1 then Stage:=Stages[0]+' = '+Stage else if K>1 then Stage:='= '+Stage;
 Result+='[#text('+Quote(Stage)+')],'+#10;
 end;
 end;
 Result+=');'+#10+
 'let row = none;'+#10+
 'for step in steps {'+#10+
 '  if measure(math.equation(block: false, step)).width > size.width {'+#10+
 '    if row != none { align(left, math.equation(block: true, row)); row = none }'+#10+
 '    block(width: size.width)['+#10+
 '      #show math.frac: it => context {'+#10+
 '        if measure(math.equation(block: false, math.display(it))).width > size.width - measure(h(2em)).width {'+#10+
 '          math.lr(sym.paren.l + it.num + sym.paren.r) + math.thin + sym.div + math.thin + math.lr(sym.paren.l + it.denom + sym.paren.r)'+#10+
 '        } else { it }'+#10+
 '      }'+#10+
 '      #math.equation(block: false, math.display(step))'+#10+
 '    ]'+#10+
 '    continue'+#10+
 '  }'+#10+
 '  let candidate = if row == none { step } else { row + h(0.4em) + step };'+#10+
 '  if row != none and measure(math.equation(block: false, candidate)).width > size.width {'+#10+
 '    align(left, math.equation(block: true, row)); row = step;'+#10+
 '  } else { row = candidate }'+#10+
 '}'+#10+
 'if row != none { align(left, math.equation(block: true, row)) }'+#10+
 '})]'+#10;

 Result+=']'+#10+#10;
 finally Stages.Free end;
end;
type
 PExportQuantity=^TQuantity;
 TDocument=class
 Engine:TCalcEngine; ProgramContext:TCalcProgram; Stack:TStringList; Root:string; Count,AnswerSerial:Integer; Settings:TDocumentOptions;
 CoverRendered,Landscape,Editable:Boolean; Assets:string;
 Script:TOctaveScript; DefaultDecimals:Integer; Language:string;
 function ResolveSymbols(const Content:string):string;
 function AnswerMarkup(const S:string; DisplayMode:Boolean; const NameHint:string=''):string;
 function AlignedImage(const Ref:TImageReference; const Markup:string):string;
 function Inline(const S,Dir:string; Paragraph:Boolean=False):string;
 function Render(const Source,FileName:string):string;
 function IncludeDocument(const N,FileName:string):string;
 function CodeBlock(Lines:TStrings; Hidden:Boolean=False; BlockSize:Double=0):string;
 function ImageMarkup(const Ref:TImageReference; const FileName:string; Parallel:Boolean):string;
 function TableMarkup(Table:TMarkdownTable; const FileName:string):string;
 end;
function Columns(Items:TStrings; Editable:Boolean=False):string;
var I:Integer;
begin
 if Editable then Exit(OfficeColumns(Items));
 Result:='#grid(columns: ('; for I:=0 to Items.Count-1 do Result+='1fr,';
 Result+='), column-gutter: 8pt, row-gutter: 8pt, align: top,'+#10;
 for I:=0 to Items.Count-1 do Result+='['+Items[I]+'],'+#10;
 Result+=')'+#10+#10;
end;
const SymbolMarker=#1+'tm-symbols'+#2;
function TDocument.ResolveSymbols(const Content:string):string;
var Vars:TStringList; Name,Description,List:string;
begin
 Result:=Content;
 if Pos(SymbolMarker,Content)=0 then Exit;
 Vars:=TStringList.Create;
 try
  Engine.ListVariables(Vars); List:='';
  for Name in Vars do begin
   if Engine.FunctionObject(Name)<>nil then Continue;
   Description:=Engine.VariableDescription(Name);
   if Editable then begin
    List+='- **'+OfficeText(Name)+'**';
    if Description<>'' then List+=' — '+OfficeText(Description);
   end else begin
    List+='#block(above: 3pt, below: 3pt)[#strong[#text('+Quote(Name)+')]';
    if Description<>'' then List+=' — #text('+Quote(Description)+')';
    List+=']';
   end;
   List+=#10;
  end;
  Result:=StringReplace(Content,SymbolMarker,List,[rfReplaceAll]);
 finally Vars.Free end;
end;

function TDocument.AnswerMarkup(const S:string; DisplayMode:Boolean; const NameHint:string):string;
begin if Editable then Exit(OfficeAnswer(S,DisplayMode)); Inc(AnswerSerial); Result:=FormatAnswer(S,DisplayMode,'matrix-'+IntToStr(AnswerSerial),NameHint) end;
function TDocument.IncludeDocument(const N,FileName:string):string;
var F:string; L:TStringList;
begin
 F:=ExpandFileName(ExtractFilePath(FileName)+N);
 if Stack.IndexOf(F)>=0 then raise Exception.Create('Circular include: '+N);
 if Stack.Count>=16 then raise Exception.Create('Include depth limit of 16 exceeded');
 L:=TStringList.Create; try L.LoadFromFile(F); Result:=Render(L.Text,F) finally L.Free end;
end;
function TDocument.CodeBlock(Lines:TStrings; Hidden:Boolean; BlockSize:Double):string;
var Answers,Row:TStringList; I:Integer; Answer,Markup:string; JoinNext:Boolean;
begin
 Result:=''; Answers:=ProgramContext.Execute(Lines); Row:=TStringList.Create;
 try
 if Assigned(Script) then Script.AppendBlock(Lines,Engine);
 if Hidden then Exit;
 for I:=0 to Answers.Count-1 do begin
 Answer:=Answers[I]; JoinNext:=StartsStr(ParallelOutputPrefix,Answer);
 if JoinNext then Delete(Answer,1,Length(ParallelOutputPrefix));
 if StartsStr(TextOutputPrefix,Answer) then begin if Editable then Markup:=OfficeText(Copy(Answer,Length(TextOutputPrefix)+1,MaxInt))+#10+#10 else Markup:='#block(above: 6pt, below: 6pt)[#text('+Quote(Copy(Answer,Length(TextOutputPrefix)+1,MaxInt))+')]'+#10+#10 end
 else if StartsStr(PlotOutputPrefix,Answer) then begin if Editable then Markup:=OfficePlot(Copy(Answer,Length(PlotOutputPrefix)+1,MaxInt),Assets) else Markup:='#block(above: 8pt, below: 8pt)[#image(bytes('+Quote(Copy(Answer,Length(PlotOutputPrefix)+1,MaxInt))+'), format: "svg", width: 100%)]'+#10+#10 end
 else if Editable then Markup:=AnswerMarkup(Answer,True,ProgramContext.OutputHints[I])
 else Markup:=StyledMath(AnswerMarkup(Answer,True,ProgramContext.OutputHints[I]),Settings,BlockSize);
 if JoinNext or (Row.Count>0) then begin
 Row.Add(Markup); if not JoinNext then begin Result+=Columns(Row,Editable); Row.Clear end;
 end else Result+=Markup;
 end;
 if Row.Count>0 then raise Exception.Create('A trailing | needs a following visible calculation in the same block.');
 finally Row.Free; Answers.Free end;
end;
function TDocument.ImageMarkup(const Ref:TImageReference; const FileName:string; Parallel:Boolean):string;
var Dest,Width:string;
begin
 if Editable then Exit(OfficeImage(Ref,FileName,Root,Assets,210+87*Ord(Landscape)-Settings.MarginLeft-Settings.MarginRight));
 Dest:=ExpandFileName(ExtractFilePath(FileName)+Ref.Target);
 if not StartsStr(Root,Dest) then raise Exception.Create('Image is outside the working folder');
 Width:=Ref.Width; if Parallel and not Ref.HasWidth then Width:='100%';
 if Parallel then Result:='#layout(size => { align('+Ref.Alignment+', box(width: '+Width+')['
 else Result:='#box(width: '+Width+')[';
 Result+='#align(center)[#image('+Quote('/'+TypstPath(Copy(Dest,Length(Root)+1,MaxInt)))+', width: 100%)';
 if Ref.AltText<>'' then Result+='#block(above: 4pt)[#text(size: 9pt, fill: rgb("#526070"), '+Quote(Ref.AltText)+')]';
 Result+=']]';
 if Parallel then Result+=') })';
end;
function TDocument.TableMarkup(Table:TMarkdownTable; const FileName:string):string;
var I,J,HeaderRows:Integer; Content:string;
begin
 Result:='';
 if Editable then begin
 Result:=#10+'::: {.tm-table data-fixed-rows="'+IntToStr(Table.FixedRows)+'" data-fixed-cols="'+IntToStr(Table.FixedCols)+'" data-widths="'+Table.Widths.CommaText+'"}'+#10;
 for I:=0 to Table.Rows.Count-1 do begin
 Result+='|'; for J:=0 to Table.ColumnCount-1 do begin Content:=Inline(Table.Cell(I,J),FileName); Content:=StringReplace(Content,'\'+#10,'[]{.tm-linebreak}',[rfReplaceAll]); Result+=' '+Content+' |' end; Result+=#10;
 if I=0 then begin Result+='|'; for J:=0 to Table.ColumnCount-1 do case Table.Alignments[J] of 'center':Result+=' :---: |'; 'right':Result+=' ---: |'; else Result+=' --- |' end; Result+=#10 end;
 end;
 if Table.Caption<>'' then Result+=#10+': '+Inline(Table.Caption,FileName)+#10;
 Result+=#10+':::'+#10+#10; Exit;
 end;
 if Table.Caption<>'' then Result+='#block(above: 8pt, below: 6pt)[#text(size: 10pt, weight: "bold")['+Inline(Table.Caption,FileName)+']]'+#10;
 Result+='#text('+FontArguments(Settings.Styles[dsTableBody])+')[#table(columns: ('; for J:=0 to Table.ColumnCount-1 do Result+=Table.Widths[J]+'fr,';
 Result+='), align: ('; for J:=0 to Table.ColumnCount-1 do Result+=Table.Alignments[J]+',';
 HeaderRows:=Max(1,Table.FixedRows);
 Result+='), inset: 6pt, stroke: 0.4pt + rgb("#c5d0da"), fill: (x, y) => if y < '+IntToStr(HeaderRows)+' or x < '+IntToStr(Table.FixedCols)+' { rgb("#eef2f6") } else { none },'+#10;
 for I:=0 to Table.Rows.Count-1 do begin
 if I=0 then Result+='table.header(';
 if I=HeaderRows then Result+='),'+#10;
 for J:=0 to Table.ColumnCount-1 do begin
 Content:=Inline(Table.Cell(I,J),FileName);
 if (I<HeaderRows) or (J<Table.FixedCols) then Content:='#text('+FontArguments(Settings.Styles[dsTableFixed])+')[#strong['+Content+']]';
 Result+='['+Content+'],'+#10;
 end;
 end;
 if HeaderRows>=Table.Rows.Count then Result+='),'+#10;
 Result+=')]'+#10+#10;
end;
function TDocument.AlignedImage(const Ref:TImageReference; const Markup:string):string;
begin
 Result:='';
 if Editable then begin
  // Keep the image inline in its own styled paragraph so Pandoc does not force centered figures.
  Result+=#10+'::: {custom-style="TMImage'+Ref.Alignment+'"}'+#10+#10+#$E2#$80#$8B+Markup+#10+#10;
  if Ref.AltText<>'' then Result+=OfficeText(Ref.AltText)+#10+#10;
  Result+=':::'+#10+#10;
 end else Result+='#block(width: 100%, above: 6pt, below: 6pt)[#align('+Ref.Alignment+')['+Markup+']]'+#10+#10
end;

function TDocument.Inline(const S,Dir:string; Paragraph:Boolean):string;
var I,J,K:Integer; T,LabelText,Dest:string; ImageRef:TImageReference;
begin
 Result:=''; I:=1;
 while I<=Length(S) do begin
 if Copy(S,I,4)='<br>' then begin if Editable then Result+='\'+#10 else Result+='#linebreak()'; Inc(I,4); Continue end;
 if Copy(S,I,2)='>>' then begin J:=PosEx('<<',S,I+2); if J=0 then raise Exception.Create('Missing <<');
 T:=Trim(Copy(S,I+2,J-I-2)); if StartsStr('include ',T) then raise Exception.Create('Use @include "file.calc" on its own line outside >> and <<.');
 LabelText:=T; if Pos('%',LabelText)>0 then LabelText:=Trim(Copy(T,1,Pos('%',T)-1));
 Result+=AnswerMarkup(Engine.Statement(T),False,LabelText);
 if Assigned(Script) then Script.Append(T,Engine);
 I:=J+2; Continue end;
 if (Copy(S,I,2)='![') or (S[I]='[') then begin
 K:=I; if S[I]='!' then Inc(K); J:=PosEx('](',S,K+1);
 if J>0 then begin K:=PosEx(')',S,J+2); if K>0 then begin
 LabelText:=Copy(S,I+1,J-I-1); Dest:=Copy(S,J+2,K-J-2);
 if S[I]='!' then begin
 ParseImageReference(S,I,ImageRef); Dest:=ImageRef.Target; K:=ImageRef.EndPos;
 T:=ImageMarkup(ImageRef,Dir,False);
 if Paragraph and ImageRef.HasAlignment then Result+=#10+AlignedImage(ImageRef,T)
 else Result+=T;
 end else begin
 if not (StartsStr('https://',Dest) or StartsStr('http://',Dest) or StartsStr('mailto:',Dest)) then raise Exception.Create('Link requires http, https or mailto');
 if Editable then Result+='['+OfficeText(LabelText)+']('+Dest+')' else Result+='#link('+Quote(Dest)+')[#text('+Quote(LabelText)+')]'; end;
 I:=K+1; Continue end end;
 end;
 if Copy(S,I,2)='**' then begin J:=PosEx('**',S,I+2); if J>0 then begin if Editable then Result+='**'+Inline(Copy(S,I+2,J-I-2),Dir)+'**' else Result+='#strong['+Inline(Copy(S,I+2,J-I-2),Dir)+']'; I:=J+2; Continue end end;
 if S[I] in ['*','`'] then begin J:=PosEx(S[I],S,I+1); if J>0 then begin
 if Editable then begin if S[I]='*' then Result+='*'+Inline(Copy(S,I+1,J-I-1),Dir)+'*' else Result+='`'+Copy(S,I+1,J-I-1)+'`' end else begin
 T:=Quote(Copy(S,I+1,J-I-1)); if S[I]='*' then Result+='#emph[#text('+T+')]' else Result+='#raw('+T+')' end; I:=J+1; Continue end end;
 J:=I+1; while (J<=Length(S)) and not (S[J] in ['<','>','!','[','*','`']) do Inc(J);
 if Editable then Result+=OfficeText(Copy(S,I,J-I)) else Result+='#text('+Quote(Copy(S,I,J-I))+')'; I:=J;
 end;
end;
function TDocument.Render(const Source,FileName:string):string;
var Lines,BlockLines,ImageItems:TStringList; I,J,H,LineOffset,SourceLine,BlockStart,SkipToLine,PendingBlank:Integer; T,B,Body,Header,SummaryTitle,Markup,Reference,CheckResult:string; Demand,Resistance:TQuantity; Metadata:TDocumentMetadata; InBlock,PreviousText,HiddenBlock,Listing,ExecuteListing:Boolean;
 Table:TMarkdownTable; Images:TImageReferences; BlockSize:Double;
 procedure FlushBlankLines;
 begin
 while PendingBlank>0 do begin if Editable then Result+=#10+'::: {.tm-blank}'+#10+':::'+#10+#10 else Result+='#v(1em, weak: false)'+#10+#10; Dec(PendingBlank) end;
 end;
begin
 Inc(Count); if Count>200 then raise Exception.Create('Include count limit exceeded');
 if Length(Source)>1024*1024 then raise Exception.Create('Document exceeds 1 MB');
 Stack.Add(ExpandFileName(FileName)); Lines:=TStringList.Create; BlockLines:=TStringList.Create;
 Result:=''; BlockSize:=0; ExecuteListing:=False; Listing:=False; InBlock:=False; PreviousText:=False; HiddenBlock:=False; SkipToLine:=-1; PendingBlank:=0;
 try
 ReadMetadata(Source,Metadata,Body,Header); Metadata.Language:=Language; LineOffset:=0; for J:=1 to Length(Source)-Length(Body) do if Source[J]=#10 then Inc(LineOffset); Lines.Text:=Body;
 ProgramContext.RegisterDocumentFunctions(Body,FileName,LineOffset);
 for I:=0 to Lines.Count-1 do begin
 if I<=SkipToLine then Continue;
 if Editable then CheckOfficeExportCancellation;
 try
 SourceLine:=I+1; T:=Trim(Lines[I]);
 if Listing then begin
  if T<>'<<' then begin BlockLines.Add(Lines[I]); Continue end;
  if ExecuteListing then CodeBlock(BlockLines,True,0)
  else if Assigned(Script) then Script.Listing(BlockLines,Pos(#10+'octave-source: true'+#10,#10+StringReplace(Header,#13,'',[rfReplaceAll])+#10)>0);
  B:=BlockLines.Text;
  if B<>'' then SetLength(B,Length(B)-1);
  if Editable then begin
   Markup:='~~~~'; while Pos(Markup,B)>0 do Markup+='~';
   Result+=#10+Markup+' {.tmcode}'+#10+B+#10+Markup+#10+#10;
  end else Result+='#block(width: 100%, fill: rgb("#eeeeee"), inset: 8pt, breakable: true)[#set text(font: "DejaVu Sans Mono", size: 9pt, fill: black); #raw('+Quote(B)+', block: true)]'+#10+#10;
  Listing:=False; BlockLines.Clear; Continue
 end;
 if InBlock then begin
 if T='<<' then begin
 Markup:=CodeBlock(BlockLines,HiddenBlock,BlockSize); if Markup<>'' then begin FlushBlankLines; if Editable then Result+=#10; Result+=Markup end;
 BlockLines.Clear; InBlock:=False;
 end else begin
  if StartsStr('@include',T) or StartsStr('include ',T) then raise Exception.Create('Place @include "file.calc" outside >> and <<.');
  BlockLines.Add(T)
 end;
 Continue end;
 if (T<>'') and (T[1]='%') then Continue;
 if DocumentInclude(T,B) then begin
  FlushBlankLines; PreviousText:=False;
  Result+=#10+IncludeDocument(B,FileName)+#10; Continue
 end;
 if (T='>> code') or (T='>> source') then begin
  ExecuteListing:=T='>> code';
  FlushBlankLines; BlockStart:=I+1; Listing:=True; PreviousText:=False; Continue
 end;
 if (T='@sub') or (T='@nosub') then begin
  Engine.ShowSubstitution:=T='@sub';
  Continue
 end;
 if (T='@decimals') or StartsStr('@decimals ',T) or StartsStr('@decimals'+#9,T) then begin
  B:=Trim(Copy(T,10,MaxInt));
  if B='' then Engine.DecimalPlaces:=DefaultDecimals
  else if TryStrToInt(B,J) and (J>=0) and (J<=12) then Engine.DecimalPlaces:=J
  else raise Exception.Create('@decimals expects an integer from 0 to 12.');
  Continue
 end;
 if StartsStr('@check ',T) then begin
  B:=Trim(Copy(T,8,MaxInt)); Reference:=''; J:=Pos('%',B);
  if J>0 then begin Reference:=Trim(Copy(B,J+1,MaxInt)); B:=Trim(Copy(B,1,J-1)) end;
  J:=Pos(';',B); if J=0 then raise Exception.Create('Use @check demand ; resistance % reference');
  Demand:=Engine.Eval(Trim(Copy(B,1,J-1))); Resistance:=Engine.Eval(Trim(Copy(B,J+1,MaxInt)));
  RequireScalar(Demand); RequireScalar(Resistance); RequireReal(Demand); RequireReal(Resistance);
  AlignZeroDimensions(Demand,Resistance);
  if not Compatible(Demand,Resistance) then raise Exception.Create('Check requires matching units');
  if (Demand.V<0) or (Resistance.V<=0) then raise Exception.Create('Check requires demand >= 0 and resistance > 0');
  if Demand.V<=Resistance.V then CheckResult:='PASS' else CheckResult:='FAIL';
  B:=CheckResult+' | '+B+' | '+QuantityText(Demand)+' '+DimText(Demand)+' / '+QuantityText(Resistance)+' '+DimText(Resistance)+' | utilization = '+Num(Demand.V/Resistance.V);
  if Reference<>'' then B+=' | '+Reference;
  FlushBlankLines; PreviousText:=False;
  if Editable then Result+=#10+'**'+OfficeText(B)+'**'+#10+#10
  else Result+='#block(width: 100%, inset: 6pt, stroke: 0.6pt)[#strong[#text('+Quote(B)+')]]'+#10+#10;
  Continue
 end;
 if T='@symbology' then begin
  FlushBlankLines; PreviousText:=False; Result+=#10+SymbolMarker+#10+#10; Continue
 end;
 if ParseCalculationBlockStart(T,HiddenBlock,BlockSize) then begin
 if not HiddenBlock then PreviousText:=False;
 BlockStart:=I+1; InBlock:=True; Continue end;
 if StartsStr('>>',T) and EndsStr('<<',T) then begin
 PreviousText:=False; B:=Trim(Copy(T,3,Length(T)-4));
 BlockLines.Clear; BlockLines.Add(B); Markup:=CodeBlock(BlockLines); BlockLines.Clear;
 if Markup<>'' then begin FlushBlankLines; if Editable then Result+=#10; Result+=Markup end;
 Continue end;
 if T='' then begin PreviousText:=False; Inc(PendingBlank); Continue end;
 if T='@cover' then begin
 if Stack.Count<>1 then raise Exception.Create('@cover is only allowed in the main document.');
 if CoverRendered then raise Exception.Create('Only one @cover directive is allowed.');
 if Trim(Result)<>'' then raise Exception.Create('@cover must appear before visible document content.');
 PendingBlank:=0; if Editable then Result+=#10+OfficeCover(Metadata,FileName,Root,Assets,210+87*Ord(Landscape)-Settings.MarginLeft-Settings.MarginRight) else Result+=RenderCover(Metadata,FileName,Landscape,Settings); CoverRendered:=True; PreviousText:=False; Continue end;
 FlushBlankLines;
 if TryParseTable(Lines,I,Table) then begin
 try Result+=TableMarkup(Table,FileName); SkipToLine:=Table.EndLine finally Table.Free end;
 PreviousText:=False; Continue end;
 if ParseImageRow(T,Images) then begin
 ImageItems:=TStringList.Create;
 try
 for J:=0 to High(Images) do begin
 if Editable and (Length(Images)>1) then begin if not Images[J].HasWidth then Images[J].Width:='100%'; Images[J].Width:=OfficeImageWidth(Images[J].Width,(210+87*Ord(Landscape)-Settings.MarginLeft-Settings.MarginRight)/Length(Images)-3) end;
 ImageItems.Add(ImageMarkup(Images[J],FileName,Length(Images)>1));
 end;
 if ImageItems.Count=1 then begin
 Result+=AlignedImage(Images[0],ImageItems[0]) end else Result+=Columns(ImageItems,Editable);
 finally ImageItems.Free end;
 PreviousText:=False; Continue end;
 H:=0; while (H<Length(T)) and (T[H+1]='#') do Inc(H);
 if (H>0) and (H<=6) and (Length(T)>H) and (T[H+1]=' ') then
 begin PreviousText:=False; if Editable then Result+=#10+StringOfChar('#',H)+' '+Inline(Trim(Copy(T,H+1,MaxInt)),FileName)+#10+#10 else Result+='#heading(level: '+IntToStr(H)+')['+Inline(Trim(Copy(T,H+1,MaxInt)),FileName)+']'+#10+#10 end
 else if T='@line' then begin PreviousText:=False; if Editable then Result+=#10+'---'+#10+#10 else Result+='#line(length: 100%, stroke: 0.5pt + rgb("#9ba5af"))'+#10+#10 end
 else if T='@newpage' then begin PreviousText:=False; if Editable then Result+=#10+'::: {.tm-pagebreak}'+#10+':::'+#10+#10 else Result+='#pagebreak(weak: false)'+#10+#10 end
 else if T='@newline' then begin PreviousText:=False; if Editable then Result+=#10+'::: {.tm-blank}'+#10+':::'+#10+#10 else Result+='#v(1em, weak: false)'+#10+#10 end
 else if StartsStr('@summary ',T) then begin
 PreviousText:=False; if Editable then Result+=#10+'::: {.tm-toc title='+Quote(Trim(Copy(T,9,MaxInt)))+'}'+#10+':::'+#10+#10 else Result+='#outline(title: [#text('+Quote(Trim(Copy(T,9,MaxInt)))+')])'+#10+#10 end
 else if ((T='@summary') or (T='@contents')) then begin
 SummaryTitle:=ReportLabel(Language,rfContents);
 PreviousText:=False; if Editable then Result+=#10+'::: {.tm-toc title='+Quote(SummaryTitle)+'}'+#10+':::'+#10+#10 else Result+='#outline(title: ['+SummaryTitle+'])'+#10+#10 end
 else if StartsStr('- ',T) or StartsStr('* ',T) then begin PreviousText:=False; Result+='- '+Inline(Copy(T,3,MaxInt),FileName)+#10 end
 else begin
 J:=1; while (J<=Length(T)) and (T[J] in ['0'..'9']) do Inc(J);
 if (J>1) and (Copy(T,J,2)='. ') then begin PreviousText:=False; if Editable then Result+='1. '+Inline(Copy(T,J+2,MaxInt),FileName)+#10 else Result+='+ '+Inline(Copy(T,J+2,MaxInt),FileName)+#10 end
 else begin
 if PreviousText then begin if Editable then Result+='\'+#10 else Result+='#linebreak()'+#10 end;
 Result+=Inline(T,FileName,True)+#10; PreviousText:=True;
 end;
 end;
 except on E:Exception do begin
  if InBlock or Listing then SourceLine:=BlockStart+BlockErrorLine(E.Message,BlockLines.Count);
  raise Exception.CreateFmt('%s:%d: %s',[ExtractFileName(FileName),SourceLine+LineOffset,E.Message])
 end end;
 end;
 if InBlock or Listing then raise Exception.CreateFmt('%s:%d: block is missing <<',[ExtractFileName(FileName),BlockStart+LineOffset]);
 finally BlockLines.Free; Lines.Free; Stack.Delete(Stack.Count-1) end;
end;
function CompileDocument(const Source,FileName:string; ShowValues:Boolean; Script:TOctaveScript; const VariableName:string=''; Value:PExportQuantity=nil):string;
var D:TDocument; Metadata:TDocumentMetadata; Body,Header,TitleBlock,PageSettings,RenderedBody,VectorPreamble:string;
begin
 D:=TDocument.Create; D.Script:=Script; D.Engine:=TCalcEngine.Create; if Assigned(Script) then D.Engine.OnConversion:=@Script.Conversion; D.Engine.ShowSubstitution:=ShowValues; D.ProgramContext:=TCalcProgram.Create(D.Engine); D.Stack:=TStringList.Create;
 D.Root:=IncludeTrailingPathDelimiter(ExtractFilePath(ExpandFileName(FileName))); D.Count:=0;
 try
 D.DefaultDecimals:=ReadDecimalPlaces(Source); D.Engine.DecimalPlaces:=D.DefaultDecimals; D.Engine.SMathZeroCompatibility:=ReadSMathZeroCompatibility(Source);
 ReadMetadata(Source,Metadata,Body,Header); if RenderLanguage<>'' then Metadata.Language:=RenderLanguage; D.Settings:=ReadDocumentOptions(Source); D.Language:=Metadata.Language; TitleBlock:='';
 if Metadata.Title<>'' then TitleBlock+='#block(above: 0pt, below: 8pt)[#text(size: 24pt, weight: "bold", '+Quote(Metadata.Title)+')]'+#10;
 if Metadata.Subtitle<>'' then TitleBlock+='#block(below: 10pt)[#text(size: 14pt, fill: rgb("#526070"), '+Quote(Metadata.Subtitle)+')]'+#10;
 if Metadata.Author<>'' then TitleBlock+='#block(below: 4pt)[#text(size: 10pt, '+Quote(Metadata.Author)+')]'+#10;
 if Metadata.Date<>'' then TitleBlock+='#block(below: 14pt)[#text(size: 10pt, '+Quote(Metadata.Date)+')]'+#10;
 if Metadata.CoverPage then TitleBlock:='';
 D.Landscape:=ReadPageOrientation(Source)='landscape';
 RenderedBody:=D.ResolveSymbols(D.Render(Source,ExpandFileName(FileName))); VectorPreamble:='';
 if (Pos('#tm-vector(',RenderedBody)>0) or (Pos('#tm-column-vector(',RenderedBody)>0) or (Pos('#tm-matrix(',RenderedBody)>0) then VectorPreamble:=VectorLayoutPreamble;

 PageSettings:=''; if D.Landscape then PageSettings:=', flipped: true';
 Result:='#set document(title: '+Quote(Metadata.Title)+', author: '+Quote(Metadata.Author)+')'+#10+
 '#set page(paper: "a4", margin: 20mm, numbering: "1"'+PageSettings+')'+#10+
 '#set text(font: "DejaVu Sans", size: 10pt, lang: '+Quote(Metadata.Language)+')'+#10+
 '#show link: it => text(fill: rgb("#0057b8"), style: "italic", underline(it))'+#10+
 '#show math.equation.where(block: true): set align(left)'+#10+
 '#show math.equation.where(block: true): set block(breakable: true)'+#10+
 '#set heading(numbering: "1.1")'+#10+
 '#show heading.where(level: 1): set text(size: 18pt)'+#10+
 '#show heading.where(level: 2): set text(size: 14pt)'+#10+
 '#show heading.where(level: 3): set text(size: 11pt)'+#10+
 '#set par(justify: false, leading: 0.65em)'+#10+AppearancePreamble(D.Settings,FileName,VectorPreamble<>'',D.Landscape)+VectorPreamble+TitleBlock;
 if not D.Settings.SummaryNumber then Result+='#set heading(numbering: none)'+#10
 else if D.Settings.SummaryStart>1 then Result+='#counter(heading).update('+IntToStr(D.Settings.SummaryStart-1)+')'+#10;
 Result+=RenderedBody;
 if Assigned(Value) then begin if not D.Engine.HasVariable(VariableName) then raise Exception.Create('Unknown variable: '+VariableName); Value^:=D.Engine.Eval(VariableName) end;
 finally D.Stack.Free; D.ProgramContext.Free; D.Engine.Free; D.Free end;
end;
function BuildDocument(const Source,FileName:string; ShowValues:Boolean):string;
begin Result:=CompileDocument(Source,FileName,ShowValues,nil) end;
procedure ExportDocumentCSV(const Source,FileName,VariableName,Destination:string);
var Q:TQuantity; Sep:Char;
begin
 CompileDocument(Source,FileName,False,nil,VariableName,@Q);
 Sep:=','; if LowerCase(ExtractFileExt(Destination))='.tsv' then Sep:=#9;
 SaveDelimited(Destination,Q,Sep)
end;
procedure ExportOctave(const Source,FileName,Destination:string);
var Script:TOctaveScript;
begin
 Script:=TOctaveScript.Create;
 try CompileDocument(Source,FileName,False,Script); Script.Save(Destination) finally Script.Free end;
end;
function BuildEditableDocument(const Source,FileName,Assets:string; ShowValues:Boolean):string;
var D:TDocument; M:TDocumentMetadata; Body,Header,TitleBlock:string;
begin
 D:=TDocument.Create; D.Editable:=True; D.Assets:=Assets; ForceDirectories(Assets);
 D.Engine:=TCalcEngine.Create; D.Engine.ShowSubstitution:=ShowValues;
 D.ProgramContext:=TCalcProgram.Create(D.Engine); D.Stack:=TStringList.Create;
 D.Root:=IncludeTrailingPathDelimiter(ExtractFilePath(ExpandFileName(FileName)));
 try
 D.DefaultDecimals:=ReadDecimalPlaces(Source); D.Engine.DecimalPlaces:=D.DefaultDecimals; D.Engine.SMathZeroCompatibility:=ReadSMathZeroCompatibility(Source);
 ReadMetadata(Source,M,Body,Header); if RenderLanguage<>'' then M.Language:=RenderLanguage; D.Settings:=ReadDocumentOptions(Source); D.Language:=M.Language;
 D.Landscape:=ReadPageOrientation(Source)='landscape'; TitleBlock:='';
 if not M.CoverPage then begin
 if M.Title<>'' then TitleBlock+='::: {custom-style="Title"}'+#10+OfficeText(M.Title)+#10+':::'+#10+#10;
 if M.Subtitle<>'' then TitleBlock+='::: {custom-style="Subtitle"}'+#10+OfficeText(M.Subtitle)+#10+':::'+#10+#10;
 if M.Author<>'' then TitleBlock+=OfficeText(M.Author)+#10+#10;
 if M.Date<>'' then TitleBlock+=OfficeText(M.Date)+#10+#10;
 end;
 Result:=TitleBlock+D.ResolveSymbols(D.Render(Source,ExpandFileName(FileName)));
 finally D.Stack.Free; D.ProgramContext.Free; D.Engine.Free; D.Free end;
end;
end.
