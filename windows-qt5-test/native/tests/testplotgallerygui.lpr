program TestPlotGalleryGUI;
{$mode objfpc}{$H+}
uses cthreads,Interfaces,Forms,Classes,SysUtils,Controls,StdCtrls,ExtCtrls,ComCtrls,Graphics,StrUtils,
 CalcCore,CalcProgram,CalcPlot,PlotWorkspace,PlotEditModel,PlotEditorDialog;
type
 TRunner=class
  D:TPlotEditorDialog; Timer:TTimer; Original,Path,Saved,FirstSave,Expected,EditName,EditedLine:string;
  Gallery:TPlotEditModel; Index,Phase,Checks:Integer; Started:QWord; Failures:TStringList;
  procedure Tick(Sender:TObject); procedure Applied(Sender:TObject); procedure Unexpected(Sender:TObject; E:Exception);
  procedure OpenNext; procedure Check(B:Boolean; const MessageText:string);
  function Render(const Script:string):string; function OriginalScript:string; procedure EditCurrent;
 end;
var R:TRunner; Failed:Boolean;
procedure TRunner.Check(B:Boolean; const MessageText:string);
begin Inc(Checks); if not B then raise Exception.Create(MessageText) end;
function TRunner.OriginalScript:string;
var G:TEditorGraph; I:Integer;
begin
 G:=TEditorGraph(Gallery.Graphs[Index]); Result:='figure;'+LineEnding+'hold on;'+LineEnding;
 for I:=0 to G.Owned.Count-1 do if (EditedLine<>'') and (StrToInt(G.Owned[I])=TEditorSeries(G.Series[0]).Line) then Result+=EditedLine+LineEnding else Result+=Gallery.Lines[StrToInt(G.Owned[I])]+LineEnding;
 Result+='hold off;'+LineEnding;
end;
function TRunner.Render(const Script:string):string;
var Context:IPlotContext; Engine:TCalcEngine; P:TCalcProgram; L,O:TStringList; I:Integer;
begin
 Context:=TPlotContext.Create(Original,Gallery.Prefix(Index),Path,nil); Engine:=TCalcEngine.Create; P:=nil; L:=TStringList.Create; O:=nil;
 try
 Engine.CopyContextFrom(Context.Engine); P:=TCalcProgram.Create(Engine); P.RegisterDocumentFunctions(Original); Context.BindFunctions(Engine);
 L.Text:=Script; O:=P.Execute(L); Result:='';
 for I:=0 to O.Count-1 do if StartsStr(PlotOutputPrefix,O[I]) then Result:=Copy(O[I],Length(PlotOutputPrefix)+1,MaxInt);
 Check(Result<>'','No SVG was produced');
 finally O.Free; L.Free; P.Free; Engine.Free; Context:=nil end;
end;
procedure TRunner.OpenNext;
var G:TEditorGraph; L:TStringList;
begin
 if Index>=Gallery.Graphs.Count then begin
 Timer.Enabled:=False;
 WriteLn('Gallery: ',Gallery.Graphs.Count,' graphs, ',Checks,' checks, ',Failures.Count,' failures.');
 if Failures.Count>0 then begin WriteLn(Failures.Text); Failed:=True end;
 with TStringList.Create do try LoadFromFile(Path); Check(Text=Original,'The gallery source file was modified by the test') finally Free end;
 D.Close; Application.Terminate; Exit;
 end;
 Started:=GetTickCount64; Phase:=0; EditedLine:=''; Saved:=''; G:=TEditorGraph(Gallery.Graphs[Index]);
 try
 Expected:=Render(OriginalScript); L:=TStringList.Create;
 try L.Text:=Expected; L.SaveToFile('/tmp/tramemath-gallery-check/'+IntToStr(Index+1)+'-expected.svg') finally L.Free end;
 D.LoadDocument(Original,Path,TEditorSeries(G.Series[0]).Line);
 except on E:Exception do begin Failures.Add(IntToStr(Index+1)+' '+G.TitleText+': '+E.Message); Inc(Index); OpenNext end end;
end;
procedure TRunner.EditCurrent;
var G:TEditorGraph; S:TEditorSeries; C:TEdit; Line:string;
begin
 G:=TEditorGraph(Gallery.Graphs[Index]); S:=TEditorSeries(G.Series[0]);
 Line:=Trim(Gallery.Lines[S.Line]); if EndsStr(';',Line) then Delete(Line,Length(Line),1); Delete(Line,Length(Line),1);
 if S.Kind='scatter' then begin C:=TEdit(D.FindComponent('PlotMarkerSize')); C.Text:='10'; EditName:='marker size'; EditedLine:='scatter(x,y,100,"red");' end
 else if S.Kind='hist' then begin C:=TEdit(D.FindComponent('PlotCount')); C.Text:='9'; EditName:='histogram bins'; EditedLine:='hist(samples,9);' end
 else if TEdit(D.FindComponent('PlotLineWidth')).Enabled then begin C:=TEdit(D.FindComponent('PlotLineWidth')); C.Text:='2.25'; EditName:='line width'; EditedLine:=Line+', "linewidth",2.25);' end
 else begin C:=TEdit(D.FindComponent('PlotOpacity')); Check(C.Enabled,'No editable style found'); C.Text:='0.45'; EditName:='opacity'; EditedLine:=Line+', "facealpha",0.45);' end;
 C.OnChange(C); Expected:=Render(OriginalScript);
 with TStringList.Create do try Text:=Expected; SaveToFile('/tmp/tramemath-gallery-check/'+IntToStr(Index+1)+'-edited-expected.svg') finally Free end;
