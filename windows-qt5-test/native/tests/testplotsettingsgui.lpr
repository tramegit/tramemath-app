program TestPlotSettingsGUI;
{$mode objfpc}{$H+}
uses cthreads,Interfaces,Forms,Controls,Classes,SysUtils,StdCtrls,ExtCtrls,Graphics,Grids,
 MainForm,DarkControls,SynEdit,PlotEditorDialog,PlotDataDialog,CalcDoc,PlotWorkspace,CalcCore;
type TRunner=class
 Window:TCalcForm; MainTimer,DialogTimer,DataTimer:TTimer; Started:QWord; Stage:Integer; Editor:TSynEdit; PlotButton:TDarkCommand;
 Original,FirstApplied,SecondApplied:string;
 procedure DriveData(Sender:TObject);
 procedure Visit(C:TControl); procedure Tick(Sender:TObject); procedure DriveDialog(Sender:TObject);
 end;
var R:TRunner; L:TStringList; Root:string; Failed:Boolean;
procedure Check(B:Boolean; const Msg:string);
begin if not B then raise Exception.Create(Msg) end;
procedure TRunner.Visit(C:TControl);
var I:Integer;
begin
 if C is TSynEdit then Editor:=TSynEdit(C);
 if (C is TDarkCommand) and (C.Caption='Plot Editor') then PlotButton:=TDarkCommand(C);
 if C is TWinControl then for I:=0 to TWinControl(C).ControlCount-1 do Visit(TWinControl(C).Controls[I]);
end;
procedure TRunner.Tick(Sender:TObject);
begin
 if Stage<>0 then Exit;
 try
 Visit(Window); Check((Editor<>nil) and (PlotButton<>nil),'Main Plot Editor button missing'); Original:=Editor.Text;
 TCheckBox(Window.FindComponent('AutomaticCalculation')).Checked:=False;
 Editor.LogicalCaretXY:=Point(1,Editor.Lines.Count-1); Stage:=1; DialogTimer.Enabled:=True; MainTimer.Enabled:=False; PlotButton.Click;
 Check(Stage=7,'Dialog test did not finish; stage='+IntToStr(Stage)); Check(Editor.Text=SecondApplied,'Cancel changed the last applied worksheet');
 DialogTimer.Enabled:=False; WriteLn('Main Plot Editor GUI passed: new vector grid, units/descriptions, source insertion, parameter function rebinding, Apply, single-step Undo/Redo, and Cancel.'); Application.Terminate;
 except on E:Exception do begin Failed:=True; WriteLn(StdErr,E.Message); Application.Terminate end end;
end;
procedure TRunner.DriveData(Sender:TObject);
var D:TPlotDataDialog; I:Integer; G:TStringGrid;
begin
 if Stage<>2 then Exit; D:=nil;
 for I:=0 to Screen.FormCount-1 do if Screen.Forms[I] is TPlotDataDialog then D:=TPlotDataDialog(Screen.Forms[I]);
 if D=nil then Exit;
 TEdit(D.FindComponent('DataName')).Text:='new_forces'; TEdit(D.FindComponent('DataUnit')).Text:='kN'; TEdit(D.FindComponent('DataDescription')).Text:='Grid data description';
 G:=TStringGrid(D.FindComponent('DataGrid')); G.Cells[1,1]:='2'; G.Cells[2,1]:='3'; G.Cells[3,1]:='4'; Stage:=3;
 for I:=0 to D.ComponentCount-1 do if (D.Components[I] is TButton) and (TButton(D.Components[I]).Name='DataAccept') then TButton(D.Components[I]).Click;
end;
procedure TRunner.DriveDialog(Sender:TObject);
var D:TPlotEditorDialog; DataDialog:TPlotDataDialog; A,B:TButton; I:Integer; Grid:TStringGrid; Commands,Rendered:string; Context:IPlotContext; Value:TQuantity;
 procedure Field(const Name,Value:string);
 begin TEdit(D.FindComponent(Name)).Text:=Value end;
