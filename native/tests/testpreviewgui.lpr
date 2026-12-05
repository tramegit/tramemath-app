program TestPreviewGUI;
{$mode objfpc}{$H+}
uses cthreads,Interfaces,Forms,Classes,SysUtils,Controls,StdCtrls,ExtCtrls,ComCtrls,Buttons,Spin,MainForm,ApplicationState,FunctionBrowser,FunctionLibrary,WorkspaceBrowser,SynEdit,MD5;
type
 TRunner=class
  Window:TCalcForm; Timer:TTimer; Started:QWord; Stage:Integer; Busy:Boolean;
  Preview:TScrollBox; Editor:TSynEdit; Quality,Zoom,EditorZoom:TComboBox; Page:TSpinEdit;
  Single,AutoRender,Dark,Numbers,Hide:TCheckBox; Functions:TFunctionBrowser; Files:TWorkspaceBrowser; Status:TLabel;
  procedure Visit(C:TControl); procedure Tick(Sender:TObject);
  function PageAt(N:Integer):TPreviewPage;
 end;
var R:TRunner; Failed:Boolean=False; Root,PDFHash,PDFPath:string;
procedure Check(Value:Boolean; const Message:string);
begin if not Value then raise Exception.Create(Message) end;
procedure TRunner.Visit(C:TControl);
var I:Integer;
begin
 if C is TSynEdit then Editor:=TSynEdit(C);
 if C is TScrollBox then Preview:=TScrollBox(C);
 if C is TFunctionBrowser then Functions:=TFunctionBrowser(C);
 if C is TWorkspaceBrowser then Files:=TWorkspaceBrowser(C);
 if C is TComboBox then case C.Name of 'PreviewQuality':Quality:=TComboBox(C); 'PreviewZoom':Zoom:=TComboBox(C); 'EditorZoom':EditorZoom:=TComboBox(C) end;
 if C is TSpinEdit then if C.Name='PreviewPage' then Page:=TSpinEdit(C);
 if C is TCheckBox then begin
 if C.Name='SinglePage' then Single:=TCheckBox(C);
 if C.Name='AutomaticCalculation' then AutoRender:=TCheckBox(C);
 if C.Name='HideDocumentSettings' then Hide:=TCheckBox(C);
 if C.Caption='Editor dark mode' then Dark:=TCheckBox(C);
 if C.Caption='Line numbers' then Numbers:=TCheckBox(C);
 end;
 if (C is TLabel) and ((Pos('Preview updated',C.Caption)=1) or (Pos('Error',C.Caption)=1)) then Status:=TLabel(C);
 if C is TWinControl then for I:=0 to TWinControl(C).ControlCount-1 do Visit(TWinControl(C).Controls[I]);