end;
procedure TRunner.Applied(Sender:TObject);
begin Saved:=D.UpdatedSource end;
procedure TRunner.Unexpected(Sender:TObject; E:Exception);
begin Failures.Add('Unhandled GUI exception: '+E.Message); Timer.Enabled:=False; Failed:=True; Application.Terminate end;
procedure TRunner.Tick(Sender:TObject);
var A:TButton; Status:TLabel; Actual:string; L:TStringList; M:TPlotEditModel; G:TEditorGraph; B:TBitmap; PNG:TPortableNetworkGraphic;
begin
 Timer.Enabled:=False;
 try
 G:=TEditorGraph(Gallery.Graphs[Index]);
 A:=TButton(D.FindComponent('ApplyPlot')); Status:=TLabel(D.FindComponent('PlotStatus'));
 if Status.Font.Color=clMaroon then raise Exception.Create(Status.Caption);
 if GetTickCount64-Started>=20000 then raise Exception.Create('Preview timed out');
 if not A.Enabled then begin Timer.Enabled:=True; Exit end;
 Actual:=Render(TMemo(D.FindComponent('PlotCommands')).Text);
 L:=TStringList.Create; try L.Text:=Actual; L.SaveToFile('/tmp/tramemath-gallery-check/'+IntToStr(Index+1)+'-phase-'+IntToStr(Phase)+'-actual.svg') finally L.Free end;
 Check(Actual=Expected,'Plot Editor changed the rendered SVG (phase '+IntToStr(Phase)+')');
 case Phase of
 0:begin A.Click; Check(Saved<>'','Apply did not update source'); FirstSave:=Saved; Phase:=1 end;
 1:begin
 M:=TPlotEditModel.Create(Saved,0);
 try Check(M.Graphs.Count=Gallery.Graphs.Count,'Apply changed the number of graphs') finally M.Free end;
 A.Click; Check(Saved=FirstSave,'Repeated Apply changed unchanged source'); Phase:=2;
 end;
 2:begin
 D.Repaint; B:=D.GetFormImage; PNG:=TPortableNetworkGraphic.Create;
 try PNG.Assign(B); PNG.SaveToFile('/tmp/tramemath-gallery-check/'+IntToStr(Index+1)+'-editor.png') finally PNG.Free; B.Free end;
 EditCurrent; Phase:=3;
 end;
 3:begin A.Click; Check(Saved<>'','Edited Apply failed'); FirstSave:=Saved; Phase:=4 end;
 4:begin
 A.Click; Check(Saved=FirstSave,'Repeated edited Apply changed unchanged source'); Phase:=5;
 end;
 5:begin
 L:=TStringList.Create;
 try L.Text:=Saved; L.SaveToFile('/tmp/tramemath-gallery-check/'+IntToStr(Index+1)+'-edited.calc') finally L.Free end;
 WriteLn('PASS ',Index+1,' ',G.TitleText,' — preview, Apply/reopen, repeat Apply, ',EditName); Inc(Index); OpenNext;
 end;
 end;
 except on E:Exception do begin Failures.Add(IntToStr(Index+1)+' '+G.TitleText+': '+E.Message); WriteLn('FAIL ',Failures[Failures.Count-1]); Inc(Index); OpenNext end end;
 if not Application.Terminated then Timer.Enabled:=True;
end;
begin
 Application.Initialize; ForceDirectories('/tmp/tramemath-gallery-check'); R:=TRunner.Create; R.Failures:=TStringList.Create;
 R.Path:=ExpandFileName(ExtractFilePath(ParamStr(0))+'../examples/32-plot-editor.calc');
 with TStringList.Create do try LoadFromFile(R.Path); R.Original:=Text finally Free end;
 R.Gallery:=TPlotEditModel.Create(R.Original,0); R.D:=TPlotEditorDialog.Create(nil); R.D.Width:=1370; R.D.Height:=850; R.D.OnApply:=@R.Applied;
 R.Timer:=TTimer.Create(nil); R.Timer.Enabled:=False; R.Timer.Interval:=100; R.Timer.OnTimer:=@R.Tick; Application.OnException:=@R.Unexpected;
 R.OpenNext; R.D.Show; R.Timer.Enabled:=True; Application.Run;
 R.Timer.Free; R.D.Free; R.Gallery.Free; R.Failures.Free; R.Free; if Failed then Halt(1);
end.