begin
 try
 if GetTickCount64-Started>60000 then raise Exception.Create('Main plot dialog timed out');
 D:=nil; DataDialog:=nil;
 for I:=0 to Screen.FormCount-1 do begin if Screen.Forms[I] is TPlotEditorDialog then D:=TPlotEditorDialog(Screen.Forms[I]); if Screen.Forms[I] is TPlotDataDialog then DataDialog:=TPlotDataDialog(Screen.Forms[I]) end;
 if D=nil then Exit;
 if (Stage=2) and (DataDialog<>nil) then begin
 TEdit(DataDialog.FindComponent('DataName')).Text:='new_forces'; TEdit(DataDialog.FindComponent('DataUnit')).Text:='kN'; TEdit(DataDialog.FindComponent('DataDescription')).Text:='Grid data description';
 Grid:=TStringGrid(DataDialog.FindComponent('DataGrid')); Grid.Cells[1,1]:='2'; Grid.Cells[2,1]:='3'; Grid.Cells[3,1]:='4';
 Stage:=3; for I:=0 to DataDialog.ComponentCount-1 do if (DataDialog.Components[I] is TButton) and (TButton(DataDialog.Components[I]).Name='DataAccept') then TButton(DataDialog.Components[I]).Click; Exit;
 end;
 A:=TButton(D.FindComponent('ApplyPlot'));  if (A=nil) or not A.Enabled then begin if TLabel(D.FindComponent('PlotStatus')).Font.Color=clMaroon then raise Exception.Create(TLabel(D.FindComponent('PlotStatus')).Caption); Exit end;
 Check((A.Left>=0) and (A.Left+A.Width<=A.Parent.ClientWidth),'Apply button outside dialog');
 case Stage of
 1:begin Stage:=2; for I:=0 to D.ComponentCount-1 do if (D.Components[I] is TButton) and (TButton(D.Components[I]).Caption='New Data') then begin TButton(D.Components[I]).Click; Break end end;
 3:begin Field('PlotArguments','x, new_forces'); Field('PlotTitle','Grid verification'); Stage:=4 end;
 4:begin
 A.Click; FirstApplied:=Editor.Text; Check(Pos('Grid data description',FirstApplied)>0,'Grid description not saved'); Check(Pos('kN',FirstApplied)>0,'Grid units not saved');
 Editor.Undo; Check(Editor.Text=Original,'Apply is not one Undo operation'); Editor.Redo; Check(Editor.Text=FirstApplied,'Redo failed');
 Field('PlotParameterName','k'); Field('PlotParameterMin','0'); Field('PlotParameterMax','5'); Field('PlotParameterStep','0.5'); Field('PlotParameterValue','3');
 for I:=0 to D.ComponentCount-1 do if (D.Components[I] is TButton) and (TButton(D.Components[I]).Caption='Add / Update Parameter') then TButton(D.Components[I]).Click;
 TComboBox(D.FindComponent('PlotType')).ItemIndex:=13; TComboBox(D.FindComponent('PlotType')).OnChange(D.FindComponent('PlotType')); Field('PlotArguments','f, [0 2]'); Stage:=5;
 end;
 5:begin
 Commands:=TMemo(D.FindComponent('PlotCommands')).Text; Check(Pos('% @plot-function: f',Commands)>0,'Function was not rebound to slider values');
 A.Click; SecondApplied:=Editor.Text; Check(Pos('% @plot-parameter: k',SecondApplied)>0,'Parameter configuration not saved');
 Context:=TPlotContext.Create(SecondApplied,SecondApplied,Root+'/a.calc',nil); Value:=Context.Engine.Eval('f(2)'); Check(Abs(Value.V-6)<1e-10,'Saved graph does not use k=3'); Context:=nil;
 Editor.Undo; Check(Editor.Text=FirstApplied,'Second Apply is not one Undo operation'); Editor.Redo; Check(Editor.Text=SecondApplied,'Second Redo failed');
 Field('PlotTitle','Discard this title'); Stage:=7; D.ModalResult:=mrCancel;
 end;
 end;
 except on E:Exception do begin Failed:=True; DialogTimer.Enabled:=False; WriteLn(StdErr,E.Message); if D<>nil then D.ModalResult:=mrCancel; Application.Terminate end end;
end;
begin
 Root:=ExpandFileName(ParamStr(1)); if Copy(Root,1,5)<>'/tmp/' then Halt(2); ForceDirectories(Root);
 L:=TStringList.Create; try L.Text:='>> hidden'+#10+'x=[0 1 2];'+#10+'k=2;'+#10+'f=@(t) k*t;'+#10+'<<'+#10+'>>'+#10+'plot(x,x);'+#10+'<<'+#10+'Text below'+#10; L.SaveToFile(Root+'/a.calc') finally L.Free end;
 Application.Initialize; R:=TRunner.Create; Application.CreateForm(TCalcForm,R.Window); R.Window.Show; R.Started:=GetTickCount64;
 R.MainTimer:=TTimer.Create(nil); R.MainTimer.Interval:=100; R.MainTimer.OnTimer:=@R.Tick;
 R.DialogTimer:=TTimer.Create(nil); R.DialogTimer.Enabled:=False; R.DialogTimer.Interval:=150; R.DialogTimer.OnTimer:=@R.DriveDialog;
 R.DataTimer:=TTimer.Create(nil); R.DataTimer.Interval:=100; R.DataTimer.OnTimer:=@R.DriveData;
 Application.Run; R.DataTimer.Free; R.MainTimer.Free; R.DialogTimer.Free; R.Window.Free; R.Free; if Failed then Halt(1);
end.