end;
function TRunner.PageAt(N:Integer):TPreviewPage;
var I:Integer;
begin Result:=nil; if Preview=nil then Exit; for I:=0 to Preview.ControlCount-1 do if Preview.Controls[I].Tag=N then Exit(TPreviewPage(Preview.Controls[I])) end;
procedure TRunner.Tick(Sender:TObject);
var I,Count:Integer; P:TPreviewPage; S:TApplicationState; Info:TSearchRec; Node:TTreeNode; B:TSpeedButton; CanClose:Boolean; L:TStringList;
begin
 if Busy then Exit; Busy:=True;
 try
 try
 Check(GetTickCount64-Started<60000,'Preview GUI timeout at stage '+IntToStr(Stage)); Visit(Window);
 if ParamStr(2)='restore' then begin
 Check((Quality.ItemIndex=0) and Single.Checked and not AutoRender.Checked and Dark.Checked and not Numbers.Checked and Hide.Checked,'UI preferences not restored');
 Check((Page.Value=10) and (Editor.Font.Size=18),'Page/editor size not restored');
 Check(Abs(TPanel(Window.FindComponent('SourcePane')).Width-440)<3,'Pane width not restored');
 WriteLn('Second launch restored state, document, page, quality, zoom, theme and pane dimensions.'); Timer.Enabled:=False; Application.Terminate; Exit;
 end;
 case Stage of
 0:begin
 P:=PageAt(1); if (P=nil) or (P.RasterDPI=0) then Exit;
 Check(Quality.ItemIndex=1,'Standard is not the default'); Check(Preview.ControlCount=15,'Expected 15 pages');
 Count:=0; for I:=0 to Preview.ControlCount-1 do if TPreviewPage(Preview.Controls[I]).Picture.Graphic<>nil then Inc(Count);
 Check(Count<=4,'All page images were loaded eagerly'); Check(P.RasterDPI=96,'Expected 96 dpi at fit width');
 PDFPath:=''; if FindFirst(Root+'/.calc-build/render-*',faDirectory,Info)=0 then begin repeat if FileExists(Root+'/.calc-build/'+Info.Name+'/document.pdf') then PDFPath:=Root+'/.calc-build/'+Info.Name+'/document.pdf' until FindNext(Info)<>0; FindClose(Info) end;
 Check(PDFPath<>'','Completed PDF not found'); PDFHash:=MD5Print(MD5File(PDFPath));
 Quality.ItemIndex:=0; Quality.OnChange(Quality); Stage:=1;
 end;
 1:begin if PageAt(1).RasterDPI<>72 then Exit; Quality.ItemIndex:=2; Quality.OnChange(Quality); Stage:=2 end;
 2:begin if PageAt(1).RasterDPI<>144 then Exit; Zoom.Text:='200%'; Zoom.OnSelect(Zoom); Stage:=3 end;
 3:begin if PageAt(1).RasterDPI<>288 then Exit; Single.Checked:=True; Page.Value:=10; Page.OnChange(Page); Stage:=4 end;
 4:begin
 P:=PageAt(10); if (P=nil) or (P.RasterDPI<>288) then Exit;
 Check(PageAt(1).Picture.Graphic=nil,'Distant page bitmap not released');
 Check(P.Visible and not PageAt(9).Visible,'Single-page selection failed'); Check(PDFHash=MD5Print(MD5File(PDFPath)),'Quality/zoom rebuilt or changed the PDF');
 Node:=Functions.Tree.Items.GetFirstNode;
 while Node<>nil do begin if (Node.Data<>nil) and TFunctionEntry(Node.Data).IsUser then Break; Node:=Node.GetNext end;
 Check(Node<>nil,'User function unavailable'); Functions.Tree.Selected:=Node; B:=TSpeedButton(Functions.FindComponent('OpenFunction')); Check(B.Enabled,'Open user function disabled'); B.Click;
 L:=TStringList.Create; try L.LoadFromFile(TFunctionEntry(Node.Data).FileName); Check(Editor.Text=L.Text,'User function did not open in source editor') finally L.Free end;
 Files.OnOpenFile(Files,ParamStr(1)); Stage:=5;
 end;
 5:begin
 P:=PageAt(1); if (P=nil) or (P.RasterDPI=0) or (Preview.ControlCount<>15) then Exit;
 AutoRender.Checked:=False; Quality.ItemIndex:=0; Quality.OnChange(Quality); Single.Checked:=True; Page.Value:=10; Page.OnChange(Page);
 EditorZoom.Text:='18 pt'; EditorZoom.OnSelect(EditorZoom); Dark.Checked:=True; Numbers.Checked:=False; Hide.Checked:=True;
 TPanel(Window.FindComponent('SourcePane')).Width:=440;
 CanClose:=True; Window.OnCloseQuery(Window,CanClose); Check(CanClose,'Unexpected close cancellation'); S:=LoadApplicationState;
 Check((S.Quality=0) and (S.Page=10) and S.SinglePage and not S.AutoRender and (S.EditorSize=18),'Preferences not saved');
 WriteLn('GUI passed: lazy pages, 72/96/144 dpi, adaptive 288 dpi zoom, bitmap eviction, unchanged PDF, user-function opening and state save.');
 Timer.Enabled:=False; Application.Terminate;
 end;
 end;
 except on E:Exception do begin Failed:=True; Timer.Enabled:=False; WriteLn(StdErr,E.Message); Application.Terminate end end;
 finally Busy:=False end;
end;
begin
 Root:=ExtractFilePath(ExpandFileName(ParamStr(1))); Root:=ExcludeTrailingPathDelimiter(Root);
 Application.Initialize; R:=TRunner.Create; Application.CreateForm(TCalcForm,R.Window); R.Window.Show;
 R.Timer:=TTimer.Create(nil); R.Timer.Interval:=100; R.Timer.OnTimer:=@R.Tick; R.Started:=GetTickCount64;
 Application.Run; R.Timer.Free; R.Window.Free; R.Free; if Failed then Halt(1);
end.
