program TestPlotSettingsGUI;
{$mode objfpc}{$H+}
uses cthreads, Interfaces, Forms, Classes, SysUtils, Controls, Graphics, StdCtrls, ExtCtrls, SynEdit, MainForm, PlotSettingsDialog, PlotSyntax;
type
 TRunner=class
  Window:TCalcForm; Timer,DialogTimer:TTimer; Started:QWord; Stage,Pass:Integer; Original,UpdatedSource:string;
  procedure Tick(Sender:TObject);
  procedure DialogTick(Sender:TObject);
 end;
var Runner:TRunner; Failed:Boolean=False; Checks:Integer;
procedure Check(Value:Boolean; const Name:string);
begin Inc(Checks); if not Value then raise Exception.Create('FAILED: '+Name) end;
procedure TRunner.DialogTick(Sender:TObject);
var I,J:Integer; D:TPlotSettingsDialog; Apply:TButton; B:TBitmap; PNG:TPortableNetworkGraphic;
begin
 for I:=0 to Screen.FormCount-1 do if Screen.Forms[I] is TPlotSettingsDialog then begin
 DialogTimer.Enabled:=False; D:=TPlotSettingsDialog(Screen.Forms[I]);
 Check(D.Caption='Plot Settings','English dialog title'); Check(D.GraphCombo.Items.Count=2,'two available graphs'); Check(D.SeriesCombo.Items.Count=2,'plot plus overlay');
 if Pass=1 then begin D.TitleEdit.Text:='Cancelled edit'; D.ModalResult:=mrCancel; Exit end;
 D.TitleEdit.Text:='Configured "first", 50%'; D.XLabelEdit.Text:='Depth [ m ]'; D.YLabelEdit.Text:='Moment [ kN.m ]'; D.GridCheck.Checked:=True;
 D.ColorCombo.ItemIndex:=D.ColorCombo.Items.IndexOf('black'); D.StyleCombo.ItemIndex:=D.StyleCombo.Items.IndexOf(':'); D.WidthEdit.Text:='2.5';
 D.SeriesCombo.ItemIndex:=1; D.SeriesCombo.OnChange(D.SeriesCombo);
 D.ColorCombo.ItemIndex:=D.ColorCombo.Items.IndexOf('magenta'); D.StyleCombo.ItemIndex:=D.StyleCombo.Items.IndexOf('-.'); D.WidthEdit.Text:='1';
 D.GraphCombo.ItemIndex:=1; D.GraphCombo.OnChange(D.GraphCombo); D.TitleEdit.Text:='Second edited';
 D.GraphCombo.ItemIndex:=0; D.GraphCombo.OnChange(D.GraphCombo); Check(D.TitleEdit.Text='Configured "first", 50%','edits retained across graph selection');
 Apply:=nil; for J:=0 to D.ControlCount-1 do if (D.Controls[J] is TButton) and (D.Controls[J].Caption='Apply') then Apply:=TButton(D.Controls[J]); Check(Apply<>nil,'Apply button');
 D.WidthEdit.Text:='0'; Apply.Click; Check(D.ModalResult=mrNone,'invalid width does not close dialog');
 D.WidthEdit.Text:='2.5'; D.SeriesCombo.ItemIndex:=1; D.SeriesCombo.OnChange(D.SeriesCombo); D.SeriesCombo.ItemIndex:=0; D.SeriesCombo.OnChange(D.SeriesCombo);
 Check(D.DataEdit.ReadOnly,'data expressions preserved');
 D.Invalidate; Application.ProcessMessages; D.Repaint; B:=D.GetFormImage; PNG:=TPortableNetworkGraphic.Create;
 try PNG.Assign(B); PNG.SaveToFile('/tmp/tramemath-plot-settings-dialog.png') finally PNG.Free; B.Free end;
 Apply.Click; Exit;
 end;
end;
procedure TRunner.Tick(Sender:TObject);
var Editor:TSynEdit; Settings,SaveButton,CloseButton:TDarkCommand; Ready:Boolean; L:TStringList; Model:TPlotSource; G:TPlotSettings; Item:TPlotSeriesSettings;
 B:TBitmap; PNG:TPortableNetworkGraphic;
 procedure Visit(C:TControl);
 var I:Integer;
 begin
 if C is TSynEdit then Editor:=TSynEdit(C);
 if (C is TLabel) and (Pos('Preview updated',C.Caption)=1) then Ready:=True;
 if C is TDarkCommand then case C.Caption of 'Plot Settings':Settings:=TDarkCommand(C); 'Save':SaveButton:=TDarkCommand(C); 'Close':CloseButton:=TDarkCommand(C) end;
 if C is TWinControl then for I:=0 to TWinControl(C).ControlCount-1 do Visit(TWinControl(C).Controls[I]);
 end;
