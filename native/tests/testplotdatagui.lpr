program TestPlotDataGUI;
{$mode objfpc}{$H+}
uses cthreads,Interfaces,Forms,Classes,SysUtils,Controls,StdCtrls,Grids,Spin,Graphics,PlotDataDialog,PlotWorkspace,CalcCore,CalcProgram;
var D:TPlotDataDialog; E:TCalcEngine; P:TCalcProgram; L,O:TStringList; I,J:Integer; G:TStringGrid; V:TQuantity; Shot:TBitmap; PNG:TPortableNetworkGraphic; Action:TButton; Snapshot:TPlotVariable;
procedure Accept;
var K:Integer;
begin for K:=0 to D.ComponentCount-1 do if (D.Components[K] is TButton) and (TButton(D.Components[K]).Name='DataAccept') then TButton(D.Components[K]).Click end;
begin
 Application.Initialize;
 try
 D:=TPlotDataDialog.Create(nil); try
 D.Show; Application.ProcessMessages;
 D.Width:=D.Constraints.MinWidth; D.Height:=D.Constraints.MinHeight; Application.ProcessMessages;
 Action:=TButton(D.FindComponent('DataAccept'));
 if (Action.Caption<>'Create Data') or (Action.Left<12) or (Action.Top+Action.Height>Action.Parent.ClientHeight-8) then raise Exception.Create('Create Data is not visible with footer padding');
 Action:=TButton(D.FindComponent('DataCancel')); if Action.Left+Action.Width>Action.Parent.ClientWidth-12 then raise Exception.Create('Cancel has no right margin');
 Sleep(120); Application.ProcessMessages; D.Repaint; Application.ProcessMessages;
 Shot:=D.GetFormImage; PNG:=TPortableNetworkGraphic.Create; try PNG.Assign(Shot); PNG.SaveToFile('/tmp/tramemath-plot-data-gui.png') finally PNG.Free; Shot.Free end;
 TEdit(D.FindComponent('DataName')).Text:='new_forces'; TEdit(D.FindComponent('DataUnit')).Text:='kN'; TEdit(D.FindComponent('DataDescription')).Text:='Grid description';
 G:=TStringGrid(D.FindComponent('DataGrid')); G.Cells[1,1]:='2'; G.Cells[2,1]:='3'; G.Cells[3,1]:='4'; Accept;
 if D.ModalResult<>mrOK then raise Exception.Create('Grid not accepted');
 E:=TCalcEngine.Create; P:=TCalcProgram.Create(E,False); L:=TStringList.Create;
 try L.Text:=D.Definition; O:=P.Execute(L); O.Free; V:=E.Eval('new_forces(3)/1kN'); if Abs(V.V-4)>1e-10 then raise Exception.Create('Grid values/units lost'); if E.VariableDescription('new_forces')<>'Grid description' then raise Exception.Create('Grid description lost');
 finally L.Free; P.Free; E.Free end;
 TSpinEdit(D.FindComponent('DataRows')).Value:=40; TSpinEdit(D.FindComponent('DataColumns')).Value:=40; TSpinEdit(D.FindComponent('DataColumns')).OnChange(D.FindComponent('DataColumns'));
 for I:=1 to 40 do for J:=1 to 40 do G.Cells[J,I]:='3.5'; Accept;
 if Pos('% @plot-data-begin',D.Definition)=0 then raise Exception.Create('Large matrix was not split into a generated section');
 E:=TCalcEngine.Create; P:=TCalcProgram.Create(E,False); L:=TStringList.Create;
 try L.Text:=D.Definition; O:=P.Execute(L); O.Free; V:=E.Eval('new_forces(40,40)/1kN'); if Abs(V.V-3.5)>1e-10 then raise Exception.Create('Large matrix data lost');
 finally L.Free; P.Free; E.Free end;
 Snapshot:=TPlotVariable.Create;
 try
 Snapshot.Name:='existing'; Snapshot.Value:=Scalar(5); Snapshot.Scale:=1; Snapshot.Units:='kN'; Snapshot.Description:='Existing data';
 D.LoadVariable(Snapshot); D.LoadDefinition('existing = 5 % kN % Existing data;');
 if TButton(D.FindComponent('DataAccept')).Caption<>'Save Changes' then raise Exception.Create('Editing does not offer Save Changes');
 if D.ShowDefinition.Checked then raise Exception.Create('Editing changed report visibility');
 G.Cells[1,1]:='9'; D.ModalResult:=mrNone; Accept;
 if (D.ModalResult<>mrOK) or (Pos('existing = [9]',D.Definition)=0) then raise Exception.Create('Save Changes did not save edited data');
 finally Snapshot.Free end;
 WriteLn('Plot data GUI passed: Create Data / Save Changes, minimum-size footer spacing, physical units, descriptions and chunked 40x40 matrices.');
 finally D.Free end;
 except on X:Exception do begin WriteLn(StdErr,X.ClassName,': ',X.Message); Halt(1) end end;
end.
