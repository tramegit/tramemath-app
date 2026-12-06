program TestStartupFoldGUI;
{$mode objfpc}{$H+}
uses cthreads,Interfaces,Forms,Controls,Classes,SysUtils,ExtCtrls,StdCtrls,
 MainForm,ApplicationState,WorkspaceBrowser,SynEdit;
type TRunner=class
 Window:TCalcForm; Timer:TTimer; Editor:TSynEdit; Hide:TCheckBox; Browser:TWorkspaceBrowser;
 Started:QWord; Stage:Integer;
 procedure Visit(C:TControl);
 procedure Tick(Sender:TObject);
 end;
var R:TRunner; S:TApplicationState; L:TStringList; Root,Original:string; Hidden,Failed:Boolean;
procedure Check(B:Boolean; const Message:string);
begin if not B then raise Exception.Create(Message) end;
procedure TRunner.Visit(C:TControl);
var I:Integer;
begin
 if C is TSynEdit then Editor:=TSynEdit(C);
 if (C is TCheckBox) and (C.Name='HideDocumentSettings') then Hide:=TCheckBox(C);
 if C is TWorkspaceBrowser then Browser:=TWorkspaceBrowser(C);
 if C is TWinControl then for I:=0 to TWinControl(C).ControlCount-1 do Visit(TWinControl(C).Controls[I]);
end;
procedure TRunner.Tick(Sender:TObject);
begin
 try
 if GetTickCount64-Started<600 then Exit;
 Visit(Window); Check((Editor<>nil) and (Hide<>nil) and (Browser<>nil),'Missing editor controls');
 Check(Hide.Checked=Hidden,'Saved checkbox state not restored');
 Check((Editor.FoldState<>'')=Hidden,'Startup metadata folding does not match checked state');
 Check(Editor.Text=Original,'Folding changed source');
 if Stage=0 then begin
 Browser.OnOpenFile(Browser,Root+'/b.calc'); Stage:=1; Started:=GetTickCount64; Exit;
 end;
 Check(Editor.LogicalCaretXY.Y<=Editor.Lines.Count,'Invalid restored caret');
 WriteLn('Startup folding passed: hidden=',Hidden,', caret=',ParamStr(3),', automatic rendering disabled; reopening preserves folding and source.');
 Timer.Enabled:=False; Application.Terminate;
 except on E:Exception do begin Failed:=True; Timer.Enabled:=False; WriteLn(StdErr,E.Message); Application.Terminate end end;
end;
begin
 Root:=ExpandFileName(ParamStr(1));
 if (Copy(Root,1,5)<>'/tmp/') or (Copy(StateFileName,1,5)<>'/tmp/') then Halt(2);
 Hidden:=ParamStr(2)='hidden'; ForceDirectories(Root); L:=TStringList.Create;
 try
 L.Text:='---'+#10+'title: Startup folding'+#10+'language: en'+#10+'decimals: 3'+#10+'---'+#10+'# Calculation'+#10+'>>'+#10+'a=2'+#10+'<<';
 Original:=L.Text; L.SaveToFile(Root+'/a.calc'); L.SaveToFile(Root+'/b.calc');
 finally L.Free end;
 S:=DefaultApplicationState; S.Workspace:=Root; S.CurrentFile:=Root+'/a.calc'; S.HideSettings:=Hidden; S.AutoRender:=False;
 S.CaretY:=StrToIntDef(ParamStr(3),3); SaveApplicationState(S);
 Application.Initialize; R:=TRunner.Create; Application.CreateForm(TCalcForm,R.Window); R.Window.Show;
 R.Started:=GetTickCount64; R.Timer:=TTimer.Create(nil); R.Timer.Interval:=100; R.Timer.OnTimer:=@R.Tick;
 Application.Run; R.Timer.Free; R.Window.Free; R.Free; if Failed then Halt(1);
end.
