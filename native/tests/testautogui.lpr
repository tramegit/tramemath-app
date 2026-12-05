program TestAutoGUI;
{$mode objfpc}{$H+}
uses cthreads,Interfaces,Forms,Classes,SysUtils,Controls,StdCtrls,ExtCtrls,Graphics,
 SynEdit,SynEditMiscClasses,MainForm,CalcHighlighter,CalcMetadata,Spin,LCLType,FunctionBrowser,ComCtrls;
const Sample='# Regions'+#10+#10+'>> hidden'+#10+'a=2m'+#10+'<<'+#10+#10+
 '>>'+#10+'for i=1:3'+#10+'a=a+1m'+#10+'endfor'+#10+'a %m% Visible result'+#10+'<<';
type
 TRunner=class
 Window:TCalcForm; Timer:TTimer; Started,ChangedAt:QWord; Stage,InitialBuilds:Integer;
 Editor:TSynEdit; Auto,Dark:TCheckBox; RenderButton:TDarkCommand; Status:string;
 Orientation,Zoom:TComboBox; Preview:TScrollBox; FitPage:TButton; SinglePage:TCheckBox; PageNumber:TSpinEdit;
 Functions:TFunctionBrowser;
 procedure Visit(C:TControl);
 procedure Tick(Sender:TObject);
 procedure Shading(DarkMode:Boolean);
 end;
var R:TRunner; Failed:Boolean=False; Source:TStringList;
function setenv(Name,Value:PChar; Overwrite:Integer):Integer; cdecl; external 'c';
var environ:PPChar; cvar; external;
procedure Check(OK:Boolean; const MessageText:string);
begin if not OK then raise Exception.Create(MessageText) end;
function BuildCount:Integer;
var S:TSearchRec;
begin
 Result:=0;
 if FindFirst(IncludeTrailingPathDelimiter(ParamStr(1))+'.calc-build/*',faDirectory,S)=0 then
 try repeat if (S.Name<>'.') and (S.Name<>'..') and (S.Attr and faDirectory<>0) then Inc(Result) until FindNext(S)<>0 finally FindClose(S) end;
end;
procedure TRunner.Visit(C:TControl);
var J:Integer;
begin
 if C is TSynEdit then Editor:=TSynEdit(C);
 if C is TFunctionBrowser then Functions:=TFunctionBrowser(C);
 if C is TScrollBox then Preview:=TScrollBox(C);
 if (C is TComboBox) and (C.Name='PageOrientation') then Orientation:=TComboBox(C);
 if (C is TComboBox) and (C.Name='PreviewZoom') then Zoom:=TComboBox(C);
 if (C is TButton) and (C.Caption='Fit Page') then FitPage:=TButton(C);
 if (C is TCheckBox) and (C.Name='SinglePage') then SinglePage:=TCheckBox(C);
 if (C is TSpinEdit) and (C.Name='PreviewPage') then PageNumber:=TSpinEdit(C);
 if (C is TCheckBox) and (C.Name='AutomaticCalculation') then Auto:=TCheckBox(C);
 if (C is TCheckBox) and (C.Caption='Editor dark mode') then Dark:=TCheckBox(C);
 if (C is TDarkCommand) and (C.Caption='Render') then RenderButton:=TDarkCommand(C);
 if C is TLabel then
 if (Pos('Preview updated',C.Caption)=1) or (Pos('Modified',C.Caption)=1) or (Pos('Error',C.Caption)=1) then Status:=C.Caption;
 if C is TWinControl then for J:=0 to TWinControl(C).ControlCount-1 do Visit(TWinControl(C).Controls[J]);
end;
procedure TRunner.Shading(DarkMode:Boolean);
var M:TSynSelectedColor; Special:Boolean; I:Integer; Expected:TColor;
begin
 M:=TSynSelectedColor.Create;
 try
 if DarkMode then Expected:=$282828 else Expected:=$F0F0F0;
 for I:=1 to 12 do begin
 Special:=False; Editor.OnSpecialLineMarkup(Editor,I,Special,M);
 Check(Special=(((I>=3) and (I<=5)) or ((I>=8) and (I<=10))),'Incorrect line shading '+IntToStr(I));
 if Special then begin Check(M.Background=Expected,'Incorrect background'); Check(M.Foreground=clNone,'Syntax foreground overridden') end;
 end;
 finally M.Free end;
