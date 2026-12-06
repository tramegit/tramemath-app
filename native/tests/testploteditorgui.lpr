program TestPlotEditorGUI;
{$mode objfpc}{$H+}
uses cthreads,Interfaces,Forms,Controls,Classes,SysUtils,ExtCtrls,StdCtrls,ComCtrls,Graphics,Buttons,StrUtils,
 PlotEditorDialog,PlotDataDialog,PlotEditModel;
type TTestPlotEditor=class(TPlotEditorDialog)
 public AcceptColor,RejectPreview:Boolean;
 protected function ExecuteColorPicker(var SelectedColor:TColor):Boolean; override;
  procedure LoadPreviewImage(const Path:string); override;
 end;
 TRunner=class
 D:TTestPlotEditor; Timer:TTimer; Started:QWord; Stage,Applied,ValidationCase,PlotTypeCase:Integer; Saved:string; RejectApply:Boolean;
 procedure UnexpectedException(Sender:TObject; E:Exception);
 procedure LoadGalleryPlot(const Command:string);
 procedure Tick(Sender:TObject); procedure Apply(Sender:TObject);
 end;
var R:TRunner; Failed:Boolean=False; Source:string;
function TTestPlotEditor.ExecuteColorPicker(var SelectedColor:TColor):Boolean;
begin SelectedColor:=RGBToColor(17,34,51); if not AcceptColor then SelectedColor:=clRed; Result:=AcceptColor end;
procedure TTestPlotEditor.LoadPreviewImage(const Path:string);
begin if RejectPreview then raise EReadError.Create('Simulated unreadable preview image'); inherited LoadPreviewImage(Path) end;
procedure Check(B:Boolean; const Msg:string); forward;
procedure CheckApplicable(D:TPlotEditorDialog);
var Types:TComboBox; Styles,Markers,Locations:TPlotChoice; Data:TEdit; Legend:TCheckBox; I:Integer; K:string;
 procedure Enabled(const ComponentName:string; Expected:Boolean);
 begin Check(TControl(D.FindComponent(ComponentName)).Enabled=Expected,K+' applicability: '+ComponentName+' expected '+BoolToStr(Expected,True)+' for '+Data.Text) end;
begin
 Types:=TComboBox(D.FindComponent('PlotType')); Styles:=TPlotChoice(D.FindComponent('PlotLineStyle')); Markers:=TPlotChoice(D.FindComponent('PlotMarker')); Locations:=TPlotChoice(D.FindComponent('PlotLegendPosition')); Data:=TEdit(D.FindComponent('PlotArguments')); Legend:=TCheckBox(D.FindComponent('PlotShowLegend'));
 Check((Styles.Style=csDropDownList) and (Styles.Items.Count=5),'Line style dropdown choices');
 Check((Markers.Style=csDropDownList) and (Markers.Items.Count=12),'Marker dropdown choices');
 Check((Locations.Style=csDropDownList) and (Locations.Items.Count=4),'Legend dropdown choices');
 Data.Text:='x, Y(:,1)';
 for I:=0 to Types.Items.Count-1 do begin
 Types.ItemIndex:=I; Types.OnChange(Types); K:=Types.Text;
 Enabled('PlotLineStyle',not AnsiMatchStr(K,['scatter','imagesc','contour']));
 Enabled('PlotMarker',AnsiMatchStr(K,['plot','scatter','stem','stairs','errorbar','semilogx','semilogy','loglog','fplot','tmparametric','polar','line']));
 Enabled('PlotFillColor',AnsiMatchStr(K,['bar','barh','area','hist','fill']));
 Enabled('PickFillColor',AnsiMatchStr(K,['bar','barh','area','hist','fill']));
 Enabled('PlotOpacity',AnsiMatchStr(K,['bar','barh','area','hist','fill','imagesc']));
 Enabled('PlotCount',AnsiMatchStr(K,['hist','contour']));
 Enabled('PlotSamples',AnsiMatchStr(K,['fplot','tmparametric']));
 Enabled('PlotBarLayout',AnsiMatchStr(K,['bar','barh']));
 Enabled('PlotShowColorScale',AnsiMatchStr(K,['imagesc','contour']));
 Enabled('PlotEqualAxes',K<>'polar');
 Legend.Checked:=False; Enabled('PlotLegendPosition',False);
 Legend.Checked:=True; Enabled('PlotLegendPosition',K<>'imagesc');
 end;
 Types.ItemIndex:=0; Types.OnChange(Types); K:='plot';
 Markers.Value:='none'; Markers.OnChange(Markers); Enabled('PlotMarkerSize',False); Enabled('PickMarkerColor',False);
 Markers.Value:='x'; Markers.OnChange(Markers); Enabled('PlotMarkerSize',True); Enabled('PlotMarkerFill',False);
 Markers.Value:='d'; Markers.OnChange(Markers); Enabled('PlotMarkerFill',True);
 Styles.Value:='--'; Styles.OnChange(Styles); Locations.Value:='northwest'; Locations.OnChange(Locations);
 Data.Text:='fn, [0 1]'; Data.OnChange(Data); Enabled('PlotSamples',True); Enabled('PlotMatrixOrientation',False);
 Data.Text:='x, Y(:,1)'; Data.OnChange(Data); Enabled('PlotSamples',False); Enabled('PlotMatrixOrientation',True);
 // Ignored values must neither be serialized nor block valid plots.
 TEdit(D.FindComponent('PlotFillColor')).Text:='invalid inactive fill';
 TEdit(D.FindComponent('PlotSamples')).Text:='invalid inactive samples';