begin
 try
 if GetTickCount64-Started>40000 then raise Exception.Create('Plot settings GUI timed out');
 Ready:=False; Editor:=nil; Settings:=nil; SaveButton:=nil; CloseButton:=nil; Visit(Window); if not Ready then Exit; Timer.Enabled:=False;
 Check((Settings<>nil) and (Editor<>nil),'settings button available');
 if Stage=0 then begin
 Original:=Editor.Text; Editor.CaretXY:=Point(1,Editor.Lines.IndexOf('plot(x,y,"b-");')+1);
 Pass:=1; DialogTimer.Enabled:=True; Settings.Click; Check(Editor.Text=Original,'Cancel preserves source');
 Pass:=2; DialogTimer.Enabled:=True; Settings.Click; UpdatedSource:=Editor.Text; Check(UpdatedSource<>Original,'Apply updates source');
 Model:=TPlotSource.Create(Editor.Lines);
 try
 G:=TPlotSettings(Model.Graphs[0]); Item:=TPlotSeriesSettings(G.Series[0]);
 Check(G.TitleText='Configured "first", 50%','title persisted'); Check(G.Grid,'grid persisted'); Check(G.XLabel='Depth [ m ]','x label persisted'); Check(G.YLabel='Moment [ kN.m ]','y label persisted');
 Check((Item.Color='black') and (Item.Style=':') and (Item.Width='2.5'),'main series style');
 Item:=TPlotSeriesSettings(G.Series[1]); Check((Item.Color='magenta') and (Item.Style='-.') and (Item.Width='1'),'overlay style');
 Check(Pos('[1 1]',Item.OtherOptions)>0,'overlay data unchanged'); Check(TPlotSettings(Model.Graphs[1]).TitleText='Second edited','second graph edit retained'); Check(not TPlotSettings(Model.Graphs[1]).Grid,'second graph grid unaffected');
 finally Model.Free end;
 Editor.Undo; Check(Editor.Text=Original,'one Undo restores original source'); Editor.Redo; Check(Editor.Text=UpdatedSource,'Redo restores settings');
 SaveButton.Click; L:=TStringList.Create;
 try L.LoadFromFile(IncludeTrailingPathDelimiter(ParamStr(1))+'a.calc'); Check(L.Text=UpdatedSource,'settings saved in calculation file') finally L.Free end;
 Stage:=1; Timer.Enabled:=True;
 end else begin
 Window.Invalidate; Application.ProcessMessages; Window.Repaint; B:=Window.GetFormImage; PNG:=TPortableNetworkGraphic.Create;
 try PNG.Assign(B); PNG.SaveToFile('/tmp/tramemath-plot-settings-ui.png') finally PNG.Free; B.Free end;
 WriteLn(Checks,' plot settings GUI checks passed: cancel/apply, multiple graphs and series, width validation, preserved data, undo/redo, save and Typst preview.'); CloseButton.Click;
 end;
 except on E:Exception do begin Timer.Enabled:=False; WriteLn(StdErr,E.Message); Failed:=True; Application.Terminate end end;
end;
var Fixture:TStringList;
begin
 if (ParamCount<>1) or (Copy(ExpandFileName(ParamStr(1)),1,5)<>'/tmp/') then Halt(2);
 ForceDirectories(ParamStr(1)); Fixture:=TStringList.Create;
 try
 Fixture.Text:='---'+LineEnding+'title: Symbols and plot settings'+LineEnding+'---'+LineEnding+'# Calculation'+LineEnding+'>>'+LineEnding+'A_min=2 %m^2%Area'+LineEnding+'F_1=10 %kN%Force'+LineEnding+'sigma_adm=F_1/A_min %kPa%Stress'+LineEnding+'theta=30 %Angle'+LineEnding+'x=linspace(0,2,21);'+LineEnding+'y=x.^2;'+LineEnding+'plot(x,y,"b-");'+LineEnding+'grid off;'+LineEnding+'line("xdata",[1 1],"ydata",[0 4],"color","red");'+LineEnding+'title("First");'+LineEnding+'plot(x,y,"g--");'+LineEnding+'title("Second");'+LineEnding+'<<'+LineEnding;
 Fixture.SaveToFile(IncludeTrailingPathDelimiter(ParamStr(1))+'a.calc');
 finally Fixture.Free end;
 Application.Initialize; Runner:=TRunner.Create; Application.CreateForm(TCalcForm,Runner.Window); Runner.Window.Show;
 Runner.Timer:=TTimer.Create(nil); Runner.Timer.Interval:=200; Runner.Timer.OnTimer:=@Runner.Tick;
 Runner.DialogTimer:=TTimer.Create(nil); Runner.DialogTimer.Interval:=100; Runner.DialogTimer.Enabled:=False; Runner.DialogTimer.OnTimer:=@Runner.DialogTick;
 Runner.Started:=GetTickCount64; Application.Run; Runner.Timer.Free; Runner.DialogTimer.Free; Runner.Free; if Failed then Halt(1);
end.