end;
procedure TRunner.Tick(Sender:TObject);
var Bitmap:TBitmap; PNG:TPortableNetworkGraphic; H:TCalcHighlighter; M:TSynSelectedColor;
 I,OldWidth,OldFont,VisibleCount:Integer; Special,Handled:Boolean; Page:TImage;
 Node:TTreeNode; Key:Word; BeforeMath:string;
begin
 try
 Check(GetTickCount64-Started<45000,'Automatic calculation GUI timed out'); Status:=''; Visit(Window);
 Check((Editor<>nil) and (Auto<>nil) and (Dark<>nil) and (RenderButton<>nil),'Missing controls');
 case Stage of
 0:begin
 if Pos('Preview updated',Status)<>1 then Exit;
 Check(Auto.Checked,'Automatic calculation must default to enabled'); Shading(False);
 Check(Functions<>nil,'Function browser missing'); Node:=Functions.Tree.Items.GetFirstNode;
 while (Node<>nil) and (Node.Text<>'Geometry') do Node:=Node.GetNext;
 Check((Node<>nil) and (Node.Parent<>nil) and (Node.Parent.Text='Engineering'),'Function subfolders are not nested categories');
 Functions.Tree.Selected:=Node; Check(Pos('Engineering/Geometry',Functions.UserCategoryFolder)>0,'Selected subcategory folder is wrong');
 H:=TCalcHighlighter.Create(nil);
 try
 H.SetLine('% >> hidden <<',0); Check(H.GetTokenKind=Ord(ctComment),'Outside comment highlighting'); H.Next; Check(H.GetRange=nil,'Comment changed calculation range');
 H.SetLine('>> hidden',1); H.Next; H.Next; Check((H.GetToken='hidden') and (H.GetTokenKind=Ord(ctKeyword)),'Hidden modifier highlighting');
 H.SetRange(nil); H.SetLine('>> size 12 hidden',1); H.Next; H.Next; Check((H.GetToken='size') and (H.GetTokenKind=Ord(ctKeyword)),'Block size modifier highlighting');
 H.Next; H.Next; Check((H.GetToken='12') and (H.GetTokenKind=Ord(ctNumber)),'Block size number highlighting');
 H.Next; H.Next; Check((H.GetToken='hidden') and (H.GetTokenKind=Ord(ctKeyword)),'Hidden modifier after size highlighting');
 H.SetRange(Pointer(1)); H.SetLine('size=20',2); Check((H.GetToken='size') and (H.GetTokenKind<>Ord(ctKeyword)),'size remains an ordinary calculation variable');

 finally H.Free end;
 Bitmap:=Window.GetFormImage; PNG:=TPortableNetworkGraphic.Create;
 try PNG.Assign(Bitmap); PNG.SaveToFile('/tmp/tramemath-auto-ui.png') finally PNG.Free; Bitmap.Free end;
 InitialBuilds:=BuildCount; Editor.Text:=Sample+#10+'Pending edit'; Editor.OnChange(Editor); Auto.Checked:=False;
 ChangedAt:=GetTickCount64; Stage:=1;
 end;
 1:begin
 if GetTickCount64-ChangedAt<1700 then Exit;
 Check(BuildCount=InitialBuilds,'Disabling automation did not cancel pending render');
 Check(Pos('Preview updated',Status)<>1,'Disabled automatic calculation rendered edits');
 Dark.Checked:=True; Shading(True); Dark.Checked:=False;
 RenderButton.Click; Stage:=2;
 end;
 2:begin
 if Pos('Preview updated',Status)<>1 then Exit;
 Check(not Auto.Checked,'Manual render enabled automation'); Check(BuildCount>InitialBuilds,'Manual render did not run');
 RenderButton.Click; Editor.Text:=Sample+#10+'Queued manual render'; Editor.OnChange(Editor); RenderButton.Click; Stage:=3;
 end;
 3:begin
 if Pos('Preview updated',Status)<>1 then Exit;
 Check(not Auto.Checked,'Queued manual render changed automation');
 Editor.Text:='>> hidden'+#10+'a=not_defined'+#10+'<<'; Editor.OnChange(Editor); Auto.Checked:=True; Stage:=4;
 end;
 4:begin
 if Pos('Error',Status)<>1 then Exit;
 Check(Pos('not_defined',Status)>0,'Hidden calculation error was not visible');
 Auto.Checked:=False; Editor.Text:=Sample; Editor.OnChange(Editor); ChangedAt:=GetTickCount64; InitialBuilds:=BuildCount; Stage:=5;
 end;
 5:begin
 if GetTickCount64-ChangedAt<1700 then Exit;
 Check(BuildCount=InitialBuilds,'Editing while disabled launched a render'); Shading(False);
 Editor.Text:='# Functions and conditions'+#10+'>>'+#10+'function y=choose(x)'+#10+
 'if x>0'+#10+'y=x'+#10+'elseif x<0'+#10+'y=-x'+#10+'else'+#10+'y=0'+#10+'endif'+#10+'endfunction'+#10+
 'a=choose(-2)'+#10+'<<'+#10+'@newpage'+#10+'Second page'; Editor.OnChange(Editor); Auto.Checked:=True; Stage:=6;
 end;
 6:begin
 if Pos('Preview updated',Status)<>1 then Exit;
 Check((Orientation<>nil) and (Zoom<>nil) and (FitPage<>nil),'Missing preview controls');
 Check((Orientation.Parent=FitPage.Parent) and ((Orientation.Top>FitPage.Top) or (Orientation.Left>FitPage.Left)),'Orientation must follow Fit Page');
 Check(ReadPageOrientation(Editor.Text)='portrait','Default page orientation');
 M:=TSynSelectedColor.Create;
 try
 for I:=1 to 13 do begin Special:=False; Editor.OnSpecialLineMarkup(Editor,I,Special,M); Check(Special=((I>=3) and (I<=11)),'Function/conditional background at line '+IntToStr(I)) end;
 Dark.Checked:=True; Special:=False; Editor.OnSpecialLineMarkup(Editor,6,Special,M); Check(Special and (M.Background=$282828),'Dark conditional background'); Dark.Checked:=False;
 finally M.Free end;
 Check(Preview.ControlCount=2,'Expected two pages'); PageNumber.Value:=2; SinglePage.Checked:=True;
 Key:=VK_UP; Window.OnKeyDown(Window,Key,[ssCtrl]); Check((Key=0) and (PageNumber.Value=1),'Ctrl+Up did not go to previous preview page');
 Key:=VK_UP; Window.OnKeyDown(Window,Key,[ssCtrl]); Check(PageNumber.Value=1,'Ctrl+Up exceeded first page');
 Key:=VK_DOWN; Window.OnKeyDown(Window,Key,[ssCtrl]); Check((Key=0) and (PageNumber.Value=2),'Ctrl+Down did not go to next preview page');
 Key:=VK_DOWN; Window.OnKeyDown(Window,Key,[ssCtrl]); Check(PageNumber.Value=2,'Ctrl+Down exceeded last page');
 Key:=VK_UP; Window.OnKeyDown(Window,Key,[ssCtrl,ssShift]); Check((Key=VK_UP) and (PageNumber.Value=2),'Ctrl+Shift+Up was overridden');
 BeforeMath:=Editor.Text; Editor.LogicalCaretXY:=Point(5,1); Key:=VK_M; Window.OnKeyDown(Window,Key,[ssCtrl]);
 Check((Key=0) and (Editor.LogicalCaretXY.X=7) and (Copy(Editor.LineText,5,4)='>><<'),'Ctrl+M did not insert a math field with caret inside');
 Editor.Undo; Check(Editor.Text=BeforeMath,'Math field insertion is not one undo operation');
 Orientation.ItemIndex:=1; Orientation.OnChange(Orientation); Check(ReadPageOrientation(Editor.Text)='landscape','Landscape not stored'); Stage:=7;
 end;
 7:begin
 if Pos('Preview updated',Status)<>1 then Exit;
 Check(Orientation.ItemIndex=1,'Landscape selector reset after rendering'); Check(PageNumber.Value=2,'Orientation lost requested page');
 VisibleCount:=0; Page:=nil;
 for I:=0 to Preview.ControlCount-1 do if Preview.Controls[I].Visible then begin Page:=TImage(Preview.Controls[I]); Inc(VisibleCount) end;
 Check((VisibleCount=1) and (Page<>nil) and (Page.Tag=2),'Orientation lost single-page preview');
 Check(Page.Picture.Width>Page.Picture.Height,'Landscape preview still portrait');
 Zoom.Text:='100%'; Zoom.OnSelect(Zoom); OldWidth:=Page.Width; OldFont:=Editor.Font.Size; Handled:=False;
 Preview.OnMouseWheel(Preview,[],120,Preview.ClientToScreen(Point(80,80)),Handled);
 Check(not Handled and (Page.Width=OldWidth),'Ordinary preview scrolling changed zoom');
 Page.OnMouseWheel(Page,[ssCtrl],120,Preview.ClientToScreen(Point(80,80)),Handled);
 Check(Handled and (Page.Width>OldWidth) and (Editor.Font.Size=OldFont),'Ctrl+wheel over page failed or changed editor font');
 Handled:=False; Preview.OnMouseWheel(Preview,[ssCtrl],-120,Preview.ClientToScreen(Point(80,80)),Handled); Check(Handled and (Abs(Page.Width-OldWidth)<2),'Ctrl+wheel over preview background failed');
 Zoom.Text:='10%'; Zoom.OnSelect(Zoom); Preview.OnMouseWheel(Preview,[ssCtrl],-120,Preview.ClientToScreen(Point(80,80)),Handled); Check(Zoom.Text='10%','Preview zoom minimum');
 Zoom.Text:='500%'; Zoom.OnSelect(Zoom); Preview.OnMouseWheel(Preview,[ssCtrl],120,Preview.ClientToScreen(Point(80,80)),Handled); Check(Zoom.Text='500%','Preview zoom maximum'); FitPage.Click;
 Bitmap:=Window.GetFormImage; PNG:=TPortableNetworkGraphic.Create;
 try PNG.Assign(Bitmap); PNG.SaveToFile('/tmp/tramemath-landscape-ui.png') finally PNG.Free; Bitmap.Free end;
 Window.Width:=1200; Editor.Parent.Width:=500; Application.ProcessMessages;
 Check(Orientation.Left+Orientation.Width<=Orientation.Parent.ClientWidth,'Orientation control clipped in narrow preview');
 Window.Width:=1440;
 Editor.Undo; Check(ReadPageOrientation(Editor.Text)='portrait','Orientation change is not undoable'); Stage:=8;
 end;
 8:begin
 if Pos('Preview updated',Status)<>1 then Exit;
 Check(Orientation.ItemIndex=0,'Undo did not restore Portrait selector');
 for I:=0 to Preview.ControlCount-1 do if Preview.Controls[I].Visible then begin Page:=TImage(Preview.Controls[I]); Check(Page.Picture.Width<Page.Picture.Height,'Undo did not restore portrait page dimensions') end;
 WriteLn('GUI passed: nested function categories, selected save folder, Ctrl+Up/Down page shortcuts and limits, Ctrl+M caret placement and undo, automation, orientation and preview zoom.');
 Timer.Enabled:=False; Application.Terminate;
 end;
 end;
 except on E:Exception do begin Failed:=True; Timer.Enabled:=False; WriteLn(StdErr,E.Message); Application.Terminate end end;
