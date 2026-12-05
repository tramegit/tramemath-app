program TestLayoutFeatures;
{$mode objfpc}{$H+}
uses Classes,SysUtils,TableSyntax,CalcDoc,CalcCore,CalcProgram,ImageSyntax;
var T,U:TMarkdownTable; L,C,Output:TStringList; E:TCalcEngine; P:TCalcProgram;
 D,S:string; N:Integer; Images:TImageReferences;
procedure Check(OK:Boolean; const Name:string);
begin Inc(N); if not OK then raise Exception.Create(Name) end;
procedure Reject(const Source,Expected:string);
var MessageText:string;
begin
 MessageText:=''; try BuildDocument(Source,ExpandFileName('layout.calc')) except on X:Exception do MessageText:=X.Message end;
 Check(Pos(Expected,MessageText)>0,'expected '+Expected+'; got '+MessageText);
end;
begin
 L:=TStringList.Create; C:=TStringList.Create; E:=TCalcEngine.Create; P:=TCalcProgram.Create(E); T:=nil; U:=nil;
 try
 L.Text:='| Item | Value |'+#10+'| :--- | ---: |'+#10+'| A\|B | >> 2m*2m %m^2% << |'+#10+'| **Bold** | 5 |'+#10+': Design data'+#10+'{fixed-rows=1 fixed-cols=1}';
 Check(TryParseTable(L,0,T),'parse Markdown table'); Check(T.Rows.Count=3,'row count'); Check(T.ColumnCount=2,'column count');
 Check((T.Cell(1,0)='A|B') and (T.Caption='Design data'),'escaped pipe and caption');
 Check((T.FixedCols=1) and (T.Alignments[1]='right'),'fixed columns and alignment');
 C.Text:=T.Markdown; Check(TryParseTable(C,0,U),'round trip'); Check(U.Cell(1,0)=T.Cell(1,0),'escaped cell round trip');
 Check(U.EndLine=C.Count-1,'options included in replacement range'); FreeAndNil(U);
 U:=FindNearbyTable(L,3); Check((U<>nil) and (U.StartLine=0),'near cursor'); FreeAndNil(U);
 U:=FindNearbyTable(L,100); Check(U=nil,'distant cursor creates a new table');
 S:=T.Markdown; D:=BuildDocument(S,ExpandFileName('layout.calc'));
 Check(Pos('#table(columns:',D)>0,'table rendered'); Check(Pos('table.header(',D)>0,'repeated header rows');
 Check(Pos('Design data',D)>0,'table description rendered'); Check(Pos('$4 thin',D)>0,'table cell inline math and units');
 Check(Pos('#strong[#text("Bold")]',D)>0,'Markdown inside cells');
 T.Resize(5,3); Check(T.Cell(1,0)='A|B','resize preserves data'); T.Resize(2,1); Check(T.ColumnCount=1,'shrink dimensions');
 L.Text:='>> hidden'+#10+S+#10+'<<'; U:=FindNearbyTable(L,3); Check(U=nil,'do not edit table syntax inside math');
 Check(not TableInsertionAllowed(L,3),'table insertion is blocked inside calculations');
 L.Text:='---'+#10+'title: Test'+#10+'---'+#10+'Text'; Check(not TableInsertionAllowed(L,1) and TableInsertionAllowed(L,3),'metadata is protected; prose accepts tables');
 Check(ParseMarkdownRow('A | `x|y` | >> 1|0 <<',C) and (C.Count=3),'literal and logical pipes within cells');
 Check(ParseImageRow('![First](a.png) | ![Second](b.png){width=50%} | ![Third](c.png)',Images),'three images on one row');
 Check((Length(Images)=3) and Images[1].HasWidth and not Images[0].HasWidth,'explicit image width flags');
 D:=BuildDocument('![First](a.png) | ![Second](b.png)',ExpandFileName('layout.calc'));
 Check(Pos('#grid(columns: (1fr,1fr,)',D)>0,'parallel image columns');
 Check((Pos('First',D)>0) and (Pos('Second',D)>0),'image captions visible');
 D:=BuildDocument('![Only](a.png){width=40%}',ExpandFileName('layout.calc'));
 Check((Pos('width: 40%',D)>0) and (Pos('Only',D)>0),'single image width and caption');
 D:=BuildDocument('Before'+#10+#10+#10+'After',ExpandFileName('layout.calc'));
 Check(Pos('#v(1em, weak: false)'+#10+#10+'#v(1em, weak: false)',D)>0,'successive blank lines reserve space');
 D:=BuildDocument(#10+#10+'@cover',ExpandFileName('layout.calc')); Check(Pos('#page(numbering: none',D)>0,'leading blanks do not precede cover');
 L.Text:='a=2 %m% First |'+#10+'b=a*2 %m% Second |'+#10+'c=b*2 %m% Third'; Output:=P.Execute(L);
 try Check((Output.Count=3) and (Pos(ParallelOutputPrefix,Output[0])=1) and (Pos(ParallelOutputPrefix,Output[1])=1),'parallel marks retained in program output') finally Output.Free end;
 D:=BuildDocument('>>'+#10+L.Text+'<<',ExpandFileName('layout.calc'));
 Check(Pos('#grid(columns: (1fr,1fr,1fr,)',D)>0,'three calculations share a row');
 Check((Pos('First',D)>0) and (Pos('Second',D)>0) and (Pos('Third',D)>0),'parallel descriptions rendered');
 D:=BuildDocument('>>'+#10+'for i=1:2'+#10+'a=i |'+#10+'b=a*2'+#10+'endfor'+#10+'<<',ExpandFileName('layout.calc'));
 Check(Pos('#grid(columns: (1fr,1fr,)',D)>0,'parallel calculations inside loops');
 D:=BuildDocument('>> x=1|0 <<',ExpandFileName('layout.calc')); Check(Pos('#grid(',D)=0,'logical OR is not a layout marker');
 Reject('>>'+#10+'a=2 |'+#10+'<<','needs a following visible calculation');
 Reject('>>'+#10+'for i=1:2 |'+#10+'endfor'+#10+'<<','requires a visible calculation');
 Reject('| A | B |'+#10+'| --- | --- |'+#10+'| One |','expected 2');
 WriteLn(N,' Markdown tables, captions, spacing and parallel calculation checks passed');
 finally U.Free; T.Free; P.Free; E.Free; C.Free; L.Free end;
end.
