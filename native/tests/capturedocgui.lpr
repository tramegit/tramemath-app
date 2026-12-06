program CaptureDocGUI;
{$mode objfpc}{$H+}
uses cthreads,Interfaces,Forms,Classes,SysUtils,Controls,StdCtrls,ExtCtrls,ComCtrls,Graphics,Grids,StrUtils,
 MainForm,PlotEditorDialog,PlotDataDialog,OptionsDialog,CalcMetadata,DocumentOptions,TableDialog,TableSyntax,AboutDialog,SynEdit;
type TCapture=class
 Main:TCalcForm; Timer:TTimer; Stage:Integer; Began:QWord; Dialog:TForm; Folder,SourceFile,SourceText:string;
 procedure Tick(Sender:TObject); procedure Shot(Form:TForm; const Name:string); procedure ShowOptions(const TabName:string);
 function MainReady(C:TControl):Boolean;
 end;
var R:TCapture; Failed:Boolean;
procedure TCapture.Shot(Form:TForm; const Name:string);
var B:TBitmap; P:TPortableNetworkGraphic;
begin Form.Repaint; B:=Form.GetFormImage; P:=TPortableNetworkGraphic.Create;
 try P.Assign(B); P.SaveToFile(Folder+'/'+Name+'.png') finally P.Free; B.Free end;
 WriteLn('Captured ',Name);
end;
function TCapture.MainReady(C:TControl):Boolean;
var I:Integer;
begin
 Result:=(C is TLabel) and StartsStr('Preview updated',C.Caption);
 if (not Result) and (C is TWinControl) then for I:=0 to TWinControl(C).ControlCount-1 do if MainReady(TWinControl(C).Controls[I]) then Exit(True);
end;
procedure TCapture.ShowOptions(const TabName:string);
var D:TOptionsDialog; M:TDocumentMetadata; Body,Header:string; I,J:Integer; Tabs:TPageControl;
begin
 D:=TOptionsDialog.Create(Main); D.DocumentDirectory:=ExtractFilePath(SourceFile); ReadMetadata(SourceText,M,Body,Header); D.LoadDocument(M); D.LoadOptions(ReadDocumentOptions(SourceText));
 for I:=0 to D.ComponentCount-1 do if D.Components[I] is TPageControl then begin Tabs:=TPageControl(D.Components[I]); for J:=0 to Tabs.PageCount-1 do if Tabs.Pages[J].Caption=TabName then Tabs.ActivePage:=Tabs.Pages[J] end;
 Dialog:=D; D.Show;
end;
procedure TCapture.Tick(Sender:TObject);
var D:TPlotDataDialog; P:TPlotEditorDialog; T:TMarkdownTable; L:TStringList; I:Integer; Name:string;
begin
 Timer.Enabled:=False;
 try
 if GetTickCount64-Began>90000 then raise Exception.Create('Screenshot capture timed out');
 case Stage of
 0:begin if not MainReady(Main) then begin Timer.Enabled:=True;Exit end; Shot(Main,'workspace'); ShowOptions('Document'); Inc(Stage) end;
 1,2,3,4,5,6:begin
 case Stage of 1:Name:='options-document';2:Name:='options-styles';3:Name:='options-page';4:Name:='options-fonts';5:Name:='options-header';6:Name:='options-footer' end;
 Shot(Dialog,Name); FreeAndNil(Dialog);
 case Stage of 1:ShowOptions('Styles');2:ShowOptions('Page');3:ShowOptions('Fonts');4:ShowOptions('Header');5:ShowOptions('Footer');6:begin
 T:=TMarkdownTable.Create; T.Resize(5,3); T.FixedRows:=1; T.FixedCols:=1; T.Caption:='Design input summary';
 T.SetCell(0,0,'Quantity'); T.SetCell(0,1,'Value'); T.SetCell(0,2,'Notes'); T.SetCell(1,0,'Span');T.SetCell(1,1,'6 m');T.SetCell(1,2,'Simply supported');
 T.SetCell(2,0,'Line load');T.SetCell(2,1,'12 kN/m');T.SetCell(2,2,'Service load');T.SetCell(3,0,'Moment');T.SetCell(3,1,'>> load*span^2/8 %kN*m% <<');T.SetCell(3,2,'Calculated');
 T.Widths[0]:='180';T.Widths[1]:='140';T.Widths[2]:='300'; Dialog:=TTableDialog.Create(Main); TTableDialog(Dialog).LoadTable(T); T.Free; Dialog.Show;
 end end; Inc(Stage);
 end;
 7:begin Shot(Dialog,'table-editor');FreeAndNil(Dialog);D:=TPlotDataDialog.Create(Main);TEdit(D.FindComponent('DataName')).Text:='loads';TEdit(D.FindComponent('DataUnit')).Text:='kN';TEdit(D.FindComponent('DataDescription')).Text:='Measured loads';
 with TStringGrid(D.FindComponent('DataGrid')) do begin Cells[1,1]:='10';Cells[2,1]:='16';Cells[3,1]:='20' end;
 Dialog:=D;D.Show;Inc(Stage) end;
 8:begin Shot(Dialog,'worksheet-data');FreeAndNil(Dialog);Dialog:=TAboutDialog.Create(Main);Dialog.Show;Inc(Stage) end;
 9:begin Shot(Dialog,'about');FreeAndNil(Dialog);P:=TPlotEditorDialog.Create(Main);L:=TStringList.Create;
 try L.LoadFromFile(ExtractFilePath(SourceFile)+'27-plot-editor-workshop.calc');for I:=0 to L.Count-1 do if StartsStr('plot(x,y',Trim(L[I])) then begin P.LoadDocument(L.Text,ExtractFilePath(SourceFile)+'27-plot-editor-workshop.calc',I);Break end finally L.Free end;
 Dialog:=P; P.Show;Inc(Stage) end;
 10:begin
 if not TButton(Dialog.FindComponent('ApplyPlot')).Enabled then begin if TLabel(Dialog.FindComponent('PlotStatus')).Font.Color=clMaroon then raise Exception.Create(TLabel(Dialog.FindComponent('PlotStatus')).Caption);Timer.Enabled:=True;Exit end;
 Shot(Dialog,'plot-editor');FreeAndNil(Dialog);Timer.Enabled:=False;Application.Terminate;Exit;
 end;
 end;
 except on E:Exception do begin Failed:=True;WriteLn(StdErr,E.Message);Application.Terminate end end;
 if not Application.Terminated then Timer.Enabled:=True;
end;
begin
 Application.Initialize;R:=TCapture.Create;R.Folder:=GetEnvironmentVariable('TRAMEMATH_DOC_SHOTS');ForceDirectories(R.Folder); R.SourceFile:=ExpandFileName(ParamStr(1));
 with TStringList.Create do try LoadFromFile(R.SourceFile);R.SourceText:=Text finally Free end;
 Application.CreateForm(TCalcForm,R.Main);R.Main.Width:=1560;R.Main.Height:=940;R.Main.Show;
 R.Timer:=TTimer.Create(nil);R.Timer.Interval:=400;R.Timer.OnTimer:=@R.Tick;R.Began:=GetTickCount64;Application.Run;
 R.Timer.Free;R.Dialog.Free;R.Main.Free;R.Free;if Failed then Halt(1);
end.