end;
procedure Check(B:Boolean; const Msg:string);
begin if not B then raise Exception.Create(Msg) end;
procedure TRunner.Apply(Sender:TObject);
begin if RejectApply then raise EWriteError.Create('Simulated worksheet write failure'); Inc(Applied); Saved:=D.UpdatedSource end;
procedure TRunner.UnexpectedException(Sender:TObject; E:Exception);
begin Failed:=True; WriteLn(StdErr,'Unhandled GUI exception: ',E.Message); Timer.Enabled:=False; Application.Terminate end;
procedure TRunner.LoadGalleryPlot(const Command:string);
var L:TStringList; Path:string; I:Integer;
begin
 Path:=ExpandFileName(ExtractFilePath(ParamStr(0))+'../examples/32-plot-editor.calc'); L:=TStringList.Create;
 try L.LoadFromFile(Path);
 for I:=0 to L.Count-1 do if StartsStr(Command,Trim(L[I])) then begin D.LoadDocument(L.Text,Path,I); Exit end;
 raise Exception.Create('Gallery plot not found: '+Command);
 finally L.Free end;
end;
procedure TRunner.Tick(Sender:TObject);
var A:TButton; List:TListView; Types:TComboBox; Data,Title:TEdit; Image:TBitmap; PNG:TPortableNetworkGraphic; I:Integer; MessageText:string; M:TPlotEditModel; Status:TLabel; SeriesBox:TListBox; Params:TMemo; Slider:TTrackBar; Probe:TPlotEditorDialog;
const InvalidLineData:array[0..6] of string=('x','','x,','x, x, x','x, Y(','"text", x','x, Y');
begin
 try
 if GetTickCount64-Started>90000 then raise Exception.Create('Plot Editor GUI timed out');
 A:=TButton(D.FindComponent('ApplyPlot')); if A=nil then Exit;
 Types:=TComboBox(D.FindComponent('PlotType')); Data:=TEdit(D.FindComponent('PlotArguments')); Title:=TEdit(D.FindComponent('PlotTitle'));
 Status:=TLabel(D.FindComponent('PlotStatus'));
 if Stage=-2 then begin
 if Status.Font.Color<>clMaroon then Exit;
 Check(not A.Enabled,'Invalid line data enabled Apply'); Check(Applied=0,'Invalid data changed the worksheet');
 Check(Trim(Status.Caption)<>'','Invalid line data has no diagnostic');
 Inc(ValidationCase);
 if ValidationCase<=High(InvalidLineData) then Data.Text:=InvalidLineData[ValidationCase]
 else begin PlotTypeCase:=0; Types.ItemIndex:=0; Types.OnChange(Types); Data.Text:='undefined_plot_variable'; Stage:=-7 end;
 Exit;
 end;
 if Stage=-7 then begin
 if Status.Font.Color<>clMaroon then Exit;
 Check(not A.Enabled,'Invalid plot type data enabled Apply'); Check(Applied=0,'Invalid plot type data changed the worksheet');
 Inc(PlotTypeCase);
 if PlotTypeCase<Types.Items.Count then begin Types.ItemIndex:=PlotTypeCase; Types.OnChange(Types) end
 else begin Types.ItemIndex:=0; Types.OnChange(Types); Data.Text:='x, Y(:,1)'; Stage:=-3 end;
 Exit;
 end;
 if Stage=-4 then begin
 if Pos('Cannot load plot preview:',Status.Caption)<>1 then Exit;
 Check(not A.Enabled,'Unreadable preview enabled Apply'); D.RejectPreview:=False; Title.Text:='Recovered preview'; Stage:=-5; Exit;
 end;
 if not A.Enabled then Exit;
 case Stage of
 -1:begin Types.ItemIndex:=Types.Items.IndexOf('line'); Types.OnChange(Types); ValidationCase:=0; Data.Text:=InvalidLineData[0]; Stage:=-2 end;
 -3:begin
 Check(ValidationCase=Length(InvalidLineData),'Not all invalid line data cases were checked'); Check(PlotTypeCase=Types.Items.Count,'Not all plot types rejected invalid data');
 List:=nil; SeriesBox:=nil; Slider:=nil;
 for I:=0 to D.ComponentCount-1 do begin
 if D.Components[I] is TListView then List:=TListView(D.Components[I]);
 if D.Components[I] is TListBox then SeriesBox:=TListBox(D.Components[I]);
 if D.Components[I] is TTrackBar then Slider:=TTrackBar(D.Components[I]);
 end;
 List.Selected:=List.FindCaption(0,'empty',False,True,False); List.OnSelectItem(List,List.Selected,True);
 List.Selected:=List.FindCaption(0,'x',False,True,False); Data.Text:='x, Y(';
 for I:=0 to D.ComponentCount-1 do if (D.Components[I] is TButton) and
 ((TButton(D.Components[I]).Caption='Insert Reference') or (TButton(D.Components[I]).Caption='Use as X') or (TButton(D.Components[I]).Caption='Use as Y') or (TButton(D.Components[I]).Caption='Copy')) then begin
 TButton(D.Components[I]).Click; Check(Data.Text='x, Y(','Failed action changed incomplete data'); Check(Status.Font.Color=clMaroon,'Failed action has no inline error');
 end;
 SeriesBox.ItemIndex:=-1; SeriesBox.OnClick(SeriesBox); Check(SeriesBox.ItemIndex=0,'Empty series selection was not restored');
 Data.Text:='x, Y(:,1)';
 Params:=TMemo(D.FindComponent('PlotParameters')); Params.Text:='% @plot-parameter: z, (';
 List.Selected:=List.FindCaption(0,'z',False,True,False);
 List.OnSelectItem(List,List.Selected,True);
 Check(Pos('Invalid parameter metadata:',Status.Caption)=1,'Malformed metadata was not handled'); Params.Clear;
 TEdit(D.FindComponent('PlotParameterMin')).Text:='-1e308'; TEdit(D.FindComponent('PlotParameterMax')).Text:='1e308'; TEdit(D.FindComponent('PlotParameterStep')).Text:='1e-308'; Slider.OnChange(Slider);
 Check(Pos('Invalid plot parameter:',Status.Caption)=1,'Extreme slider bounds were not handled');
 TEdit(D.FindComponent('PlotParameterMin')).Text:='0'; TEdit(D.FindComponent('PlotParameterMax')).Text:='10'; TEdit(D.FindComponent('PlotParameterStep')).Text:='0.1';
 D.RejectPreview:=True; Title.Text:='Unreadable preview test'; Stage:=-4;
 end;
 -5:begin
 RejectApply:=True;
 for I:=0 to D.ComponentCount-1 do if (D.Components[I] is TButton) and (TButton(D.Components[I]).Caption='OK') then TButton(D.Components[I]).Click;
 Check(Applied=0,'Failed Apply changed the worksheet'); Check(D.UpdatedSource='','Failed Apply did not restore its previous result'); Check(D.ModalResult<>mrOK,'OK closed after failed Apply');
 Check(Pos('Cannot apply plot:',Status.Caption)=1,'Apply failure has no inline message');
 RejectApply:=False; Title.Text:='Recovered Apply'; Stage:=0;
 end;
 0:begin
 CheckApplicable(D);
 D.AcceptColor:=True;
 for I:=0 to D.ComponentCount-1 do if (D.Components[I] is TSpeedButton) and TSpeedButton(D.Components[I]).Enabled then begin
 TSpeedButton(D.Components[I]).Click;
 Check(TEdit(TSpeedButton(D.Components[I]).Tag).Text='#112233','RGB color was not transferred');
 Check(TSpeedButton(D.Components[I]).Left+TSpeedButton(D.Components[I]).Width<=TSpeedButton(D.Components[I]).Parent.ClientWidth-10,'Color picker has no right margin');
 end;
 D.AcceptColor:=False; TSpeedButton(D.FindComponent('PickLineColor')).Click;
 Check(TEdit(TSpeedButton(D.FindComponent('PickLineColor')).Tag).Text='#112233','Cancelling color picker changed color');
 Check(Applied=0,'Preview wrote source'); Check(Types.Items.Count>=18,'Missing plot types');
 Types.ItemIndex:=Types.Items.IndexOf('scatter'); Types.OnChange(Types);
 List:=nil; for I:=0 to D.ComponentCount-1 do if D.Components[I] is TListView then List:=TListView(D.Components[I]); Check(List<>nil,'Worksheet list missing');
 List.Selected:=List.FindCaption(0,'x',False,True,False); for I:=0 to D.ComponentCount-1 do if (D.Components[I] is TButton) and (TButton(D.Components[I]).Caption='Use as X') then TButton(D.Components[I]).Click;
 List.Selected:=List.FindCaption(0,'Y',False,True,False); for I:=0 to D.ComponentCount-1 do if (D.Components[I] is TButton) and (TButton(D.Components[I]).Caption='Use as Y') then TButton(D.Components[I]).Click;
 Check(Data.Text='x, Y','X/Y shortcuts did not select matrix data'); Data.Text:='x, Y(:,2)'; Title.Text:='Scatter verification'; Stage:=1;
 end;
 1:begin
 A.Click; Check(Applied=1,'Apply did not notify editor'); Check(Pos('scatter(x, Y(:,2)',Saved)>0,'Scatter source missing'); Check(Pos('A paragraph',Saved)>0,'Paragraph lost');
 Check(Pos('invalid inactive',Saved)=0,'Disabled values leaked into worksheet');
 Check(Pos('"marker", "d"',Saved)>0,'Marker dropdown value was not saved');
 Check(Pos('"location", "northwest"',Saved)>0,'Legend dropdown value was not saved');
 Check(TPlotChoice(D.FindComponent('PlotMarker')).Value='d','Marker dropdown did not reopen');
 Check(TPlotChoice(D.FindComponent('PlotLegendPosition')).Value='northwest','Legend dropdown did not reopen');
 M:=TPlotEditModel.Create(Saved,0); try Check(M.Graphs.Count=2,'Outside cursor did not create a second graph') finally M.Free end;
 D.Invalidate; Application.ProcessMessages; Image:=D.GetFormImage; PNG:=TPortableNetworkGraphic.Create;
 try PNG.Assign(Image); PNG.SaveToFile('/tmp/tramemath-plot-editor-gui.png') finally PNG.Free; Image.Free end;
 Stage:=2;
 end;
 2:begin
 Check(Applied=1,'Refresh applied unexpectedly');
 D.Width:=D.Constraints.MinWidth; D.Height:=D.Constraints.MinHeight; Application.ProcessMessages;
 Check(A.Left>=12,'Apply button is outside the minimum-size dialog');
 for I:=0 to D.ComponentCount-1 do if (D.Components[I] is TControl) and (TControl(D.Components[I]).Tag=731) then
 Check(TControl(D.Components[I]).Left+TControl(D.Components[I]).Width<=TControl(D.Components[I]).Parent.ClientWidth-10,'Field has no right margin after resizing');
 Title.Text:='Cancelled title'; Stage:=3;
 end;
 3:begin
 Check(Pos('Cancelled title',Saved)=0,'Unapplied edit changed worksheet'); Types:=TComboBox(D.FindComponent('PlotGraphSelector')); I:=Types.ItemIndex; Types.ItemIndex:=0; Types.OnChange(Types); Check(Types.ItemIndex=I,'Switching graphs discarded unapplied changes');
 Probe:=TPlotEditorDialog.Create(nil);
 try Probe.LoadDocument('>>'+#10+'plot([1 2],[2 3],"color",5);'+#10+'<<','/tmp/invalid-plot-source.calc',1);
 Check(not TButton(Probe.FindComponent('ApplyPlot')).Enabled,'Invalid source enabled Apply');
 Check(Pos('color requires a quoted string',TLabel(Probe.FindComponent('PlotStatus')).Caption)>0,'Invalid source has no editor diagnostic');
 Probe.LoadDocument('>>'+#10+'plot([1 2],[2 3],"linestyle","--","marker","^");'+#10+'legend("location","southeast");'+#10+'<<','/tmp/plot-choice-source.calc',1);
 Check(TPlotChoice(Probe.FindComponent('PlotLineStyle')).Value='--','Existing line style was not loaded');
 Check(TPlotChoice(Probe.FindComponent('PlotMarker')).Value='^','Existing marker was not loaded');
 Check(TPlotChoice(Probe.FindComponent('PlotLegendPosition')).Value='southeast','Existing legend position was not loaded');
 Probe.LoadDocument('>>'+#10+'hold on;'+#10+'polar([0 1],[1 2]);'+#10+'plot([0 1],[1 2]);'+#10+'<<','/tmp/mixed-polar-source.calc',3);
 for I:=0 to Probe.ComponentCount-1 do if Probe.Components[I] is TListBox then begin SeriesBox:=TListBox(Probe.Components[I]); SeriesBox.ItemIndex:=1; SeriesBox.OnClick(SeriesBox) end;
 Check(not TCheckBox(Probe.FindComponent('PlotEqualAxes')).Enabled,'Another polar series did not lock equal axes');
 Probe.LoadDocument('>>'+#10+'hold on;'+#10+'imagesc([1 2;3 4]);'+#10+'plot([0 1],[1 2]);'+#10+'<<','/tmp/mixed-matrix-source.calc',3);
 for I:=0 to Probe.ComponentCount-1 do if Probe.Components[I] is TListBox then begin SeriesBox:=TListBox(Probe.Components[I]); SeriesBox.ItemIndex:=1; SeriesBox.OnClick(SeriesBox) end;
 Check(TCheckBox(Probe.FindComponent('PlotShowColorScale')).Enabled,'Another matrix series did not enable the color scale');
 finally Probe.Free end;
 LoadGalleryPlot('polar(radius,'); Stage:=4;
 end;
 4:begin
 Check(Types.Text='polar','Gallery polar plot was not selected'); Check(Pos('radius',Data.Text)>0,'Gallery polar arguments were lost');
 Check(TEdit(D.FindComponent('PlotSamples')).Enabled,'Polar function sampling is unavailable');
 List:=nil; for I:=0 to D.ComponentCount-1 do if D.Components[I] is TListView then List:=TListView(D.Components[I]);
 Check(List.FindCaption(0,'radius',False,True,False)<>nil,'Radius function missing from worksheet data');
 D.Invalidate; Application.ProcessMessages; Image:=D.GetFormImage; PNG:=TPortableNetworkGraphic.Create;
 try PNG.Assign(Image); PNG.SaveToFile('/tmp/tramemath-polar-editor-gui.png') finally PNG.Free; Image.Free end;
 A.Click; Check(Applied=2,'Gallery polar Apply failed'); Check(Pos('% @plot-function: radius',Saved)=0,'Polar preview unnecessarily redefined its function'); Stage:=5;
 end;
 5:begin
 Check(Types.Text='polar','Gallery polar plot did not reopen after Apply');
 LoadGalleryPlot('fplot(f,'); Stage:=6;
 end;
 6:begin
 Check(Types.Text='fplot','Gallery function preview failed'); LoadGalleryPlot('tmparametric(fx,'); Stage:=7;
 end;
 7:begin
 Check(Types.Text='tmparametric','Gallery parametric preview failed');
 WriteLn('Plot Editor GUI passed: data context, asynchronous preview, 19 plot choices, dropdowns and applicable controls, gallery polar/function/parametric previews and polar Apply/reopen, creation outside math, matrix slice, Apply/reopen, RGB pickers, invalid data, insertion/copy, metadata, slider overflow, unreadable preview and failed Apply recovery, minimum-size spacing, and unapplied changes.'); Timer.Enabled:=False; D.Close; Application.Terminate;
 end;
 end;
 except on E:Exception do begin Failed:=True; WriteLn(StdErr,E.Message); Timer.Enabled:=False; Application.Terminate end end;
end;
begin
 Application.Initialize; R:=TRunner.Create; R.D:=TTestPlotEditor.Create(nil);
 Source:='>> hidden'+#10+'x=[0 1 2];'+#10+'Y=[1 2;3 4;2 3];'+#10+'z=2;'+#10+'empty=[];'+#10+'fn=@(t) sin(t);'+#10+'<<'+#10+'>>'+#10+'plot(x,Y(:,1));'+#10+'<<'+#10+'A paragraph'+#10;
 R.D.LoadDocument(Source,'/tmp/tramemath-plot-editor-tests/gui.calc',11); R.Stage:=-1; Application.OnException:=@R.UnexpectedException; R.D.OnApply:=@R.Apply; R.D.Show;
 R.Timer:=TTimer.Create(nil); R.Timer.Interval:=150; R.Timer.OnTimer:=@R.Tick; R.Started:=GetTickCount64;
 Application.Run; R.Timer.Free; R.D.Free; R.Free; if Failed then Halt(1);
end.
