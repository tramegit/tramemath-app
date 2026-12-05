program TestFunctionBrowser;
{$mode objfpc}{$H+}
uses cthreads,Interfaces,Forms,Controls,Classes,SysUtils,StdCtrls,ExtCtrls,ComCtrls,
 Buttons,Graphics,SynEdit,FileUtil,MainForm,WorkspaceBrowser,FunctionBrowser,FunctionLibrary;
type
 TRunner=class
 Window:TCalcForm; Timer,DialogTimer:TTimer; Started:QWord; Stage,DialogMode,Checks:Integer;
 Editor:TSynEdit; Files:TWorkspaceBrowser; Functions:TFunctionBrowser; Search:TEdit; Info:TLabel;
 AddButton,InsertButton:TSpeedButton; Split:TSplitter; Ready:Boolean;
 procedure Check(Value:Boolean; const MessageText:string);
 procedure Visit(C:TControl);
 procedure Tick(Sender:TObject);
 procedure DialogTick(Sender:TObject);
 end;
var R:TRunner; Failed:Boolean=False; L:TStringList; Root,Personal:string;
procedure TRunner.Check(Value:Boolean; const MessageText:string);
begin Inc(Checks); if not Value then raise Exception.Create(MessageText) end;
procedure TRunner.Visit(C:TControl);
var I:Integer;
begin
 if C is TSynEdit then Editor:=TSynEdit(C);
 if C is TWorkspaceBrowser then Files:=TWorkspaceBrowser(C);
 if C is TFunctionBrowser then Functions:=TFunctionBrowser(C);
 if (C is TEdit) and (C.Name='FunctionSearch') then Search:=TEdit(C);
 if (C is TLabel) and (C.Name='FunctionDescription') then Info:=TLabel(C);
 if (C is TLabel) and (Pos('Preview updated',C.Caption)>0) then Ready:=True;
 if C is TSpeedButton then case C.Name of 'AddUserFunction':AddButton:=TSpeedButton(C); 'InsertFunction':InsertButton:=TSpeedButton(C) end;
 if (C is TSplitter) and (C.Name='LibrarySplitter') then Split:=TSplitter(C);
 if C is TWinControl then for I:=0 to TWinControl(C).ControlCount-1 do Visit(TWinControl(C).Controls[I]);
end;
procedure TRunner.DialogTick(Sender:TObject);
var I:Integer;
 procedure SetReply(C:TControl);
 var J:Integer;
 begin if C is TEdit then TEdit(C).Text:='Minha função de soma'; if C is TWinControl then for J:=0 to TWinControl(C).ControlCount-1 do SetReply(TWinControl(C).Controls[J]) end;
begin
 for I:=0 to Screen.FormCount-1 do if Screen.Forms[I].Caption='Add user function' then begin
 DialogTimer.Enabled:=False;
 if DialogMode=0 then Screen.Forms[I].ModalResult:=mrCancel
 else begin SetReply(Screen.Forms[I]); Screen.Forms[I].ModalResult:=mrOK end;
 Exit;
 end;
end;
procedure TRunner.Tick(Sender:TObject);
var Node:TTreeNode; Before,Source:string; Generated:TStringList; FoundResult:Boolean; I,OldHeight:Integer; PNG:TPortableNetworkGraphic; Bitmap:TBitmap;
 function Find(const Name:string):TTreeNode;
 var N:TTreeNode;
 begin N:=Functions.Tree.Items.GetFirstNode; while N<>nil do begin if (N.Data<>nil) and (TFunctionEntry(N.Data).Name=Name) then Exit(N); N:=N.GetNext end; Result:=nil end;