end;
begin
 if (ParamCount<>1) or (Copy(ExpandFileName(ParamStr(1)),1,5)<>'/tmp/') then Halt(2);
 ForceDirectories(ParamStr(1)); Source:=TStringList.Create;
 ForceDirectories(IncludeTrailingPathDelimiter(ParamStr(1))+'functions/Engineering/Geometry');
 Source.Text:='>>'+#10+'% Nested helper'+#10+'nested_helper=@(x) x*2'+#10+'<<'; Source.SaveToFile(IncludeTrailingPathDelimiter(ParamStr(1))+'functions/Engineering/Geometry/nested_helper.calc');
 setenv('TRAMEMATH_USER_FUNCTIONS',PChar(IncludeTrailingPathDelimiter(ParamStr(1))+'functions'),1);
 System.EnvP:=environ;
 Check(GetEnvironmentVariable('TRAMEMATH_USER_FUNCTIONS')=IncludeTrailingPathDelimiter(ParamStr(1))+'functions','Test function folder was not isolated');
 try Source.Text:=Sample; Source.SaveToFile(IncludeTrailingPathDelimiter(ParamStr(1))+'a.calc') finally Source.Free end;
 Application.Initialize; R:=TRunner.Create; Application.CreateForm(TCalcForm,R.Window); R.Window.Show;
 R.Timer:=TTimer.Create(nil); R.Timer.Interval:=100; R.Timer.OnTimer:=@R.Tick; R.Started:=GetTickCount64;
 Application.Run; R.Timer.Free; R.Free; if Failed then Halt(1);
end.