begin
 try
 Check(GetTickCount64-Started<45000,'Function browser GUI timed out'); Ready:=False; Visit(Window); if not Ready then Exit; Timer.Enabled:=False;
 Check((Editor<>nil) and (Files<>nil) and (Functions<>nil) and (Search<>nil) and (Info<>nil),'function browser controls');
 if Stage=0 then begin
 Check(Files.Parent=Functions.Parent,'same left column'); Check(Files.Top+Files.Height<=Functions.Top,'functions below files');
 Check((Split<>nil) and (Split.Align=alTop) and (Split.ResizeStyle=rsLine),'adjustable horizontal divider');
 OldHeight:=Files.Height; Files.Height:=240; Application.ProcessMessages; Check(Functions.Top<OldHeight+10,'function pane follows divider'); Files.Height:=OldHeight;
 Check(AddButton.Left+AddButton.Width<=AddButton.Parent.ClientWidth,'add button visible'); Check(InsertButton.Left+InsertButton.Width<=InsertButton.Parent.ClientWidth,'insert button visible');
 Check(Find('pi')<>nil,'pi constant'); Check(Find('circle_area')<>nil,'bundled function visible');
 Node:=Find('sin'); Check(Node<>nil,'sin available'); Node.Parent.Expand(False); Functions.Tree.Selected:=Node;
 Check(Pos('radians',Info.Caption)>0,'description follows selection'); Check(Info.Top>=Functions.Tree.Top+Functions.Tree.Height,'description below tree');
 Editor.CaretXY:=Point(1,7); Before:=Editor.Text; InsertButton.Click;
 Check(Editor.Lines[6]='sin(x)','insert builtin signature'); Check(Editor.SelText='x','arguments selected for editing'); Editor.Undo; Check(Editor.Text=Before,'insertion is one undo');
 Search.Text:='dimensionless'; Check(Find('logical')<>nil,'description search'); Search.Text:='there-is-no-such-function'; Check(Functions.Tree.Items.Count=0,'empty search'); Check(not InsertButton.Enabled,'cannot insert a category or empty result');
 Search.Text:=''; Node:=Find('pi'); Functions.Tree.Selected:=Node; Editor.CaretXY:=Point(1,7); Functions.Tree.OnDblClick(Functions.Tree);
 Check(Editor.Lines[6]='pi','double-click inserts constant'); Editor.Undo;
 Editor.CaretXY:=Point(1,3); Before:=Editor.Text; DialogMode:=0; DialogTimer.Enabled:=True; AddButton.Click;
 Check(not FileExists(Personal+'/minhafuncao.calc'),'cancel creates no file'); Check(Editor.Text=Before,'cancel preserves editor');
 DialogMode:=1; DialogTimer.Enabled:=True; AddButton.Click;
 Check(FileExists(Personal+'/minhafuncao.calc'),'add saves .calc file'); Check(Editor.Text=Before,'saving function preserves document');
 L.LoadFromFile(Personal+'/minhafuncao.calc'); Check(Pos('% Minha função de soma'+LineEnding+'function ans',L.Text)>0,'description is a plain comment before the function');
 Node:=Find('minhafuncao'); Check(Node<>nil,'saved function immediately available'); Check(Pos('Minha função de soma',Info.Caption)>0,'saved description selected');
 Editor.SelectAll; Editor.SelText:='>>'+#10+'result =  % kN % Sum'+#10+'<<'; Editor.CaretXY:=Point(10,2); InsertButton.Click; Check(Pos('minhafuncao(a, b)',Editor.Lines[1])>0,'user signature inserted'); Editor.SelText:='2kN, 3kN';
 Stage:=1; Timer.Enabled:=True;
 end else begin
 Generated:=FindAllFiles(Root+'/.calc-build','document.typ',True); FoundResult:=False;
 try for I:=0 to Generated.Count-1 do begin L.LoadFromFile(Generated[I]); if Pos('5 thin upright("kN")',L.Text)>0 then FoundResult:=True end finally Generated.Free end;
 Check(FoundResult,'saved function executes in a new document context');
 Search.Text:=''; Node:=Find('minhafuncao'); Functions.Tree.Selected:=Node; Node.MakeVisible;
 Window.Width:=1200; Window.Height:=600; Application.ProcessMessages;
 Check(Functions.Height>=Functions.Constraints.MinHeight,'minimum function pane size'); Check(Files.Height>=120,'minimum file pane size');
 Window.Width:=1440; Window.Height:=900; Application.ProcessMessages; Window.Repaint;
 Bitmap:=Window.GetFormImage; PNG:=TPortableNetworkGraphic.Create;
 try PNG.Assign(Bitmap); PNG.SaveToFile('/tmp/tramemath-function-browser.png') finally PNG.Free; Bitmap.Free end;
 WriteLn(Checks,' function browser GUI checks passed: split panes, categories, descriptions, search, insert/undo, plain-comment save and execution.'); Application.Terminate;
 end;
 except on E:Exception do begin Timer.Enabled:=False; Failed:=True; WriteLn(StdErr,E.Message); Application.Terminate end end;
end;
begin
 if ParamCount<>1 then Halt(2); Root:=ExpandFileName(ParamStr(1)); Personal:=PersonalFunctionsDirectory;
 if Copy(Root,1,5)<>'/tmp/' then Halt(2); if Copy(Personal,1,5)<>'/tmp/' then Halt(2); ForceDirectories(Root);
 L:=TStringList.Create; L.Text:='>>'+#10+'% Minha função'+#10+'function ans = minhafuncao(a,b)'+#10+'ans = a+b'+#10+'endfunction'+#10+'value = 2'+#10+#10+'<<'+#10+#10; L.SaveToFile(Root+'/a.calc');
 Application.Initialize; R:=TRunner.Create; Application.CreateForm(TCalcForm,R.Window); R.Window.Show;
 R.Timer:=TTimer.Create(nil); R.Timer.Interval:=200; R.Timer.OnTimer:=@R.Tick;
 R.DialogTimer:=TTimer.Create(nil); R.DialogTimer.Interval:=80; R.DialogTimer.Enabled:=False; R.DialogTimer.OnTimer:=@R.DialogTick;
 R.Started:=GetTickCount64; Application.Run; R.Timer.Free; R.DialogTimer.Free; R.Free; L.Free; if Failed then Halt(1);
end.
